'use strict';
function settings(){modal('الإعدادات والأدوات','Settings','<div class="settingsmenu">'+[['exam','ملف الامتحان','FolderOpen','المدرسة والتاريخ والبيانات المشتركة'],['identity','هوية المدرسة','Stamp','الألوان والخط والشعار والختم والتوقيع'],['staff','المعلمون ومرشد الصف','Users','اختر الصف وعدّل أسماء المعلمين'],['seating','خارطة الجلوس','LayoutGrid','توزيع التلاميذ ودمج الصفوف'],['roster','سجل التلاميذ','Database','الاستيراد من Excel وتعديل الأسماء'],['print','مركز الطباعة','Printer','القوائم والنسخ والهوامش'],['history','سجل التعديلات','History'],['backup','تنزيل نسخة احتياطية','FileDown'],['recover','استعادة نسخة احتياطية','FileUp'],['nightmodal',S.night?'الوضع النهاري':'الوضع الليلي',S.night?'Sun':'Moon']].map(([a,t,i,d])=>line(a,t,i,'',d)).join('')+'</div>'+note('تُحفظ قوائمك على هذا الجهاز. نزّل نسخة احتياطية قبل نقل البيانات أو حذف التطبيق.'))}


function schoolForm(identity){
 const m=clone(S.school),l=present(),g=currentGrade(),images=[['logo','الشعار'],['stamp','الختم'],['sign','توقيع المدير']]
 let body=identity?`<div class="g2">${field('color','لون المدرسة',m.color,'color')}${select('font','الخط الموحّد',fonts,m.font)}</div><div class="g3">${images.map(([k,t])=>`<div class="infoBlock center"><b>${t}</b><div id="img${k}" class="mt mb"></div>${B('uploadArt','اختيار','Upload','small',k)}${I('removeArt','X','مسح الصورة',k)}</div>`).join('')}</div>`:`<div class="g2">${[['name','اسم المدرسة'],['area','المديرية'],['director','مدير المدرسة'],['year','العام الدراسي'],['exam','نوع الامتحان'],['round','الدور'],['date','التاريخ']].map(([k,t])=>field(k,t,m[k])).join('')}</div>`
 body+=select('scope','تطبيق البيانات على',{one:'القائمة الحالية · '+l.title,grade:'جميع قوائم الصف '+grades[g],school:'جميع قوائم المدرسة',some:'قوائم أختارها'},identity?'one':'school')+'<div class="stack infoBlock" id="schoolTargets" hidden>'+live().filter(x=>!x.lock).map(x=>check(x.id,title(x),x===l)).join('')+'</div>'+note('تُحفظ هذه البيانات كإعداد افتراضي للقوائم الجديدة. تُستثنى القوائم المقفلة.')
 modal(identity?'هوية المدرسة':'ملف الامتحان',identity?'Stamp':'FolderOpen','<div class="column">'+body+'</div>',ok('حفظ وتطبيق'),'wide',f=>{
 const targets=live().filter(x=>!x.lock&&(f.scope==='one'?x.id===l.id:f.scope==='grade'?x.g===g:f.scope==='some'?f[x.id]:true))
 if(!targets.length)return msg('اختر قائمة غير مقفلة')
 const keys=identity?['color','font','logo','stamp','sign']:['name','area','director','year','exam','round','date']
 closeModal();change(identity?'هوية المدرسة':'ملف الامتحان',()=>{
 for(const x of S.lists){
 x.meta??={}
 for(const k of keys){if(targets.includes(x))delete x.meta[k];else x.meta[k]??=S.school[k]??''}
 if(!targets.includes(x))continue
 if(identity)Object.assign(x.style,{color:f.color,titleFont:f.font,nameFont:f.font,headFont:f.font})
 else{x.date=f.date;for(const k of ['area','school','director','year','exam','round','date'])if(x.labels)delete x.labels[k]}
 }
 if(identity)S.school.branded=true;for(const k of keys)S.school[k]=f[k]??m[k]??''
 });msg('طُبّقت الإعدادات على '+num(targets.length)+' قائمة',true)
 })
 $('.modal [name=scope]').onchange=e=>$('#schoolTargets').hidden=e.target.value!=='some'
 if(!identity)return
 function sync(){for(const [k] of images)$('#img'+k).innerHTML=m[k]||k==='logo'?`<img class="identityimg" alt="" src="${m[k]||LOGO}">`:'<div style="height:70px;display:grid;place-items:center">'+icon('ImagePlus')+'</div>'}
 actions.uploadArt=k=>pickFile('image/png,image/jpeg,image/webp',async f=>{const bitmap=await createImageBitmap(f),c=document.createElement('canvas'),scale=Math.min(1,480/Math.max(bitmap.width,bitmap.height));c.width=bitmap.width*scale;c.height=bitmap.height*scale;c.getContext('2d').drawImage(bitmap,0,0,c.width,c.height);bitmap.close();m[k]=c.toDataURL();sync()})
 actions.removeArt=k=>{m[k]='';sync()};sync()
}
function historyPanel(){
 modal('سجل التعديلات','History',note('اختر الحالة التي سبقت التعديل لاستعادتها. يُحفظ السجل على هذا الجهاز.')+'<div class="choices">'+(versions.map((v,i)=>line('restore',v.label,'RotateCcw',i,new Date(v.at).toLocaleString('ar-IQ'))).reverse().join('')||blank('لا توجد تعديلات بعد'))+'</div>',B('undo','تراجع','Undo2','','',versions.length?'':'disabled')+B('redo','إعادة','Redo2','','',future.length?'':'disabled'))
}
function validateBackup(x){
 if(x?.version!==18||!Array.isArray(x.lists)||!x.lists.length||x.roster.length!==6||!x.lists.some(l=>l.status==='live'))throw Error()
 verifyStudio(x)
 const ok=v=>{if(typeof v==='string'&&/[<>"\\]/.test(v))throw Error();if(v&&typeof v==='object')for(const k of Object.keys(v)){if(['__proto__','constructor','prototype'].includes(k)||/[<>"\\]/.test(k))throw Error();if(['labels','values','heads','roster','title','name','teacher','area','director','advisors','ownRoster','section','date','round','exam','year'].includes(k))continue;ok(v[k])}}
 for(const l of x.lists){if(!/^[a-z0-9]+$/.test(l.id)||!Number.isInteger(l.capacity)||l.capacity<1||l.capacity>55||l.count>10000||!l.widths.length||l.widths.length>40||!THEMES[l.style.theme])throw Error();for(const h of l.heads)if(!Number.isInteger(h.x)||!Number.isInteger(h.y)||!Number.isInteger(h.span)||!Number.isInteger(h.rs))throw Error()}
 ok(x)
}
Object.assign(actions,{settings,manage:settings,history:historyPanel,restore:i=>ask('استعادة نسخة سابقة','سترجع بيانات القوائم إلى ما قبل «'+versions[i].label+'». يمكنك إعادة التعديل من السجل.',()=>restore(+i),'استعادة'),nightmodal:()=>{closeModal();actions.night()},exam:()=>schoolForm(false),identity:()=>schoolForm(true),staff:staffForm,listSettings,new:newList,backup:async()=>{if(await downloadBlob(new Blob([JSON.stringify(S)],{type:'application/json'}),'قوائمي-'+new Date().toISOString().slice(0,10)+'.json'))msg('حُفظت النسخة الاحتياطية')},recover:()=>pickFile('.json',async f=>{const data=JSON.parse(await f.text()),x=data.legacy?migrate(data):data;validateBackup(x);ask('استعادة النسخة','تحتوي على '+num(x.lists.length)+' قائمة. ستتمكن من التراجع عبر سجل التعديلات.',()=>{change('استعادة نسخة احتياطية',()=>S=x,false);goto('home')},'استعادة')})})



let sg=0
function students(){
 const arr=S.roster[sg]
 return `<div class="view rosterPage mobilePanel"><div class="between wideTitle"><div><h1>سجل التلاميذ</h1><p>تعديل الاسم هنا يحدّث جميع قوائم الصف ويحافظ على درجاته.</p></div><div class="row wrap">${B('import','استيراد Excel','FileSpreadsheet')}${B('addStudent','إضافة تلميذ','Plus','primary')}</div></div>
 <button class="seatEntry" type="button" ${act('seating')}><span class="tile">${icon('LayoutGrid')}</span><span class="grow"><b>خارطة الجلوس</b><small>توزيع التلاميذ ودمج الصفوف</small></span>${icon('ChevronLeft')}</button>
 <div class="lot pad">
 <div class="between wrap rosterTools"><div class="grow">${search('','ابحث بالاسم أو رقم القيد')}</div>${B('staff','المعلمون والمرشد','Users')}${B('batchNames','إدخال أسماء','PenLine')}</div>${chips('sg',grades.map((g,i)=>[i,'الصف '+g]),sg)}
 <div class="between infoBlock mb"><b>${num(cnt(sg))} تلميذًا · ${num(live(sg).length)} قوائم</b>${B('sortPeople','ترتيب الأسماء','ListOrdered','small')}</div>
 ${arr.map((p,i)=>`<div class="docrow" data-find="${esc(p.n+' '+p.no)}"><span class="tile small">${num(i+1)}</span><button class="grow start" ${act('pupil',i)}><b>${esc(p.n)||'اسم فارغ'}</b><div class="sm">رقم القيد ${esc(p.no)||'—'}</div></button>${p.gender?'<span class="pill">'+esc(p.gender)+'</span>':''}${I('pupil','PenLine','تحرير',i)}</div>`).join('')||blank('أضف أول اسم')}<div id="none" hidden>لا توجد نتائج</div></div></div>`
}
function pupil(i){
 const arr=S.roster[sg],p=arr[i]||{n:'',no:''}
 modal(i<0?'إضافة تلميذ':'بيانات التلميذ','UserRound',`<div class="column">${field('n','اسم التلميذ',p.n,'text','required maxlength="120"')}${field('no','رقم القيد',p.no)}${select('gender','الجنس (اختياري)',[['','غير محدد'],['ذكر','ذكر'],['أنثى','أنثى']],p.gender||'')}${note('يُحفظ الاسم في جميع قوائم الصف '+grades[sg]+' وتبقى درجاته في موضعها.')}</div>`,ok(),'',f=>{if(!f.n.trim())return;closeModal();change('تعديل سجل الصف '+grades[sg],()=>arr[i<0?arr.length:i]=f);msg('حُدّثت قوائم الصف',true)})
}
function genderOf(v,n){
 const val=norm(v)
 if(['بنت','انثي','اناث','بنات','female','f','انثى'].includes(val))return 'أنثى'
 if(['ذكر','ولد','بنين','ذكور','male','m'].includes(val))return 'ذكر'
 const name=norm(n.trim().split(/\s+/)[0])
 return givenNames.female.has(name)?'أنثى':givenNames.male.has(name)?'ذكر':''
}
function sorted(arr){const rank=x=>({'ذكر':1,'أنثى':2}[x.gender||genderOf('',x.n)]||3);return [...arr].sort((a,b)=>rank(a)-rank(b)||a.n.localeCompare(b.n,'ar'))}
function replacePeople(g,next){
 const old=S.roster[g],map=new Map(),used=new Set()
 next.forEach((p,i)=>{
 let j=old.findIndex((u,r)=>!used.has(r)&&u.n&&norm(u.n)===norm(p.n)&&u.no===p.no)
 if(j<0)j=old.findIndex((u,r)=>!used.has(r)&&u.n&&norm(u.n)===norm(p.n))
 if(j>=0){used.add(j);map.set(j,i)}
 })
 for(const l of S.lists.filter(l=>l.g===g&&!l.ownRoster)){
 const values={},row={},cells={}
 for(const [j,i] of map){if(l.values[j])values[i]=l.values[j];if(l.style.row[j])row[i]=l.style.row[j]}
 for(const [k,v] of Object.entries(l.style.cells)){if(k[0]==='h')cells[k]=v;else{const [j,c]=k.split('_');if(map.has(+j))cells[map.get(+j)+'_'+c]=v}}
 l.values=values;l.style.cells=cells;l.style.row=row;l.merges=[]
 }
 if(Array.isArray(S.seating?.picks?.[g]))S.seating.picks[g]=S.seating.picks[g].filter(j=>map.has(j)).map(j=>map.get(j)).sort((a,b)=>a-b)
 S.roster[g]=next
}
function applyImport(groups,skipped=0){
 const ids=Object.keys(groups).filter(g=>groups[g]?.length);if(!ids.length)return msg('لم نجد أسماء صالحة. راجع تعيين الأعمدة.')
 modal('مراجعة الأسماء','Users',`<div class="column">${note('يُقترح الجنس من الاسم عند غياب العمود. راجع الاقتراحات قبل الحفظ. الأسماء غير المصنّفة في النهاية.'+(skipped?' تم استبعاد '+num(skipped)+' صفًا بلا اسم أو صف معروف.':''))}
 ${select('mode','طريقة الحفظ',{append:'إضافة دون تكرار الأسماء',replace:'استبدال سجل الصفوف المستوردة فقط'},'append')}${check('sort','الذكور ثم الإناث، أبجديًا داخل كل مجموعة',true)}
 ${ids.map(g=>`<details><summary>الصف ${grades[g]} · ${num(groups[g].length)} اسمًا</summary>${groups[g].map((u,i)=>`<div class="row mb"><span class="grow">${esc(u.n)}</span><div style="width:114px"><select aria-label="الجنس" name="g${g}_${i}">${opts([['','غير محدد'],['ذكر','ذكر'],['أنثى','أنثى']],u.gender)}</select></div></div>`).join('')}</details>`).join('')}
 ${note('الاستبدال يزيل الأسماء غير الموجودة ودرجاتها. تبقى درجات الأسماء المتطابقة، ويُفك دمج خلايا البيانات عند إعادة الترتيب.',true)}</div>`,ok('تأكيد الأسماء'),'',f=>{
 const apply=()=>{closeModal();change('استيراد الأسماء',()=>{for(const k of ids){
 const arr=f.mode==='replace'?[]:[...S.roster[k]]
 groups[k].forEach((p,i)=>{p.gender=f['g'+k+'_'+i];if(!arr.some(x=>norm(x.n)===norm(p.n)&&(!p.no||!x.no||x.no===p.no)))arr.push(p)})
 replacePeople(+k,f.sort?sorted(arr):arr)
 }sg=+ids[0]});msg('تم تحديث سجلات '+num(ids.length)+' صفوف',true)}
 if(f.mode==='replace')ask('تأكيد استبدال الأسماء','ستُزال أسماء ودرجات غير المطابقين من الصفوف المحددة. احفظ نسخة احتياطية عند الحاجة.',apply,'استبدال');else apply()
 })
}
function batchNames(){
 modal('إدخال الأسماء','UsersRound',`<div class="column"><label class="field"><span>اسم في كل سطر للصف ${grades[sg]}</span><textarea rows="10" name="names" required placeholder="ألصق الأسماء هنا، ويمكن فصل الاسم عن رقم القيد بفاصلة"></textarea></label></div>`,ok('مراجعة'),'',f=>applyImport({[sg]:f.names.split('\n').map(x=>{const [n,no]=x.trim().split(/[،,\t]/);return {n,no:no||'',gender:genderOf('',n)}}).filter(x=>x.n)}))
}
async function excelRows(file){
 if(/\.csv$/i.test(file.name))return (await file.text()).trim().split(/\r?\n/).map(x=>x.split(/[,;\t](?=(?:[^"]*"[^"]*")*[^"]*$)/).map(s=>s.replace(/^"|"$/g,'')))
 const z=await JSZip.loadAsync(file),read=async path=>new DOMParser().parseFromString(await z.file(path).async('string'),'application/xml')
 const strings=z.file('xl/sharedStrings.xml')?[...(await read('xl/sharedStrings.xml')).querySelectorAll('si')].map(x=>x.textContent):[]
 const docs=Object.keys(z.files).filter(x=>/^xl\/worksheets\/sheet\d+.xml$/.test(x)).sort()
 const rows=[]
 for(const doc of docs){for(const row of (await read(doc)).querySelectorAll('row')){
 const vals=[];for(const c of row.querySelectorAll('c')){
 const i=[...(c.getAttribute('r')||'').replace(/\d/g,'')].reduce((n,v)=>26*n+v.charCodeAt(0)-64,0)-1
 const v=c.querySelector('v')?.textContent||c.querySelector('is')?.textContent||''
 vals[i]=String(c.getAttribute('t')==='s'?strings[+v]||'':v).trim()
 }if(vals.some(Boolean))rows.push(vals)
 }}
 return rows
}
function readGrade(txt){
 const v=norm(latin(txt)).replace(/الصف|الابتدائي|ابتدائي/g,'')
 return grades.findIndex((x,i)=>v.includes(norm(x).slice(2))||new RegExp('(^|[^0-9])'+(i+1)+'([^0-9]|$)').test(v))
}
function importExcel(){
 pickFile('.xlsx,.csv',async file=>{
 let rows=await excelRows(file)
 if(!rows.length)return msg('الملف فارغ')
 const r=rows.slice(0,15).findIndex(row=>row.some(x=>/اسم|name/.test(norm(x))));rows=rows.slice(Math.max(0,r));const keys=rows[0]
 const find=rx=>keys.findIndex(x=>rx.test(norm(x))),opt=range(keys.length).map(i=>[i,keys[i]||'عمود '+num(i+1)]),optional=[[-1,'لا يوجد'],...opt]
 modal('مطابقة أعمدة Excel','FileSpreadsheet','<div class="column">'+select('n','الاسم',opt,Math.max(0,find(/اسم|name/)))+select('g','الصف الدراسي',[[-1,'الصف '+grades[sg]+' فقط'],...opt],find(/صف|grade|class/))+select('sex','الجنس',optional,find(/جنس|نوع|gender|sex/))+select('no','رقم القيد',optional,find(/قيد|تسجيل|reg/))+check('first','تجاهل سطر العناوين',r>=0)+'</div>',ok('مراجعة التوزيع'),'',f=>{
 const groups={};let skipped=0
 for(const row of rows.slice(f.first?1:0)){
 const n=row[f.n],g=+f.g<0?sg:readGrade(row[f.g]||'')
 if(!n||g<0||n===keys[f.n]&&f.first){skipped++;continue}
 ;(groups[g]??=[]).push({n,no:row[f.no]||'',gender:genderOf(row[f.sex],n)})
 }
 applyImport(groups,skipped)
 })
 })
}
Object.assign(actions,{sg:k=>{sg=+k;render()},pupil:i=>pupil(+i),addStudent:()=>pupil(-1),batchNames,import:importExcel,roster:()=>{sg=currentGrade();goto('students')},sortPeople:()=>ask('ترتيب الأسماء','ترتيب الذكور ثم الإناث أبجديًا مع نقل درجاتهم وفك دمج خلايا البيانات. يُستدل على الجنس عند غيابه من الأسماء المعروفة فقط.',()=>{change('ترتيب التلاميذ',()=>replacePeople(sg,sorted(S.roster[sg])));msg('أُعيد الترتيب',true)},'ترتيب')})



let job,queue,printing=false
