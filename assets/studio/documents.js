'use strict';
function inspect(l){
 const seen=new Set(),duplicates=new Set(),errors=[],rr=people(l);let empty=0,missing=0,overflow=0
 rr.forEach((p,r)=>{if(!p.n.trim())empty++;else{if(seen.has(norm(p.n)))duplicates.add(p.n);seen.add(norm(p.n));if(codeColumn(l)>=0&&!p.no)missing++}})
 empty+=Math.max(0,lengthOf(l)-rr.length)
 const m=metadata(l)
 if(!m.school||!m.school.trim())errors.push('اسم المدرسة فارغ')
 if(!staff(l))errors.push(l.general?'اسم المرشد فارغ':'اسم المعلم فارغ')
 if(!(l.meta?.director??S.school.director))errors.push('اسم المدير فارغ')
 if(duplicates.size)errors.push('أسماء مكرّرة مثل '+[...duplicates].slice(0,3).join('، '))
 if(missing)errors.push(num(missing)+' بلا رقم قيد')
 if(empty)errors.push(num(empty)+' صفًا بلا اسم')
 for(let p=0;p<sheets(l);p++)for(const r of geometry(l,p).rows)for(const c of r.cells)if(c.label&&fit(c.label,c.w,c.ht,c.size,c.font,c.bold,c.dir)<c.size*.69)overflow++
 if(overflow)errors.push('نصوص ضيقة تحتاج مراجعة في '+num(overflow)+' خلية')
 return errors
}
function checkup(arr=activeBatch(),back=false){
 let warn=0
 const details=arr.map(l=>{let errors=inspect(l);if(errors.length)warn++;return `<div class="infoBlock"><div class="between"><b>${esc(title(l))}</b>${B('open','تحرير','PenLine','small',l.id)}</div><p class="sm mt">${esc(errors.join(' · ')||'لا توجد ملاحظات')}</p></div>`}).join('')
 modal('تدقيق ما قبل الطباعة','ListChecks','<div class="column">'+note('فُحصت '+num(arr.length)+' قائمة. '+(warn?'ملاحظات في '+num(warn)+' قائمة، يمكنك الطباعة بعد المراجعة.':'لم نجد أخطاء.'),!!warn)+details+'</div>',back?B('resumePrint','العودة إلى الطباعة','Printer','primary'):B('print','مركز الطباعة','Printer','primary')+B('close','إغلاق'),'wide',null,back?showPrint:null)
}
function printStart(){
 const g=currentGrade()
 job={review:new Map(),g,scope:page==='studio'&&all||page==='library'&&libGrade!=='*'?'grade':'one',mode:S.mode,size:S.paper,m:[...S.margins]}
 fillQueue()
}
function fillQueue(){
 let arr=job.scope==='one'?[cur()]:job.scope==='grade'?live(job.g):job.scope==='school'?range(6).flatMap(g=>live(g)):live()
 queue=arr.map(l=>({id:l.id,copies:l.copies,range:'',on:job.scope!=='choose'||l.id===cur().id}))
 showPrint()
}
function selectedPages(v,n){
 if(!v.trim())return range(n)
 const ret=new Set()
 for(let x of latin(v).split(/[,،]/)){
 const m=x.trim().match(/^(\d+)(?:\s*[-–]\s*(\d+))?$/)
 if(!m)return null;let a=+m[1],b=+(m[2]||m[1]);if(!a||b<a||b>n)return null
 for(;a<=b;a++)ret.add(a-1)
 }return [...ret]
}
function printBatch(){
 const ret=[]
 for(const x of queue.filter(v=>v.on)){
 const l=get(x.id),pp=selectedPages(x.range,sheets(l));if(!pp||!Number.isInteger(x.copies)||x.copies<1||x.copies>50)return null
 for(let i=0;i<x.copies;i++)for(const p of pp)ret.push({l,p})
 }
 return ret
}
function printTotal(){
 const a=printBatch();$('#ptotal').textContent=a?num(queue.filter(x=>x.on).length)+' قائمة · '+num(a.length)+' ورقة':'راجع أرقام الصفحات أو عدد النسخ'
 $('#ptotal').classList.toggle('danger',!a)
 $('#printnow').disabled=!a?.length
 const chosen=queue.filter(v=>v.on),problems=chosen.filter(v=>{if(!job.review.has(v.id))job.review.set(v.id,inspect(get(v.id)));return job.review.get(v.id).length})
 $('#reviewSummary').innerHTML=chosen.length?'<button type="button" class="linebtn '+(problems.length?'flag':'pill')+'" data-do="inspectQ">'+icon(problems.length?'TriangleAlert':'CircleCheck')+'<span class="grow">'+(problems.length?'ملاحظات تحتاج مراجعة في '+num(problems.length)+' قائمة':'اكتمل التدقيق دون ملاحظات')+'</span>'+icon('ChevronLeft')+'</button>':''
}
function showPrint(){
 const place=$('.modal .modbody')?.scrollTop||0
 modal('مركز الطباعة','Printer',`<div class="column">
 <div class="g2">${select('scope','القوائم المطلوبة',{one:'القائمة الحالية',grade:'جميع قوائم الصف',choose:'قوائم محددة',school:'جميع قوائم المدرسة'},job.scope)}${job.scope==='grade'?select('grade','الصف',grades,job.g):select('size','مقاس الورق',{A4:'A4',A3:'A3'},job.size)}</div>
 ${split('pMode',[['color','ملوّن','Palette'],['eco','اقتصادي','Leaf'],['gray','أبيض وأسود','CircleDashed']],job.mode)}
 <details><summary>الورق والهوامش · ${job.size} · ${job.m.some(Boolean)?'مخصصة':'بلا هوامش'}</summary>
 <div class="g2 mb">${select('paperSize','الورق',{A4:'A4',A3:'A3'},job.size)}${B('zero','بلا هوامش','Maximize2')}</div><div class="g4">${['أعلى','يمين','أسفل','يسار'].map((t,i)=>N('m'+i,t+' (مم)',job.m[i],0,40,.5)).join('')}</div></details>
 <div id="reviewSummary"></div><div class="between"><b>ترتيب الطباعة</b><span class="sm">اسحب القوائم أو استخدم الأسهم</span></div>
 ${job.scope==='choose'?'<div class="row">'+B('mark','تحديد الكل','SquareCheckBig','small','1')+B('mark','إلغاء التحديد','','small','0')+'</div>':''}
 <div class="pqueue">${queue.map((x,j)=>{const l=get(x.id);return `<div class="queue" data-sort="print" data-card="${x.id}" draggable="true"><span class="grab" data-drag>${icon('GripVertical')}</span><input type="checkbox" aria-label="اختيار ${esc(l.title)}" name="on${j}" ${x.on?'checked':''}><button type="button" class="grow start" ${act('printPeek',j)}><b>${esc(l.title)}</b><div class="xs">${grades[l.g]} · ${num(sheets(l))} ورقة · معاينة</div></button>
 ${sheets(l)>1?`<label style="width:83px" class="field"><span>الصفحات</span><input name="r${j}" value="${esc(x.range)}" placeholder="الكل" dir="ltr"></label>`:''}
 <label class="field"><span>النسخ</span><input name="n${j}" type="number" min="1" max="50" value="${x.copies}"></label><div style="display:grid">${I('shiftQ','ArrowUp','للأعلى',j+'_-1','',!j)}${I('shiftQ','ArrowDown','للأسفل',j+'_1','',j===queue.length-1)}</div></div>`}).join('')||blank('لا توجد قوائم في هذا الاختيار')}</div>
 <small>اترك الصفحات فارغة لطباعة القائمة كاملة. لتحديد صفحات اكتب مثلًا ١، ٣-٥. اختر طباعة الخلفيات وهوامش معدومة في نافذة المتصفح.</small>
 </div>`,`<b class="grow" id="ptotal"></b>${B('inspectQ','تدقيق','ListChecks','small')}${B('printnow','طباعة','Printer','primary','','id="printnow"')}`,'wide')
 $('.modal').oninput=e=>{
 const {name:n,value:v,checked}=e.target
 if(n==='scope'||n==='grade'){if(n==='grade')job.g=+v;else job.scope=v;fillQueue();$('.modbody').scrollTop=0;return}
 if(n==='size'||n==='paperSize'){job.size=v;$$('[name=size],[name=paperSize]').forEach(el=>{el.value=v;el.dispatchEvent(new Event('change'))})}
 if(/^m\d/.test(n))job.m[+n[1]]=cap(v,0,40)
 if(/^n\d/.test(n))queue[+n.slice(1)].copies=+v
 if(/^r\d/.test(n))queue[+n.slice(1)].range=v
 if(n.startsWith('on'))queue[+n.slice(2)].on=checked
 printTotal()
 }
 printTotal();$('.modbody').scrollTop=place
}
function preparePrint(batch,options){
 const [w,h]=options.size==='A3'?[297,420]:[210,297]
 $('#paperStyle').textContent='@page{size:'+options.size+' portrait;margin:0} #printArea .printed{width:'+w+'mm;height:'+(h-.4)+'mm;padding:'+options.m.join('mm ')+'mm}'
 const area=$('#printArea');area.replaceChildren()
 for(const {l,p} of batch){const div=document.createElement('div');div.className='printed';div.innerHTML=sheet(l,p,l.style,false,options.mode);area.append(div)}
}
async function printnow(){
 const batch=printBatch();if(!batch?.length)return

 S.mode=job.mode;S.margins=[...job.m];S.paper=job.size;queue.filter(q=>q.on).forEach(q=>{if(!get(q.id).lock)get(q.id).copies=q.copies});save()
 closeModal();render();msg('تجهيز '+num(batch.length)+' ورقة…')
 await document.fonts.ready
 preparePrint(batch,job);printing=true;await new Promise(r=>setTimeout(r,200));await devicePrint(job.size,null)
}
window.addEventListener('beforeprint',()=>{if(!printing&&page==='seating'){if(!prepareSeats())$('#printArea').replaceChildren();return}if(!printing)preparePrint(pageList(activeBatch()),{size:S.paper,mode:S.mode,m:S.margins})})
window.addEventListener('afterprint',()=>{printing=false;$('#printArea').replaceChildren()})
Object.assign(actions,{print:printStart,resumePrint:showPrint,checkup:()=>checkup(),inspectQ:()=>checkup(queue.filter(x=>x.on).map(x=>get(x.id)),true),pMode:v=>{job.mode=v;showPrint()},mark:v=>{queue.forEach(x=>x.on=!!+v);showPrint()},shiftQ:v=>{const [i,d]=v.split('_').map(Number);queue.splice(i+d,0,queue.splice(i,1)[0]);showPrint()},zero:()=>{job.m=[0,0,0,0];showPrint()},printPeek:j=>{const l=get(queue[j].id);modal('معاينة '+l.title,'Printer',range(sheets(l)).map(p=>'<div class="bigpaper mb">'+sheet(l,p,l.style,false,job.mode)+'</div>').join(''),B('resumePrint','العودة إلى الطباعة','ArrowRight'),'wide',null,showPrint)},printnow})



const encode=s=>new TextEncoder().encode(s),bytes=s=>Uint8Array.from(atob(s),c=>c.charCodeAt(0)),xml=s=>esc(s).replace(/[\x00-\x08\x0b\x0c\x0e-\x1f]/g,'')
async function pdfImage(l,p){
 const width=S.paper==='A4'?2480:3508,height=S.paper==='A4'?3508:4961
 let svg=sheet(l,p,l.style,false,'color',true).replace('width="794" height="1123"',`width="${width}" height="${height}"`)
 const url=URL.createObjectURL(new Blob([svg],{type:'image/svg+xml;charset=utf-8'}))
 const img=new Image();img.src=url
 try{
 await img.decode()
 const c=document.createElement('canvas');c.width=width;c.height=256
 const ctx=c.getContext('2d',{willReadFrequently:true})
 const stream=new CompressionStream('deflate'),zip=stream.writable.getWriter(),compressed=new Response(stream.readable).arrayBuffer()
 for(let j=0;j<height;j+=256){
 const n=Math.min(256,height-j)
 ctx.fillStyle='#fff';ctx.fillRect(0,0,width,n);ctx.drawImage(img,0,-j,width,height)
 const raw=ctx.getImageData(0,0,width,n).data,rgb=new Uint8Array(width*n*3)
 for(let i=0,k=0;i<raw.length;i+=4){rgb[k++]=raw[i];rgb[k++]=raw[i+1];rgb[k++]=raw[i+2]}
 await zip.write(rgb)
 }
 await zip.close();c.width=1
 return {width,height,data:new Uint8Array(await compressed)}
 }finally{URL.revokeObjectURL(url)}
}
async function pdf(batch){
 const parts=[],offsets=[0];let count=0
 const write=v=>{const a=typeof v==='string'?encode(v):v;parts.push(a);count+=a.length}
 const obj=(i,str,bytes)=>{offsets[i]=count;write(i+' 0 obj\n<< '+str+(bytes?' /Length '+bytes.length:'')+' >>\n');if(bytes){write('stream\n');write(bytes);write('\nendstream\n')}write('endobj\n')}
 const [w,h]=S.paper==='A4'?[595.28,841.89]:[841.89,1190.55]
 const [t,r,b,lm]=S.margins.map(v=>v*72/25.4),scale=Math.min((w-lm-r)/w,(h-t-b)/h),iw=w*scale,ih=h*scale,x=lm+(w-lm-r-iw)/2,y=b+(h-b-t-ih)/2
 write('%PDF-1.4\n%âãÏÓ\n')
 obj(1,'/Type /Catalog /Pages 2 0 R');obj(2,'/Type /Pages /Count '+batch.length+' /Kids ['+batch.map((_,i)=>(3+i*3)+' 0 R').join(' ')+']')
 for(let i=0;i<batch.length;i++){
 if($('#progress'))$('#progress').textContent='تجهيز الورقة '+num(i+1)+' من '+num(batch.length)
 const {l,p}=batch[i],k=3+i*3
 const img=await pdfImage(l,p)
 obj(k,`/Type /Page /Parent 2 0 R /MediaBox [0 0 ${w} ${h}] /Resources << /XObject << /P ${k+1} 0 R >> >> /Contents ${k+2} 0 R`)
 obj(k+1,`/Type /XObject /Subtype /Image /Width ${img.width} /Height ${img.height} /BitsPerComponent 8 /ColorSpace /DeviceRGB /Filter /FlateDecode`,img.data)
 obj(k+2,'',encode(`q ${iw} 0 0 ${ih} ${x} ${y} cm /P Do Q`))
 }
 const start=count
 write('xref\n0 '+offsets.length+'\n0000000000 65535 f \n')
 for(const pos of offsets.slice(1))write(String(pos).padStart(10,'0')+' 00000 n \n')
 write(`trailer\n<< /Size ${offsets.length} /Root 1 0 R >>\nstartxref\n${start}\n%%EOF`)
 return new Blob(parts,{type:'application/pdf'})
}
function downloadMenu(){modal('تحميل القوائم','Download',`<div class="column">${note((all?'جميع قوائم الصف '+grades[cur().g]:title(cur()))+' · '+num(pageList(activeBatch()).length)+' ورقة')}${line('export','PDF عالي الدقة','FileDown','pdf','ألوان الورقة كاملة بدقة ٣٠٠ نقطة في البوصة')}${line('export','Word قابل للتعديل','FileText','docx','جداول ونصوص قابلة للتحرير. قد يختلف تنسيق الزخارف عن الورقة.')}</div>`)}
async function exportFile(type){
 const batch=pageList(activeBatch())
 modal('إعداد الملف','Download','<div class="center" id="progress">تجهيز الجداول…</div>')
 busy=true
 try{await document.fonts.ready
 const blob=type==='pdf'?await pdf(batch):word(batch.map(({l,p})=>({...geometry(l,p),h:l.h,en:l.en})))
 if(await downloadBlob(blob,'قوائمي - '+(all?'جميع قوائم '+grades[cur().g]:title(cur()))+'.'+type))msg('حُفظ الملف')
 }catch(e){console.error(e);msg('تعذّر إنشاء الملف. استخدم نافذة الطباعة للحفظ بصيغة PDF.')}
 finally{busy=false;closeModal()}
}
Object.assign(actions,{download:downloadMenu,export:exportFile})


function docxPackage(parts){
 const le16=x=>[x&255,(x>>>8)&255],le32=x=>[...le16(x),...le16(x>>>16)];
 const table=Uint32Array.from({length:256},(_,i)=>{
  for(let j=0;j<8;j++)i=i&1?0xedb88320^(i>>>1):i>>>1;
  return i;
 });
 const chunks=[],dir=[];
 let pos=0;
 for(const [path,body] of Object.entries(parts)){
  const name=encode(path),value=typeof body==='string'?encode(body):body;
  let crc=-1;
  for(const b of value)crc=table[(crc^b)&255]^(crc>>>8);
  const common=[...le16(20),...le16(0),...le16(0),...le16(0),...le16(33),...le32(~crc),...le32(value.length),...le32(value.length),...le16(name.length),...le16(0)];
  const local=new Uint8Array([80,75,3,4,...common,...name]);
  chunks.push(local,value);
  dir.push(80,75,1,2,...le16(20),...common,...le16(0),...le16(0),...le16(0),...le32(0),...le32(pos),...name);
  pos+=local.length+value.length;
 }
 const count=Object.keys(parts).length;
 chunks.push(new Uint8Array([...dir,80,75,5,6,...le16(0),...le16(0),...le16(count),...le16(count),...le32(dir.length),...le32(pos),...le16(0)]));
 return new Blob(chunks,{type:'application/vnd.openxmlformats-officedocument.wordprocessingml.document'});
}
function word(batch){
 const decl='<?xml version="1.0" encoding="UTF-8" standalone="yes"?>';
 const ns='http://schemas.openxmlformats.org/',off=ns+'officeDocument/2006/relationships',drawing=ns+'drawingml/2006/';
 const rel=(kind,path)=>decl+'<Relationships xmlns="'+ns+'package/2006/relationships"><Relationship Id="rId1" Type="'+off+'/'+kind+'" Target="'+path+'"/></Relationships>';
 function para(text,size=19,line=300,shade='',page=false,color='162D31'){
  const ar=/[ء-ي]/.test(text);
  const run='<w:rPr><w:rFonts w:ascii="Arial" w:hAnsi="Arial" w:cs="Arial"/><w:b/><w:bCs/><w:color w:val="'+color+'"/><w:sz w:val="'+size+'"/><w:szCs w:val="'+size+'"/>'+(ar?'<w:rtl/>':'')+'</w:rPr>';
  const props=(page?'<w:pageBreakBefore/>':'')+(shade?'<w:shd w:val="clear" w:fill="'+shade+'"/>':'')+(ar?'<w:bidi/>':'')+'<w:spacing w:before="0" w:after="0" w:line="'+line+'" w:lineRule="exact"/><w:jc w:val="center"/>';
  return '<w:p><w:pPr>'+props+'</w:pPr><w:r>'+run+'<w:t xml:space="preserve">'+xml(text)+'</w:t></w:r></w:p>';
 }
 function crest(i){
  const extent='cx="398000" cy="548000"';
  return '<w:p><w:pPr><w:spacing w:before="60" w:after="0" w:line="240" w:lineRule="auto"/><w:jc w:val="center"/></w:pPr><w:r><w:drawing><wp:inline><wp:extent '+extent+'/><wp:docPr id="'+(i+1)+'" name="School emblem '+(i+1)+'"/><a:graphic><a:graphicData uri="'+drawing+'picture"><pic:pic><pic:nvPicPr><pic:cNvPr id="0" name="logo.png"/><pic:cNvPicPr/></pic:nvPicPr><pic:blipFill><a:blip r:embed="rId1"/><a:stretch><a:fillRect/></a:stretch></pic:blipFill><pic:spPr><a:xfrm><a:off x="0" y="0"/><a:ext '+extent+'/></a:xfrm><a:prstGeom prst="rect"><a:avLst/></a:prstGeom></pic:spPr></pic:pic></a:graphicData></a:graphic></wp:inline></w:drawing></w:r></w:p>';
 }
 function table(p){
  const widths=p.widths.map(w=>Math.round(w*15));
  const borders=['top','left','bottom','right','insideH','insideV'].map(k=>'<w:'+k+' w:val="single" w:sz="5" w:color="789991"/>').join('');
  const pad=['top','left','bottom','right'].map(k=>'<w:'+k+' w:w="0" w:type="dxa"/>').join('');
  let out='<w:tbl><w:tblPr><w:tblW w:w="'+sum(widths)+'" w:type="dxa"/><w:jc w:val="center"/><w:tblBorders>'+borders+'</w:tblBorders><w:tblLayout w:type="fixed"/><w:tblCellMar>'+pad+'</w:tblCellMar></w:tblPr><w:tblGrid>'+[...widths].reverse().map(w=>'<w:gridCol w:w="'+w+'"/>').join('')+'</w:tblGrid>';
  p.rows.forEach((row,i)=>{
   const cells=true?p.rows.slice(0,i+1).flatMap((r,y)=>r.cells.filter(c=>y+c.rs>i).map(c=>({...c,y}))).sort((a,b)=>a.x-b.x):row.cells;
   out+='<w:tr><w:trPr><w:cantSplit/><w:trHeight w:val="'+Math.round(row.height*14.6)+'" w:hRule="exact"/>'+(i<p.h?'<w:tblHeader/>':'')+'</w:trPr>';
   for(const c of [...cells].reverse()){
    const start=c.y??i,cont=start!==i,w=sum(widths.slice(c.x,c.x+c.span));
    const span=c.span>1?'<w:gridSpan w:val="'+c.span+'"/>':'';
    const merge=c.rs>1?'<w:vMerge w:val="'+(cont?'continue':'restart')+'"/>':'';
    const stacked=c.dir&&!p.en;
    const dir=c.dir&&!stacked?'<w:textDirection w:val="btLr"/>':'';
    const shade=c.bg.slice(1).toUpperCase();
    const label=cont?'':c.label;
    const length=c.dir&&!stacked?sum(p.rows.slice(start,start+c.rs).map(r=>r.height)):w/15;
    measure.font='bold 12px Cairo,Arial';
    const lines=stacked?label.replace('عقائدوعبادات','عقائد وعبادات').replace(/\(/g,' (').trim().split(/\s+/):[label];
    const size=Math.max(9,Math.min(i<p.h?17:18,Math.floor((length-4)*16/Math.max(1,...lines.map(s=>measure.measureText(s).width)))));
    out+='<w:tc><w:tcPr><w:tcW w:w="'+w+'" w:type="dxa"/>'+span+merge+'<w:shd w:val="clear" w:fill="'+shade+'"/>'+dir+'<w:vAlign w:val="center"/></w:tcPr>'+lines.map(s=>para(s,size,Math.floor(size*13.5),'',false,c.fg.slice(1))).join('')+'</w:tc>';
   }
   out+='</w:tr>';
  });
  return out+'</w:tbl>';
 }
 let body='';
 batch.forEach((p,i)=>{
  const {l}=p,m=metadata(l),a=p.a.slice(1),light=mix(p.a,.89).slice(1);
  body+=para(m.bism,22,440,a,i>0,'FFFFFF')+crest(i);
  body+=para(m.area+' '+m.school+'     ·     '+m.exam+'     ·     '+m.round,21,355);
  body+=para(m.year+'     ·     '+m.grade+(m.section?'     ·     شعبة '+m.section:'')+'     ·     '+m.date,18,320);
  body+=para(m.subject,21,383,light,false,a)+table(p);
  if(l.style.stats!==2)body+=para(statNames.map((v,j)=>m['stat'+j]||v+' / ......').join('      '),17,383,light);
  if(l.style.signature!==2)body+=para((l.style.signature?[m.director,m.teacher]:[m.teacher,m.director]).join('                        '),18,545);
 });
 const sect='<w:sectPr><w:pgSz w:w="11906" w:h="16838"/><w:pgMar w:top="330" w:bottom="330" w:left="470" w:right="470" w:header="0" w:footer="0" w:gutter="0"/></w:sectPr>';
 const doc=decl+'<w:document xmlns:w="'+ns+'wordprocessingml/2006/main" xmlns:r="'+off+'" xmlns:wp="'+drawing+'wordprocessingDrawing" xmlns:a="'+drawing+'main" xmlns:pic="'+drawing+'picture"><w:body>'+body+sect+'</w:body></w:document>';
 return docxPackage({
  '[Content_Types].xml':decl+'<Types xmlns="'+ns+'package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Default Extension="png" ContentType="image/png"/><Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/></Types>',
  '_rels/.rels':rel('officeDocument','word/document.xml'),
  'word/document.xml':doc,
  'word/_rels/document.xml.rels':rel('image','media/logo.png'),
  'word/media/logo.png':bytes(metadata(batch[0].l).logo.split(',')[1])
 });
}
