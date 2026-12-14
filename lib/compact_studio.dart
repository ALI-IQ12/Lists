import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data' show BytesBuilder;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart'
    show InAppWebView, InAppWebViewController, InAppWebViewSettings,
      NavigationActionPolicy, PrintJobMediaSize, PrintJobSettings,
      WebUri, WebViewEnvironment, WebViewEnvironmentSettings;
import 'package:path_provider/path_provider.dart';

import 'app_files.dart';
import 'compact_data.dart';

const _formats = {
  'pdf':'application/pdf',
  'json':'application/json',
  'docx':'application/vnd.openxmlformats-officedocument.wordprocessingml.document'
};

/// Only the bundled, offline studio can open native system dialogs. Never
/// expose filesystem paths or execute script supplied by a document.
class CompactStudio extends StatefulWidget {
  const CompactStudio({super.key,required this.initial,required this.onSave,required this.readBackup});
  final String initial;
  final Future<void> Function(String) onSave;
  final String Function(Uint8List) readBackup;

  @override
  State<CompactStudio> createState()=>_CompactStudioState();
}

class _CompactStudioState extends State<CompactStudio> {
  static const _asset='assets/studio/index.html';
  static const _block=192*1024;
  InAppWebViewController? _controller;
  WebViewEnvironment? _environment;
  String? _error;
  bool _prepared=false,_ready=false,_started=false,_dialog=false;
  Timer? _timeout;
  late String _current;
  final _uploads=<String,BytesBuilder>{};
  final _downloads=<String,Uint8List>{};

  @override
  void initState(){
    super.initState();
    _current=widget.initial;
    _prepare();
  }

  Future<void> _prepare() async {
    try {
      if (Platform.isWindows) {
        if(await WebViewEnvironment.getAvailableVersion()==null) {
          _fail('يلزم تثبيت Microsoft Edge WebView2 Runtime لتشغيل قوائمي.');
          return;
        }
        final directory=await getApplicationSupportDirectory();
        _environment=await WebViewEnvironment.create(settings:
          WebViewEnvironmentSettings(userDataFolder:'${directory.path}/studio-webview'));
      }
      if(!mounted){await _environment?.dispose();return;}
      setState(()=>_prepared=true);
      _timeout=Timer(const Duration(seconds:45),(){
        if(!_ready)_fail('تعذّر تشغيل الواجهة. تحقق من تحديث مكوّن عرض الويب في النظام.');
      });
    } catch(_){
      _fail('تعذّر تشغيل مكوّن عرض الواجهة المحلية.');
    }
  }

  void _fail(String message){
    _timeout?.cancel();
    if(mounted)setState(()=>_error=message);
  }

  @override
  void dispose(){
    _timeout?.cancel();
    _environment?.dispose();
    super.dispose();
  }

  Future<T?> _withDialog<T>(Future<T?> Function() run) async {
    if(_dialog)return null;
    _dialog=true;
    try{return await run();}finally{_dialog=false;}
  }

  Future<Map?> _pick(String kind) => _withDialog(() async {
    final extensions=switch(kind){
      'backup'=>['json'],
      'image'=>['jpg','jpeg','png','webp'],
      'roster'=>['xlsx','csv'],
      _=>throw const FormatException(),
    };
    final pick=await FilePicker.platform.pickFiles(type:FileType.custom,
      allowedExtensions:extensions, withData:true);
    if(pick==null)return null;
    final file=pick.files.single;
    final data=file.bytes;
    if(data==null || !extensions.contains(file.extension?.toLowerCase()))throw const FormatException();
    final bytes=kind=='backup'?utf8.encode(widget.readBackup(data)):data;
    _downloads['file']=bytes;
    return {'name':file.name,'size':bytes.length};
  });

  Future<Object?> _handle(List<dynamic> args) async {
    try {
      final cmd=args[0] as String;
      switch(cmd){
        case 'load':
          final data=utf8.encode(_current);
          _downloads['state']=data;
          return {'size':data.length,'dictionary':rosterDictionary,'android':Platform.isAndroid};
        case 'ready':
          _timeout?.cancel();
          if(mounted)setState(()=>_ready=true);
          return true;
        case 'pick':return await _pick(args[1] as String);
        case 'read':
          final key=args[1] as String;
          final bytes=_downloads[key]!;
          final start=args[2] as int;
          final end=math.min(start+_block,bytes.length);
          if(end==bytes.length)_downloads.remove(key);
          return base64Encode(Uint8List.sublistView(bytes,start,end));
        case 'begin':
          final key=args[1] as String;
          if(key!='state' && key!='file')throw const FormatException();
          _uploads[key]=BytesBuilder(copy:false);
          return true;
        case 'chunk':
          _uploads[args[1]]!.add(base64Decode(args[2] as String));
          return true;
        case 'save':
          final value=utf8.decode(_uploads.remove('state')!.takeBytes());
          await widget.onSave(value);
          _current=value;
          return true;
        case 'export':
          final bytes=_uploads.remove('file')!.takeBytes();
          final name=(args[1] as String).replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1f]'),' ').trim();
          final mime=_formats[name.split('.').last]!;
          return await _withDialog(()=>saveAppFile(name,mime,bytes));
        case 'print':
          if(!Platform.isAndroid)throw const FormatException();
          final paper = args[1]=='A3'?PrintJobMediaSize.ISO_A3:PrintJobMediaSize.ISO_A4;
          final media=args[2]==true?PrintJobMediaSize(id:paper.id,
            widthMils:paper.heightMils,heightMils:paper.widthMils):paper;
          await _controller!.printCurrentPage(settings:PrintJobSettings(
            jobName:args[2]==null?'قوائمي':'خارطة الجلوس',mediaSize:media));
          return true;
        case 'exit':
          if(Platform.isAndroid)await SystemNavigator.pop();
          return true;
        case 'failed':_fail('تعذّر فتح بيانات الاستوديو. بقيت النسخة المحفوظة دون تغيير.');return false;
        default:throw const FormatException();
      }
    }catch(_){return {'error':true};}
  }

  bool _local(WebUri? url) {
    if (url == null || url.scheme != 'file' || url.host.isNotEmpty) return false;
    final path = url.path.replaceAll('\\', '/');
    if (Platform.isAndroid) return path == '/android_asset/flutter_assets/$_asset';
    final installed = File(Platform.resolvedExecutable).parent.uri
        .resolve('data/flutter_assets/$_asset');
    return url.toFilePath(windows: true).toLowerCase() ==
        installed.toFilePath(windows: true).toLowerCase();
  }

  Future<void> _launch(InAppWebViewController controller,WebUri? url)async{
    if(_started || !_local(url))return;
    _started=true;
    try {
      await controller.evaluateJavascript(source:'window.startCompactStudio()');
    } catch(_){
      _fail('تعذّر تحميل ملفات الواجهة المحلية.');
    }
  }

  @override
  Widget build(BuildContext context) {
    const dark=Color(0xff142b30);
    return PopScope(
      canPop:!_ready || !Platform.isAndroid,
      onPopInvokedWithResult:(didPop,result){
        if(!didPop && _ready)_controller?.evaluateJavascript(source:'window.studioBack()');
      },
      child:AnnotatedRegion<SystemUiOverlayStyle>(
        value:SystemUiOverlayStyle.light.copyWith(statusBarColor:dark,
          systemNavigationBarColor:const Color(0xfff6f7f5),
          systemNavigationBarIconBrightness:Brightness.dark),
        child:Scaffold(backgroundColor:dark,
          body:SafeArea(child:ColoredBox(color:const Color(0xfff6f7f5),
            child:Stack(fit:StackFit.expand,children:[
              if(_prepared && _error==null) InAppWebView(
                initialFile:_asset,webViewEnvironment:_environment,
                initialSettings:InAppWebViewSettings(
                  supportZoom:false,textZoom:100,useShouldOverrideUrlLoading:true,
                  allowFileAccess:false,allowContentAccess:false,
                  allowFileAccessFromFileURLs:false,allowUniversalAccessFromFileURLs:false,
                  blockNetworkLoads:true,supportMultipleWindows:false,
                  javaScriptCanOpenWindowsAutomatically:false,
                  isInspectable:false,verticalScrollBarEnabled:false),
                shouldOverrideUrlLoading:(_,action)async=>_local(action.request.url)?
                  NavigationActionPolicy.ALLOW:NavigationActionPolicy.CANCEL,
                onWebViewCreated:(controller){
                  _controller=controller;
                  controller.addJavaScriptHandler(handlerName:'studio',callback:_handle);
                },
                onLoadStop:_launch,
                onReceivedError:(_,request,error){
                  if(request.isForMainFrame==true)_fail('تعذّر فتح واجهة قوائمي.');
                },
              ),
              if(!_ready||_error!=null)ColoredBox(color:const Color(0xfff6f7f5),
                child:Center(child:_error==null?const CircularProgressIndicator(color:dark):
                  Padding(padding:const EdgeInsets.all(24),child:Column(mainAxisSize:MainAxisSize.min,children:[
                    Text(_error!,textAlign:TextAlign.center),
                    TextButton(onPressed:()async{
                      await _environment?.dispose();
                      if(!mounted)return;
                      setState((){_error=null;_prepared=false;_started=false;_ready=false;});
                      _prepare();
                    },child:const Text('إعادة المحاولة'))
                  ])))),
            ]))))));
  }
}
