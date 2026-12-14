'use strict';
// Seating uses roster positions and follows the same remapping as pupil grades.
let seatFocus=0,seatBack='students',seatZoom=false,seatDraft=null
const seatIndexes=g=>range(S.roster[g].length).filter(i=>S.roster[g][i].n.trim())
function seatConfig(){
 const cfg=S.seating||{}
 const picks=grades.map((_,g)=>{
  const val=cfg.picks?.[g]
  if(val==='all')return val
  if(!Array.isArray(val))return null
  const set=new Set(val)
  return seatIndexes(g).filter(i=>set.has(i))
 })
 if(picks.every(x=>x===null))picks[seatFocus]='all'
 const valid=n=>Number.isSafeInteger(n)&&n>0&&n<=999999?n:0
 const sheets={}
 for(const key of ['mix',...grades.map((_,k)=>'class'+k)]){
  const rows=cfg.sheets?.[key]
  if(Array.isArray(rows))sheets[key]=rows.map(x=>({size:valid(x?.size),sector:valid(x?.sector)}))
 }
 return {sheets,sheetSize:valid(cfg.sheetSize),sector:Number.isInteger(cfg.sector)&&cfg.sector>0&&cfg.sector<100000?cfg.sector:1,
  orientation:cfg.orientation==='landscape'?'landscape':'portrait',allow:cfg.allow===true,cols:[2,3,4].includes(cfg.cols)?cfg.cols:3,per:cfg.per===2?2:1,mode:cfg.mode==='mix'?'mix':'solo',picks}
}
function seatGroups(cfg){
 return cfg.picks.map((pick,g)=>({g,ids:pick==='all'?seatIndexes(g):pick||[]})).filter(group=>group.ids.length)
}
function seatExcess(groups){
 const total=sum(groups.map(t=>t.ids.length))
 const big=groups.slice().sort((a,b)=>b.ids.length-a.ids.length)[0]
 if(!big)return null
 const others=total-big.ids.length
 return big.ids.length>others+1?{g:big.g,n:big.ids.length-others-1,limit:others+1}:null
}
function seatOrder(groups){
 const queues=groups.map(({g,ids})=>({g,ids,i:0}))
 const order=[]
 let left=sum(queues.map(q=>q.ids.length)),prev=-1,number=0
 // Use the largest available class first; never silently skip an excess pupil.
 while(left){
  let next=null
  for(const q of queues){
   if(q.g===prev||q.i===q.ids.length)continue
   if(!next||q.ids.length-q.i>next.ids.length-next.i)next=q
  }
  if(!next){order.push(null);prev=-1;continue}
  order.push({g:next.g,i:next.ids[next.i++],number:++number})
  prev=next.g
  left--
 }
 return order
}
function sheetUnits(n,kind){
 const forms={
  page:['ورقة واحدة','ورقتان','أوراق','ورقة'],
  student:['تلميذ واحد','تلميذان','تلاميذ','تلميذًا'],
  desk:['رحلة واحدة','رحلتان','رحلات','رحلة']
 }[kind]
 if(n===1||n===2)return forms[n-1]
 return num(n)+' '+forms[n%100>=3&&n%100<=10?2:3]
}
// A page quota counts students, never placeholders or desks. Keep per-class
// settings separate from the mixed seating plan, even if the roster changes.
function normalQuota(cfg,n){
 if(cfg.per===2&&!cfg.allow&&n%2)return Math.max(2,n-1)
 return n
}
function autoQuota(cfg){
 return cfg.cols*(cfg.orientation==='landscape'?(cfg.per===2?6:7):12)
}
function seatMaps(cfg){
 const groups=seatGroups(cfg)
 if(!groups.length||cfg.mode==='mix'&&groups.length<2||!cfg.allow&&seatIssue(cfg,groups))return []
 const mixed=cfg.mode==='mix',batches=mixed?[groups]:groups.map(x=>[x])
 let ordinal=0,gridRows=1
 const maps=batches.map(batch=>{
  const key=mixed?'mix':'class'+batch[0].g
  const order=mixed?seatOrder(batch).filter(Boolean):batch[0].ids.map((i,k)=>({g:batch[0].g,i,number:k+1}))
  const settings=cfg.sheets?.[key]||{}
  const pages=[]
  let start=0,count=0
  while(start<order.length){
   const idx=pages.length
   const quota=normalQuota(cfg,settings[idx]?.size||cfg.sheetSize||autoQuota(cfg))
   const part=order.slice(start,start+quota)
   const desks=[]
   let prev=null
   for(const pupil of part){
    if(cfg.per===1){
     if(mixed&&pupil.g===prev)desks.push({index:count++,places:[null]})
     desks.push({index:count++,places:[pupil]})
    }else{
     const last=desks[desks.length-1]
     if(last&&!last.places[1]&&(!mixed||last.places[0].g!==pupil.g))last.places[1]=pupil
     else desks.push({index:count++,places:[pupil,null]})
    }
    prev=pupil.g
   }
   const sector=settings[idx]?.sector||cfg.sector+ordinal
   pages.push({desks,ordinal,sector,start,qty:part.length})
   gridRows=Math.max(gridRows,Math.ceil(desks.length/cfg.cols))
   start+=part.length
   ordinal++
  }
  return {key,pages,groups:batch,total:order.length,count,empty:count*cfg.per-order.length}
 })
 // All sheets, including the remainder and all grades, use one physical grid.
 for(const m of maps){m.gridRows=gridRows;m.pageTotal=ordinal}
 return maps
}
function seatIssue(cfg,groups){
 const total=sum(groups.map(t=>t.ids.length)),mixed=cfg.mode==='mix'
 const e=mixed&&groups.length>=2?seatExcess(groups):null
 if(e){
  const limit=e.limit-(cfg.per===2?1:0),diff=e.n+(cfg.per===2?1:0)
  return {g:e.g,limit,spaces:diff,text:'للتناوب دون شواغر، قلّل عدد الصف '+grades[e.g]+' إلى '+num(limit)+' أو أضف '+num(diff)+' من تلاميذ الصفوف الأخرى.'}
 }
 if(cfg.per===2){
  const odd=groups.filter(t=>t.ids.length%2)
  if(mixed&&total%2)return {spaces:1,text:'عدد التلاميذ فردي. أضف تلميذًا أو ألغِ اختيار أحدهم ليجلس اثنان في كل رحلة.'}
  if(!mixed&&odd.length)return {spaces:odd.length,text:'يلزم عدد زوجي في كل صف عند اختيار تلميذين في الرحلة. عدّل العدد في الصف '+odd.map(t=>grades[t.g]).join('، ')+'.'}
 }
 return null
}
function vacancyToggle(cfg,action){
 return `<button type="button" class="vacancyToggle" role="switch" aria-checked="${cfg.allow}" ${act(action)}><span>السماح بمقاعد شاغرة</span><span class="vacancyKnob"></span></button>`
}
function seatWarning(cfg,groups,offer=false){
 const issue=seatIssue(cfg,groups)
 const spaces=cfg.allow?sum(seatMaps(cfg).map(m=>m.empty)):0
 if(cfg.allow?!spaces:!issue)return ''
 const text=cfg.allow?'عدد المقاعد الشاغرة في هذا التوزيع '+num(spaces)+'. لن يُستبعد أي تلميذ.':issue.text+' يمكنك أيضًا السماح بمقاعد شاغرة.'
 return `<div class="seatWarn" role="status">${icon('CircleAlert')}<span>${text}</span>
 ${offer&&!cfg.allow&&issue.limit?B('seatBalance','تقليل عدد الصف '+grades[issue.g]+' إلى '+num(issue.limit),'','small'):''}</div>`
}
function seatPaper(map,cfg){
 const landscape=cfg.orientation==='landscape'
 const rows=map.gridRows
 const density=Math.min(1,(landscape?7:12)/(rows*cfg.per))
 const renderChild=p=>{
  if(!p)return '<div class="seatBlank">شاغر</div>'
  const student=S.roster[p.g][p.i],h=hues[p.g]
  return `<div class="seatChild" data-grade="${p.g}" data-pupil="${p.i}" data-order="${p.number}" style="--pale:${h[0]};--ink:${h[1]}">
    <strong>${esc(student.n)}</strong>
    <span class="seatGrade">الصف ${grades[p.g]}</span>
    <div class="seatTag"><b>${num(p.number)}</b></div>
  </div>`
 }
 const desk=(d,reverse)=>`<div class="seatDesk" data-desk="${d.index+1}" aria-label="الرحلة ${num(d.index+1)}">
  <div class="deskPlaces">${(reverse?d.places.slice().reverse():d.places).map(renderChild).join('')}</div>
 </div>`
 const director=String(S.school.director||'').trim()
 const scope=cfg.mode==='mix'?'الصفوف المدمجة':'الصف '+grades[map.groups[0].g]+' الابتدائي'
 return map.pages.map(({desks,ordinal,qty,sector})=>{
  const count=desks.length
  const rowSize=(landscape?472:801)/(rows*density)
  const seatWidth=((landscape?1062:734)-(cfg.cols-1)*16)/cfg.cols-28
  const childH=rowSize/cfg.per,tight=childH<107,small=seatWidth<165
  const tag=Math.round(Math.min(32,seatWidth*.19,childH*.3))
  const nameSize=Math.floor(Math.min(23,childH*.18,seatWidth*.115))
  let offset=0
  const columns=range(cfg.cols).map(c=>{
   const len=Math.floor(count/cfg.cols)+(c<count%cfg.cols?1:0)
   const col=desks.slice(offset,offset+len)
   offset+=len
   if(c%2)col.reverse()
   return `<div class="classLane">
    <div class="laneTitle">العمود ${grades[c]} <span>${c%2?'↑':'↓'}</span></div>
    <div class="laneDesks">${col.map(d=>desk(d,c%2===1)).join('')}</div>
   </div>`
  }).join('')
  return `<section class="seatPaper ${landscape?'paperWide':'paperTall'} ${tight?'tightRows':''} ${small?'thinSeats':''}" dir="rtl"
    data-sheet="${ordinal+1}" style="--deskRows:${rows};--density:${density};--lanes:${cfg.cols};--seats:${cfg.per};--space:${Math.min(42,Math.floor(rowSize*.14))}px;--tag:${tag}px;--name:${Math.max(13,nameSize)}px;--max-desk:${Math.floor(rowSize*.88)}px">
    <div class="sectorBanner"><span>قطاع رقم <b>${num(sector)}</b></span></div>
    <div class="mapMeta"><b>${esc(S.school.name||'المدرسة')}</b><span>خارطة الجلوس · ${scope}</span><span>${esc(S.school.year||'')}</span></div>
    <div class="blackboard">السبورة</div>
    <div class="seatColumns">${columns}</div>
    <div class="paperBase">
     <div><b>${sheetUnits(qty,'student')} · ${sheetUnits(count,'desk')}</b>
      ${map.pageTotal>1?`<small>الورقة ${num(ordinal+1)} من ${num(map.pageTotal)}</small>`:''}</div>
     <div class="seatDirector"><span>مدير المدرسة</span><b>${director?esc(director):'................................'}</b></div>
    </div>
   </section>`
 }).join('')
}
// Fit long pupil names inside their own seat without cutting off other seats.
function fitSeatNames(root){
 const children=Array.from(root.querySelectorAll('.seatChild'))
 children.forEach(child=>child.querySelector('strong').style.removeProperty('font-size'))
 let pending=children
 for(let pass=0;pass<18&&pending.length;pass++){
  const changes=[]
  for(const child of pending){
   if(child.scrollHeight<=child.clientHeight+1)continue
   const name=child.querySelector('strong'),size=parseFloat(getComputedStyle(name).fontSize)
   if(size>8)changes.push({child,name,size})
  }
  changes.forEach(({name,size})=>name.style.fontSize=(size-1)+'px')
  pending=changes.map(x=>x.child)
 }
}
function sectorEditor(toPrint=false,one=false){
 const cfg=seatConfig()
 const paired=cfg.per===2&&!cfg.allow
 const numberOf=value=>{
  const text=latin(String(value).trim())
  return /^\d{1,6}$/.test(text)&&+text>0?+text:0
 }
 let defaultDirty=false
 modal('الأوراق والقطاعات','FilePenLine',`<div class="pageSetup">
  <div class="batchBox">
   <label for="baseCount">عدد التلاميذ في كل ورقة</label>
   <div class="row"><input id="baseCount" inputmode="numeric" autocomplete="off" maxlength="6" placeholder="تلقائي" value="${cfg.sheetSize?num(normalQuota(cfg,cfg.sheetSize)):''}">
    ${B('applyQuota','تطبيق على الكل','','dark')}${I('autoQuota','RotateCcw','عودة للتوزيع التلقائي')}</div>
   <small>يمكنك تعديل عدد كل ورقة ورقم قطاعها أدناه. ينتقل الباقي إلى الورقة التالية.</small>
  </div>
  <div class="pageReadout" aria-live="polite"></div>
  <div id="sheetGroups"></div>
  <div class="sheetFeedback" role="alert" hidden></div>
  ${field('director','اسم مدير المدرسة',S.school.director||'','text','maxlength="80" placeholder="يظهر أسفل كل ورقة"')}
 </div>`,ok(toPrint?'حفظ وطباعة':'حفظ التوزيع',toPrint?'Printer':'Check'),'pageSetupModal',f=>{
  if(defaultDirty&&!applyDefault())return
  if(!readInputs())return
  const maps=seatMaps(cfg)
  if(!maps.length)return
  for(const m of maps){
   // Do not resurrect old hidden overrides when a class grows later.
   if(cfg.sheets[m.key])cfg.sheets[m.key].length=m.pages.length
  }
  closeModal()
  change('توزيع الأوراق والقطاعات',()=>{S.seating=cfg;S.school.director=f.director.trim()})
  if(toPrint)printSeating(one,true)
 })
 const form=$('.pageSetupModal'),base=$('#baseCount'),grid=$('#sheetGroups'),warning=$('.sheetFeedback')
 function feedback(text){
  warning.hidden=!text
  warning.textContent=text
  form.querySelector('[type=submit]').disabled=!!text
 }
 function rule(n,quota){
  if(!n)return 'أدخل عددًا صحيحًا أكبر من صفر.'
  if(quota&&paired&&n%2)return 'اختر عددًا زوجيًا لكل ورقة، أو فعّل السماح بمقاعد شاغرة.'
  return ''
 }
 function sync(){
  const maps=seatMaps(cfg)
  const pages=maps[0]?.pageTotal||0
  $('.pageReadout').innerHTML=`<b>توزيع الأوراق</b><span>${sheetUnits(sum(maps.map(x=>x.total)),'student')} · ${sheetUnits(pages,'page')}</span>`
  if(!pages){feedback('عدّل اختيار التلاميذ أولًا لإنشاء خارطة قابلة للطباعة.');return}
  for(const m of maps){
   let box=grid.querySelector('[data-plan="'+m.key+'"]')
   if(!box){
    box=document.createElement('div')
    box.className='planGroup'
    box.dataset.plan=m.key
    box.innerHTML=(maps.length>1?`<div class="sheetGrade">الصف ${grades[m.groups[0].g]} · ${sheetUnits(m.total,'student')}</div>`:'')+'<div class="planRow planHead"><span>الورقة</span><span>عدد التلاميذ</span><span>رقم القطاع</span></div>'
    grid.append(box)
   }
   while(box.querySelectorAll('.pageFields').length>m.pages.length)box.lastElementChild.remove()
   m.pages.forEach((p,i)=>{
    let row=box.querySelector('[data-index="'+i+'"]')
    if(!row){
     row=document.createElement('div')
     row.className='planRow pageFields'
     row.dataset.index=i
     row.innerHTML=`<b></b><input data-unit="size" inputmode="numeric" autocomplete="off" maxlength="6" required><input data-unit="sector" inputmode="numeric" autocomplete="off" maxlength="6" required>`
     box.append(row)
    }
    const label='الورقة '+num(p.ordinal+1)
    row.querySelector('b').textContent=label
    for(const input of row.querySelectorAll('input')){
     const isQty=input.dataset.unit==='size'
     if(document.activeElement!==input)input.value=num(isQty?p.qty:p.sector)
     input.setAttribute('aria-label',(isQty?'عدد تلاميذ ':'رقم قطاع ')+label)
     input.name=isQty?'count_'+m.key+'_'+i:p.ordinal===0?'sector':'sector_'+m.key+'_'+i
     if(isQty)input.dataset.remaining=m.total-p.start
    }
   })
  }
 }
 function edit(input){
  const k=input.dataset.unit,box=input.closest('[data-plan]'),i=+input.closest('[data-index]').dataset.index
  const n=numberOf(input.value)
  const error=rule(n,k==='size')||(k==='size'&&n>+input.dataset.remaining?'المتبقي لهذه الورقة وما بعدها '+num(input.dataset.remaining)+' تلميذًا فقط.':'')
  input.setAttribute('aria-invalid',String(!!error))
  if(!error){
   const group=cfg.sheets[box.dataset.plan]??=[]
   const item=group[i]??={}
   item[k]=n
  }
  return error
 }
 function readInputs(){
  for(const input of grid.querySelectorAll('input')){
   if(input.getAttribute('aria-invalid')==='true'){
    const issue=edit(input)
    if(issue){feedback(issue);input.focus();return false}
   }
  }
  return true
 }
 function applyDefault(){
  const n=numberOf(base.value),issue=base.value.trim()?rule(n,true):''
  base.setAttribute('aria-invalid',String(!!issue))
  if(issue){feedback(issue);return false}
  cfg.sheetSize=n
  defaultDirty=false
  for(const map of seatMaps(cfg))for(const item of cfg.sheets[map.key]||[])if(item)delete item.size
  base.value=n?num(n):''
  grid.querySelectorAll('[data-unit=size]').forEach(input=>input.removeAttribute('aria-invalid'))
  feedback('')
  sync()
  return true
 }
 form.addEventListener('focusin',e=>{if(e.target.matches('input[inputmode=numeric]'))e.target.select()})
 base.oninput=()=>{
  defaultDirty=true
  const error=base.value.trim()?rule(numberOf(base.value),true):''
  base.setAttribute('aria-invalid',String(!!error))
  feedback(error)
 }
 base.onkeydown=e=>{if(e.key==='Enter'){e.preventDefault();applyDefault()}}
 actions.applyQuota=applyDefault
 actions.autoQuota=()=>{base.value='';applyDefault()}
 grid.oninput=e=>{
  const el=e.target
  if(!el.dataset.unit)return
  const error=edit(el)
  feedback(error)
  if(!error&&el.dataset.unit==='size')sync()
 }
 base.onchange=()=>{if(defaultDirty)applyDefault()}
 grid.onfocusout=e=>{
  if(e.target.dataset.unit&&numberOf(e.target.value))e.target.value=num(numberOf(e.target.value))
 }
 sync()
}
function seatTools(values,selected,action){
 return `<div class="seatSwitch">${values.map(([k,name])=>`<button type="button" ${act(action,k)} aria-pressed="${k===selected}">${name}</button>`).join('')}</div>`
}
function seatLegend(groups){
 return `<div class="seatLegend">${groups.map(({g,ids})=>`<span style="--ink:${hues[g][1]}">${grades[g]} · ${num(ids.length)}</span>`).join('')}</div>`
}
function seating(){
 const cfg=seatConfig(),groups=seatGroups(cfg),mixed=cfg.mode==='mix'
 const maps=seatMaps(cfg),map=maps.find(m=>m.groups.some(x=>x.g===seatFocus))||maps[0]
 if(map&&!mixed)seatFocus=map.groups[0].g
 const selected=sum(groups.map(x=>x.ids.length))
 return `<section class="view seatPage">
 <div class="seatHeading">${I('seatBack','ArrowRight','رجوع')}<h1>خارطة الجلوس</h1>${I('seatDetails','PenLine','إعداد الأوراق والقطاعات واسم المدير')}${B('seatPrint',!mixed&&maps.length>1?'طباعة الكل':'طباعة','Printer','dark','',map?'':'disabled')}</div>
 <div class="seatLayout">
 <div class="lot seatSetup">
 ${seatTools([['solo','كل صف بمفرده'],['mix','دمج الصفوف']],cfg.mode,'seatMode')}
 <div class="seatOptions">
 <div><b>عدد الأعمدة</b>${seatTools([[2,'٢'],[3,'٣'],[4,'٤']],cfg.cols,'seatCols')}</div>
 <div><b>في كل رحلة</b>${seatTools([[1,'تلميذ'],[2,'تلميذان']],cfg.per,'seatPer')}</div>
 </div>
 <div class="paperDirection"><b>اتجاه الورقة</b>${seatTools([['portrait','عمودي'],['landscape','أفقي']],cfg.orientation,'seatDirection')}</div>
 ${vacancyToggle(cfg,'seatVacancy')}
 <button class="choosePupils" type="button" ${act('seatPick')}>${icon('UsersRound')}<b>اختيار التلاميذ</b><span>${sheetUnits(selected,'student')}</span>${icon('ChevronLeft')}</button>
 ${map?`<button class="seatSheetLink" type="button" ${act('seatDetails')}>${icon('Files')}<b>الأوراق والقطاعات</b><small>${sheetUnits(map.pageTotal,'page')}</small>${icon('ChevronLeft')}</button>`:''}
 ${mixed?seatLegend(groups):groups.length>1?'<div class="seatTabs">'+groups.map(({g})=>`<button type="button" aria-pressed="${g===seatFocus}" ${act('seatFocus',g)}>الصف ${grades[g]}</button>`).join('')+'</div>':''}
 ${groups.length>=(mixed?2:1)?seatWarning(cfg,groups):''}
 ${map&&map.gridRows*cfg.per>(cfg.orientation==='landscape'?7:12)?note('لتكبير الخط، قلّل عدد التلاميذ في الورقة أو زد عدد الأعمدة.'):''}
 </div>
 <div class="seatOutput">
 ${!map?`<div class="lot empty">${icon('UsersRound')}${groups.length>=(mixed?2:1)?'عدّل التوزيع لعرض الخارطة':mixed?'اختر تلاميذ من صفين على الأقل':'اختر تلاميذ لإنشاء الخارطة'}${B('seatPick','اختيار التلاميذ','UsersRound','primary')}</div>`:`
 <div class="seatMapTitle"><div><h2>${mixed?'الصفوف المدمجة':'الصف '+grades[seatFocus]+' الابتدائي'}</h2>
 <div class="sm">${sheetUnits(map.total,'student')} · ${sheetUnits(map.count,'desk')}${map.empty?' · الشواغر '+num(map.empty):''}</div></div>
 <div class="row">${maps.length>1?I('seatPrintOne','Printer','طباعة هذا الصف'):''}${B('seatZoom',seatZoom?'عرض كامل':'تكبير',seatZoom?'Minimize2':'Maximize2','small')}</div></div>
 <div class="seatBoard">
 <div class="seatViewport" tabindex="0"><div class="seatCanvas">${seatPaper(map,cfg)}</div></div>
 <button class="editSector" type="button" ${act('seatDetails')}>${icon('PenLine')} تعديل أعداد التلاميذ والقطاعات واسم المدير</button>
 <div class="seatGuide">${icon('Info')} <span>يبدأ الترقيم من أعلى اليمين، ثم يصعد في العمود التالي. ${cfg.per===2?'كل بطاقتين داخل إطار واحد تمثّلان رحلة واحدة.':''}</span></div>
 </div>`}
 </div></div></section>`
}
let seatObserver
function sizeSeats(){
 seatObserver?.disconnect()
 const viewport=$('.seatViewport'),canvas=$('.seatCanvas')
 if(!viewport||!canvas)return
 const fit=()=>{
  const w=viewport.clientWidth
  if(!w)return
  const base=canvas.querySelector('.seatPaper').offsetWidth
  const scale=seatZoom?Math.max(1,w/base*1.25):Math.min(1,w/base)
  canvas.style.width=base+'px'
  canvas.style.zoom=String(scale)
  fitSeatNames(canvas)
  viewport.scrollLeft=0
 }
 fit()
 seatObserver=new ResizeObserver(fit)
 seatObserver.observe(viewport)
}
function updateSeatPlan(cfg){
 change('إعداد خارطة الجلوس',()=>{S.seating=clone(cfg)},false)
 render()
}
function seatPick(mode){
 seatDraft=seatConfig()
 if(mode)seatDraft.mode=mode
 showSeatPicker()
}
function seatDraftNotice(){
 const groups=seatGroups(seatDraft),multi=seatDraft.mode==='mix',n=sum(groups.map(x=>x.ids.length))
 const ready=groups.length>=(multi?2:1)
 $('#selectionNotice').innerHTML=ready?seatWarning(seatDraft,groups,true):note(multi?'اختر تلاميذ من صفين على الأقل للدمج.':'اختر تلميذًا واحدًا على الأقل.',true)
 const go=$('.seatPicker [type=submit]')
 go.disabled=!ready||(!seatDraft.allow&&!!seatIssue(seatDraft,groups))
 go.textContent='اعتماد التحديد ('+num(n)+')'
}
function showSeatPicker(){
 const cfg=seatDraft
 modal('اختيار التلاميذ','UsersRound',`<div class="column">
 ${seatTools([['solo','كل صف بمفرده'],['mix','دمج الصفوف']],cfg.mode,'draftMode')}
 <div class="sm">حدّد الصفوف، ثم اختر العدد من بداية السجل أو حدّد الأسماء بنفسك.</div>
 <div class="seatGradeButtons">${grades.map((name,g)=>`<button type="button" aria-pressed="${cfg.picks[g]!==null}" ${act('pickGrade',g)} ${cnt(g)?'':'disabled'}>${name}<small>${num(cnt(g))}</small></button>`).join('')}</div>
 <div class="pickedRows">${cfg.picks.map((v,g)=>v===null?'':`<div class="pickedRow" style="--ink:${hues[g][1]}">
 <b>الصف ${grades[g]}</b>
 <label><input type="text" inputmode="numeric" autocomplete="off" aria-label="عدد تلاميذ الصف ${grades[g]}" data-seat-n="${g}" value="${v==='all'?cnt(g):v.length}"><small>من ${num(cnt(g))}</small></label>
 ${B('seatNames','الأسماء','ListChecks','small',g)}</div>`).join('')}</div>
 ${vacancyToggle(cfg,'draftVacancy')}
 <div id="selectionNotice" aria-live="polite"></div>
 </div>`,ok('اعتماد التحديد'),'seatPicker',()=>{
  if(!seatMaps(cfg).length)return
  cfg.picks=cfg.picks.map(a=>a==='all'||a?.length?a:null)
  closeModal();seatZoom=false;updateSeatPlan(cfg)
 })
 seatDraftNotice()
 for(const input of $$('[data-seat-n]')){
  const g=+input.dataset.seatN,ids=seatIndexes(g)
  input.onfocus=()=>input.select()
  input.oninput=()=>{
   const raw=latin(input.value).replace(/[^0-9]/g,'')
   const n=Math.min(ids.length,Number(raw))
   input.value=raw?String(n):''
   cfg.picks[g]=n===ids.length?'all':ids.slice(0,n)
   seatDraftNotice()
  }
  input.onblur=()=>{if(!input.value)input.value='0'}
 }
}
function seatNames(g){
 const ids=seatIndexes(g),sel=new Set(seatDraft.picks[g]==='all'?ids:seatDraft.picks[g])
 modal('تلاميذ الصف '+grades[g],'UsersRound',`<div class="nameSearch">${search('','ابحث بالاسم أو رقم القيد','seatNames')}
 <div class="between">${B('markNames','تحديد الكل','','small','1')}${B('markNames','إلغاء الكل','','small','0')}<b id="nameTotal"></b></div></div>
 ${ids.map(i=>{
  const p=S.roster[g][i]
  return `<label class="seatName" data-find="${esc(p.n+' '+p.no)}"><input type="checkbox" value="${i}" ${sel.has(i)?'checked':''}><span><b>${esc(p.n)}</b><small>رقم القيد ${esc(p.no||'—')}</small></span></label>`
 }).join('')||blank('لا توجد أسماء')}
<small hidden id="none">لا توجد نتائج</small>`,`<button class="btn primary" type="submit">اعتماد الأسماء</button>${B('backmodal','رجوع')}`,'seatNameModal',()=>{
  const choices=$$('.seatName input:checked').map(e=>+e.value)
  seatDraft.picks[g]=choices.length===ids.length?'all':choices
  showSeatPicker()
 },showSeatPicker)
 const update=()=>$('#nameTotal').textContent=num($$('.seatName input:checked').length)+' من '+num(ids.length)
 actions.markNames=v=>{$$('.seatName:not([hidden]) input').forEach(c=>c.checked=v==='1');update()}
 $('.seatNameModal').onchange=update
 $('.seatNameModal input[type=search]').onkeydown=e=>{if(e.key==='Enter')e.preventDefault()}
 update()
}
Object.assign(actions,{
 seating:()=>{
  if(page!=='seating'){seatFocus=currentGrade();seatBack=page}
  seatZoom=false;goto('seating')
 },
 seatBack:()=>goto(seatBack),
 seatDetails:()=>sectorEditor(),
 seatDirection:v=>{seatZoom=false;updateSeatPlan({...seatConfig(),orientation:v})},
 seatFocus:g=>{seatFocus=+g;render()},
 seatMode:mode=>{
  const cfg=seatConfig()
  if(mode==='mix'&&seatGroups(cfg).length<2)return seatPick(mode)
  cfg.mode=mode;updateSeatPlan(cfg)
 },
 seatVacancy:()=>{const cfg=seatConfig();cfg.allow=!cfg.allow;updateSeatPlan(cfg)},
 draftVacancy:(v,el)=>{seatDraft.allow=!seatDraft.allow;el.setAttribute('aria-checked',seatDraft.allow);seatDraftNotice()},
 seatCols:v=>updateSeatPlan({...seatConfig(),cols:+v}),
 seatPer:v=>updateSeatPlan({...seatConfig(),per:+v}),
 seatZoom:()=>{seatZoom=!seatZoom;render()},
 seatPick:()=>seatPick(),
 draftMode:v=>{seatDraft.mode=v;showSeatPicker()},
 pickGrade:g=>{seatDraft.picks[g]=seatDraft.picks[g]===null?'all':null;showSeatPicker()},
 seatNames:g=>seatNames(+g),
 seatBalance:()=>{
  const groups=seatGroups(seatDraft),e=seatIssue(seatDraft,groups)
  if(e?.limit){seatDraft.picks[e.g]=groups.find(x=>x.g===e.g).ids.slice(0,e.limit);showSeatPicker()}
 },
 seatPrint:()=>printSeating(false),seatPrintOne:()=>printSeating(true)
})
function prepareSeats(onlyCurrent=false){
 const cfg=seatConfig(),maps=seatMaps(cfg).filter(m=>!onlyCurrent||m.groups.some(x=>x.g===seatFocus))
 if(!maps.length)return false
 $('#paperStyle').textContent='@page{size:A4 '+cfg.orientation+';margin:0}'
 const area=$('#printArea')
 area.classList.add('preparingSeats')
 area.innerHTML=maps.map(map=>seatPaper(map,cfg)).join('')
 fitSeatNames(area)
 area.classList.remove('preparingSeats')
 return true
}
async function printSeating(one,confirmed=false){
 if(!confirmed&&!String(S.school.director||'').trim())return sectorEditor(true,one)
 await document.fonts.ready
 if(!prepareSeats(one))return msg('اختر التلاميذ أولًا')
 printing=true
 await devicePrint('A4',cfg.orientation==='landscape')
}
