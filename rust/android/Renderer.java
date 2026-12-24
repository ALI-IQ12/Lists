package org.qawaemi.nativeui;

import android.content.*;
import android.graphics.*;
import android.util.LruCache;
import org.json.*;
import java.util.HashMap;
import android.util.Base64;

/** Thin adapter from the Rust display list to Android's hardware Canvas and PDF Canvas. */
final class Renderer {
 final Context context;
 final LruCache<String,Bitmap> cache=new LruCache<String,Bitmap>(24*1024*1024){
  protected int sizeOf(String key,Bitmap v){return v.getAllocationByteCount();}
 };
 final HashMap<Integer,Typeface> fonts=new HashMap<>();
 final Typeface normal,bold;
 final Paint paint=new Paint(Paint.ANTI_ALIAS_FLAG|Paint.FILTER_BITMAP_FLAG);
 final HashMap<String,Integer> colors=new HashMap<>();
 JSONObject identity=new JSONObject();
 Renderer(Context c){
  context=c;
  normal=Typeface.createFromAsset(c.getAssets(),"NotoSansArabic-Regular.ttf");
  bold=Typeface.createFromAsset(c.getAssets(),"NotoSansArabic-Bold.ttf");
  for(int w:new int[]{400,600,700,800,900})
   fonts.put(w,new Typeface.Builder(c.getAssets(),"Cairo.ttf").setFontVariationSettings("'wght' "+w).build());
 }
 int col(String str){
  if(str.isEmpty())return 0;
  Integer color=colors.get(str);if(color==null){try{color=Color.parseColor(str);}catch(Exception e){color=Color.BLACK;}colors.put(str,color);}return color;
 }
 Bitmap image(String id){
  if(id.isEmpty())return null;
  Bitmap cached=cache.get(id);if(cached!=null)return cached;
  try{
   if(id.startsWith("@")){
    String d=identity.optString(id.substring(1));if(d.isEmpty())return null;
    byte[] b=Base64.decode(d.substring(d.indexOf(',')+1),Base64.DEFAULT);
    cached=BitmapFactory.decodeByteArray(b,0,b.length);
   }else try(java.io.InputStream stream=context.getAssets().open(id+".png")){cached=BitmapFactory.decodeStream(stream);}
  }catch(Exception ignored){}
  if(cached!=null)cache.put(id,cached);return cached;
 }
 void asset(Canvas c,String name,float x,float y,float w,float h,String color){
  Bitmap img=image(name);if(img==null)return;
  if(name.startsWith("@")){
   float ratio=Math.min(w/img.getWidth(),h/img.getHeight()),nw=ratio*img.getWidth(),nh=ratio*img.getHeight();x+=(w-nw)/2;y+=(h-nh)/2;w=nw;h=nh;
  }
  paint.setColor(Color.WHITE);
  if(!color.isEmpty())paint.setColorFilter(new PorterDuffColorFilter(col(color),PorterDuff.Mode.SRC_IN));
  c.drawBitmap(img,null,new RectF(x,y,x+w,y+h),paint);paint.setColorFilter(null);
 }
 void rect(Canvas c,float x,float y,float w,float h,float r,String bg,String line){
  if(w<1||h<1)return;
  paint.setStyle(Paint.Style.FILL);paint.setColor(col(bg));
  if(!bg.isEmpty())c.drawRoundRect(x,y,x+w,y+h,Math.max(0,r),Math.max(0,r),paint);
  if(!line.isEmpty()){
   paint.setColor(col(line));paint.setStyle(Paint.Style.STROKE);paint.setStrokeWidth(1);
   if(r<0)paint.setPathEffect(new DashPathEffect(new float[]{3,2},0));
   c.drawRoundRect(x+.45f,y+.45f,x+w-.45f,y+h-.45f,Math.max(0,r),Math.max(0,r),paint);
   paint.setPathEffect(null);paint.setStyle(Paint.Style.FILL);
  }
 }
 void type(int size,int weight,String ink,boolean paper){
  paint.setColor(col(ink));paint.setTypeface(paper?(weight>=700?bold:normal):fonts.get(weight));
  paint.setTextSize(size);paint.setTextAlign(Paint.Align.CENTER);paint.setSubpixelText(true);paint.setTextScaleX(1);
 }
 void text(Canvas c,String s,float x,float y,float w,float h,int size,int weight,String ink,int align,boolean paper){
  if(s.length()==0||w<=0||h<=0)return;
  type(size,weight,ink,paper);
  String[] lines=s.split("\n");
  float lh=Math.min(h/lines.length,size*1.55f);
  float cy=y+h/2f-(lines.length-1)*lh/2;
  for(String line:lines){
   paint.setTextScaleX(1);float full=paint.measureText(line);
   if(full>w&&full>0)paint.setTextScaleX(Math.max(.035f,w/full));
   float cx=align==1?x+w-paint.measureText(line)/2:align==2?x+paint.measureText(line)/2:x+w/2;
   c.drawText(line,cx,cy+size*(paper?.338f:.375f),paint);
   cy+=lh;
  }paint.setTextScaleX(1);
 }
 void hero(Canvas c,float x,float y,float w,float h){
  c.save();Path path=new Path();path.addRoundRect(new RectF(x,y-30,x+w,y+h),25,25,Path.Direction.CW);c.clipPath(path);
  paint.setShader(new LinearGradient(163,15,227,240,col("#143940"),col("#215058"),Shader.TileMode.CLAMP));
  c.drawRect(x,y,x+w,y+h,paint);paint.setShader(null);
  c.rotate(18,105,222);
  paint.setStyle(Paint.Style.STROKE);
  for(int i=0;i<4;i++){
   float inset=new float[]{0,7,24.5f,47.5f}[i];
   paint.setStrokeWidth(new float[]{1,14,21,25}[i]);
   paint.setColor(new int[]{0x1effffff,0x15ffffff,0x0effffff,0x06ffffff}[i]);
   c.drawOval(-60-inset,82-inset,270+inset,362+inset,paint);
  }
  paint.setStyle(Paint.Style.FILL);c.restore();
 }
 void paint(Canvas c,JSONObject scene){
  JSONArray ops=scene.optJSONArray("ops");if(ops==null)return;
  Rect clip=c.getClipBounds();
  for(int k=0;k<ops.length();k++){
   JSONArray op=ops.optJSONArray(k);
   float x=op.optInt(1),y=op.optInt(2),w=op.optInt(3),h=op.optInt(4);
   if(y+h<clip.top||y>clip.bottom||x+w<clip.left||x>clip.right)continue;
   String kind=op.optString(0);
   switch(kind){
    case "hero":hero(c,x,y,w,h);break;
    case "r":rect(c,x,y,w,h,op.optInt(5),op.optString(6),op.optString(7));break;
    case "i":asset(c,op.optString(5),x,y,w,h,op.optString(6));break;
    case "t":case "p":{
     boolean rotate=op.optBoolean(10,false);c.save();
     if(rotate)c.rotate(-90,x+w/2,y+h/2);
     text(c,op.optString(5),rotate?x+w/2-h/2:x,rotate?y+h/2-w/2:y,rotate?h:w,rotate?w:h,op.optInt(6),op.optInt(7),op.optString(8),op.optInt(9),kind.equals("p"));c.restore();break;
    }
    case "b":{
     String icon=op.optString(9),s=op.optString(5),color=op.optString(8);int fs=op.optInt(6),wt=op.optInt(7);
     type(fs,wt,color,false);float is=icon.isEmpty()?0:fs*1.35f;
     float gap=is==0?0:6,tw=Math.min(w-is-gap-10,paint.measureText(s)+.4f),start=x+(w-is-gap-tw)/2;
     text(c,s,start,y,tw,h,fs,wt,color,0,false);
     if(is>0)asset(c,"i"+icon,start+tw+gap,y+(h-is)/2,is,is,color);
     break;
    }
    case "stat":{
     String number=op.optString(5),label=op.optString(6);
     type(18,900,op.optString(7),false);float nw=paint.measureText(number)+1;type(12,600,op.optString(8),false);float lw=paint.measureText(label)+1;float start=x+(w-lw-nw-6)/2;
     text(c,label,start,y,lw,h,12,600,op.optString(8),0,false);text(c,number,start+lw+6,y,nw,h,18,900,op.optString(7),0,false);break;
    }
   }
  }
 }
}
