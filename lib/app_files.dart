import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart';

const _files = MethodChannel('exam_lists/files');

Future<bool> saveAppFile(String name, String mime, Uint8List bytes) async {
  if (Platform.isWindows) {
    final extension = name.split('.').last;
    final location = await getSaveLocation(
      suggestedName: name,
      acceptedTypeGroups: [
        XTypeGroup(label: extension.toUpperCase(), extensions: [extension]),
      ],
    );
    if (location == null) return false;
    var file = File(location.path);
    if (!file.path.toLowerCase().endsWith('.$extension')) {
      // Windows only confirmed overwrites for the path shown in the dialog.
      file = File('${file.path}.$extension');
      await file.create(exclusive: true);
    }
    await file.writeAsBytes(bytes, flush: true);
    return true;
  }
  return await _files.invokeMethod<bool>(
          'save', {'name': name, 'mime': mime, 'bytes': bytes}) ??
      false;
}
