'use strict';
const {test} = require('node:test');
const assert = require('node:assert/strict');
const {readFileSync} = require('node:fs');
const {join} = require('node:path');
const vm = require('node:vm');

// Exercise the shipping model directly. No network, dependencies or browser.
const ctx = vm.createContext({
  document:{createElement:()=>({getContext:()=>({})})},window:{addEventListener(){}},
  TextEncoder,TextDecoder,btoa,atob
});
const run = source=>vm.runInContext(source,ctx);
for(const name of ['catalog','device','studio','seating','roster','documents']){
  run(readFileSync(join(__dirname,'../assets/studio',name+'.js'),'utf8'));
}
const local = source => JSON.parse(JSON.stringify(run(source)));
function setup(){
  run(`S={roster:grades.map((_,g)=>range(24).map(i=>({n:'p'+g+'-'+i,no:String(i)}))),
    lists:[],school:{name:'School',year:'2026',director:'Head'},
    seating:{picks:[null,null,null,null,'all',null],cols:3,per:1}}`);
}

test('All designs and templates load, without a demo roster',()=>{
  assert.deepEqual(local('[SEED.length,THEMES.length]'),[51,45]);
  const migrated=local(`migrate({school:{name:''},selected:'x',lists:[],advisors:grades.map(()=>''),paper:'A4',margins:[0,0,0,0]})`);
  assert.equal(migrated.lists.length,51);
  assert.ok(migrated.roster.every(r=>r.length===0));
});

test('Migration preserves marks when two lists have the same names in opposite order',()=>{
  const records=local(`(()=>{
    const students=[{n:'A',no:'1'},{n:'B',no:'2'}];
    const lists=[0,1].map(i=>({...fresh(SEED[i]),sourceId:i,sourceTitle:SEED[i].title,
      teacher:'T',stats:true,sign:true,appearance:{},meta:{},roster:i?students.slice().reverse():students,
      values:{0:{3:String(80+i)}}}));
    S=migrate({school:{},selected:0,lists,advisors:grades.map(()=>'')});
    verifyStudio(S);
    return S.lists.map(l=>[people(l)[0].n,cellVal(l,0,3)]);
  })()`);
  assert.deepEqual(records,[['A','80'],['B','81']]);
});

test('Per-sheet quotas and arbitrary sector numbers keep a common grid and continuous numbering',()=>{
  setup();
  run(`Object.assign(S.seating,{sheetSize:10,sheets:{class4:[{sector:3},{sector:7,size:8},{sector:12}]}})`);
  assert.deepEqual(local('seatMaps(seatConfig())[0].pages.map(p=>[p.qty,p.sector])'),[[10,3],[8,7],[6,12]]);
  const html=run('seatPaper(seatMaps(seatConfig())[0],seatConfig())');
  assert.equal(html.match(/--deskRows:4;/g).length,3);
  assert.ok(html.includes('Head'));
  assert.ok(html.indexOf('p4-0')<html.indexOf('class="seatGrade"'));
  const order=Array.from(html.matchAll(/data-order="(\d+)"/g),m=>+m[1]);
  assert.deepEqual(order.slice(0,10),[1,2,3,4,7,6,5,8,9,10]);
  assert.deepEqual(order.sort((a,b)=>a-b),Array.from({length:24},(_,i)=>i+1));
});

test('Mixed classes alternate in reading order and never pair two of the same grade',()=>{
  setup();
  for(const cols of [2,3,4])for(const per of [1,2]) {
    const chart=local(`(()=>{
      const cfg={...seatConfig(),cols:${cols},per:${per},mode:'mix',sheetSize:10};
      cfg.picks[0]=range(12);cfg.picks[1]=range(12);
      const m=seatMaps(cfg)[0];
      const people=m.pages.flatMap(p=>p.desks.flatMap(d=>d.places));
      return [m.empty,people.length,new Set(people.map(p=>p.g+'-'+p.i)).size,
        people.every((p,i)=>!i||p.g!==people[i-1].g)];
    })()`);
    assert.deepEqual(chart,[0,48,48,true]);
  }
});

test('Unbalanced selection needs explicit vacancies and never silently drops pupils',()=>{
  setup();
  run("Object.assign(S.seating,{per:2,mode:'mix',picks:[[1,2],null,null,null,[0,1,2,3],null]})");
  assert.equal(run('seatMaps(seatConfig()).length'),0);
  run('S.seating.allow=true');
  assert.deepEqual(local('seatMaps(seatConfig()).map(m=>[m.total,m.empty])'),[[6,2]]);
  run("S.seating.mode='solo'");
  assert.deepEqual(local('seatMaps(seatConfig()).map(m=>[m.total,m.empty])'),[[2,0],[4,0]]);
});
