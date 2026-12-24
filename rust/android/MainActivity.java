package org.qawaemi.nativeui;

import android.app.*;
import android.content.*;
import android.content.res.ColorStateList;
import android.graphics.*;
import android.graphics.drawable.*;
import android.net.Uri;
import android.os.*;
import android.util.*;
import android.view.*;
import android.view.inputmethod.*;
import android.widget.*;
import android.text.InputType;
import android.text.TextUtils;
import android.print.*;
import android.print.pdf.PrintedPdfDocument;
import java.util.*;
import java.io.*;
import java.nio.charset.StandardCharsets;
import org.json.*;

/** Android platform adapter. All page content, geometry, data and navigation live in Rust. */
public final class MainActivity extends Activity {
 static {System.loadLibrary("qawaemi");}
 private native byte[] dispatch(byte[] event);
 private final int brand=Color.rgb(20,57,64);
 private Renderer r;
 private FrameLayout root;
 private ScrollView scroll,modal;
 private float scale;
 private String form="",view="",requestKind="";
 private boolean dark;
 private byte[] pending;
 private boolean shareImage;
 private AtomicFile state;
 private Pane body,dialog;
 private Toast notification;
 private PopupWindow popup;
 private int px(float v){return Math.round(v*scale);}
 private FrameLayout.LayoutParams pos(float x,float y,float w,float h){
  FrameLayout.LayoutParams l=new FrameLayout.LayoutParams(px(w),px(h),Gravity.LEFT|Gravity.TOP);
  l.leftMargin=px(x);l.topMargin=px(y);return l;
 }
 private GradientDrawable shape(int bg,float rad){
  GradientDrawable d=new GradientDrawable();d.setColor(bg);d.setCornerRadius(px(rad));return d;
 }
 private int paper(){return dark?0xff192f37:0xffffffff;}
 private int ink(){return dark?0xfff1faf7:0xff17343a;}
 private void notifyUser(String text){if(notification!=null)notification.cancel();notification=Toast.makeText(this,text,Toast.LENGTH_SHORT);notification.show();}
 @Override public void onCreate(Bundle saved){
  super.onCreate(saved);
  getWindow().setStatusBarColor(brand);getWindow().setNavigationBarColor(brand);
  root=new FrameLayout(this);root.setLayoutDirection(View.LAYOUT_DIRECTION_LTR);
  root.setBackgroundColor(brand);
  if(Build.VERSION.SDK_INT>=35)root.setOnApplyWindowInsetsListener((v,i)->{
    Insets b=i.getInsets(WindowInsets.Type.systemBars()|WindowInsets.Type.displayCutout()|WindowInsets.Type.ime());
    v.setPadding(b.left,b.top,b.right,b.bottom);return i;});
  setContentView(root);r=new Renderer(this);state=new AtomicFile(new File(getFilesDir(),"school-v1.json"));
  root.post(()->{
   scale=(root.getWidth()-root.getPaddingLeft()-root.getPaddingRight())/390f;
   if(scale<=0)scale=getResources().getDisplayMetrics().density;
   String data="";
   if(state.getBaseFile().exists())try{data=new String(state.readFully(),StandardCharsets.UTF_8);}catch(IOException ex){notifyUser("تعذّر فتح السجل");}
   send("init",new JSONObject(),data);
  });
 }
 @Override public void onBackPressed(){if(popup!=null&&popup.isShowing()){popup.dismiss();return;}send("back");}
 private void store(String data){
  FileOutputStream out=null;
  try{out=state.startWrite();out.write(data.getBytes(StandardCharsets.UTF_8));state.finishWrite(out);}
  catch(Exception ex){state.failWrite(out);notifyUser("تعذّر الحفظ. احفظ نسخة احتياطية قبل المغادرة.");}
 }
 private void send(String cmd){send(cmd,new JSONObject(),"");}
 private void send(String cmd,JSONObject fields,String data){
  try{
   if(cmd.startsWith("file:")){chooseFile(cmd.substring(5));return;}
   if(cmd.startsWith("#")){if(dialog!=null)dialog.toggle(cmd);return;}
   if(cmd.startsWith("!")){
    Pane current=dialog!=null?dialog:body;
    fields=current.values();if(fields==null)return;
    cmd=cmd.substring(1);
   }
   if(cmd.startsWith("page:")&&form.equals("grid")){fields=dialog.values();if(fields==null)return;cmd="grid"+cmd.substring(4);}
   if(cmd.equals("query"))fields=(dialog!=null?dialog:body).values();
   JSONObject in=new JSONObject().put("a",cmd).put("f",fields).put("data",data);
   JSONObject result=new JSONObject(new String(dispatch(in.toString().getBytes(StandardCharsets.UTF_8)),StandardCharsets.UTF_8));
   String saved=result.optString("save");if(!saved.isEmpty())store(saved);
   String msg=result.optString("toast");if(!msg.isEmpty())notifyUser(msg);
   JSONObject images=result.optJSONObject("images");
   if(images!=null){if(!images.toString().equals(r.identity.toString()))r.cache.evictAll();r.identity=images;}
   switch(result.optString("task")){
    case "finish":finish();return;
    case "notice":return;
    case "print":case "land":printPages(result);return;
    case "download":saveBytes(result.optString("filename"),android.util.Base64.decode(result.optString("data"),android.util.Base64.DEFAULT));return;
    case "png":saveImage(result);return;
   }
   if(!msg.isEmpty()&&!form.isEmpty()&&form.equals(result.optString("form"))&&saved.isEmpty()&&fields!=null&&fields.length()>0)return;
   render(result);
  }catch(Exception ex){Log.e("NativeUI","Event failed",ex);notifyUser("تعذّر تنفيذ العملية");}
 }
 private void render(JSONObject out){
  dark=out.optBoolean("dark");
  int scrollY=scroll==null||out.optBoolean("reset")?0:scroll.getScrollY();
  int dialogY=modal!=null&&form.equals(out.optString("form"))?modal.getScrollY():0;
  String newForm=out.optString("form");
  View focused=getCurrentFocus();if(focused!=null)((InputMethodManager)getSystemService(INPUT_METHOD_SERVICE)).hideSoftInputFromWindow(focused.getWindowToken(),0);
  if(popup!=null)popup.dismiss();
  root.removeAllViews();
  view=out.optString("view");form=newForm;
  scroll=new ScrollView(this);scroll.setVerticalScrollBarEnabled(false);
  scroll.setBackgroundColor(dark?0xff0e2228:0xfff1f6f5);
  body=new Pane(out.optJSONObject("screen"));
  scroll.addView(body,new FrameLayout.LayoutParams(px(390),px(body.height)));
  root.addView(scroll,-1,-1);scroll.post(()->scroll.scrollTo(0,scrollY));
  Pane nav=new Pane(out.optJSONObject("dock"));
  nav.setOutlineProvider(new ViewOutlineProvider(){
   @Override public void getOutline(View v,Outline o){o.setRoundRect(px(12),px(6),px(378),px(71),px(25));}
  });
  nav.setElevation(px(11));
  if(Build.VERSION.SDK_INT>=28)nav.setOutlineSpotShadowColor(0xff092f38);
  root.addView(nav,new FrameLayout.LayoutParams(px(390),px(nav.height),Gravity.BOTTOM|Gravity.CENTER_HORIZONTAL));
  dialog=null;modal=null;
  if(form.isEmpty())return;
  FrameLayout shade=new FrameLayout(this);shade.setElevation(px(12));shade.setBackgroundColor(0x840c272c);shade.setOnClickListener(v->send("close"));root.addView(shade,-1,-1);
  LinearLayout box=new LinearLayout(this);box.setOrientation(LinearLayout.VERTICAL);box.setClickable(true);
  box.setBackground(shape(paper(),22));box.setClipToOutline(true);box.setElevation(px(6));
  FrameLayout top=new FrameLayout(this);top.setBackgroundColor(brand);
  TextView title=label(out.optString("title"),17,800,Color.WHITE);title.setGravity(Gravity.RIGHT|Gravity.CENTER_VERTICAL);top.addView(title,pos(58,4,279,52));
  View stripe=new View(this);stripe.setBackground(shape(0xffffb078,3));top.addView(stripe,pos(346,17,4,26));
  ImageView close=icon("X",Color.WHITE);close.setContentDescription("إغلاق");close.setPadding(px(10),px(10),px(10),px(10));close.setOnClickListener(v->send("close"));top.addView(close,pos(10,9,42,42));
  box.addView(top,-1,px(60));modal=new ScrollView(this);dialog=new Pane(out.optJSONObject("dialog"));
  modal.addView(dialog,new FrameLayout.LayoutParams(px(366),px(dialog.height)));
  box.addView(modal,new LinearLayout.LayoutParams(-1,0,1));
  int maxHeight=Math.round((root.getHeight()-root.getPaddingTop()-root.getPaddingBottom())*.93f);
  if(maxHeight<px(160))maxHeight=Math.round(getResources().getDisplayMetrics().heightPixels*.90f);
  shade.addView(box,new FrameLayout.LayoutParams(px(366),Math.min(maxHeight,px(dialog.height+60)),Gravity.CENTER));
  modal.post(()->{if(modal!=null)modal.scrollTo(0,dialogY);});
 }
 private TextView label(String value,int size,int weight,int color){
  TextView v=new TextView(this);v.setText(value);v.setIncludeFontPadding(false);v.setTextColor(color);
  v.setTextSize(TypedValue.COMPLEX_UNIT_PX,px(size));v.setTypeface(r.fonts.get(weight));v.setSingleLine();v.setEllipsize(TextUtils.TruncateAt.END);v.setTextDirection(View.TEXT_DIRECTION_FIRST_STRONG_RTL);return v;
 }
 private ImageView icon(String key,int color){
  ImageView icon=new ImageView(this);icon.setImageBitmap(r.image("i"+key));icon.setColorFilter(color);icon.setScaleType(ImageView.ScaleType.FIT_CENTER);return icon;
 }
 private final class Pane extends FrameLayout{
  final int height;
  final JSONObject scene;
  final Map<String,EditText> edits=new LinkedHashMap<>();
  final Map<String,CheckBox> checks=new LinkedHashMap<>();
  final Map<String,String> choices=new LinkedHashMap<>();
  Pane(JSONObject scene){
   super(MainActivity.this);this.scene=scene;height=scene.optInt("h");setMinimumHeight(px(height));setWillNotDraw(false);setLayoutDirection(View.LAYOUT_DIRECTION_LTR);
   JSONArray ops=scene.optJSONArray("ops");
   for(int i=0;i<ops.length();i++){
    JSONArray op=ops.optJSONArray(i);
    int x=op.optInt(1),y=op.optInt(2),w=op.optInt(3),h=op.optInt(4);
    String k=op.optString(5);
    switch(op.optString(0)){
     case "a":{
      View hit=new View(MainActivity.this);hit.setContentDescription(op.optString(6));hit.setFocusable(true);
      hit.setBackground(new RippleDrawable(ColorStateList.valueOf(0x34037766),null,shape(Color.WHITE,13)));
      hit.setOnClickListener(v->send(k));addView(hit,pos(x,y,w,h));break;
     }
     case "c":{
      CheckBox cb=new CheckBox(MainActivity.this);
      cb.setLayoutDirection(View.LAYOUT_DIRECTION_RTL);cb.setText(op.optString(6));cb.setTextColor(r.col(op.optString(8)));
      cb.setButtonTintList(ColorStateList.valueOf(r.col(op.optString(9))));
      cb.setTypeface(r.fonts.get(700));cb.setIncludeFontPadding(false);cb.setSingleLine();cb.setMinWidth(0);cb.setMinHeight(0);
      cb.setTextSize(TypedValue.COMPLEX_UNIT_PX,px(13));cb.setAutoSizeTextTypeUniformWithConfiguration(px(8),px(13),1,TypedValue.COMPLEX_UNIT_PX);
      cb.setChecked(op.optBoolean(7));checks.put(k,cb);addView(cb,pos(x,y,w,h));break;
     }
     case "e":{
      String type=op.optString(8);EditText input=new EditText(MainActivity.this);
      input.setBackground(null);input.setTextColor(r.col(op.optString(9)));input.setHintTextColor(r.col(op.optString(10)));
      input.setMinHeight(0);input.setMinWidth(0);input.setPadding(px(9),0,px(9),0);input.setTextSize(TypedValue.COMPLEX_UNIT_PX,px(14));
      input.setTypeface(r.fonts.get(600));input.setSingleLine(!type.equals("multi"));
      input.setGravity(Gravity.RIGHT|(type.equals("multi")?Gravity.TOP:Gravity.CENTER_VERTICAL));
      input.setTextDirection(View.TEXT_DIRECTION_FIRST_STRONG_RTL);input.setTag(type);
      input.setImportantForAutofill(View.IMPORTANT_FOR_AUTOFILL_NO);
      if(type.startsWith("num"))input.setRawInputType(InputType.TYPE_CLASS_NUMBER);
      if(type.equals("search")){
       input.setImeOptions(EditorInfo.IME_ACTION_SEARCH);
       input.setOnEditorActionListener((v,action,ev)->{send("query");return true;});
      }
      input.setText(op.optString(6));input.setHint(op.optString(7));input.setContentDescription(op.optString(11, k));
      if(type.equals("color")){
       input.setFocusable(false);input.setTextDirection(View.TEXT_DIRECTION_LTR);input.setGravity(Gravity.CENTER);
       tint(input,op.optString(6));input.setOnClickListener(v->chooseColor(input));
      }
      edits.put(k,input);addView(input,pos(x+1,y+1,w-2,h-2));break;
     }
     case "d":{
      String selected=op.optString(6);JSONArray options=op.optJSONArray(7);
      int hot=r.col(op.optString(9));
      TextView btn=label("",13,800,r.col(op.optString(8)));btn.setGravity(Gravity.RIGHT|Gravity.CENTER_VERTICAL);btn.setPadding(px(35),0,px(12),0);
      for(int j=0;j<options.length();j++){JSONArray option=options.optJSONArray(j);
       if(option.optString(0).equals(selected)){btn.setText(option.optString(1));if(!k.isEmpty())choices.put(k,selected);}}
      ImageView arrow=icon("ChevronDown",hot);
      btn.setOnClickListener(v->showMenu(this,btn,arrow,op));addView(btn,pos(x,y,w,h));
      addView(arrow,pos(x+12,y+(h-16)/2,16,16));break;
     }
     case "v":addView(new Document(op),pos(x,y,w,h));break;
     case "grid":{
      HorizontalScrollView wrap=new HorizontalScrollView(MainActivity.this);Pane grid=new Pane(op.optJSONObject(5));edits.putAll(grid.edits);
      wrap.addView(grid,new FrameLayout.LayoutParams(px(grid.scene.optInt("w")),px(grid.height)));addView(wrap,pos(x,y,w,h));wrap.post(()->wrap.fullScroll(FOCUS_RIGHT));break;
     }
    }
   }
  }
  @Override protected void onDraw(Canvas c){super.onDraw(c);c.save();c.scale(scale,scale);r.paint(c,scene);c.restore();}
  void toggle(String a){
   String only=a.substring(1,a.indexOf(':'));
   for(Map.Entry<String,CheckBox> e:checks.entrySet()){
    String name=e.getKey();if(only.equals("all")?(name.startsWith("p")||name.contains("/")):name.startsWith(only+"/"))e.getValue().setChecked(a.endsWith(":1"));
   }
  }
  JSONObject values() throws JSONException{
   JSONObject data=new JSONObject();
   for(Map.Entry<String,EditText> e:edits.entrySet()){
    EditText widget=e.getValue();String text=widget.getText().toString();String mode=(String)widget.getTag();
    if(mode.startsWith("num")){
     text=digits(text);if(mode.contains(":")){
      String[] limits=mode.split(":");int n;try{n=Integer.parseInt(text);}catch(Exception ex){n=-1;}
      if(n<Integer.parseInt(limits[1])||n>Integer.parseInt(limits[2])){widget.setError("أدخل عددًا بين "+limits[1]+" و"+limits[2]);widget.requestFocus();return null;}
     }
    }
    data.put(e.getKey(),text);
   }
   for(Map.Entry<String,CheckBox> e:checks.entrySet())if(e.getValue().isChecked()){
    String name=e.getKey();data.put(name.substring(name.indexOf('/')+1),"on");
   }
   for(Map.Entry<String,String> e:choices.entrySet())data.put(e.getKey(),e.getValue());
   return data;
  }
 }
 private String digits(String text){
  StringBuilder s=new StringBuilder();for(int i=0;i<text.length();i++){int n=Character.digit(text.charAt(i),10);s.append(n<0?text.charAt(i):(char)('0'+n));}return s.toString();
 }
 private void showMenu(Pane owner,TextView anchor,ImageView arrow,JSONArray spec){
  String key=spec.optString(5),current=owner.choices.containsKey(key)?owner.choices.get(key):spec.optString(6);
  JSONArray options=spec.optJSONArray(7);int hot=r.col(spec.optString(9)),color=r.col(spec.optString(8));
  ScrollView list=new ScrollView(this);LinearLayout items=new LinearLayout(this);items.setOrientation(LinearLayout.VERTICAL);list.addView(items,-1,-2);
  int w=Math.max(px(208),anchor.getWidth());int h=Math.min(Math.min(px(376),Math.round(root.getHeight()*.47f)),px(options.length()*49+11));
  popup=new PopupWindow(list,w,h,true);popup.setOutsideTouchable(true);popup.setElevation(px(10));
  GradientDrawable border=shape(paper(),14);border.setStroke(Math.max(1,px(1)),hot);
  anchor.setBackground(border);arrow.setRotation(180);
  popup.setOnDismissListener(()->{anchor.setBackground(null);arrow.setRotation(0);});
  popup.setBackgroundDrawable(shape(paper(),17));list.setPadding(px(6),px(6),px(6),px(6));list.setVerticalScrollBarEnabled(true);
  int selected=0;
  int[] inks={0xffa54919,0xff077660,0xff395baf,0xff7348a8,0xffae365d,0xff057688};
  int[] fills={0xffffecd9,0xffe0f5ee,0xffe4ebff,0xfff2eaff,0xfffce5f0,0xffdff6f7};
  for(int i=0;i<options.length();i++){
   JSONArray opt=options.optJSONArray(i);String val=opt.optString(0),title=opt.optString(1);boolean is=val.equals(current);
   FrameLayout item=new FrameLayout(this);
   LinearLayout.LayoutParams row=new LinearLayout.LayoutParams(-1,px(46));row.bottomMargin=px(3);items.addView(item,row);
   item.setSelected(is);
   if(is){item.setBackground(shape(r.col(spec.optString(11)),11));selected=i;item.addView(icon("CircleCheck",hot),pos(7,16,17,17));}
   TextView label=label(title,13,800,is?hot:color);label.setGravity(Gravity.RIGHT|Gravity.CENTER_VERTICAL);
   label.setPadding(px(27),0,px(46),0);item.addView(label,-1,-1);
   ImageView ic=icon(opt.optString(2),inks[i%6]);ic.setBackground(shape(fills[i%6],10));ic.setPadding(px(7),px(7),px(7),px(7));
   FrameLayout.LayoutParams lp=new FrameLayout.LayoutParams(px(32),px(32),Gravity.RIGHT|Gravity.CENTER_VERTICAL);lp.rightMargin=px(7);item.addView(ic,lp);
   item.setOnClickListener(v->{popup.dismiss();if(key.isEmpty())send(val);else{owner.choices.put(key,val);anchor.setText(title);}});
  }
  int[] at=new int[2];anchor.getLocationInWindow(at);int ax=at[0]+anchor.getWidth()/2<root.getWidth()/2?at[0]:at[0]+anchor.getWidth()-w;
  int ay=at[1]+anchor.getHeight()+px(7);
  if(ay+h>root.getHeight()&&at[1]>h)ay=at[1]-h-px(7);
  popup.showAtLocation(root,Gravity.TOP|Gravity.LEFT,Math.max(px(9),Math.min(root.getWidth()-w-px(9),ax)),ay);
  final int handle=Math.max(0,px(selected*49+20)-h/2);list.post(()->list.scrollTo(0,handle));
 }
 private void tint(EditText field,String value){int c=r.col(value);field.setText(value);field.setTextColor(Color.luminance(c)>.40?Color.BLACK:Color.WHITE);field.setBackground(shape(c,12));}
 private void chooseColor(EditText field){
  LinearLayout list=new LinearLayout(this);list.setOrientation(LinearLayout.VERTICAL);list.setPadding(px(18),px(12),px(18),px(12));
  EditText custom=new EditText(this);custom.setSingleLine();custom.setText(field.getText());list.addView(custom);
  AlertDialog picker=new AlertDialog.Builder(this).setTitle("اختيار اللون").setView(list).setPositiveButton("تطبيق",(v,i)->{String val=custom.getText().toString().trim();if(val.matches("#[0-9a-fA-F]{6}"))tint(field,val);else notifyUser("اكتب اللون بست خانات بعد #");}).setNegativeButton("إلغاء",null).create();
  for(String row:new String[]{"#ffffff #e0f5ee #ffecd9 #e4ebff #fce5f0 #eaeaea","#143940 #087766 #a54919 #395baf #ae365d #000000"}){
   LinearLayout choices=new LinearLayout(this);list.addView(choices,-1,px(55));
   for(String value:row.split(" ")){View item=new View(this);GradientDrawable d=shape(r.col(value),8);d.setStroke(1,0xffa1bbc0);item.setBackground(d);LinearLayout.LayoutParams lp=new LinearLayout.LayoutParams(0,px(43),1);lp.setMargins(px(2),px(6),px(2),0);choices.addView(item,lp);item.setOnClickListener(v->{tint(field,value);picker.dismiss();});}
  }
  picker.show();
 }


 private class Document extends View{
  final JSONObject frame;
  final JSONArray ops;
  final String gesture;
  float zoom,ox,oy,x0,y0,dx,dy,oldX,oldY;
  String action="";
  boolean held,pinching,moved;
  final ScaleGestureDetector pinch;
  private final Runnable hold=()->{if(!moved&&action.startsWith("seat:")){held=true;getParent().requestDisallowInterceptTouchEvent(true);performHapticFeedback(HapticFeedbackConstants.LONG_PRESS);invalidate();}};
  Document(JSONArray op){
   super(MainActivity.this);
   setBackground(shape(Color.WHITE,6));setClipToOutline(true);
   frame=op.optJSONObject(5);ops=frame.optJSONArray("ops");
   zoom=op.optInt(6)/100f;gesture=op.optString(7);setContentDescription("معاينة الورقة");
   pinch=new ScaleGestureDetector(getContext(),new ScaleGestureDetector.SimpleOnScaleGestureListener(){
    public boolean onScale(ScaleGestureDetector d){
     float z=Math.max(1,Math.min(4,zoom*d.getScaleFactor()));
     ox=(ox+d.getFocusX())*z/zoom-d.getFocusX();
     oy=(oy+d.getFocusY())*z/zoom-d.getFocusY();
     zoom=z;clamp();invalidate();return true;
    }
   });
  }
  void clamp(){ox=Math.max(0,Math.min(ox,getWidth()*(zoom-1)));oy=Math.max(0,Math.min(oy,getHeight()*(zoom-1)));}
  float ratio(){return zoom*getWidth()/frame.optInt("w");}
  String hit(float x,float y){
   x=(x+ox)/ratio();y=(y+oy)/ratio();
   for(int i=ops.length()-1;i>=0;i--){JSONArray item=ops.optJSONArray(i);if(!"a".equals(item.optString(0)))continue;
    if(x>=item.optInt(1)&&y>=item.optInt(2)&&x<item.optInt(1)+item.optInt(3)&&y<item.optInt(2)+item.optInt(4))return item.optString(5);}
   return "";
  }
  @Override protected void onDraw(Canvas c){
   super.onDraw(c);
   c.save();c.translate(-ox,-oy);c.scale(ratio(),ratio());r.paint(c,frame);c.restore();
   if(held||action.startsWith("resize:")||action.startsWith("move:")){
    Paint p=new Paint(Paint.ANTI_ALIAS_FLAG);p.setColor(0x88f49a55);c.drawCircle(x0+dx,y0+dy,px(12),p);
   }
  }
  @Override public boolean onTouchEvent(MotionEvent event){
   float x=event.getX(),y=event.getY();
   if(event.getPointerCount()>1){pinching=true;removeCallbacks(hold);getParent().requestDisallowInterceptTouchEvent(true);}
   pinch.onTouchEvent(event);
   switch(event.getActionMasked()){
    case MotionEvent.ACTION_DOWN:
     pinching=false;moved=false;held=false;action=hit(x,y);
     x0=x;y0=y;oldX=ox;oldY=oy;dx=dy=0;
     if(action.startsWith("seat:"))postDelayed(hold,360);
     if(action.startsWith("resize:")||action.startsWith("move:")||zoom>1)getParent().requestDisallowInterceptTouchEvent(true);break;
    case MotionEvent.ACTION_MOVE:
     if(pinching)break;dx=x-x0;dy=y-y0;
     if(Math.hypot(dx,dy)>px(6)){moved=true;removeCallbacks(hold);}
     if(!held&&!action.startsWith("resize:")&&!action.startsWith("move:")&&zoom>1){ox=oldX-dx;oy=oldY-dy;clamp();}
     invalidate();break;
    case MotionEvent.ACTION_UP:
     removeCallbacks(hold);getParent().requestDisallowInterceptTouchEvent(false);
     if(pinching)break;
     dx=x-x0;dy=y-y0;
     if(held){
      String dest=hit(x,y);if(dest.startsWith("seat:"))send("swap:"+action.substring(5)+"_"+dest.substring(5));
     }else if(action.startsWith("resize:")||action.startsWith("move:")){
      try{send(action,new JSONObject().put("dx",Integer.toString(Math.round(dx/ratio()))).put("dy",Integer.toString(Math.round(dy/ratio()))),"");}catch(JSONException ignored){}
     }else if(zoom==1&&Math.abs(dx)>px(48)&&Math.abs(dx)>Math.abs(dy)*1.5&&(gesture.equals("sector")||gesture.equals("next"))){
      send(gesture+(dx>0?":next":":prev"));
     }else if(!moved){
      if(gesture.equals("next"))send("open:full");
      else if(action.startsWith("cell:"))send(action);
     }
     held=false;action="";invalidate();break;
    case MotionEvent.ACTION_CANCEL:removeCallbacks(hold);held=false;action="";invalidate();break;
   }return true;
  }
 }
 private void chooseFile(String key){
  requestKind=key;
  Intent open=new Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE);
  open.setType(key.equals("xlsx")||key.equals("restore")||key.equals("roster")?"*/*":"image/*");
  startActivityForResult(open,72);
 }
 private void saveBytes(String name,byte[] bytes){
  pending=bytes;
  shareImage=form.equals("share")&&name.endsWith(".png");
  String type=name.endsWith(".png")?"image/png":name.endsWith(".docx")?"application/vnd.openxmlformats-officedocument.wordprocessingml.document":name.endsWith(".json")?"application/json":"text/csv";
  Intent save=new Intent(Intent.ACTION_CREATE_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType(type).putExtra(Intent.EXTRA_TITLE,name);
  startActivityForResult(save,73);
 }
 private void saveImage(JSONObject response){
  JSONObject page=response.optJSONArray("pages").optJSONObject(0);
  Bitmap bitmap=Bitmap.createBitmap(1588,2246,Bitmap.Config.ARGB_8888);
  Canvas canvas=new Canvas(bitmap);canvas.scale(2,2);r.paint(canvas,page);
  ByteArrayOutputStream stream=new ByteArrayOutputStream();bitmap.compress(Bitmap.CompressFormat.PNG,100,stream);bitmap.recycle();
  saveBytes(response.optString("filename"),stream.toByteArray());
 }
 @Override protected void onActivityResult(int code,int result,Intent intent){
  super.onActivityResult(code,result,intent);
  if(result!=RESULT_OK||intent==null||intent.getData()==null){if(code==73)pending=null;return;}
  Uri uri=intent.getData();
  try{
   if(code==73){
    if(pending==null)throw new IOException();
    try(OutputStream file=getContentResolver().openOutputStream(uri,"wt")){file.write(pending);}
    pending=null;notifyUser("تم حفظ الملف");
    if(shareImage){
     shareImage=false;
     Intent share=new Intent(Intent.ACTION_SEND).setType("image/png").putExtra(Intent.EXTRA_STREAM,uri).addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
     startActivity(Intent.createChooser(share,"مشاركة"));
    }
    return;
   }
   if(code!=72||requestKind.isEmpty())return;
   ByteArrayOutputStream file=new ByteArrayOutputStream();
   try(InputStream in=getContentResolver().openInputStream(uri)){byte[] block=new byte[16384];int n;
    while((n=in.read(block))!=-1){if(file.size()+n>12000000){notifyUser("حجم الملف يتجاوز ١٢ ميغابايت");return;}file.write(block,0,n);}}
   byte[] bytes=file.toByteArray();
   switch(requestKind){
    case "restore":{
     String data=new String(bytes,StandardCharsets.UTF_8);
     new AlertDialog.Builder(this).setMessage("هل تريد استبدال بيانات تطبيق Rust بمحتوى هذه النسخة الاحتياطية؟").setNegativeButton("إلغاء",null).setPositiveButton("استعادة",(d,k)->send("restorefile",new JSONObject(),data)).show();break;
    }
    case "roster":send("roster",new JSONObject(),new String(bytes,StandardCharsets.UTF_8));break;
    case "xlsx":send("importfile",new JSONObject(),android.util.Base64.encodeToString(bytes,android.util.Base64.NO_WRAP));break;
    default:{
     BitmapFactory.Options options=new BitmapFactory.Options();options.inJustDecodeBounds=true;BitmapFactory.decodeByteArray(bytes,0,bytes.length,options);
     if(options.outWidth<1)throw new IOException();options.inJustDecodeBounds=false;
     options.inSampleSize=Math.max(1,Math.max(options.outWidth,options.outHeight)/420);
     Bitmap source=BitmapFactory.decodeByteArray(bytes,0,bytes.length,options);float s=Math.min(1,370f/Math.max(source.getWidth(),source.getHeight()));
     Bitmap icon=Bitmap.createScaledBitmap(source,Math.max(1,(int)(source.getWidth()*s)),Math.max(1,(int)(source.getHeight()*s)),true);
     file.reset();icon.compress(Bitmap.CompressFormat.PNG,100,file);
     send("image:"+requestKind,new JSONObject(),"data:image/png;base64,"+android.util.Base64.encodeToString(file.toByteArray(),android.util.Base64.NO_WRAP));
    }
   }
  }catch(Exception ex){notifyUser("تعذّر فتح الملف أو حفظه");}
 }
 private void printPages(JSONObject response){
  JSONArray pages=response.optJSONArray("pages");
  if(pages==null||pages.length()==0){notifyUser("لا توجد أوراق للطباعة");return;}
  PrintAttributes.MediaSize size=PrintAttributes.MediaSize.ISO_A4;
  if(response.optString("task").equals("land"))size=size.asLandscape();
  PrintAttributes attr=new PrintAttributes.Builder().setMediaSize(size).setMinMargins(PrintAttributes.Margins.NO_MARGINS).setColorMode(PrintAttributes.COLOR_MODE_COLOR).build();
  PrintManager service=(PrintManager)getSystemService(PRINT_SERVICE);
  if(service==null){notifyUser("خدمة الطباعة غير متاحة على هذا الجهاز");return;}
  service.print("قوائمي",new PrintDocumentAdapter(){
   PrintAttributes settings;
   @Override public void onLayout(PrintAttributes old,PrintAttributes next,android.os.CancellationSignal stop,LayoutResultCallback result,Bundle extras){
    settings=next;if(stop.isCanceled()){result.onLayoutCancelled();return;}
    result.onLayoutFinished(new PrintDocumentInfo.Builder("قوائمي.pdf").setContentType(PrintDocumentInfo.CONTENT_TYPE_DOCUMENT).setPageCount(pages.length()).build(),!next.equals(old));
   }
   @Override public void onWrite(PageRange[] ranges,ParcelFileDescriptor dest,android.os.CancellationSignal stop,WriteResultCallback result){
    PrintedPdfDocument doc=new PrintedPdfDocument(MainActivity.this,settings);try(FileOutputStream file=new FileOutputStream(dest.getFileDescriptor())){
     for(int i=0;i<pages.length();i++){
      if(stop.isCanceled()){result.onWriteCancelled();return;}
      boolean requested=false;for(PageRange range:ranges)if(i>=range.getStart()&&i<=range.getEnd())requested=true;
      if(!requested)continue;
      JSONObject item=pages.optJSONObject(i);
      android.graphics.pdf.PdfDocument.Page page=doc.startPage(i);Canvas c=page.getCanvas();
      Rect box=doc.getPageContentRect();
      float scale=Math.min(box.width()/(float)item.optInt("w"),box.height()/(float)item.optInt("h"));
      c.translate((box.width()-item.optInt("w")*scale)/2,(box.height()-item.optInt("h")*scale)/2);
      c.scale(scale,scale);r.paint(c,item);doc.finishPage(page);
     }
     doc.writeTo(file);result.onWriteFinished(ranges);
    }catch(Exception ex){Log.e("NativeUI","Print error",ex);result.onWriteFailed("تعذّرت الطباعة");}finally{doc.close();}
   }
  },attr);
 }
}
