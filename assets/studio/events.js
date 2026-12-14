'use strict';
function render(){
 const keep=['.board','.studioSide.leftside','#sideR','.sheetTable'].map(s=>[s,$(s)?.scrollTop||0,$(s)?.scrollLeft||0])
 document.body.classList.toggle('night',S.night);document.body.classList.toggle('focus',focusMode)
 headerUI()
 $('#main').className=page==='studio'?'edit':page==='home'?'homePage':''
 $('#main').innerHTML=({home,library,studio,designs:gallery,students,seating})[page]()
 sizeSeats()
 if(page==='studio')for(const [s,y,x] of keep){const e=$(s);if(e){e.scrollTop=y;e.scrollLeft=x}}
}
let drag=null,pressed=null,pressTimer,skipClick=0,nativeSort=null
function reorder(type,from,to){
 if(from===to||!to)return
 function move(arr){const i=arr.findIndex(x=>x.id===from),j=arr.findIndex(x=>x.id===to);if(i!==-1&&j!==-1)arr.splice(j,0,arr.splice(i,1)[0])}
 if(type==='print'){move(queue);showPrint();return}
 const l=get(from),z=get(to)
 if(l.g!==z.g)return msg('يُحفظ ترتيب كل صف على حدة')
 if(l.status!=='live'||z.status!=='live')return msg('يمكنك ترتيب القوائم النشطة من «كل القوائم»')
 const arr=live(l.g);move(arr)
 change('ترتيب قوائم الصف',()=>{l.pin=z.pin;arr.forEach((x,i)=>x.order=i*10)});msg('حُفظ ترتيب قوائم الصف',true)
}
document.addEventListener('dragstart',e=>{const card=e.target.closest('[data-card]');if(!card)return;clearTimeout(pressTimer);if(drag){e.preventDefault();return}nativeSort={from:card.dataset.card,type:card.dataset.sort};e.dataTransfer.setData('text/plain',nativeSort.from)})
document.addEventListener('dragover',e=>{const card=e.target.closest('[data-card]');if(card&&nativeSort){e.preventDefault();$$('.drop').forEach(x=>x.classList.remove('drop'));card.classList.add('drop')}})
document.addEventListener('drop',e=>{if(nativeSort){e.preventDefault();const c=e.target.closest('[data-card]');if(c)reorder(nativeSort.type,nativeSort.from,c.dataset.card)}})
document.addEventListener('dragend',()=>{nativeSort=null;$$('.drop').forEach(x=>x.classList.remove('drop'))})
document.addEventListener('contextmenu',e=>{const c=e.target.closest('[data-card]');if(c?.dataset.sort==='library'){e.preventDefault();clearTimeout(pressTimer);more(c.dataset.card)}})
document.addEventListener('pointerdown',e=>{
 if(e.button!==0||!e.isPrimary)return
 const el=e.target.closest('[data-move],[data-size],[data-drag]'),card=e.target.closest('[data-card]')
 pressed=[e.clientX,e.clientY]
 if(!el&&card?.dataset.sort==='library'){pressTimer=setTimeout(()=>{skipClick=Date.now()+450;more(card.dataset.card)},600);return}
 if(!el)return
 if(card){e.preventDefault();drag={sort:card.dataset.sort,from:card.dataset.card};return}
 const {l,p}=shown()
 drag={el,id:e.pointerId,snap:snapshot('تعديل موضع أو مقاس'),l,p,key:el.dataset.move,sz:el.dataset.size,ratio:794/$('.actual').getBoundingClientRect().width,gm:geometry(l,p),init:clone(l.style.items[el.dataset.move]||{})}
})
document.addEventListener('pointermove',e=>{
 if(!pressed)return
 const dx=e.clientX-pressed[0],dy=e.clientY-pressed[1]
 if(Math.hypot(dx,dy)>6)clearTimeout(pressTimer)
 if(!drag)return
 const d=drag
 if(d.sort){
 const c=document.elementFromPoint(e.clientX,e.clientY)?.closest('[data-card]');$$('.drop').forEach(x=>x.classList.remove('drop'));if(c){c.classList.add('drop');d.to=c.dataset.card}
 if(e.clientY<88||e.clientY>innerHeight-88)($('.modbody')||window).scrollBy(0,e.clientY<88?-13:13)
 return}
 if(d.id!==e.pointerId||!d.changed&&Math.hypot(dx,dy)<3)return
 d.changed=true
 if(d.key){const x=Math.round((d.init.x||0)+dx*d.ratio),y=Math.round((d.init.y||0)+dy*d.ratio);d.l.style.items[d.key]={...d.init,x:cap(x,-750,750),y:cap(y,-1090,1090)}}
 else{
 const i=+d.sz.slice(1),col=d.sz[0]==='c',arr=col?[...d.gm.widths]:d.gm.hs.slice(d.l.h),min=Math.min(col?13:6,(arr[i]+arr[i-1])*.35),diff=cap((col?-dx:dy)*d.ratio,min-arr[i-1],arr[i]-min)
 arr[i-1]+=diff;arr[i]-=diff
 if(col)d.l.widths=arr
 else{const avg=sum(arr)/arr.length;arr.forEach((v,k)=>d.l.heights[d.p*d.l.capacity+k]=v/avg)}
 }
 refreshSheet()
})
function endPointer(e){clearTimeout(pressTimer);pressed=null;if(!drag)return
 const d=drag;drag=null
 if(d.sort){$$('.drop').forEach(x=>x.classList.remove('drop'));if(e.type==='pointerup')reorder(d.sort,d.from,d.to);return}
 if(d.changed){skipClick=Date.now()+240;record(d.snap);save();render()}
}
document.addEventListener('pointerup',endPointer);document.addEventListener('pointercancel',endPointer)
document.addEventListener('click',e=>{
 if(Date.now()<skipClick||busy)return
 if(e.target===$('#overlay')){closeModal();return}
 const el=e.target.closest('[data-do]'),hitEl=e.target.closest('[data-hit]')
 if(el){e.preventDefault();const fn=actions[el.dataset.do];if(fn)fn(el.dataset.v,el);return}
 if(hitEl)hit(hitEl.dataset.hit,e.shiftKey)
})
document.addEventListener('input',e=>{
 const type=e.target.dataset.search;if(!type)return
 const q=e.target.value
 if(type==='lib'){query=q;const matches=libraryMatches();$('#cards').innerHTML=cards(matches);$('#resultCount').textContent=listCount(matches.length)}
 else if(type==='gallery'){filterDesign=q;const n=available().filter(x=>(galleryCat==='all'||x.group===galleryCat)&&norm(x.name).includes(norm(q)));$('#gal').innerHTML=n.map(x=>thumb(cur(),0,x)).join('')||blank('لا يوجد تصميم مطابق');const counter=$('#designCount');if(counter)counter.textContent=num(n.length)+' تصميمًا'}
 else{const container=e.target.closest('.modal')||$('#main');let n=0;for(const x of container.querySelectorAll('[data-find]')){x.hidden=!norm(x.dataset.find).includes(norm(q));if(!x.hidden)n++}if(container.querySelector('#none'))container.querySelector('#none').hidden=!!n}
})
document.addEventListener('change',e=>{const v=e.target.dataset.cell;if(v){const l=present(),[r,c]=v.split('_').map(Number);if(allow(l))change('تعديل الجدول',()=>setVal(l,r,c,e.target.value),false)}})
document.addEventListener('keydown',e=>{
 if(e.key==='Escape'&&$('.gradeMenu[open]')&&!$('.modal')){const menu=$('.gradeMenu');menu.open=false;menu.querySelector('summary').focus();return}
 if(e.key==='Escape'){if($('.modal'))closeModal();else if(selection||rangeMode||brush){resetSelection();render()}else if(focusMode)actions.focus();return}
 if(e.target.dataset.cell&&e.key==='Enter'){const [r,c]=e.target.dataset.cell.split('_').map(Number);e.preventDefault();const next=$('[data-cell="'+(r+1)+'_'+c+'"]');next?next.focus():e.target.blur();return}
 if($('.modal')||e.target.matches('input,textarea,select'))return
 if(e.ctrlKey||e.metaKey){const k=e.key.toLowerCase();if(['p','z','y','s'].includes(k)){e.preventDefault();if(k==='p'){if(page==='seating')printSeating(false);else printStart()};if(k==='s')downloadMenu();if(k==='z')e.shiftKey?actions.redo():actions.undo();if(k==='y')actions.redo()}}
})
async function start(){
 await load()
 sg=cur().g;libGrade=String(sg);seatFocus=sg
 render()
 await Promise.allSettled(Object.keys(fonts).flatMap(f=>[400,700].map(w=>document.fonts.load(w+' 16px '+f,'قوائمي School 123'))))
 if(page==='studio')refreshSheet()
}



function enhanceMenus(){
 for(const el of $$('.modal label.field>select:not([data-rich])')){
 const title=el.previousElementSibling.textContent,n=el.name
 const i=({g:'GraduationCap',grade:'GraduationCap',scope:'ListChecks',general:'LibraryBig',theme:'Palette',top:'PanelTop',bottom:'PanelBottom',head:'SwatchBook',inner:'Grid2X2',outer:'Square',headMode:'PanelTop',font:'Type',headFont:'Type',titleFont:'Type',nameFont:'Type',signature:'Signature',stats:'ChartNoAxesColumn',size:'FileText',paperSize:'FileText',dir:'RotateCw',pos:'BetweenHorizontalStart',align:'AlignRight'})[n]||'List'
 el.dataset.rich='1';el.hidden=true
 const trigger=document.createElement('button');trigger.type='button';trigger.className='picker';trigger.setAttribute('aria-haspopup','dialog');trigger.setAttribute('aria-label',title)
 const refresh=()=>{trigger.innerHTML=icon(i)+'<span class="grow cut">'+esc(el.selectedOptions[0]?.textContent)+'</span>'+icon('ChevronDown')}
 refresh();el.after(trigger);el.addEventListener('change',refresh)
 trigger.onclick=e=>{
 e.preventDefault()
 const menu=document.createElement('dialog')
 menu.className='menuBox';menu.setAttribute('aria-label',title)
 const entries=[...el.options]
 menu.innerHTML=`<div class="modhead row"><span class="tile">${icon(i)}</span><h3 class="grow">${esc(title)}</h3><button class="ico" type="button" aria-label="إغلاق" data-cancel>${icon('X')}</button></div><div class="modbody">${entries.length>4?'<div class="search mb">'+icon('Search')+'<input placeholder="ابحث في الخيارات" type="search"></div>':''}<div class="choices">${entries.map((op,j)=>`<button type="button" data-opt="${j}" class="linebtn ${op.selected?'chosen':''}">${['theme','top','bottom','head'].includes(n)&&THEMES[j]?'<span class="colors" style="background:'+THEMES[j].accent+'"></span>':tile(n==='g'||n==='grade'?gradeIcons[j]||i:i,j,'small')}<span class="grow" style="${n.toLowerCase().includes('font')?'font-family:'+op.value:''}">${esc(op.textContent)}</span>${op.selected?icon('Check'):''}</button>`).join('')}</div><small hidden>لا توجد نتائج</small></div>`
 document.body.append(menu)
 menu.onclose=()=>menu.remove()
 menu.addEventListener('keydown',e=>e.stopPropagation())
 menu.onclick=e=>{
 e.stopPropagation();const choice=e.target.closest('[data-opt]')
 if(choice){el.selectedIndex=+choice.dataset.opt;menu.close();refresh();el.dispatchEvent(new Event('input',{bubbles:true}));el.dispatchEvent(new Event('change',{bubbles:true}))}
 else if(e.target===menu||e.target.closest('[data-cancel]'))menu.close()
 }
 menu.oninput=e=>{const v=norm(e.target.value);let n=0;for(const b of menu.querySelectorAll('[data-opt]')){b.hidden=!norm(b.textContent).includes(v);if(!b.hidden)n++}menu.querySelector('small').hidden=!!n}
 menu.showModal();menu.querySelector('[data-cancel]').focus({preventScroll:true})
 }
 }
}
new MutationObserver(enhanceMenus).observe($('#overlay'),{childList:true})
