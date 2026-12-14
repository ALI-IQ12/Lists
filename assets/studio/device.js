'use strict';

// The host sends data, never executable document content. Chunk size is
// divisible by three so each response can be decoded independently.
let isAndroid = false;
const givenNames = {male: new Set(), female: new Set()};
async function nativeCall(command, ...args) {
  const result = await window.flutter_inappwebview.callHandler('studio', command, ...args);
  if (result?.error) throw new Error(command);
  return result;
}

async function receive(key, length) {
  const buffer = new Uint8Array(length);
  for (let pos = 0; pos < length;) {
    const block = bytes(await nativeCall('read', key, pos));
    if (!block.length) throw new Error('empty block');
    buffer.set(block, pos);
    pos += block.length;
  }
  return buffer;
}

async function send(key, buffer) {
  await nativeCall('begin', key);
  for (let pos = 0; pos < buffer.length; pos += 196608) {
    const block = buffer.subarray(pos, pos + 196608);
    let binary = '';
    for (let i = 0; i < block.length; i += 8192) {
      binary += String.fromCharCode(...block.subarray(i, i + 8192));
    }
    await nativeCall('chunk', key, btoa(binary));
  }
}

async function pickFile(accept, done) {
  const kind = accept === '.json' ? 'backup' : accept.includes('image') ? 'image' : 'roster';
  try {
    const info = await nativeCall('pick', kind);
    if (!info) return;
    const buffer = await receive('file', info.size);
    await done(new File([buffer], info.name));
  } catch {
    msg('تعذّرت قراءة الملف. تحقّق من نوعه ومحتواه.');
  }
}

let exporting = false;
async function downloadBlob(blob, name) {
  if (exporting) return false;
  exporting = true;
  try {
    await send('file', new Uint8Array(await blob.arrayBuffer()));
    return !!await nativeCall('export', name);
  } catch {
    msg('تعذّر حفظ الملف. تحقق من المساحة المتاحة.');
    return false;
  } finally {
    exporting = false;
  }
}

async function devicePrint(size, landscape) {
  try {
    if (isAndroid) await nativeCall('print', size, landscape);
    else window.print();
  } catch {
    msg('تعذّر فتح نافذة الطباعة.');
    printing = false;
  }
}

// The first load converts the older Flutter draft. A class register collects
// names once. If two saved sheets disagree on row order, the original rows
// stay with their marks instead of silently assigning marks to other pupils.
function migrate(source) {
  const school = {color:'#17544c', font:'Cairo', ...source.school};
  const roster = grades.map(() => []);
  const lists = [];
  const result = {
    version:18, lists, roster, school, advisors:source.advisors,
    designs:[], margins:source.margins, paper:source.paper, mode:'color', night:false
  };
  const key = p => norm(p.n) + '|' + latin(p.no);
  for (const g of grades.keys()) {
    const rolls = source.lists.filter(l => l.g === g && l.status === 'live' && l.roster.length)
      .sort((a,b) => b.roster.length - a.roster.length);
    const seen = new Set();
    for (const roll of rolls) {
      const counts = new Map();
      for (const person of roll.roster) {
        if (!person.n && !person.no) continue;
        const id = key(person);
        const occurrence = (counts.get(id) || 0) + 1;
        counts.set(id, occurrence);
        if (!seen.has(id+'|'+occurrence)) roster[g].push({...person});
        seen.add(id+'|'+occurrence);
      }
    }
  }
  for (const entry of source.lists) {
    const {sourceId,sourceTitle,roster:original,theme,appearance,header,metadata,stats,sign,...data} = entry;
    const template = SEED.find(t=>t.grade===grades[data.g] && t.title===sourceTitle);
    const list = Object.assign(fresh(template || SEED[3]),data);
    list.id = 'm'+lists.length;
    list.order = lists.length*10;
    if (!template && !data.widths) list.widths = range(Math.max(...data.heads.map(h=>h.x+h.span))).map(x=>x===data.name?4.5:1);
    if (theme != null) list.style = styleOf(theme);
    if (sourceId === source.selected && list.status==='live') result.active=list.id;
    for (const k of Object.keys(list.meta)) if (list.meta[k]===school[k]) delete list.meta[k];
    if (original.length || Object.keys(list.values).length) {
      const shared = roster[data.g];
      if (original.length !== shared.length || original.some((p,i) =>
        p.n !== shared[i].n || p.no !== shared[i].no)) list.ownRoster=original;
    }
    if (header===false) for (const k of ['bism','logo','school','area','year','exam','round']) list.style.items[k]={hidden:true};
    if (metadata===false) for (const k of ['grade','subject','section','date']) list.style.items[k]={hidden:true};
    if (!stats) list.style.stats=2;
    if (!sign) for (const k of ['teacher','director','sign','stamp']) list.style.items[k]={hidden:true};
    for (const [old,k] of Object.entries({cellFont:'nameSize',headingFont:'headSize',headerFont:'titleSize',lineWidth:'iw',frameWidth:'ow'})) {
      const n = +appearance[old];
      if (Number.isFinite(n) && n>0) list.style[k]=n;
    }
    if (appearance['show-logo']==='off') list.style.items.logo={hidden:true};
    for (const [old,k] of [['borderColor','grid'],['rowColor','stripe']]) {
      if (/^#[0-9a-f]{6}$/i.test(appearance[old])) list.style[k]=appearance[old];
    }
    lists.push(list);
  }
  if (!lists.some(l=>l.status==='live')) {
    for (const t of SEED) lists.push({...fresh(t),section:''});
  }
  result.active ??= lists.find(l=>l.status==='live').id;
  return result;
}

function verifyStudio(state) {
  const assert = value => { if (!value) throw new Error('invalid document'); };
  assert(state.version===18 && Array.isArray(state.lists) && Array.isArray(state.roster));
  assert(state.roster.length===6 && state.advisors?.length===6 && state.school);
  assert(state.lists.some(l=>l.id===state.active && l.status==='live'));
  assert(new Set(state.lists.map(l=>l.id)).size===state.lists.length);
  const checkRoster = people => assert(Array.isArray(people) && people.every(p =>
    typeof p.n==='string' && typeof p.no==='string'));
  state.roster.forEach(checkRoster);
  for (const l of state.lists) {
    assert(Number.isInteger(l.g) && grades[l.g] && l.values && l.heights && l.style);
    assert(Array.isArray(l.merges) && Array.isArray(l.heads) && Array.isArray(l.widths));
    assert(l.widths.every(w=>Number.isFinite(w) && w>0) && Number.isInteger(l.h) && l.h>0);
    assert(Number.isInteger(l.count) && l.count>=0 && Number.isInteger(l.capacity) && l.capacity>0);
    assert(l.heads.every(c=>c.x>=0 && c.y>=0 && c.span>0 && c.rs>0 &&
      c.x+c.span<=l.widths.length && c.y+c.rs<=l.h));
    for (const k of ['theme','head','top','bottom']) assert(THEMES[l.style[k]]);
    if (l.ownRoster) checkRoster(l.ownRoster);
  }
}

async function load() {
  const info = await nativeCall('load');
  isAndroid = info.android;
  for (const k of ['male','female']) givenNames[k] = new Set(info.dictionary[k].map(norm));
  const input = JSON.parse(new TextDecoder().decode(await receive('state', info.size)));
  S = input.legacy ? migrate(input) : input.s;
  versions = input.v || [];
  verifyStudio(S);
  if (input.legacy) await save();
}

// Serialize writes, coalesce edits made while SQLite commits, and wait for
// the final acknowledged commit before handling Back at the root screen.
let dirty = false, saving = null;
function save() {
  dirty = true;
  if (!saving) saving = commitChanges();
  return saving;
}
async function commitChanges() {
  try {
    while (dirty) {
      dirty = false;
      await send('state',encode(JSON.stringify({s:S,v:versions})));
      await nativeCall('save');
      storeError = false;
    }
  } catch {
    storeError = true;
    msg('تعذّر الحفظ على الجهاز. نزّل نسخة احتياطية قبل الخروج.');
  } finally {
    saving = null;
  }
}

window.startCompactStudio = function() {
  start().then(()=>nativeCall('ready')).catch(()=>nativeCall('failed'));
};
window.studioBack = async function() {
  if (busy || exporting) return;
  const menu = $('dialog[open]');
  if (menu) return menu.close();
  if ($('.modal')) return returner ? returner() : closeModal();
  if ($('.gradeMenu[open]')) { $('.gradeMenu[open]').open=false; return; }
  if (selection || rangeMode || brush) { resetSelection(); render(); return; }
  if (focusMode) return actions.focus();
  if (page==='seating') return actions.seatBack();
  if (page!=='home') return goto('home');
  if (storeError) await save();
  await saving;
  if (!storeError) await nativeCall('exit');
};
