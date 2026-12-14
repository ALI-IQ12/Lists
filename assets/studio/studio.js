'use strict';
const $=s=>document.querySelector(s), $$=s=>[...document.querySelectorAll(s)], clone=o=>JSON.parse(JSON.stringify(o)), sum=a=>a.reduce((x,y)=>x+y,0),range=n=>Array.from({length:n},(_,i)=>i), cap=(v,a,b)=>Math.max(a,Math.min(b,+v||0)), esc=s=>String(s??'').replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;').replaceAll('"','&quot;').replaceAll("'",'&#39;'), num=s=>String(s).replace(/\d/g,d=>'٠١٢٣٤٥٦٧٨٩'[d]), latin=s=>String(s).replace(/[٠-٩]/g,c=>'٠١٢٣٤٥٦٧٨٩'.indexOf(c)), norm=s=>String(s||'').trim().toLowerCase().replace(/[إآأ]/g,'ا').replace(/ى/g,'ي').replace(/ة/g,'ه').replace(/[ً-ْـ\s]/g,''),uid=()=>Date.now().toString(36)+Math.random().toString(36).slice(2,8)
const grades=['الأول','الثاني','الثالث','الرابع','الخامس','السادس'],fonts={Cairo:'القاهرة · Cairo',Tajawal:'تجوّل · Tajawal',Plex:'آي بي إم · Plex',Amiri:'الأميري · Amiri'}, gradeIcons=['Pencil','BookOpen','Shapes','Calculator','Microscope','GraduationCap'], hues=[['#fff0e2','#c76a32'],['#e5f4ec','#24775d'],['#e9effd','#4564aa'],['#f1ebfc','#8356ba'],['#fae9ed','#b35270'],['#def3f4','#247d84']]
const extra=[
 ['الوزارية','ديوان التربية','#184d42','#b99255'],['الوزارية','المراسيم','#233e58','#a48258'],['الوزارية','الختم الرسمي','#4d3e35','#b39770'],
 ['الملكية','التاج الذهبي','#112e4f','#dbbb71'],['الملكية','حرير عنّابي','#692641','#e6bc7c'],['الملكية','الزمرد والذهب','#124f44','#d9b36d'],
 ['الأكاديمية','رواق الجامعة','#1c4c6b','#6bafbc'],['الأكاديمية','دار العلوم','#3c4184','#a3abdf'],['الأكاديمية','المكتبة','#893f2e','#eda25b'],
 ['الهندسية','طيات الورق','#14665f','#65c7ac'],['الهندسية','مدارات','#383470','#ed9965'],['الهندسية','شُرَف بغداد','#164564','#50b4ba'],
 ['الاقتصادية','حبر خفيف','#34464c','#93a7a6'],['الاقتصادية','سطر رفيع','#2d5354','#91b0a8'],['الاقتصادية','الورقة الصافية','#383838','#999999']]
extra.forEach(([group,name,accent,gold],k)=>THEMES.push({name,group,accent,gold,grid:mix(accent,.43),ink:'#182c31',bism:k<3||k>=12?accent:'#ffffff',head:k>=12?'#ffffff':accent,hink:k>=12?accent:'#ffffff',kind:k}))
function mix(c,f){return '#'+[1,3,5].map(i=>Math.round(parseInt(c.slice(i,i+2),16)*(1-f)+255*f).toString(16).padStart(2,'0')).join('')}
function icon(k){return `<svg class="i" aria-hidden="true" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round">${(ICON[k]||ICON.FileText).map(([n,a])=>'<'+n+' '+Object.entries(a).map(([k,v])=>k+'="'+v+'"').join(' ')+'/>').join('')}</svg>`}
const act=(a,v='')=>`data-do="${a}" data-v="${esc(v)}"`, B=(a,t,i='',c='',v='',att='')=>`<button type="button" class="btn ${c}" ${act(a,v)} ${att}>${i?icon(i):''}${esc(t)}</button>`,I=(a,i,t,v='',c='',off=false)=>`<button type="button" class="ico ${c}" ${act(a,v)} title="${esc(t)}" aria-label="${esc(t)}" ${off?'disabled':''}>${icon(i)}</button>`,tool=(a,i,t,v='',on=false)=>`<button type="button" class="tool ${on?'on':''}" ${act(a,v)}>${icon(i)}${t}</button>`
const tile=(i,g=1,c='')=>`<span class="tile ${c}" style="background:${hues[g%6][0]};color:${hues[g%6][1]}">${icon(i)}</span>`
function line(a,t,i,v='',desc='',on=false){return `<button class="linebtn ${on?'chosen':''}" ${act(a,v)}>${icon(i)}<span class="grow">${esc(t)}${desc?'<span class="sm">'+esc(desc)+'</span>':''}</span>${icon(on?'Check':'ChevronLeft')}</button>`}
const field=(n,t,v='',type='text',atts='')=>`<label class="field"><span>${esc(t)}</span><input name="${n}" type="${type}" value="${esc(v)}" ${atts}></label>`, N=(n,t,v,min,max,step=1)=>field(n,t,v,'number',`min="${min}" max="${max}" step="${step}" required`),check=(n,t,v=false,att='')=>`<label class="field check"><input type="checkbox" name="${n}" ${v?'checked':''} ${att}>${esc(t)}</label>`
function opts(values,v){return (Array.isArray(values)?values.map((x,i)=>Array.isArray(x)?x:[i,x]):Object.entries(values)).map(([k,l])=>`<option value="${esc(k)}" ${String(v)===String(k)?'selected':''}>${esc(l)}</option>`).join('')}
const select=(n,t,values,v,att='')=>`<label class="field"><span>${esc(t)}</span><select name="${n}" ${att}>${opts(values,v)}</select></label>`, chips=(a,values,v)=>`<div class="chips">${values.map(([k,l])=>`<button type="button" class="${v==k?'on':''}" ${act(a,k)}>${esc(l)}</button>`).join('')}</div>`
const split=(a,items,v)=>`<div class="split">${items.map(([k,l,i])=>`<button type="button" class="${v==k?'on':''}" ${act(a,k)}>${i?icon(i):''}${l}</button>`).join('')}</div>`,search=(q='',ph='ابحث هنا…',t='filter')=>`<label class="search stick">${icon('Search')}<input type="search" autocomplete="off" placeholder="${ph}" data-search="${t}" value="${esc(q)}"></label>`
const note=(t,w=false)=>`<div class="notice ${w?'warm':''}">${icon(w?'CircleAlert':'Info')} ${esc(t)}</div>`,blank=(t,i='FolderOpen')=>`<div class="empty">${icon(i)}${esc(t)}</div>`
function styleOf(i){return {theme:i,top:i,bottom:i,head:i,stripe:mix(THEMES[i].accent,i>41?.985:.945),inner:THEMES[i].dot?'dotted':'solid',outer:'solid',iw:.8,ow:1.35,grid:THEMES[i].grid,headFont:'Cairo',titleFont:'Cairo',nameFont:'Cairo',headSize:12,nameSize:12.5,titleSize:17,signature:0,stats:0,logo:53,items:{},color:'',headMode:'auto',col:{},row:{},cells:{}}}
function fresh(t){
 return {id:'s'+t.id,seed:t.id,g:grades.indexOf(t.grade),title:t.title,general:t.title==='النتائج العامة',en:t.en,name:t.name,h:t.h,heads:t.cells.map(([x,y,span,rs,label,dir])=>({x,y,span,rs,label,dir})),widths:range(t.cols).map(x=>x===0?.7:x===t.name?4.5:x===1?1.5:t.cols<9?2:1),count:t.count,capacity:t.count,copies:1,values:{},heights:{},merges:[],style:styleOf([35,20,25,33,22,24,26,29,39][t.id%9]),teacher:'',date:'',section:'أ',status:'live',order:t.id*10}
}
let S,versions=[],future=[],page='home',pg=0,zoom=1,focusMode=false,tableView=false,editing=true,all=false,libKey='subjects',libGrade='4',query='',galleryCat='all',compare=[],side='design',selection=null,brush=null,rangeMode=false,filterDesign='',timer,submitHandler=null,returner=null,busy=false,storeError=false
const get=id=>S.lists.find(l=>l.id===id),cur=()=>get(S.active)||S.lists[0],live=(g=null)=>S.lists.filter(l=>l.status==='live'&&(g==null||l.g==g)).sort((a,b)=>+!!b.pin-+!!a.pin||a.order-b.order),people=l=>l.ownRoster??S.roster[l.g],staff=l=>l.general?S.advisors[l.g]:l.teacher, lengthOf=l=>Math.max(l.count,people(l).length),sheets=l=>Math.max(1,Math.ceil(lengthOf(l)/l.capacity)),title=l=>'الصف '+grades[l.g]+' · '+l.title,activeBatch=()=>all?live(cur().g):[cur()],pageList=lists=>lists.flatMap(l=>range(sheets(l)).map(p=>({l,p}))), shown=()=>{const v=pageList(activeBatch());pg=cap(pg,0,v.length-1);return v[pg]||{l:cur(),p:0}},present=()=>page==='studio'?shown().l:cur()
function msg(t,undoable=false){clearTimeout(timer);$('#toast').innerHTML=icon('CircleCheck')+esc(t)+(undoable?`<button ${act('undo')}>تراجع</button>`:'');timer=setTimeout(()=>$('#toast').innerHTML='',3800)}
function snapshot(label){
 const media=[],data=JSON.stringify(S,(key,v)=>{if(typeof v!=='string'||!['logo','stamp','sign'].includes(key)||!v.startsWith('data:image/png;base64,'))return v
 let n=media.indexOf(v);if(n<0)n=media.push(v)-1;return {artIndex:n}})
 return {data,at:Date.now(),label,media}
}
function readSnapshot(x){return JSON.parse(x.data,(k,v)=>v&&typeof v==='object'&&Number.isInteger(v.artIndex)&&x.media?.[v.artIndex]?x.media[v.artIndex]:v)}
function record(x){versions.push(x);let s=0;versions=versions.slice(-24).reverse().filter(z=>(s+=z.data.length+(z.media||[]).reduce((n,b)=>n+b.length,0))<15000000).reverse();future=[]}
function change(label,fn,redraw=true){const old=snapshot(label);fn();if(snapshot(label).data===old.data&&!(old.media||[]).length)return false;record(old);save();if(redraw)render();return true}
function restore(index,redo=false){
 if(redo){let rec=future.pop();if(!rec)return;versions.push(snapshot(rec.label));S=readSnapshot(rec)}
 else{if(!versions.length)return;const v=versions[index];if(!v)return;future.push(snapshot(v.label));S=readSnapshot(v);versions=versions.slice(0,index)}
 closeModal();resetSelection();all=false;pg=0;if(cur().status!=='live')page='library';save();render();msg(redo?'أعيد التعديل':'استُعيدت النسخة السابقة')
}
function resetSelection(){selection=null;brush=null;rangeMode=false}
function allow(l=present()){if(l.lock||l.status!=='live'){msg('القائمة مقفلة أو مؤرشفة. افتحها من مكتبة القوائم.');return false}return true}
function closeModal(){if(busy)return;$('#overlay').innerHTML='';document.body.style.overflow='';submitHandler=null;returner=null}
function modal(t,i,body,foot='',size='',submit=null,back=null){
 if(busy)return
 submitHandler=submit;returner=back
 $('#overlay').innerHTML=`<form class="modal ${size}" role="dialog" aria-modal="true" aria-label="${esc(t)}"><div class="modhead row"><span class="tile">${icon(i)}</span><h2 class="grow">${esc(t)}</h2>${back?I('backmodal','ArrowRight','رجوع'):''}${I('close','X','إغلاق')}</div><div class="modbody">${body}</div><div class="modfoot">${foot}</div></form>`
 document.body.style.overflow='hidden'
 $('#overlay form').onsubmit=e=>{e.preventDefault();if(submitHandler)submitHandler(Object.fromEntries(new FormData(e.target)),e.target)}
}
const ok=(t='حفظ',i='Check')=>`<button type="submit" class="btn primary">${icon(i)}${t}</button>`+B('close','إلغاء')
function ask(t,description,yes,label='تأكيد',i='CircleAlert'){modal(t,i,`<p>${esc(description)}</p>`,ok(label),'',()=>{closeModal();yes()})}
function quick(t,initial,done,n='الاسم'){modal(t,'PenLine',field('text',n,initial,'text','required maxlength="100"'),ok(),'',({text})=>{if(!text.trim())return;closeModal();done(text.trim())});$('.modal input').select()}
function choose(t,i,items,val,done,back=null){const body=search('','ابحث في الخيارات')+'<div class="choices">'+items.map(([k,l,ic,desc],j)=>`<div data-find="${esc(l+' '+(desc||''))}">${line('pickchoice',l,ic||i,j,desc,k==val)}</div>`).join('')+'</div><small hidden id="none">لا توجد نتائج</small>';modal(t,i,body,'','',null,back);actions.pickchoice=j=>{closeModal();done(items[j][0])}}
function picker(a,t,v,i,id=''){return `<div class="field"><span>${t}</span><button type="button" class="picker" ${act(a,id)}>${icon(i)}<span class="grow cut">${esc(v)}</span>${icon('ChevronDown')}</button></div>`}
const actions={close:closeModal,backmodal:()=>returner?.(),undo:()=>restore(versions.length-1),redo:()=>restore(-1,true)}



const tabs=[['home','الرئيسية','House'],['library','القوائم','LibraryBig'],['studio','المحرّر','PencilRuler'],['designs','التصاميم','Palette'],['students','التلاميذ','UsersRound']]
function headerUI(){
 const links=tabs.map(([k,n,i])=>`<button class="tab ${page===k||page==='seating'&&k==='students'?'here':''}" ${act('page',k)}>${icon(i)}${n}</button>`).join('')
 $('#header').innerHTML=`<div class="top"><button class="logo" ${act('page','home')}><span class="symbol">${icon('TableProperties')}</span>قوائمي</button><nav class="nav">${links}</nav><div class="row topactions">${I('find','Search','بحث في القوائم')}${I('night',S.night?'Sun':'Moon',S.night?'الوضع النهاري':'الوضع الليلي')}${I('settings','Settings','الإعدادات')}<span class="sep"></span>${B('new','إضافة قائمة','Plus','primary')}</div></div>`
 $('#dock').innerHTML=links
}
const subjectColors={BookOpen:1,BookA:0,Languages:2,Calculator:3,FlaskConical:5,Globe2:2,Palette:4,Volleyball:0,ClipboardList:1}
const iconOf=l=>l.general?'ClipboardList':l.en?'Languages':({'الرياضيات':'Calculator','العلوم':'FlaskConical','الاجتماعيات':'Globe2','التربية الإسلامية':'BookOpen','اللغة العربية':'BookA','التربية الفنية':'Palette','التربية الرياضية':'Volleyball'}[l.title]||'FileText')
const cnt=g=>S.roster[g].filter(p=>p.n.trim()).length
let pickedGrade=null
const homeGrade=()=>pickedGrade??Number(cur().g)
function gradeStats(g){
 const n=live(g).length
 return sheetUnits(cnt(g),'student')+' · '+listCount(n)
}
function gradeCard(g){
 const [tint,ink]=hues[g]
 return `<button type="button" class="currentGrade" style="--gradeInk:${ink};--gradeTint:${tint}" ${act('grade',g)}>
   <span class="gradeCopy"><b>الصف ${grades[g]} الابتدائي</b>
   <span class="gradeCounts">${gradeStats(g)}</span>
   <span class="gradeLink">فتح قوائم الصف ${icon('ArrowLeft')}</span></span>
   <span class="notebook" aria-hidden="true">
    <svg viewBox="0 0 160 128" fill="none">
     <circle cx="79" cy="66" r="56" fill="currentColor" opacity=".09"/>
     <circle cx="79" cy="66" r="62" stroke="currentColor" stroke-dasharray="1 6" stroke-linecap="round" opacity=".32"/>
     <g transform="rotate(12 90 65)">
      <rect x="58" y="23" width="70" height="90" rx="6" fill="#153a40" opacity=".14"/>
      <rect x="58" y="20" width="70" height="90" rx="6" fill="#e5a258"/>
      <rect x="59" y="19" width="69" height="87" rx="5" fill="#fff9eb"/>
      <path d="M65 31H120M65 39H120M65 47H120M65 55H120M65 63H120M65 71H120M65 79H120M65 87H120M65 95H120" stroke="#d2dede"/>
     </g>
     <g transform="rotate(-10 73 66)">
      <rect x="36" y="20" width="76" height="96" rx="7" fill="#142d32" opacity=".12"/>
      <rect x="36" y="17" width="76" height="96" rx="7" fill="currentColor"/>
      <rect x="39" y="20" width="72" height="90" rx="5" fill="#fffef9"/>
      <rect x="36" y="14" width="76" height="92" rx="6" fill="currentColor"/>
      <path d="M45 14V106" stroke="#162f39" stroke-opacity=".15" stroke-width="4"/>
      <path d="M48 14V106" stroke="#fff" stroke-opacity=".25"/>
      <path d="M65 106H75V120L70 116L65 120Z" fill="#ffbe79"/>
      <rect x="58" y="32" width="43" height="40" rx="6" fill="#fffdf9"/>
      <svg x="66" y="38" height="27" width="27" viewBox="0 0 24 24">${icon(gradeIcons[g])}</svg>
      <path d="M65 83H94M71 89H88" stroke="#fff" stroke-width="2" stroke-linecap="round" opacity=".62"/>
     </g>
     <path d="M23 34h10m-5-5v10m105 52h10m-5-5v10M115 9h6m-3-3v6" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" opacity=".74"/>
    </svg>
   </span>
 </button>`
}
function gradePicker(g){
 return `<details class="gradeMenu">
   <summary><span class="gradeCap">${icon('GraduationCap')}</span><span class="grow"><b>اختر الصف الدراسي</b></span><span class="gradeArrow">${icon('ChevronDown')}</span></summary>
   <div class="gradeRows">${grades.map((name,k)=>`<button type="button" aria-pressed="${g===k}" ${act('pickHomeGrade',k)}>${tile(gradeIcons[k],k)}<span class="grow"><b>الصف ${name} الابتدائي</b><small>${gradeStats(k)}</small></span>${icon(g===k?'Check':'ChevronLeft')}</button>`).join('')}</div>
 </details>
 <div class="gradeResult" aria-live="polite" aria-atomic="true">${gradeCard(g)}</div>`
}
actions.pickHomeGrade=value=>{
 pickedGrade=Number(value)
 const area=$('#homeGrades')
 area.innerHTML=gradePicker(pickedGrade)
 const summary=area.querySelector('summary')
 summary.focus({preventScroll:true})
 const bottom=area.getBoundingClientRect().bottom+scrollY
 const limit=$('#dock').offsetHeight?$('#dock').getBoundingClientRect().top:innerHeight
 window.scrollTo(0,bottom<=limit-10?0:Math.max(0,area.getBoundingClientRect().top+scrollY-$('#header').offsetHeight-58))
}

function activeListBar(l){
 const symbol=iconOf(l)
 const name=l.title
 return `<section class="activeListBar" aria-label="القائمة الحالية">
 <div class="activeListInner"><div class="activeListContent">
 <div class="activeListInfo">
 ${tile(symbol,subjectColors[symbol]??l.g)}
 <div class="activeListText"><h2>${esc(name)}</h2>
 <p>الصف ${grades[l.g]}${l.section?' · شعبة '+esc(l.section):''}</p></div>
 <div class="studentTotal">${icon('UsersRound')}<span>${num(people(l).filter(p=>p.n.trim()).length)} تلميذًا</span></div></div>
 <div class="activeListButtons">${B('open',l.lock?'فتح القائمة':'متابعة التحرير',l.lock?'Lock':'PenLine','primary',l.id)}${B('print','مركز الطباعة','Printer','printHere')}</div>
 </div></div></section>`
}

function home(){
 const l=cur()
 return `${activeListBar(l)}
 <div class="homeWrap">
 <div class="between hometitle"><div class="grow"><h1>مساحة العمل</h1><p class="cut">${esc(S.school.name||'مدرستي')} <span> · </span> العام الدراسي ${esc(S.school.year)}</p></div><div class="row"><span class="date">${icon('CalendarDays')}${new Date().toLocaleDateString('ar-IQ',{weekday:'long',day:'numeric',month:'long'})}</span>${B('exam','ملف الامتحان','FolderOpen')}</div></div>
 <div class="sect between"><h2>الصفوف الدراسية</h2><button class="mini" ${act('library','all')}>كل القوائم ${icon('ArrowLeft')}</button></div>
 <div id="homeGrades">${gradePicker(homeGrade())}</div>
 <div class="quiet"><span class="inline" style="justify-content:center;gap:6px">${icon(storeError?'CloudOff':'HardDrive')} ${storeError?'التخزين المحلي غير متاح':'يُحفظ عملك على هذا الجهاز'}</span> ${B('backup','تنزيل نسخة احتياطية','Download','small')}</div></div>`
}
const libFilters=[['all','كل القوائم','LayoutGrid'],['subjects','قوائم المواد','BookOpen'],['general','القوائم العامة','ClipboardList'],['custom','القوائم المخصصة','FilePenLine'],['archive','الأرشيف','Archive'],['hidden','المخفية','EyeOff'],['trash','المحذوفات','Trash2']]
function filtered(k=libKey){return (['archive','hidden','trash'].includes(k)?S.lists.filter(l=>l.status===k):live().filter(l=>k==='all'||k==='subjects'&&!l.general&&!l.custom||k==='general'&&l.general||k==='custom'&&l.custom)).filter(l=>libGrade==='*'||l.g==libGrade)}
function listCount(n){
 if(n===1)return 'قائمة واحدة'
 if(n===2)return 'قائمتان'
 return num(n)+(n>=3&&n<=10?' قوائم':' قائمة')
}
const libraryMatches=()=>filtered().filter(l=>norm(title(l)).includes(norm(query)))
function librarySelector(action,label,value,symbol){
 return `<button class="libSelect" type="button" ${act(action)} aria-haspopup="dialog" aria-label="${label}، ${value}">${icon(symbol)}<span>${value}</span>${icon('ChevronDown')}</button>`
}
actions.libCategory=()=>choose('فئة القوائم','LayoutGrid',libFilters.map(([k,t,i])=>[k,t,i,listCount(filtered(k).length)]),libKey,k=>actions.filter(k))
actions.resetLibrary=()=>{libKey='all';query='';render()}
function library(){
 const [,category,symbol]=libFilters.find(([key])=>key===libKey)
 const matches=libraryMatches(),grade=libGrade==='*'?'جميع الصفوف':'الصف '+grades[libGrade]
 return `<section class="view mobilePanel libraryPage">
 <div class="between wideTitle"><div class="between libHeading"><h1>مكتبة القوائم</h1><span class="pill" id="resultCount" aria-live="polite">${listCount(matches.length)}</span></div>
 <div class="row">${B('print','مركز الطباعة','Printer','dark')}${B('manage','إدارة الصف','Settings2')}</div></div>
 <div class="library"><aside class="libbar lot">${libFilters.map(([k,t,i])=>`<button class="linebtn ${k===libKey?'activeTab':''}" aria-pressed="${k===libKey}" ${act('filter',k)}>${icon(i)}${t}<small>${num(filtered(k).length)}</small></button>`).join('')}</aside>
 <div class="libBody"><div class="libTools lot">${search(query,'ابحث باسم القائمة أو الصف','lib')}
 ${librarySelector('libGrade','تصفية حسب الصف',grade,'GraduationCap')}
 <div class="libCategory">${librarySelector('libCategory','تصفية حسب الفئة',category,symbol)}</div></div>
 <div id="cards">${cards(matches)}</div></div></div></section>`
}
function cards(matches=libraryMatches()){
 const inactive=['archive','hidden','trash'].includes(libKey)
 if(!matches.length){
  const emptyText=query.trim()?'لا توجد نتائج لهذا البحث':({archive:'الأرشيف فارغ',hidden:'لا توجد قوائم مخفية',trash:'لا توجد قوائم محذوفة',custom:'لا توجد قوائم مخصصة',general:'لا توجد قوائم عامة',subjects:'لا توجد قوائم مواد'})[libKey]||'لا توجد قوائم لهذا الصف'
  const reset=query.trim()||libKey!=='all'?B('resetLibrary','عرض كل القوائم','LayoutGrid','small'):B('libGrade','تغيير الصف','GraduationCap','small')
  return `<div class="libEmpty lot">${icon(libFilters.find(([k])=>k===libKey)[2])}<b>${emptyText}</b>${reset}</div>`
 }
 const heading=query.trim()?'نتائج البحث':libGrade==='*'?'جميع الصفوف':'الصف '+grades[libGrade]+' الابتدائي'
 return `<div class="between libSection"><b>${heading}</b>${!inactive&&matches.length>1?'<span class="xs">اسحب لترتيب القوائم</span>':''}</div>
 <div class="listgrid">${matches.map(l=>{
  const sym=iconOf(l),n=sheets(l)
  const meta=[libGrade==='*'?'الصف '+grades[l.g]:'',l.general?'قائمة عامة':l.custom?'مخصّصة':'',sheetUnits(people(l).filter(p=>p.n.trim()).length,'student'),n===1?'ورقة واحدة':n===2?'ورقتان':num(n)+(n<=10?' أوراق':' ورقة')].filter(Boolean).join(' · ')
  return `<article class="lot libcard" data-card="${esc(l.id)}" data-sort="library" draggable="${!inactive}">
  ${inactive?'':`<span class="grab muted" data-drag title="اسحب للترتيب">${icon('GripVertical')}</span>`}
  <button type="button" class="libOpen" ${act(inactive?'more':'open',l.id)}>
  ${tile(sym,subjectColors[sym]??l.g)}
  <span class="libInfo"><b>${esc(l.title)}${l.pin?icon('Pin'):''}${l.lock?icon('Lock'):''}</b><small>${meta}</small></span>
  </button>
  ${inactive?B('return','استعادة','ArchiveRestore','small',l.id):''}
  ${I('more','Ellipsis','خيارات '+l.title,l.id)}
  </article>`
 }).join('')}</div>`
}
function goto(k){closeModal();if(k==='designs'){compare=[];filterDesign=''}if(!live().length&&['studio','designs'].includes(k)){msg('استعد قائمة من الأرشيف أو أنشئ قائمة جديدة');k='library'}if(!get(S.active)||cur().status!=='live')S.active=live()[0]?.id||S.lists[0].id
 page=k;focusMode=false;resetSelection();if(k!=='studio'){pg=0;all=false}render();window.scrollTo(0,0)}
function openDoc(id){const l=get(id);if(!l||l.status!=='live')return;S.active=l.id;libGrade=String(l.g);pg=0;zoom=1;tableView=false;all=false;editing=!l.lock;side='design';save();goto('studio')}
function lib(k,g='*'){libGrade=String(g);libKey=k;query='';goto('library')}
function more(id){
 const l=get(id),v=l.status==='live'
 let links=v?[[l.lock?'unlock':'lock',l.lock?'إلغاء القفل':'قفل القائمة',l.lock?'LockOpen':'Lock'],['pin',l.pin?'إلغاء التثبيت':'تثبيت في الأعلى','Pin'],['duplicate','إنشاء نسخة مطابقة','CopyPlus'],['copyStyle','نسخ التصميم فقط','Paintbrush'],['copyNames','نسخ الأسماء فقط','Users']]:[['return','استعادة القائمة','ArchiveRestore']]
 if(v&&!l.lock)links.push(['rename','تغيير الاسم','PenLine'],['moveList','نقل إلى صف آخر','Replace'],['hide','إخفاء القائمة','EyeOff'],['archive','نقل إلى الأرشيف','Archive'])
 modal(l.title,'Files','<div class="choices">'+links.map(([a,t,i])=>line(a,t,i,id)).join('')+'</div>'+(v&&!l.lock?`<details class="mt"><summary class="sm">خيارات متقدمة</summary><div class="danger">${line('trash','نقل إلى المحذوفات','Trash2',id,'يمكن استعادتها في أي وقت')}</div></details>`:''),'')
}
function toggle(id,key){closeModal();const l=get(id);change('تعديل خيارات '+l.title,()=>l[key]=!l[key]);msg(key==='lock'?(l.lock?'قُفلت القائمة':'أُلغي القفل'):(l.pin?'ثُبّتت في الأعلى':'أُلغي التثبيت'),true)}
function status(id,state){
 const l=get(id);if(l.status==='live'&&live().length===1)return msg('احتفظ بقائمة واحدة متاحة على الأقل')
 closeModal();change(state==='live'?'استعادة قائمة':'نقل من المكتبة',()=>{l.status=state;if(S.active===id&&state!=='live'){S.active=live()[0].id;page='library';libGrade=String(l.g);libKey='all';all=false}})
 msg(state==='live'?'عادت القائمة إلى الصف '+grades[l.g]:state==='archive'?'نُقلت إلى الأرشيف':state==='hidden'?'نُقلت إلى المخفية':'نُقلت إلى المحذوفات',true)
}
const gradeItems=()=>grades.map((g,k)=>[k,'الصف '+g,gradeIcons[k],num(cnt(k))+' تلميذًا · '+num(live(k).length)+' قوائم'])
function copyOrMove(id,mode){
 const l=get(id)
 if(mode==='style')return choose('نسخ التصميم إلى','Palette',live().filter(x=>!x.lock&&x.id!==id).map(x=>[x.id,title(x),iconOf(x)]),'',target=>{change('نسخ التصميم',()=>{const s=clone(l.style);s.cells={};s.row={};s.col={};get(target).style=s});msg('نُسخ التصميم دون تغيير البيانات',true)},()=>more(id))
 const useNames=mode==='names'
 choose(useNames?'نسخ الأسماء إلى صف':'نقل القائمة إلى صف','GraduationCap',gradeItems().filter(x=>x[0]!==l.g),'',g=>{
 if(useNames){
 const added=people(l).filter(p=>p.n&&!S.roster[g].some(x=>norm(x.n)===norm(p.n)))
 ask('نسخ الأسماء فقط','ستُضاف '+num(added.length)+' أسماء إلى سجل الصف '+grades[g]+' دون درجات أو أرقام قيد. تظهر في جميع قوائمه.',()=>{change('نسخ أسماء',()=>S.roster[g].push(...added.map(p=>({n:p.n,no:''}))));msg('تم نسخ الأسماء',true)},'نسخ')
 }else ask('نقل القائمة','سترتبط بأسماء الصف '+grades[g]+'. سنحتفظ فقط بدرجات الأسماء المتطابقة كاملةً. يمكنك الرجوع من سجل التعديلات.',()=>{
 change('نقل القائمة',()=>{const next={};people(l).forEach((p,r)=>{const j=S.roster[g].findIndex(x=>x.n&&x.n===p.n);if(j>=0&&l.values[r])next[j]=l.values[r]});l.values=next;l.merges=[];delete l.ownRoster;l.g=g;l.order=Date.now();l.teacher=''});msg('نُقلت القائمة',true)},'نقل')
 },()=>more(id))
}
Object.assign(actions,{page:k=>{const g=page==='seating'?seatFocus:page==='home'?homeGrade():cur().g;if(k==='library'){libGrade=String(g);libKey='all';query=''}if(k==='students')sg=g;goto(k)},open:openDoc,grade:g=>lib('all',g),library:k=>lib(k),filter:k=>{libKey=k;query='';render()},libGrade:()=>choose('تصفية حسب الصف','GraduationCap',[['*','جميع الصفوف'],...gradeItems()],libGrade,g=>{libGrade=String(g);render()}),night:()=>{S.night=!S.night;save();render()},find:()=>choose('فتح قائمة','Search',live().map(l=>[l.id,title(l),iconOf(l)]),S.active,openDoc),more,pin:id=>toggle(id,'pin'),lock:id=>toggle(id,'lock'),unlock:id=>toggle(id,'lock'),hide:id=>status(id,'hidden'),archive:id=>status(id,'archive'),return:id=>status(id,'live'),trash:id=>ask('نقل إلى المحذوفات','ستبقى بيانات '+get(id).title+' محفوظة ويمكنك إرجاعها من المحذوفات.',()=>status(id,'trash'),'نقل','Trash2'),rename:id=>quick('تغيير اسم القائمة',get(id).title,t=>change('تغيير الاسم',()=>get(id).title=t)),duplicate:id=>quick('إنشاء نسخة مطابقة',get(id).title+' · نسخة',t=>{const l=clone(get(id));Object.assign(l,{id:uid(),title:t,pin:false,lock:false,custom:true,order:Date.now()});change('نسخ قائمة',()=>S.lists.push(l),false);openDoc(l.id)}),copyStyle:id=>copyOrMove(id,'style'),copyNames:id=>copyOrMove(id,'names'),moveList:id=>copyOrMove(id,'move')})



const measure=document.createElement('canvas').getContext('2d'), n2=x=>Math.round(x*100)/100
function artwork(t,upper,c){
 if(t.image){return `<svg x="0" y="${upper?0:1010}" width="794" height="${upper?102:113}" viewBox="0 ${upper?0:125} 640 ${upper?125:102}" preserveAspectRatio="none" overflow="hidden"><image href="${t.image}" width="640" height="227"/></svg>`}
 let i=t.kind,a=c||t.accent,b=t.gold
 const path=(d,f='none',s='none',w=1)=>`<path d="${d}" fill="${f}" stroke="${s}" stroke-width="${w}"/>`
 const p=[
 path('M18 48V10H776V48M23 42V15H771V42','none',a,1.6)+path('M45 36H238L260 26L282 36H304M490 36H512L534 26L556 36H749','none',b,2),
 path('M0 0H794V8H0ZM0 12H232L255 33H0ZM794 12H562L539 33H794Z',a)+path('M0 36H258M536 36H794','none',b,2),
 path('M18 60V12H776V60M38 30H271M523 30H756','none',a,1.6)+[47,64,81,713,730,747].map(x=>path('M'+x+' 24l6 6-6 6-6-6Z',b)).join(''),
 path('M0 0H794V48Q586 26 450 56L397 79L344 56Q208 26 0 48Z',b)+path('M0 0H794V43Q586 21 450 51L397 73L344 51Q208 21 0 43Z',a)+path('M0 9H794M173 30H260L274 20L288 30H306M488 30H506L520 20L534 30H621','none',b,1.8),
 path('M0 0H794V50Q620 6 397 75Q174 6 0 50Z',b)+path('M0 0H794V45Q620 1 397 70Q174 1 0 45Z',a)+path('M0 37Q164 -4 397 61Q630 -4 794 37','none',b),
 path('M0 0H794V43C689 22 565 37 463 55Q397 92 331 55C229 37 105 22 0 43Z',b)+path('M0 0H794V38C689 17 565 32 463 50Q397 87 331 50C229 32 105 17 0 38Z',a)+path('M26 14H183L210 28H270M768 14H611L584 28H524','none',b,1.7),
 path('M0 0H794V10H552L519 46H275L242 10H0Z',a)+path('M0 29H242M552 29H794','none',b,4),
 path('M0 0H794V34L556 20L485 43H309L238 20L0 34Z',a)+path('M0 40L231 27M563 27L794 40','none',b,4),
 path('M0 0H794V11H0ZM260 11H534L508 47H286Z',a)+path('M23 20H243L228 37H23ZM771 20H551L566 37H771Z',b),
 path('M0 0H794L688 52L559 25L397 71L235 25L106 52Z',b)+path('M0 0H794L555 19L397 65L239 19Z',a),
 path('M0 0H794V54Q689 0 516 38T0 38Z',b)+path('M0 0H794V32Q663 -3 527 32T0 26Z',a),
 path('M0 0H794V49L745 25L656 47L563 18L397 59L231 18L138 47L49 25L0 49Z',b)+path('M0 0H794L652 40L566 8L397 54L228 8L142 40Z',a),
 path('M30 26H288M506 26H764M30 31H233M561 31H764','none',a,1.1),
 path('M23 50V21H278M516 21H771V50M28 50V26H224M570 26H766V50','none',a,1),
 path('M27 25H210M584 25H767','none',b,1.1)]
 return `<g transform="${upper?'':'translate(0 1123) scale(1 -.69)'}">${p[i]}</g>`
}
const codeColumn=l=>l.code??(l.name===2?1:-1)
function cellVal(l,r,c){return c===0?(l.en?String(r+1):num(r+1)):c===l.name?(people(l)[r]?.n||''):c===codeColumn(l)?(people(l)[r]?.no||''):l.values[r]?.[c]??''}
function setVal(l,r,c,v){if(c===0)return;if(c===l.name||c===codeColumn(l)){const rr=people(l);while(rr.length<=r)rr.push({n:'',no:''});rr[r][c===l.name?'n':'no']=v.trim()}else{(l.values[r]??={})[c]=v}}
function geometry(l,p=0,s=l.style){
 const t=THEMES[s.theme],head=THEMES[s.head],a=s.color||t.accent,H=range(l.h).map(i=>l.h>3?21:26)
 for(const c of l.heads.filter(c=>c.dir&&c.label)){const y=c.y+(c.rs>1&&c.y===0?1:0);H[y]=Math.max(H[y],l.en?150:104)}
 const widths=l.widths.map(x=>730*x/sum(l.widths)),baseH=range(l.capacity).map((_,r)=>l.heights[p*l.capacity+r]||1),y0=192,avail=797-sum(H),bh=baseH.map(i=>avail*i/sum(baseH)),hs=[...H,...bh],Y=[y0],X=[762]
 hs.forEach(v=>Y.push(Y.at(-1)+v));widths.forEach(v=>X.push(X.at(-1)-v))
 const rows=hs.map(height=>({height,cells:[]}))
 const add=(x,y,span,rs,label,dir,r,index)=>{
 const h=r<0,key=h?'h'+index:r+'_'+x,sty=h?s.cells[key]||{}:{...s.col[x],...s.row[r],...s.cells[key]}
 const ink=s.color||head.accent
 let bg=h?(y===0?(s.color||head.head):mix(ink,.85)):(r%2?s.stripe:'#ffffff'),fg=h?(y===0?(s.color?'#ffffff':head.hink):head.ink):t.ink
 if(h&&s.headMode==='bold'){bg=y===0?ink:mix(ink,.2);fg='#ffffff'}
 if(h&&s.headMode==='plain'){bg='#ffffff';fg=ink}
 if(h&&s.headMode==='soft'){bg=mix(ink,y===0?.82:.94);fg=t.ink}
 if(h&&s.headMode==='duo'){bg=x<=l.name?mix(ink,.84):ink;fg=x<=l.name?t.ink:'#ffffff'}
 const w=X[x]-X[x+span],ht=Y[y+rs]-Y[y]
 const c={x,y,key,r,span,rs,dir:sty.dir??dir,label,left:X[x+span],top:Y[y],w,ht,bg:sty.bg||bg,fg:sty.fg||fg,font:sty.font||(h?s.headFont:x===l.name?s.nameFont:'Cairo'),size:sty.size||(h?s.headSize:s.nameSize),bold:sty.bold??h,align:sty.align||'middle'}
 rows[y].cells.push(c)
 }
 l.heads.forEach(({x,y,span,rs,label,dir},k)=>add(x,y,span,rs,label,dir,-1,k))
 for(let j=0;j<l.capacity;j++){
  const r=p*l.capacity+j
  for(let x=0;x<widths.length;x++){
   const m=l.merges.find(m=>x>=m.x&&x<m.x+m.span&&r>=m.r&&r<m.r+m.rs)
   if(m&&(m.x!==x||m.r!==r))continue
   add(x,j+l.h,m?.span||1,Math.min(m?.rs||1,l.capacity-j),cellVal(l,r,x),0,r)
  }
 }
 return {rows,widths,X,Y,hs,a,t,s,p,l,H}
}
const itemLabels={bism:'البسملة',logo:'الشعار',area:'المديرية',school:'اسم المدرسة',exam:'عنوان الامتحان',year:'السنة الدراسية',round:'الدور',grade:'الصف',subject:'المادة',section:'الشعبة',date:'التاريخ',teacher:'توقيع المعلم أو المرشد',director:'مدير المدرسة',stamp:'الختم',sign:'التوقيع',pageNo:'رقم الورقة'}
const statNames=['المشتركون','الممتحنون','الناجحون','الراسبون','نسبة النجاح']
function metadata(l){
 const m={...S.school,...l.meta}
 return {bism:'بسم الله الرحمن الرحيم',logo:m.logo||LOGO,area:m.area||'إدارة مدرسة',school:m.name,exam:'قائمة امتحان '+m.exam,year:'للعام الدراسي '+m.year,round:'الدور '+m.round,grade:grades[l.g]+' الابتدائي',subject:l.title,section:l.section,date:l.date||m.date||'.... / .... / ........',teacher:(l.general?'مرشد الصف':'معلم المادة')+' / '+(staff(l)||'........................'),director:'مدير المدرسة / '+(m.director||'........................'),stamp:m.stamp,sign:m.sign,...l.labels}
}
function fit(t,w,h,size,font,bold,dir){
 measure.font=(bold?'700 ':'400 ')+size+'px '+font+',Arial'
 return Math.max(1,Math.min(size,size*((dir?h:w)-5)/Math.max(1,measure.measureText(t).width),(dir?w:h)*.72))
}
function drawText(t,x,y,w,h,size,color,font='Cairo',bold=true,dir=0,align='middle'){
 if(t==null||t==='')return ''
 t=String(t)
 const ar=/[\u0600-\u06ff]/.test(t),sz=fit(t,w,h,size,font,bold,dir),offset=(align==='middle'||dir)?0:(align==='left'?-1:1)*Math.max(0,(w-measure.measureText(t).width*sz/size)/2-3)
 return `<text direction="${ar?'rtl':'ltr'}" text-anchor="middle" font-family="${font},Arial" font-size="${n2(sz)}" font-weight="${bold?700:400}" fill="${color}" transform="translate(${n2(x+offset)} ${n2(y)})${dir?' rotate(-90)':''}" y="${n2(sz*(ar?.29:.34))}">${esc(t)}</text>`
}
const dash=v=>v==='dotted'?'stroke-dasharray="1.5 2.5"':v==='dashed'?'stroke-dasharray="5 3"':''
const rect=(x,y,w,h,fill,stroke='none',sw=0,attr='')=>`<rect x="${n2(x)}" y="${n2(y)}" width="${n2(w)}" height="${n2(h)}" fill="${fill}" stroke="${stroke}" stroke-width="${sw}" ${attr}/>`
function sheet(l,p=0,s=l.style,interact=false,mode='color',withFont=false){
 const {rows,widths,X,Y,a,t}=geometry(l,p,s),m=metadata(l),upper=THEMES[s.top],eco=mode==='eco',ink=eco?'#263135':t.ink,edit=interact&&editing&&!l.lock&&!all
 let out=`<svg class="sheet" xmlns="http://www.w3.org/2000/svg" viewBox="0 0 794 1123" width="794" height="1123" role="img" aria-label="${esc(title(l))}" style="${mode==='gray'?'filter:grayscale(1)':''}">${withFont?'<style>'+$('#fonts').textContent+'</style>':''}${rect(0,0,794,1123,'white')}`
 if(!eco)out+=artwork(upper,true,s.color)+artwork(THEMES[s.bottom],false,s.color)
 const pick=k=>edit?`data-hit="${k}"`:'',marked=k=>edit&&selection?.keys.includes(k),ring=(x,y,w,h)=>rect(x+1,y+1,w-2,h-2,'#ffae632f','#ec852b',2.5,'pointer-events="none"')
 let pieces=''
 function item(k,x,y,w,h,size,fg=ink,img=false){
 const u=s.items[k]||{},key='@'+k,txt=m[k];if(u.hidden||img&&!/^data:image\/png;base64,[a-z0-9+/=]+$/i.test(txt))return
 const scale=(u.scale||100)/100;x+=u.x||0;y+=u.y||0;w*=scale;h*=scale;x=cap(x,w/2,794-w/2);y=cap(y,h/2,1123-h/2)
 const xx=x-w/2,yy=y-h/2
 pieces+=`<g ${pick(key)} ${edit?'data-move="'+k+'"':''}>${rect(xx,yy,w,h,u.bg||'transparent')}${img?`<image href="${txt}" x="${xx}" y="${yy}" width="${w}" height="${h}" preserveAspectRatio="xMidYMid meet"/>`:drawText(txt,x,y,w,h,(u.size||size)*scale,u.fg||fg,u.font||s.titleFont,u.bold??true,u.dir)}${marked(key)?ring(xx,yy,w,h):''}</g>`
 }
 item('bism',397,25,268,31,16,eco?ink:upper.bism)
 const sz=s.logo,lo=s.items.logo||{}
 if(!lo.hidden&&!lo.x&&!lo.y)out+=`<circle cx="397" cy="77" r="${Math.min(sz/2+4,35)}" fill="#ffffff" />`
 item('logo',397,77,sz,sz,0,ink,true)
 item('area',641,112,226,28,14)
 item('school',641,141,236,31,16,a)
 item('exam',397,121,237,27,s.titleSize)
 item('year',397,147,234,24,14)
 item('round',397,171,230,23,14)
 const lhs=['grade',...(l.general?[]:['subject']),...(m.section?['section']:[]),'date']
 lhs.forEach((k,j)=>{const y=171-25*(lhs.length-1-j);out+=drawText(itemLabels[k],235,y,58,23,13,a);item(k,116,y,171,23,13)})
 for(const row of rows)for(const c of row.cells){
  const x=c.left,y=c.top,w=c.w,h=c.ht
  let fill=eco?(c.r<0?'#f2f4f3':'#ffffff'):c.bg
  out+=`<g ${pick(c.key)}>${rect(x,y,w,h,fill,s.grid,s.inner==='none'?0:s.iw,dash(s.inner))}`
  if(s.inner==='double')out+=rect(x+1.55,y+1.55,w-3.1,h-3.1,'none',s.grid,s.iw*.55)
  out+=drawText(c.label,x+w/2,y+h/2,w,h,c.size,eco?ink:c.fg,c.font,c.bold,c.dir,c.align)+(marked(c.key)?ring(x,y,w,h):'')+'</g>'
 }
 if(s.outer!=='none')out+=rect(32,192,730,797,'none',s.grid,s.ow,dash(s.outer)+' pointer-events="none"')
 if(s.outer==='double')out+=rect(29,189,736,803,'none',s.grid,s.ow*.8,'pointer-events="none"')
 if(s.stats!==2){
 if(s.stats===0&&!eco)out+=rect(32,999,730,31,mix(a,.9))
 statNames.forEach((n,k)=>{const x=689-146*k;if(s.stats===1)out+=rect(x-70,999,140,30,'#fff',a,.8,'rx="12"')
 m['stat'+k]=l.labels?.['stat'+k]??(n+' / .......');item('stat'+k,x,1014,138,24,12,ink)})
 }
 const yy=s.stats===2?1030:1052
 if(s.signature!==2){item('teacher',s.signature?187:607,yy,286,29,14);item('director',s.signature?607:187,yy,286,29,14)}
 item('stamp',396,1042,73,73,0,ink,true);item('sign',140,1070,101,39,0,ink,true)
 if(sheets(l)>1){m.pageNo='الورقة '+num(p+1)+' من '+num(sheets(l));item('pageNo',397,1081,120,20,11)}
 out+=pieces
 if(edit){
 for(let j=1;j<widths.length;j++)out+=rect(X[j]-4,192,8,797,'#ff9957','none',0,`fill-opacity="0" data-size="c${j}"`)
 for(let j=l.h+1;j<Y.length-1;j++)out+=rect(32,Y[j]-3,730,6,'#ff9957','none',0,`fill-opacity="0" data-size="r${j-l.h}"`)
 }
 return out+'</svg>'
}



const available=()=>[...THEMES.map(({name,group},i)=>({id:String(i),name,group})),...S.designs.map((x,i)=>({id:'d'+i,name:x.name,group:'تصاميمي'}))]
function themeFor(id,l){let ns=id[0]==='d'?clone(S.designs[+id.slice(1)].style):styleOf(+id);return {...ns,col:l.style.col,row:l.style.row,cells:l.style.cells}}
function thumb(l,p,o,small=false){const on=small?l.style.theme==o.id:compare.includes(o.id);return `<button type="button" class="thumb ${on?'on':''}" ${act(small?'peek':'compare',o.id)}>${sheet(l,p,themeFor(o.id,l))}<small class="cut">${esc(o.name)}</small>${on?'<span class="tick">'+icon('Check')+'</span>':''}</button>`}
function gallery(){
 const l=cur(),f=available().filter(x=>(galleryCat==='all'||x.group===galleryCat)&&norm(x.name).includes(norm(filterDesign)))
 return `<section class="view designsPage mobilePanel"><div class="between wideTitle"><div class="grow"><h1>معرض التصاميم</h1><p>${esc(title(l))} · المعاينة بأسماء تلاميذ قائمتك</p></div><div class="row">${B('chooseGalleryList','تغيير القائمة','Table2')}${B('customStyle','تخصيص الورقة','SlidersHorizontal','dark')}</div></div>
 <div class="lot pad"><div class="between wrap designSearch"><div class="grow">${search(filterDesign,'ابحث عن تصميم','gallery')}</div><span class="sm" id="designCount" aria-live="polite">${num(f.length)} تصميمًا</span></div>
 ${chips('galleryCat',[['all','الكل'],...[...new Set(available().map(x=>x.group))].map(x=>[x,x])],galleryCat)}
 <div id="comparebar" class="between wrap" aria-live="polite">${compareTools()}</div><div id="gal" class="gallery">${f.map(x=>thumb(l,0,x)).join('')||blank('لا يوجد تصميم مطابق')}</div></div></section>`
}
function compareTools(){
 if(!compare.length)return `<span class="compareHint">${icon('Info')}<span>اختر تصميمًا للمعاينة أو تصميمين للمقارنة</span></span>`
 const picked=compare.map(k=>esc(available().find(x=>x.id===k)?.name)).join(' + ')
 return `<span class="sm chosenDesigns">${picked}</span><div class="row">${B('clearCompare','إلغاء التحديد','','small')}${B('showCompare',compare.length===2?'مقارنة التصميمين':'تكبير المعاينة','Maximize2','small primary')}</div>`
}
function big(ids){
 const {l,p}=page==='studio'?shown():{l:cur(),p:0}
 modal(ids.length===2?'مقارنة التصميمين':'معاينة التصميم','Palette',`<div class="${ids.length===2?'gcompare':''}">${ids.map(k=>`<div class="stack center" style="min-width:0"><div class="between wrap"><b>${esc(available().find(x=>x.id===k).name)}</b>${B('applyStyle','اعتماد','Check','small primary',k)}</div><div class="zoomCompare"><button type="button" class="bigpaper" ${act('zoomDesign',k)}>${sheet(l,p,themeFor(k,l))}</button></div></div>`).join('')}</div>`,B('zoomBoth','تكبير / تصغير','ZoomIn')+B('close','رجوع'),'max')
}
function customStyle(){
 const l=present();if(page==='studio'&&all)return msg('اختر قائمة واحدة للتخصيص');if(!allow(l))return;const s=clone(l.style),options=THEMES.map(t=>t.name)
 modal('تخصيص الورقة','SlidersHorizontal',`<div class="g2"><div class="column">
 ${select('top','الترويسة العلوية',options,s.top)}${select('bottom','الترويسة السفلية',options,s.bottom)}
 ${select('head','ألوان رؤوس الأعمدة',options,s.head)}
 ${select('headMode','شكل رؤوس الأعمدة',{auto:'حسب التصميم',bold:'داكن',soft:'هادئ',duo:'بلونين',plain:'أبيض'},s.headMode)}
 <div class="g2">${field('stripe','الصفوف المتناوبة',s.stripe,'color')}${field('grid','لون الحدود',s.grid,'color')}</div>
 ${select('stats','الإحصائيات السفلية',['شريط متصل','خانات مستديرة','إخفاء'],s.stats)}${select('signature','مواضع التوقيع',['المعلم يمينًا','المعلم يسارًا','إخفاء التواقيع'],s.signature)}
 </div><div><div id="stylepreview" class="bigpaper">${sheet(l,0,s)}</div><div class="sm center mt">تتغيّر المعاينة مع كل تعديل</div></div></div>
 <details class="mt" open><summary>الحدود والخطوط والشعار</summary><div class="g2">
 ${['inner','outer'].map((k,i)=>select(k,i?'الحدود الخارجية':'الحدود الداخلية',{solid:'متصلة',dotted:'منقطة',dashed:'متقطعة',double:'مزدوجة',none:'إخفاء'},s[k])+N(i?'ow':'iw','السماكة',s[i?'ow':'iw'],.2,4,.05)).join('')}
 ${[['title','العنوان'],['head','رؤوس الأعمدة'],['name','الأسماء والجدول']].map(([k,t])=>select(k+'Font','خط '+t,fonts,s[k+'Font'])+N(k+'Size','الحجم',s[k+'Size'],7,30,.5)).join('')}
 ${N('logo','حجم الشعار',s.logo,15,90)}${field('color','لون المدرسة',s.color||THEMES[s.theme].accent,'color')}</div>${check('override','استخدم لون المدرسة',!!s.color)}
 </details><div class="mt">${field('saveName','حفظ نسخة في «تصاميمي» (اختياري)','','text','maxlength="55" placeholder="اسم التصميم"')}</div>`,ok('اعتماد التعديلات'),'wide',f=>{apply(f);closeModal();change('تخصيص الورقة',()=>{l.style=s;if(f.saveName.trim())S.designs.push({name:f.saveName.trim(),style:{...clone(s),row:{},col:{},cells:{}}})});msg('حُفظ التصميم',true)})
 function apply(f){for(const k in f)if(k in s&&k!=='color')s[k]=typeof s[k]==='number'?+f[k]:f[k];s.color=f.override?f.color:''}
 $('.modal').oninput=e=>{if(e.target.name==='color')$('.modal [name=override]').checked=true;const f=Object.fromEntries(new FormData($('.modal')));apply(f);$('#stylepreview').innerHTML=sheet(l,0,s)}
}
function rightPanel(l){
 return `<div class="column"><div class="between"><h3>القائمة الحالية</h3>${I('more','Ellipsis','خيارات القائمة',l.id)}</div>${picker('selectGrade','الصف',grades[l.g]+' الابتدائي','GraduationCap')}${picker('selectList','المادة أو القائمة',all?'جميع القوائم':l.title,'Files')}
 <div class="tools">${tool('roster','UsersRound','الأسماء')}${tool('staff','UserRoundCheck','المعلمون والمرشد')}${tool('exam','FolderOpen','ملف الامتحان')}</div></div>
 <hr class="rule"><h3 class="mb">أدوات التحرير</h3>${all?note('اختر قائمة واحدة لتعديلها. يمكنك طباعة جميع القوائم أو تحميلها معًا.'):l.lock?note('القائمة مقفلة. افتح القفل من خيارات القائمة.'):`<div class="g2 compact">${tool('addRow','Rows3','إضافة صف')}${tool('addCol','Columns3','إضافة عمود')}${tool('listSettings','Settings2','الإعدادات')}${tool('customStyle','Palette','التنسيق')}${tool('range','TextSelect','تحديد متعدد','',rangeMode)}${tool('equal','UnfoldHorizontal','توزيع الأعمدة')}</div>`}
 <hr class="rule"><div class="column compact">${line('checkup','تدقيق القائمة','ListChecks','',num(lengthOf(l))+' صفًا · '+num(l.widths.length)+' عمودًا')}${line('history','سجل التعديلات','History')}${line('identity','هوية المدرسة','School')}</div>`
}
function designPanel(l,p){
 const ids=[l.style.theme,35,20,25,33,39,22,31,28,16,42,40].filter((v,i,a)=>a.indexOf(v)===i).slice(0,8)
 return `<div class="between mb"><h3>تصميم الورقة</h3>${I('page','ArrowUpLeft','المعرض الكامل','designs')}</div>${split('side',[['design','الأنماط'],['format','الأساليب'],['top','الترويسة']],side)}
 <div class="mt">${side==='design'?`<div class="thumbs">${ids.map(i=>thumb(l,p,available()[i],true)).join('')}</div><div class="mt">${B('page','عرض كل التصاميم','LayoutGrid','full','designs')}</div>`:side==='format'?`<div class="column">${line('customStyle','الخطوط والألوان','Type')}${line('customStyle','الحدود والجدول','Grid3X3')}${line('identity','هوية المدرسة','Stamp')}${line('customStyle','الإحصائيات والتواقيع','Signature')}${line('copyStyle','نسخ التصميم','PaintRoller',l.id)}</div>`:`<div class="column">${line('customStyle','أعلى الورقة وأسفلها','PanelsTopLeft')}${line('exam','بيانات الامتحان','FolderOpen')}${line('elements','عناصر الورقة','MousePointerClick')}${line('identity','الشعار والختم','Stamp')}</div>`}</div>`
}
function dataTable(l){
 let ids=range(l.widths.length);ids.splice(l.name,1);ids.unshift(l.name)
 return `<div class="sheetTable"><table><thead><tr>${ids.map(x=>{const c=l.heads.filter(c=>x>=c.x&&x<c.x+c.span).sort((a,b)=>a.y-b.y);return `<th class="${x===l.name?'frozen':x?'':'sn'}">${esc(c.map(c=>c.label).filter(Boolean).join(' · '))}</th>`}).join('')}</tr></thead><tbody>${range(lengthOf(l)).map(r=>'<tr>'+ids.map(x=>`<td class="${x===l.name?'frozen':x?'':'sn'}">${x===0?cellVal(l,r,x):`<input aria-label="الصف ${r+1} العمود ${x+1}" data-cell="${r}_${x}" value="${esc(cellVal(l,r,x))}" ${l.lock?'readonly':''}>`}</td>`).join('')+'</tr>').join('')}</tbody></table></div>`
}
function studio(){
 const {l,p}=shown(),n=pageList(activeBatch()).length
 const printbtn=B('print','طباعة','Printer','dark')+B('download','تحميل','Download','primary')
 return `<div class="editbar between"><div class="row grow">${I('library','ArrowRight','المكتبة','all','extra')}<div class="edname"><h2 class="cut">${all?'جميع قوائم الصف '+grades[l.g]:esc(l.title)}</h2><div class="sm cut">${grades[l.g]} الابتدائي · ${all?esc(l.title):sheetUnits(people(l).filter(p=>p.n.trim()).length,'student')}${l.lock?' · مقفلة':''}</div></div></div>
 <div class="row">${I('undo','Undo2','تراجع','','extra',!versions.length)}${I('redo','Redo2','إعادة','','extra',!future.length)}<span class="sep extra"></span>${I('focus',focusMode?'Minimize':'Maximize','وضع التركيز')}${I('editToggle','PenLine','تفعيل التحرير المباشر','',editing&&!all&&!l.lock?'on':'',all||l.lock)}${printbtn}</div></div>
 <div class="mobilebar">${tool('panel','SlidersHorizontal','القائمة','p') .replace('class="tool','class="onlyphone tool')}${tool('selectList','Files',all?'جميع القوائم':'تبديل القائمة')}${tool('page','Palette','الأنماط','designs')}${tool('customStyle','SlidersHorizontal','الأساليب')}${tool('elements','PanelTop','الترويسة')}${tool('addRow','Rows3','إضافة صف')}${tool('addCol','Columns3','إضافة عمود')}${tool('range','TextSelect','تحديد متعدد','',rangeMode)}${tool('undo','Undo2','تراجع')}</div>
 <div class="studio">
 <aside class="lot studioSide" id="sideR">${rightPanel(l)}</aside>
 <section class="lot" style="overflow:hidden">
 ${brush||rangeMode?'<div class="between notice"><span>'+(brush?'اضغط على أي خلية لنسخ التنسيق':'حدّد أول وآخر خلية')+'</span>'+B(brush?'brushOff':'range','إنهاء','X','small')+'</div>':''}<div class="canvasbar between">${split('view',[['paper','الورقة','FileText'],...(!all?[['table','الجدول','Table2']]:[])],tableView?'table':'paper')}
 <div class="row">${tableView?'':I('zoom','ZoomOut','تصغير','-')+`<button class="mini" ${act('zoom','0')}>${num(Math.round(zoom*100))}٪</button>`+I('zoom','ZoomIn','تكبير','+')}<span class="sep hideNarrow"></span>${I('history','History','سجل التعديلات','','hideNarrow')}${I('checkup','ListChecks','التدقيق')}</div></div>
 ${tableView?dataTable(l):`<div class="board"><div class="actual" style="width:${zoom*100}%">${sheet(l,p,l.style,true)}</div></div>`}
 <div class="canvasfoot between"><span class="sm">${S.paper} · ${num(l.capacity)} صفًا في الورقة</span><div class="row">${I('pg','ChevronRight','السابقة','-1','',!pg||tableView)}<span>${num(pg+1)} من ${num(n)}</span>${I('pg','ChevronLeft','التالية','1','',pg+1>=n||tableView)}</div></div>
 </section>
 <aside class="lot studioSide leftside" id="sideL">${designPanel(l,p)}</aside></div>
 <div class="quiet">${all?'تشمل المعاينة المواد والقوائم العامة':tableView?'تُحفظ التعديلات عند مغادرة الخلية':rangeMode?'حدّد أول خلية وآخر خلية ثم اضغط على «تنسيق التحديد»':brush?'انقر على الخلايا لتطبيق التنسيق':'انقر على أي عنصر لتعديله، واسحب حدود الخلايا لتغيير مقاسها.'}  ${brush?B('brushOff','إنهاء الفرشاة','X','small'):''}</div>`
}
function listPicker(){
 const l=cur()
 choose('المادة أو القائمة','Files',[['*','جميع القوائم','Files',num(live(l.g).length)+' قوائم للصف '+grades[l.g]],...live(l.g).map(x=>[x.id,x.title,iconOf(x),x.general?'القوائم العامة':'قوائم المواد'])],all?'*':l.id,v=>{if(v==='*'){all=true;tableView=false;pg=0;resetSelection();render()}else openDoc(v)})
}
function refreshSheet(){const {l,p}=shown();if($('.actual'))$('.actual').innerHTML=sheet(l,p,l.style,true)}
Object.assign(actions,{side:v=>{side=v;render()},chooseGalleryList:()=>choose('اختر القائمة','Files',live().map(l=>[l.id,title(l),iconOf(l)]),S.active,id=>{S.active=id;save();render()}),galleryCat:k=>{galleryCat=k;render()},compare:k=>{compare=compare.includes(k)?compare.filter(x=>x!==k):[...compare.slice(-1),k];$$('[data-do="compare"]').forEach(el=>{el.classList.toggle('on',compare.includes(el.dataset.v));el.querySelector('.tick')?.remove();if(compare.includes(el.dataset.v))el.insertAdjacentHTML('beforeend','<span class="tick">'+icon('Check')+'</span>')});$('#comparebar').innerHTML=compareTools()},clearCompare:()=>{compare=[];render()},showCompare:()=>big(compare),zoomDesign:k=>{if($$('.zoomCompare').length===1)actions.zoomBoth();else big([k])},zoomBoth:()=>$$('.zoomCompare').forEach(e=>{e.classList.toggle('zoomed');e.firstElementChild.style.width=e.classList.contains('zoomed')?'1200px':'100%'}),peek:k=>big([k]),applyStyle:k=>{const l=present();if(!allow(l))return;closeModal();change('اعتماد تصميم',()=>l.style=themeFor(k,l),false);compare=[];openDoc(l.id);msg('تم اعتماد التصميم',true)},customStyle,selectGrade:()=>choose('اختر الصف','GraduationCap',gradeItems(),cur().g,g=>{if(!live(g).length)return lib('all',g);openDoc((live(g).find(x=>x.title===cur().title)||live(g)[0]).id)}),selectList:listPicker,focus:()=>{focusMode=!focusMode;render();scrollTo(0,0)},editToggle:()=>{editing=!editing;resetSelection();render();msg(editing?'اضغط على عنصر في الورقة لتحريره':'وضع المعاينة')},view:v=>{tableView=v==='table';resetSelection();render()},panel:()=>modal('أدوات القائمة','SlidersHorizontal',rightPanel(present())),zoom:k=>{zoom=k==='0'?1:cap(zoom+(k==='+'?.25:-.25),.5,4);render()},pg:v=>{pg+=+v;resetSelection();render();if($('.board'))$('.board').scrollTop=0},equal:()=>{const l=present();if(allow(l)){closeModal();change('توزيع الأعمدة',()=>l.widths.fill(1));msg('وُزّعت الأعمدة بالتساوي',true)}}})



function editReady(){if(all){msg('اختر قائمة واحدة أولًا');return false}return allow()}
function coords(){const {l,p}=shown();return geometry(l,p).rows.flatMap(x=>x.cells)}
function selected(){return coords().filter(c=>selection?.keys.includes(c.key))}
function bounds(cells){return {x:Math.min(...cells.map(c=>c.x)),y:Math.min(...cells.map(c=>c.y)),endX:Math.max(...cells.map(c=>c.x+c.span)),endY:Math.max(...cells.map(c=>c.y+c.rs))}}
function hit(k,multi=false){
 const l=present();if(!editReady())return
 if(k[0]==='@'){if(rangeMode)return msg('اختر خلايا الجدول فقط');selection={keys:[k]};refreshSheet();return itemEditor(k.slice(1))}
 if(brush){change('فرشاة التنسيق',()=>l.style.cells[k]=clone(brush),false);refreshSheet();msg('نُسخ التنسيق. اختر خلية أخرى أو أنهِ الفرشاة.');return}
 if((multi||rangeMode)&&selection?.keys.length){
 const cells=coords(),first=cells.find(x=>x.key===selection.keys[0]),next=cells.find(x=>x.key===k)
 if(first&&next&&(first.r<0)===(next.r<0)){
 const {x,y,endX,endY}=bounds([first,next])
 selection={keys:cells.filter(c=>c.x<endX&&c.x+c.span>x&&c.y<endY&&c.y+c.rs>y).map(c=>c.key)}
 refreshSheet();rangeMode=false;return cellEditor()
 }}
 selection={keys:[k]};refreshSheet()
 if(multi||rangeMode){rangeMode=true;msg('اختر الخلية الأخيرة في النطاق');return}
 cellEditor()
}
const formatFields=(c,bg=true)=>`<div class="g2">${select('font','الخط',fonts,c.font||'Cairo')}${N('size','حجم الخط',c.size||13,6,42,.5)}${field('fg','النص',c.fg||'#193939','color')}${bg?field('bg','الخلفية',c.bg||'#ffffff','color'):''}${select('dir','الاتجاه',['أفقي','عمودي'],+!!c.dir)}${bg?select('align','المحاذاة',{middle:'وسط',right:'يمين',left:'يسار'},c.align||'middle'):''}${check('bold','خط عريض',c.bold??true)}</div>`
const fieldsStyle=f=>({font:f.font,size:+f.size,fg:f.fg,...(f.bg?{bg:f.bg,align:f.align}:{}),dir:+f.dir,bold:!!f.bold})
function cellEditor(){
 const cells=selected(),l=present(),c=cells[0];if(!c)return msg('حدّد خلية أولًا')
 const one=cells.length===1,h=c.r<0,merged=c.span>1||c.rs>1
 const label=h?'رأس العمود':c.x===l.name?'اسم التلميذ':c.x===0?'التسلسل':'محتوى الخلية'
 const shared=!h&&(c.x===l.name||c.x===codeColumn(l))
 modal(one?label:'تنسيق '+num(cells.length)+' خلايا','Grid2X2',`<div class="column">${one&&(h||c.x>0)?field('value',label,c.label,'text','maxlength="180" autocomplete="off"'):''}
 ${shared?note('يُحدّث هذا الحقل في جميع قوائم الصف مع بقاء الدرجات في مكانها.'):''}
 <div class="tools">${one?tool('rangeFrom','TextSelect','تحديد نطاق'):tool('merge','Merge','دمج الخلايا')}${one&&merged?tool('unmerge','Split','فك الدمج'):''}${one&&c.span===1&&c.x>l.name?tool('splitCol','Columns2','تقسيم العمود'):''}${tool('brush','PaintRoller','فرشاة التنسيق')}${tool('clearFormat','Eraser','مسح التنسيق')}</div>
 ${!h?select('scope','تطبيق التنسيق على',{cell:'الخلايا المحددة',row:'الصف كاملًا',col:'العمود كاملًا'},'cell'):''}${formatFields(c)}
 ${one?`<div class="g2">${N('width','عرض العمود',Math.round(geometry(l).widths[c.x]),5,730)}${!h?N('height','ارتفاع الصف',Math.round(geometry(l,shown().p).hs[c.y]),3,800):''}</div>`:''}
 ${h?B('addCol','إدراج عمود','Plus'):''}</div>`,ok('تطبيق'),'',f=>{
 const st=fieldsStyle(f),changed=Object.keys(st).some(k=>(k==='dir'?!!st[k]!==!!c[k]:st[k]!==c[k]));closeModal()
 change('تحرير '+label,()=>{
 if(f.value!=null&&f.value!==c.label){if(h)l.heads[+c.key.slice(1)].label=f.value;else setVal(l,c.r,c.x,f.value)}
 if(changed||!one||f.scope==='row'||f.scope==='col'){
 const s=l.style
 for(const j of cells){
 if(f.scope==='row'){s.row[j.r]=st;for(const k in s.cells)if(k.startsWith(j.r+'_'))delete s.cells[k]}
 else if(f.scope==='col'){s.col[j.x]=st;for(const k in s.cells)if(k.endsWith('_'+j.x))delete s.cells[k]}
 else s.cells[j.key]=st
 }}
 const gm=geometry(l,shown().p)
 if(one&&+f.width!==Math.round(gm.widths[c.x]))resizeSingle(l.widths,c.x,+f.width,730)
 if(f.height&&+f.height!==Math.round(gm.hs[c.y])){
 const p=shown().p,hs=gm.hs.slice(l.h);resizeSingle(hs,c.y-l.h,+f.height,sum(hs));hs.forEach((v,i)=>l.heights[p*l.capacity+i]=v/(sum(hs)/hs.length))
 }
 },false);resetSelection();render();msg('طُبّق التعديل',true)
 })
 $('.modal [name=value]')?.select()
}
function resizeSingle(values,k,v,total){if(values.length<2)return;const f=cap(v,1,total*.85)/total;values[k]=(sum(values)-values[k])*f/(1-f)}
function mergeCells(){
 const cells=selected(),l=present(),c=cells[0],b=bounds(cells)
 if(cells.length<2)return msg('حدّد خليتين متجاورتين أو أكثر')
 if((b.endX-b.x)*(b.endY-b.y)!==sum(cells.map(x=>x.span*x.rs)))return msg('أكمل التحديد ليكون مستطيلًا')
 if(c.r>=0&&cells.some(x=>x.span>1||x.rs>1))return msg('فك دمج الخلايا أولًا')
 const merge=label=>{
 closeModal();change('دمج الخلايا',()=>{
 if(c.r<0){
 const indices=cells.map(x=>+x.key.slice(1)),parts=l.heads.filter((x,i)=>indices.includes(i))
 l.heads=l.heads.filter((x,i)=>!indices.includes(i));l.heads.push({x:b.x,y:b.y,span:b.endX-b.x,rs:b.endY-b.y,label,dir:0,parts});clearHeadingStyles(l)
 }else l.merges.push({x:b.x,r:c.r,span:b.endX-b.x,rs:b.endY-b.y})
 resetSelection()
 });msg('دُمجت الخلايا',true)}
 if(c.r<0)quick('دمج عناوين الأعمدة',cells.map(c=>c.label).join(' '),merge,'العنوان الموحّد')
 else ask('دمج الخلايا','سيظهر محتوى الخلية الأولى وتُحفظ بقية القيم عند فك الدمج.',merge,'دمج','Merge')
}
function clearHeadingStyles(l){for(const k in l.style.cells)if(k[0]==='h')delete l.style.cells[k]}
function unmerge(){
 const c=selected()[0],l=present()
 closeModal();change('فك الدمج',()=>{
 if(c.r<0){const old=l.heads.splice(+c.key.slice(1),1)[0];if(old.parts)l.heads.push(...old.parts)
 else for(let j=0;j<c.rs;j++)for(let i=0;i<c.span;i++)l.heads.push({x:c.x+i,y:c.y+j,span:1,rs:1,label:i||j?'':c.label,dir:0})
 clearHeadingStyles(l)
 }else l.merges=l.merges.filter(m=>m.x!==c.x||m.r!==c.r)
 resetSelection()
 })
}
function shiftCols(l,pos){
 if(l.code>=pos)l.code++
 if(l.name>=pos)l.name++
 l.widths.splice(pos,0,1.2)
 for(const c of l.heads){if(c.x>=pos)c.x++;else if(c.x+c.span>pos)c.span++;delete c.parts}
 for(const m of l.merges){if(m.x>=pos)m.x++;else if(m.x+m.span>pos)m.span++}
 for(const d of [...Object.values(l.values),l.style.col])for(const k of Object.keys(d).map(Number).sort((a,b)=>b-a))if(k>=pos){d[k+1]=d[k];delete d[k]}
 l.style.cells=Object.fromEntries(Object.entries(l.style.cells).map(([k,v])=>{const [r,c]=k.split('_');return [c!=null&&+c>=pos?r+'_'+(+c+1):k,v]}))
}
function splitCol(){
 const c=selected()[0],l=present(),parent=l.heads.find(h=>h.x===c.x&&h.span===1&&h.y+h.rs===l.h)
 if(!parent)return msg('اختر عنوان العمود السفلي المفرد أولًا')
 if(l.widths.length>=30||l.h>=7)return msg('وصلت إلى الحد المناسب للورقة')
 modal('تقسيم عمود بعنوان واحد','Split',`<div class="column">${field('title','العنوان الجامع',parent.label||'الدرجة','text','required')}<div class="g2">${field('one','العمود الأول','رقمًا','text','required')}${field('two','العمود الثاني','كتابةً','text','required')}</div>${note('تُحفظ القيم السابقة في العمود الأول.')}</div>`,ok('تقسيم'),'',f=>{
 closeModal();change('تقسيم عمود',()=>{
 const pos=c.x+1,anc=l.heads.filter(h=>h!==parent&&h.x<=c.x&&h.x+h.span===pos&&h.y<parent.y)
 shiftCols(l,pos);anc.forEach(h=>h.span++)
 l.widths[c.x]/=2;l.widths[pos]=l.widths[c.x]
 parent.span=2;parent.label=f.title;parent.dir=0
 if(parent.rs===1){for(const h of l.heads)if(h!==parent&&h.y+h.rs===l.h)h.rs++;l.h++}
 else parent.rs--
 l.heads.push(...[f.one,f.two].map((label,i)=>({label,y:l.h-1,x:c.x+i,span:1,rs:1,dir:0})));resetSelection()
 });msg('أُضيف العمودان تحت عنوان واحد',true)
 })
}


function addCol(){
 if(!editReady())return
 const l=present(),places=range(l.widths.length).map(x=>x+1).filter(x=>x>l.name&&!l.heads.some(h=>h.x<x&&h.x+h.span>x))
 if(l.widths.length>=40)return msg('بلغت الحد الأقصى للأعمدة')
 modal('إضافة عمود','Columns3',`<div class="column">${field('label','عنوان العمود','','text','required maxlength="60"')}${select('pos','مكان العمود',places.map(i=>[i,'بعد '+(l.heads.filter(h=>h.x+h.span===i).at(-1)?.label||num(i))]),l.widths.length)}${N('width','العرض',65,15,400)}${check('vert','عنوان عمودي')}</div>`,ok('إضافة العمود'),'',f=>{
 closeModal();change('إضافة عمود',()=>{shiftCols(l,+f.pos);resizeSingle(l.widths,+f.pos,+f.width,730);l.heads.push({label:f.label,x:+f.pos,y:0,span:1,rs:l.h,dir:+!!f.vert});resetSelection()});msg('أُضيف العمود',true)
 })
}
function addRow(){
 if(!editReady())return
 const l=present()
 modal('إضافة صفوف','Rows3',`<div class="column">${N('n','عدد الصفوف المراد إضافتها',1,1,300)}${select('mode','توزيع الصفوف',{keep:'متابعة التسلسل في أوراق مماثلة',fit:'زيادة الصفوف في كل ورقة'},'keep')}${note('تحتوي الورقة على '+num(l.capacity)+' صفًا. مع متابعة التسلسل ستبقى أبعاد الحقول ثابتة.')}</div>`,ok('إضافة الصفوف','Plus'),'',f=>{
 if(+f.n+lengthOf(l)>600)return msg('الحد الأقصى ٦٠٠ صف')
 if(f.mode==='fit'&&l.capacity+ +f.n>55)return msg('الحد الأقصى ٥٥ صفًا في الورقة')
 closeModal();change('إضافة صفوف',()=>{l.count=lengthOf(l)+ +f.n;if(f.mode==='fit'){l.capacity+=+f.n;l.merges=[]}pg=sheets(l)-1;resetSelection()});msg('أضيفت الصفوف · '+num(sheets(l))+' ورقة',true)
 })
}
function itemEditor(k){
 const l=present(),s=l.style,u=s.items[k]||{},img=['logo','stamp','sign'].includes(k),name=itemLabels[k]||'الإحصائيات',value=metadata(l)[k]??statNames[+k.slice(4)]+' / .......'
 modal('تحرير '+name,img?'Image':'PenLine',`<div class="column">${img?B('identity','اختيار صورة من هوية المدرسة','ImagePlus'):k==='pageNo'?'':field('label','النص المعروض في هذه القائمة',value)}
 <div class="g2">${N('x','الإزاحة الأفقية',u.x||0,-790,790)}${N('y','الإزاحة الرأسية',u.y||0,-1120,1120)}${N('scale','الحجم ٪',u.scale||100,20,350)}${check('hide','إخفاء العنصر',u.hidden)}</div>
 ${img?'':formatFields({size:u.size||15,font:s.titleFont,fg:THEMES[s.theme].ink,...u},false)}
 ${note('يمكنك سحب هذا العنصر مباشرة داخل الورقة لتحريكه.')}</div>`,ok('تطبيق')+B('resetItem','استعادة','RotateCcw','small',k),'',f=>{
 closeModal();change('تحرير '+name,()=>{s.items[k]={...u,x:+f.x,y:+f.y,scale:+f.scale,hidden:!!f.hide,...(img?{}:Object.fromEntries(Object.entries(fieldsStyle(f)).filter(([key,v])=>v!==({size:15,font:s.titleFont,fg:THEMES[s.theme].ink,bold:true,dir:0,...u})[key])))};if(f.label!=null&&f.label!==value)(l.labels??={})[k]=f.label;resetSelection()});msg('تم تحديث العنصر',true)
 })
}
Object.assign(actions,{addCol,addRow,splitCol,selected:cellEditor,merge:mergeCells,unmerge,range:()=>{if(!editReady())return;closeModal();rangeMode=!rangeMode;editing=true;tableView=false;selection=null;brush=null;render();if(rangeMode)msg('انقر على أول خلية ثم آخر خلية')},rangeFrom:()=>{closeModal();rangeMode=true;render();msg('اختر آخر خلية في النطاق')},brush:()=>{brush=fieldsStyle(Object.fromEntries(new FormData($('.modal'))));selection=null;closeModal();render();msg('اضغط على أي خلية لنسخ التنسيق إليها')},brushOff:()=>{brush=null;render()},clearFormat:()=>{const s=present().style;closeModal();change('مسح التنسيق',()=>{for(const c of selected()){delete s.cells[c.key];if(c.r>=0){delete s.col[c.x];delete s.row[c.r]}}resetSelection()});render()},elements:()=>{if(editReady())choose('عناصر الورقة','MousePointerClick',Object.entries(itemLabels).map(([k,v])=>[k,v,'Move',present().style.items[k]?.hidden?'مخفي':'']),'',itemEditor)},resetItem:k=>{const l=present();closeModal();change('استعادة عنصر',()=>{delete l.style.items[k];if(l.labels)delete l.labels[k];resetSelection()});render()}})



function listSettings(){
 const l=present();if(!editReady())return
 modal('إعدادات القائمة','Settings2',`<div class="column">${l.ownRoster?note('تحتفظ هذه القائمة بأسماء مستقلة لاختلافها عن سجل الصف وقت الترقية. عدّلها من جدول القائمة.') : ''}${field('title','اسم القائمة',l.title,'text','required')}<div class="g2">${N('count','صفوف القائمة',l.count,1,10000)}${N('capacity','صفوف الورقة الواحدة',l.capacity,1,55)}${field('section','الشعبة (اختيارية)',l.section)}${field('date','التاريخ',l.date)}${N('copies','نسخ الطباعة',l.copies,1,50)}${select('general','نوع القائمة',['مادة','قائمة عامة'],+l.general)}</div>${note('إذا زاد عدد الأسماء على السعة، ستُضاف ورقة مماثلة تلقائيًا. تغيير السعة يفك دمج خلايا البيانات ويحفظ محتواها.')}${B('elements','تحريك عناصر الورقة','Move')}</div>`,ok(),'',f=>{
 closeModal();change('إعدادات القائمة',()=>{if(l.capacity!==+f.capacity){l.merges=[];l.heights={}}Object.assign(l,{title:f.title,section:f.section,date:f.date,count:+f.count,capacity:+f.capacity,copies:+f.copies,general:!!+f.general});pg=0;resetSelection()});msg('حُفظت إعدادات القائمة',true)
 })
}
function newList(){
 const g=page==='home'?homeGrade():page==='library'&&libGrade!=='*'?+libGrade:cur().g
 modal('إضافة قائمة','FilePenLine',`<div class="column">${field('title','اسم القائمة','','text','required maxlength="60"')}<div class="g2">${select('g','الصف',grades,g)}${select('pos','مكان القائمة',['في البداية','بعد القائمة الحالية','في النهاية'],2)}${N('count','إجمالي الصفوف',29,1,600)}${N('cap','صفوف الورقة',29,5,55)}${field('section','الشعبة (اختيارية)','أ')}${select('general','الفئة',['قائمة مادة','قائمة عامة'],0)}</div>
 ${select('base','تخطيط الجدول',[['new','أعمدة مخصّصة'],...live().map(l=>[l.id,title(l)])],'new')}
 <div id="customCols" class="column">${N('cols','الأعمدة بعد التسلسل والقيد والاسم',3,1,24)}<div id="colinputs" class="g2"></div>${note('اضغط على أي عنوان بعد الإنشاء لتقسيمه أو دمجه أو تعديل عرضه.')}</div>
 ${select('theme','التصميم',THEMES.map(t=>t.name),cur().style.theme)}</div>`,ok('إنشاء القائمة','Plus'),'',f=>{
 const l=fresh(SEED[3]),base=get(f.base);l.section=''
 if(base){Object.assign(l,{heads:clone(base.heads),widths:[...base.widths],name:base.name,code:codeColumn(base),h:base.h,en:base.en})}
 else{const cols=['ت','رقم القيد','اسم التلميذ',...range(+f.cols).map(i=>f['c'+i])];l.h=1;l.heads=cols.map((label,x)=>({x,y:0,label,rs:1,span:1,dir:0}));l.widths=[.7,1.5,4.5,...range(+f.cols).map(i=>+f['w'+i])]}
 const group=live(+f.g),after=group.indexOf(cur())+1
 Object.assign(l,{title:f.title,id:uid(),custom:true,g:+f.g,general:!!+f.general,count:+f.count,capacity:+f.cap,section:f.section,style:styleOf(+f.theme),order:0})
 if(S.school.branded)Object.assign(l.style,{color:S.school.color,titleFont:S.school.font,headFont:S.school.font,nameFont:S.school.font});group.splice(+f.pos===0?0:+f.pos===1&&after?after:group.length,0,l)
 closeModal();change('إضافة قائمة',()=>{group.forEach((a,i)=>a.order=i*10);S.lists.push(l)},false);openDoc(l.id)
 })
 const form=$('.modal'),sync=()=>{const a=new FormData(form);$('#colinputs').innerHTML=range(cap(Math.floor(a.get('cols')),1,24)).map(i=>field('c'+i,'عنوان '+num(i+1),a.get('c'+i)??(['الدرجة','التقدير','الملاحظات'][i]||''),'text','required maxlength="60"')+N('w'+i,'العرض النسبي',a.get('w'+i)||2,.5,12,.5)).join('')}
 sync();form.elements.cols.oninput=sync;form.elements.base.onchange=()=>{const h=form.elements.base.value!=='new';$('#customCols').hidden=h;$('#customCols').querySelectorAll('input').forEach(x=>x.disabled=h)}
}
function currentGrade(){
 if(page==='home')return homeGrade()
 if(page==='library'&&libGrade!=='*')return +libGrade
 if(page==='students')return sg
 if(page==='seating')return seatFocus
 return +present().g
}
function staffForm(){
 // Each grade keeps its own draft until the dialog is saved.
 const subjects=grades.map((_,g)=>S.lists.filter(l=>+l.g===g&&!l.general&&l.status==='live'))
 const original=subjects.map((lists,g)=>({advisor:S.advisors[g]||'',fallback:'',teachers:lists.map(l=>l.teacher||'')}))
 const draft=clone(original)
 let g=currentGrade()
 function readGrade(){
  const form=$('.staffModal')
  if(!form)return
  draft[g].advisor=form.elements.advisor.value
  draft[g].fallback=form.elements.fallback.value
  subjects[g].forEach((l,i)=>{if(!l.lock)draft[g].teachers[i]=form.elements['t'+i].value})
 }
 function show(){
  const d=draft[g]
  modal('المعلمون ومرشد الصف','UsersRound',`<div class="column">
   <div class="staffGrades">${grades.map((name,k)=>`<button type="button" aria-pressed="${g===k}" ${act('teacherGrade',k)}>الصف ${name}</button>`).join('')}</div>
   ${field('advisor','مرشد الصف '+grades[g],d.advisor)}
   ${field('fallback','معلم المواد التي تُترك فارغة',d.fallback)}
   <div class="g2">${subjects[g].map((l,i)=>field('t'+i,l.title+(l.lock?' · مقفلة':''),d.teachers[i],'text',l.lock?'disabled':'')).join('')}</div>
   ${note('يظهر المرشد في القائمة العامة، ومعلم كل مادة في قائمتها. يمكنك التنقّل بين الصفوف قبل حفظ التعديلات.')}
  </div>`,ok('حفظ التعديلات'),'staffModal',()=>{
   readGrade()
   closeModal()
   const changed=change('بيانات المعلمين والمرشدين',()=>{
    draft.forEach((item,k)=>{
     if(item.advisor!==original[k].advisor)S.advisors[k]=item.advisor.trim()
     subjects[k].forEach((l,i)=>{
      const teacher=item.teachers[i].trim()||item.fallback.trim()
      if(l.lock||teacher===original[k].teachers[i])return
      l.teacher=teacher
      if(l.labels)delete l.labels.teacher
     })
    })
   })
   msg(changed?'حُفظت تعديلات الصفوف':'لا توجد تعديلات جديدة',changed)
  })
 }
 actions.teacherGrade=k=>{readGrade();g=+k;show()}
 show()
}
