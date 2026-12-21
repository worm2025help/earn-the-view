// Usage: node make_golden.js <test.html> <GoldenDir>
// Drives the web app's real code (window.__etv, see build_test_html.js) in headless Chromium with fixed clocks and
// fixed saved-data states, and dumps golden JSON for the Swift parity tests.
const fs=require('fs'),path=require('path');
const {chromium}=require(process.env.PW||'/opt/node22/lib/node_modules/playwright');
const [,,html,outDir]=process.argv;
fs.mkdirSync(outDir,{recursive:true});

const NORM=`(()=>{
const e=__etv;
const ph=a=>a&&a.map(x=>({name:x.n,seconds:x.s,kind:x.k}));
const normItem=it=>({id:it.id,label:it.lab,name:it.n,dose:it.dose,cue:it.cue,why:it.why,timerSeconds:it.t,hold:!!it.hold,demos:it.v,lift:it.lift,phases:ph(it.ph),steps:it.steps&&it.steps.map(([text,demos])=>({text,demos})),link:it.link});
const normSession=ss=>({id:ss.id,title:ss.title,sub:ss.sub,mins:ss.mins,line:ss.line,why:ss.why,foot:ss.foot,tickAll:!!ss.all,swapGroup:ss.swaps,
  swapOptions:ss.swaps&&Object.keys(e.SW[ss.swaps]).filter(k=>k!=='why').map(k=>{const x=e.SW[ss.swaps][k];return{key:k,label:e.SWN[k],text:x[0],keepsSession:!!x[1],intervals:Array.isArray(x[2])?x[2]:undefined,demos:x[3]}}),
  swapWhy:ss.swaps&&e.SW[ss.swaps].why,hasRestTimer:!!ss.rest,hasBackCheck:!!ss.back,hasShinCheck:!!ss.shin,hasHikePicker:!!ss.pick,items:ss.items.map(normItem)});
const normP=p=>({week:p.w,effectiveWeek:p.X,block:p.b,isEasy:p.easy,isScheduledEasy:p.sched,isForcedEasy:p.forced,thursday:{reps:p.thu.reps,hardSeconds:p.thu.hard,restSeconds:p.thu.rest,machine:p.thu.m,note:p.thu.note},vestLb:p.vest,vestDuration:p.vmin,vestNote:p.vnote,hikeText:p.hike});
const normPlan=pl=>({week:pl.w,isPreStart:!!pl.pre,params:pl.p&&normP(pl.p),morning:pl.am.map(normSession),evening:pl.pm.map(normSession)});
const normRun=R=>({tableRow:R.r,text:R.txt,total:R.tot,phases:ph(R.ph),isContinuous:!!R.cont});
const dom=h=>{const d=document.createElement('div');d.innerHTML=h;return d};
const hinge=s=>{const d=dom(e.hingeCtl(s));const t=d.querySelector('p.hint').innerHTML;const m=t.match(/Hinge stage <b>(-?\\d+)<\\/b> · on the calendar: Stage (\\d+)/);const bt=d.querySelectorAll('button');const lb=e.lastBk(s);
  return{stage:+m[1],calendarStage:+m[2],text:t,lastTwoBackChecksGreen:lb.length===2&&lb.every(x=>x==='g'),canGoBack:!bt[0].disabled,canMoveUp:!bt[1].disabled,moveUpRecommended:bt[1].classList.contains('pri')}};
const runst=s=>{const d=dom(e.runCtl(s));const t=d.querySelector('p.hint').innerHTML;return{weeksBehind:e.runBack(e.weekOf(s)),text:t,canUndo:[...d.querySelectorAll('button')].some(b=>b.textContent==='Undo last change')}};
const notices=s=>{const h=e.vToday();return{shinCheckForYesterday:h.includes('<h2>Shin check</h2>'),missedYesterday:h.includes('You missed yesterday'),retestWeek:h.includes('Retest week.'),retestIncludesTripCheck:h.includes('(Check-in tab), and the Trip-ready check'),cycleComplete:h.includes('Twelve weeks, done.')}};
const lift=(key)=>{const d=dom(e.liftRow(key,e.dayDoc()));const lab=d.querySelector('label').textContent;const inp=d.querySelector('input');const chip=d.querySelector('button.chip');const hint=d.querySelector('p.hint');
  const ph=inp.getAttribute('placeholder');return{unit:lab.match(/Weight \\((\\w+)\\)/)[1],lastWeight:ph===''?undefined:+ph,text:hint?hint.innerHTML:undefined,chipLabel:chip.textContent,isHeavyRow:chip.textContent==='All 3 sets hit 8',currentWeightText:inp.getAttribute('value')||'',feltEasyOn:chip.getAttribute('aria-pressed')==='true'}};
const setNow=iso=>{const [y,m,d]=iso.split('-').map(Number);window.__NOW=Date.UTC(y,m-1,d,17)};
window.__n={normPlan,normP,normRun,hinge,runst,notices,lift,setNow,dom};
})()`;

const IV=(a,b)=>{const out=[];for(let i=a;i<=b;i++)out.push(i);return out};

(async()=>{
const browser=await chromium.launch();
const ctx=await browser.newContext({timezoneId:process.env.ETV_TZ||'America/New_York'});
await ctx.addInitScript(()=>{const R=Date;window.__NOW=Date.UTC(2027,0,1,17);class F extends R{constructor(...a){if(a.length)super(...a);else super(window.__NOW)}static now(){return window.__NOW}};window.Date=F});
const page=await ctx.newPage();
const errs=[];page.on('pageerror',e=>errs.push(e.message));
await page.goto('file://'+path.resolve(html));
await page.evaluate(NORM);

// ---------- plan scenarios ----------
const S=(name,today,settings,extra={})=>({name,today,settings,...extra});
const scenarios=[
 S('monday_start','2026-12-28',{start:'2027-01-04'},{to:16}),
 S('wednesday_start','2027-01-02',{start:'2027-01-06'}),
 S('saturday_start','2027-01-02',{start:'2027-01-09'}),
 S('sunday_start','2027-01-02',{start:'2027-01-10'}),
 S('sunday_hike','2026-12-28',{start:'2027-01-04',hike:'sun'}),
 S('kg_units','2026-12-28',{start:'2027-01-04',unit:'kg',bw:82,bwu:'kg'}),
 S('kg_units_lb_bodyweight','2026-12-28',{start:'2027-01-04',unit:'kg',bw:180,bwu:'lb'}),
 S('lb_units_kg_bodyweight','2026-12-28',{start:'2027-01-04',unit:'lb',bw:82,bwu:'kg'}),
 ...[1,2,3,4].map(h=>S('hinge_stage_'+h,'2026-12-28',{start:'2027-01-04',hs:h},{to:16})),
 S('hinge_stage_4_kg','2026-12-28',{start:'2027-01-04',hs:4,unit:'kg',bw:90,bwu:'kg'}),
 S('run_held_back','2026-12-28',{start:'2027-01-04',runAdj:[{f:'2027-02-01',d:1}]}),
 S('run_dropped_back','2026-12-28',{start:'2027-01-04',runAdj:[{f:'2027-01-18',d:1},{f:'2027-02-15',d:1},{f:'2027-02-15',d:1}]},{to:16}),
 S('run_held_back_early','2026-12-28',{start:'2027-01-04',runAdj:[{f:'2027-01-04',d:2}]}),
 S('extra_easy_weeks','2026-12-28',{start:'2027-01-04',easy:{'2027-01-18':1,'2027-03-01':1,'2027-03-15':1}}),
 S('hike_override_sun','2026-12-28',{start:'2027-01-04',hike:'sat',hikeWk:{'2027-01-11':'sun','2027-02-08':'sun','2027-02-15':'sat'}}),
 S('hike_override_sat','2026-12-28',{start:'2027-01-04',hike:'sun',hikeWk:{'2027-01-11':'sat','2027-02-08':'sat'}}),
 S('pyramid_642','2026-12-28',{start:'2027-01-04',pyr:1}),
 S('dst_crossing','2027-02-20',{start:'2027-03-01'}),
 S('year_and_leap','2027-12-20',{start:'2027-12-27'}),
 S('missing_start_wed','2027-01-06',{},{from:'2027-01-04',to:'2027-04-30'}),
 S('missing_start_mon','2027-01-04',{},{from:'2027-01-02',to:'2027-04-30'}),
 S('combo','2026-12-28',{start:'2027-01-06',hike:'sun',unit:'kg',bw:75,bwu:'kg',hs:3,pyr:1,runAdj:[{f:'2027-02-01',d:1}],easy:{'2027-02-08':1},hikeWk:{'2027-01-16':'sat'}},{to:16}),
];
// states with logged history: built from the real plan so the keys are right
const richState=async(settings,unitLog)=>page.evaluate(([settings,unitLog])=>{
  const e=__etv;e.setS({settings});const S0={settings};const start=e.cfg().start;
  let h=0;const hash=s=>{let x=0;for(const c of s)x=(x*31+c.charCodeAt(0))>>>0;return x};
  for(let i=0;i<70;i++){const s=e.add(e.monday(start),i);if(e.weekOf(s)<1)continue;const pl=e.plan(s);const D={t:{}};
    for(const ss of [...pl.am,...pl.pm])for(const it of ss.items)if(hash(s+ss.id+it.id)%4!==0)D.t[ss.id+':'+it.id]=1;
    if(hash(s)%11===0){const g=pl.am.find(x=>x.swaps);if(g){const keys=Object.keys(e.SW[g.swaps]).filter(k=>k!=='why');D.sw={[g.id]:keys[hash(s+'k')%keys.length]};}}
    if(hash(s)%13===0)D.bk=['g','y','r'][hash(s)%3];
    if(pl.am.some(x=>x.id==='run')&&hash(s)%2===0)D.sh=['g','y','r'][hash(s+'s')%3];
    if(hash(s)%7===0)D.note='n';
    const lw={};
    for(const ss of pl.am)for(const it of ss.items)if(it.lift&&hash(s+it.lift)%5!==0){
      const wk=e.weekOf(s);const o={w:40+wk*5+(hash(it.lift)%3)*2.5,u:unitLog==='mixed'?(hash(s)%2?'kg':'lb'):(unitLog||'lb')};
      if(hash(s+'e')%2===0)o.e=1;if(e.dow(s)===1&&hash(s+'m')%2===0)o.m=1;if(hash(s+'x')%9===0)o.w=String(o.w);lw[it.lift]=o}
    if(Object.keys(lw).length)D.lw=lw;
    S0['d'+s]=D;e.setS(S0)}
  return S0},[settings,unitLog]);
const logScenarios=[
 ['history_lb',{start:'2027-01-04'},'lb','2027-01-01'],
 ['history_kg_mixed_units',{start:'2027-01-04',unit:'kg',bw:82,bwu:'kg'},'mixed','2027-01-01'],
 ['history_hinge3_sun',{start:'2027-01-06',hike:'sun',hs:3,runAdj:[{f:'2027-02-01',d:1}]},'lb','2027-01-01'],
];
for(const [n,st,u,today] of logScenarios){const state=await richState(st,u);scenarios.push(S(n,today,st,{state,withLifts:true,to:11}))}

let totalDays=0,totalItems=0,totalSessions=0,totalLift=0;
for(const sc of scenarios){
  const res=await page.evaluate(([sc,])=>{
    const e=__etv,n=__n;
    const state=sc.state||{settings:sc.settings};
    n.setNow(sc.today);e.setS(JSON.parse(JSON.stringify(state)));
    const start=e.cfg().start;
    const from=sc.from||e.add(start,-7);
    const last=sc.to?(typeof sc.to==='string'?sc.to:e.add(e.monday(start),sc.to*7-1)):e.add(e.monday(start),14*7-1);
    const cfg0=e.cfg();
    const fixedClock=!(state.settings&&state.settings.start);
    const out={name:sc.name,today:sc.today,fixedClock,state:JSON.parse(JSON.stringify(state)),resolvedStart:start,weeks:[],days:[]};
    for(let w=0;w<=17;w++){const o={week:w,weekOf:undefined,mondayOfWeek:e.weekMon(w),runBack:e.runBack(w)};if(w>=1){o.params=n.normP(e.P(w));o.run=n.normRun(e.runFor(w))}out.weeks.push(o)}
    for(let s=from;s<=last;s=e.add(s,1)){
      if(!fixedClock)n.setNow(s);e.setVD(s);
      const pl=e.plan(s);
      const day={date:s,week:e.weekOf(s),hikeWeekday:e.hikeDow(s),plan:n.normPlan(pl),headline:e.lineFor(pl,s),summary:(q=>({morning:q.am,evening:q.pm}))(e.short(s)),
        progressMorning:e.dayCount(s),progressEvening:e.dayCount(s,'pm'),notices:n.notices(s),hinge:n.hinge(s),run:n.runst(s)};
      if(sc.withLifts){day.lifts={};for(const ss of pl.am)for(const it of ss.items)if(it.lift)day.lifts[it.lift]=n.lift(it.lift)}
      // per-session swap/progress state
      const D=e.getS()['d'+s]||{};
      day.sessionProgress={};for(const ss of [...pl.am,...pl.pm]){const sw=e.swapOf(ss,D);day.sessionProgress[ss.id]={done:e.sessCount(ss,D)[0],total:e.sessCount(ss,D)[1],swap:sw?sw.k:null}}
      out.days.push(day)}
    return out},[sc]);
  fs.writeFileSync(path.join(outDir,'plan_'+sc.name+'.json'),JSON.stringify(res));
  totalDays+=res.days.length;for(const d of res.days){for(const ss of [...d.plan.morning,...d.plan.evening]){totalSessions++;totalItems+=ss.items.length}if(d.lifts)totalLift+=Object.keys(d.lifts).length}
}
console.log('plan scenarios',scenarios.length,'days',totalDays,'sessions',totalSessions,'items',totalItems,'lift hints',totalLift);

// ---------- lift hint cases ----------
const liftCases=[];
const mkd=(w,e,m,u)=>{const o={w};if(e)o.e=1;if(m)o.m=1;if(u)o.u=u;return o};
const LC=[
 ['no_history',{settings:{start:'2027-01-04'}}],
 ['one_session_hard',{settings:{start:'2027-01-04'},d2027_01_06:{lw:{b1push:mkd(50,0,0,'lb')}}}],
 ['two_easy_sessions',{settings:{start:'2027-01-04'},d2027_01_06:{lw:{b1push:mkd(50,1,0,'lb'),h1:mkd(100,1,0,'lb')}},d2027_01_08:{lw:{b1push:mkd(50,1,0,'lb'),h1:mkd(100,1,0,'lb')}}}],
 ['easy_then_not',{settings:{start:'2027-01-04'},d2027_01_06:{lw:{b1push:mkd(50,0,0,'lb')}},d2027_01_08:{lw:{b1push:mkd(50,1,0,'lb')}}}],
 ['flagged_heavy_monday',{settings:{start:'2027-01-04'},d2027_01_11:{lw:{b1push:mkd(50,1,1,'lb'),b1pull:mkd(40,0,1,'lb'),b1squat:mkd(60,1,1,'lb')}}}],
 ['heavy_flag_not_easy',{settings:{start:'2027-01-04'},d2027_01_11:{lw:{b1push:mkd(50,0,1,'lb')}}}],
 ['kg_user_lb_logs',{settings:{start:'2027-01-04',unit:'kg'},d2027_01_06:{lw:{b1push:mkd(135,1,0,'lb')}},d2027_01_08:{lw:{b1push:mkd(135,1,0,'lb')}}}],
 ['lb_user_kg_logs',{settings:{start:'2027-01-04'},d2027_01_06:{lw:{b1push:mkd(60,1,0,'kg')}}}],
 ['kg_user_kg_logs_half',{settings:{start:'2027-01-04',unit:'kg'},d2027_01_06:{lw:{b1push:mkd(47.5,1,0,'kg')}},d2027_01_08:{lw:{b1push:mkd(47.5,1,0,'kg')}}}],
 ['missing_unit_and_string_weight',{settings:{start:'2027-01-04'},d2027_01_06:{lw:{b1push:{w:'52.5',e:1}}},d2027_01_08:{lw:{b1push:{w:'',e:1}}}}],
 ['null_weights_skipped',{settings:{start:'2027-01-04'},d2027_01_06:{lw:{b1push:mkd(55,1,0,'lb')}},d2027_01_08:{lw:{b1push:{w:null,e:1}}}}],
 ['easy_week_monday',{settings:{start:'2027-01-04',easy:{'2027-01-11':1}},d2027_01_06:{lw:{b1push:mkd(50,1,1,'lb')}}}],
];
for(const [name,st0] of LC){
  const st={};for(const k in st0)st[k.startsWith('d2027')?k.replace(/^d(\d{4})_(\d\d)_(\d\d)$/,'d$1-$2-$3'):k]=st0[k];
  const res=await page.evaluate(([st,keys])=>{const e=__etv,n=__n;e.setS(JSON.parse(JSON.stringify(st)));const out=[];
    for(const s of keys){n.setNow(s);e.setVD(s);
      for(const key of ['h1','h2','h3','b1push','b1pull','b1squat','b1carry','b2push','b3squat']){out.push({date:s,key,hint:n.lift(key)})}}
    return out},[st,['2027-01-04','2027-01-06','2027-01-08','2027-01-11','2027-01-13','2027-01-15','2027-01-18','2027-02-01']]);
  liftCases.push({name,state:st,cases:res});
}
fs.writeFileSync(path.join(outDir,'lifthints.json'),JSON.stringify(liftCases));
console.log('lift hint cases',liftCases.reduce((a,c)=>a+c.cases.length,0));

// ---------- check-in cases ----------
const R5=(en,sl,bk,mo,hk,lf)=>({r:{en,sl,bk,mo,hk,lf}});
const CI=[
 ['none',{settings:{start:'2027-01-04'}},'2027-01-18'],
 ['energy_low_two_weeks',{settings:{start:'2027-01-04'},c2027_01_11:R5(2,4,4,4,4,4),c2027_01_18:R5(1,4,4,4,4,4)},'2027-01-18'],
 ['energy_already_easy',{settings:{start:'2027-01-04',easy:{'2027-01-25':1}},c2027_01_11:R5(2,4,4,4,4,4),c2027_01_18:R5(1,4,4,4,4,4)},'2027-01-18'],
 ['sleep_hike_back_mood_all_low',{settings:{start:'2027-01-04'},c2027_01_11:R5(3,2,1,2,2,2),c2027_01_18:R5(3,2,2,1,1,1)},'2027-01-18'],
 ['thu_swap_already_set',{settings:{start:'2027-01-04'},c2027_01_11:R5(3,2,3,3,2,3),c2027_01_18:R5(3,1,3,3,2,3),d2027_01_28:{sw:{thu:'easy'}}},'2027-01-18'],
 ['thu_swap_energy_set',{settings:{start:'2027-01-04'},c2027_01_11:R5(3,2,3,3,2,3),c2027_01_18:R5(3,1,3,3,2,3),d2027_01_28:{sw:{thu:'energy'}}},'2027-01-18'],
 ['energy_low_this_week_only',{settings:{start:'2027-01-04'},c2027_01_18:R5(2,5,5,5,5,5)},'2027-01-18'],
 ['back_low_this_week_only',{settings:{start:'2027-01-04'},c2027_01_18:R5(5,5,2,5,5,5)},'2027-01-18'],
 ['low_last_week_only',{settings:{start:'2027-01-04'},c2027_01_11:R5(1,1,1,1,1,1),c2027_01_18:R5(3,3,3,3,3,3)},'2027-01-18'],
 ['two_weeks_exactly_3_not_low',{settings:{start:'2027-01-04'},c2027_01_11:R5(3,3,3,3,3,3),c2027_01_18:R5(3,3,3,3,3,3)},'2027-01-18'],
 ['partial_ratings',{settings:{start:'2027-01-04'},c2027_01_11:{r:{en:2,sl:null}},c2027_01_18:{r:{en:2}}},'2027-01-18'],
 ['bench_symmetry_and_deltas',{settings:{start:'2027-01-04'},bench:{w0:{hang:30,push:10,toe:'Fingertips',bl:30,br:20,sl:40,sr:38,vest:'Not yet'},w8:{hang:45,push:14,toe:'Palms',bl:30,br:29,sl:40,sr:30,vest:'Yes'},w12:{hang:44.5,push:'',bl:25,br:50,sl:'',sr:20}}},'2027-02-22'],
 ['bench_empty',{settings:{start:'2027-01-04'}},'2027-02-22'],
];
const ciOut=[];
for(const [name,st0,mon] of CI){
  const st={};for(const k in st0)st[k.replace(/^([cd])(\d{4})_(\d\d)_(\d\d)$/,'$1$2-$3-$4')]=st0[k];
  const res=await page.evaluate(([st,mon])=>{const e=__etv,n=__n;e.setS(JSON.parse(JSON.stringify(st)));n.setNow(mon);e.setVD(mon);
    const d=n.dom(e.vCheck());
    const card=[...d.querySelectorAll('.card')].find(c=>c.querySelector('h2')&&c.querySelector('h2').textContent==='What changes next week');
    const suggestions=[...card.querySelectorAll('ul.plain > li')].map(li=>{
      const b=li.querySelector('b');let detail='';for(const nd of li.childNodes){if(nd.nodeType===3)detail+=nd.textContent}
      return{title:b.textContent,detail:detail.trim(),buttons:[...li.querySelectorAll('.row > *')].map(x=>({label:x.textContent,action:x.tagName==='A'?'link':x.dataset.a,day:x.dataset.d,value:x.dataset.v,href:x.tagName==='A'?x.getAttribute('href'):undefined,primary:x.classList.contains('pri')}))}});
    const noteP=d.querySelector('p.note');const symmetry=noteP?noteP.innerHTML.split('<br>'):[];
    const deltas={};for(const b of e.BENCH)for(const cn of ['w8','w12']){const inp=d.querySelector('#bn-'+cn+'-'+b[0]);const sp=inp.parentElement.querySelector('span.small');deltas[b[0]+':'+cn]=sp?{text:sp.textContent,improved:!sp.classList.contains('mute')}:null}
    return{monday:mon,suggestions,symmetry,deltas}},[st,mon]);
  ciOut.push({name,state:st,...res});
}
fs.writeFileSync(path.join(outDir,'checkin.json'),JSON.stringify(ciOut));
console.log('check-in cases',ciOut.length,'suggestions',ciOut.reduce((a,c)=>a+c.suggestions.length,0));

// ---------- action sequences ----------
const ACT=[
 {name:'basic_day_actions',today:'2027-01-04',state:{settings:{start:'2027-01-04'}},steps:[
  {a:'tick',k:'ten:br',vd:'2027-01-04'},{a:'tick',k:'ten:br',vd:'2027-01-04'},{a:'tick',k:'ten:br',vd:'2027-01-04'},
  {a:'all',k:'ten',vd:'2027-01-04'},{a:'all',k:'ten',vd:'2027-01-04'},{a:'tick',k:'ten:cc',vd:'2027-01-04'},{a:'all',k:'ten',vd:'2027-01-04'},
  {a:'all',k:'gym',vd:'2027-01-04'},{a:'all',k:'nonexistent',vd:'2027-01-04'},
  {a:'swap',k:'gym',v:'travel',vd:'2027-01-04'},{a:'tick',k:'gym:swap',vd:'2027-01-04'},{a:'swap',k:'gym',v:'travel',vd:'2027-01-04'},{a:'swap',k:'gym',v:'weather',vd:'2027-01-04'},{a:'swap',k:'gym',v:'busy',vd:'2027-01-04'},
  {a:'swap',k:'thu',v:'easy',vd:'2027-01-07'},{a:'thuswap',d:'2027-01-14',v:'energy',vd:'2027-01-07'},{a:'thuswap',d:'2027-01-14',v:'energy',vd:'2027-01-07'},
  {a:'bk',v:'g',vd:'2027-01-04'},{a:'bk',v:'r',vd:'2027-01-04'},{a:'bk',v:'r',vd:'2027-01-04'},
  {a:'sh',d:'2027-01-05',v:'y',vd:'2027-01-06'},{a:'sh',d:'2027-01-05',v:'y',vd:'2027-01-06'},{a:'sh',d:'2027-01-05',v:'r',vd:'2027-01-06'},
  {a:'tick',k:'yoga:yg',vd:'2027-01-05'},{a:'tick',k:'vest:vw',vd:'2027-01-04'}]},
 {name:'settings_actions',today:'2027-01-06',state:{settings:{start:'2027-01-04'}},steps:[
  {a:'hike',v:'sun',vd:'2027-01-09'},{a:'hike',v:'sat',vd:'2027-01-16'},{a:'hike',v:'sat',vd:'2027-01-09'},
  {a:'hs',v:'1',vd:'2027-01-06'},{a:'hs',v:'1',vd:'2027-01-06'},{a:'hs',v:'1',vd:'2027-01-06'},{a:'hs',v:'1',vd:'2027-01-06'},{a:'hs',v:'-1',vd:'2027-01-06'},{a:'hs',v:'-1',vd:'2027-01-06'},{a:'hs',v:'-1',vd:'2027-01-06'},{a:'hs',v:'-1',vd:'2027-01-06'},{a:'hs',v:'-1',vd:'2027-01-06'},
  {a:'run',v:'next',vd:'2027-01-13'},{a:'run',v:'now',vd:'2027-01-14'},{a:'run',v:'undo',vd:'2027-01-14'},{a:'run',v:'undo',vd:'2027-01-14'},{a:'run',v:'undo',vd:'2027-01-14'},{a:'run',v:'now',vd:'2027-01-16'},
  {a:'easyw',v:'2027-01-18',vd:'2027-01-13'},{a:'easyw',v:'2027-01-25',vd:'2027-01-13'},{a:'easyw',v:'2027-01-18',vd:'2027-01-13'},
  {a:'setv',k:'hike',v:'sun',vd:'2027-01-06'},{a:'setv',k:'unit',v:'kg',vd:'2027-01-06'},{a:'setv',k:'pyr',v:'1',vd:'2027-01-06'},{a:'setv',k:'pyr',v:'0',vd:'2027-01-06'},{a:'setv',k:'unit',v:'lb',vd:'2027-01-06'},
  {a:'set',k:'bw',change:'185.5',tag:'input',type:'number',vd:'2027-01-06'},{a:'set',k:'bw',change:'0',tag:'input',type:'number',vd:'2027-01-06'},{a:'set',k:'bw',change:'-5',tag:'input',type:'number',vd:'2027-01-06'},
  {a:'set',k:'start',change:'2027-01-11',tag:'input',type:'date',vd:'2027-01-06'},{a:'set',k:'start',change:'',tag:'input',type:'date',vd:'2027-01-06'},{a:'set',k:'start',change:'2027-01-06',tag:'input',type:'date',vd:'2027-01-06'},
  {a:'stt',vd:'2027-01-06'},{a:'stn',vd:'2027-01-06'}]},
 {name:'start_helpers_each_weekday',today:'2027-01-03',state:{},steps:[{a:'stt',vd:'2027-01-03'},{a:'stn',vd:'2027-01-03'}]},
 {name:'start_helpers_monday',today:'2027-01-04',state:{},steps:[{a:'stt',vd:'2027-01-04'},{a:'stn',vd:'2027-01-04'}]},
 {name:'start_helpers_saturday',today:'2027-01-09',state:{},steps:[{a:'stn',vd:'2027-01-09'}]},
 {name:'checkin_rating_and_checklists',today:'2027-01-18',state:{settings:{start:'2027-01-04'}},steps:[
  {a:'rate',k:'en',v:'2',vd:'2027-01-18'},{a:'rate',k:'en',v:'2',vd:'2027-01-18'},{a:'rate',k:'en',v:'3',vd:'2027-01-20'},{a:'rate',k:'sl',v:'5',vd:'2027-01-24'},{a:'rate',k:'sl',v:'1',vd:'2027-01-25'},
  {a:'prep',k:'0',vd:'2027-01-18'},{a:'prep',k:'0',vd:'2027-01-18'},{a:'prep',k:'3',vd:'2027-01-18'},{a:'eu',k:'1',vd:'2027-01-18'},{a:'eu',k:'4',vd:'2027-01-18'},{a:'eu',k:'1',vd:'2027-01-18'}]},
 {name:'lift_logging',today:'2027-01-11',state:{settings:{start:'2027-01-04'}},steps:[
  {a:'lw',k:'b1push',change:'52.5',tag:'input',type:'number',vd:'2027-01-11'},{a:'lwe',k:'b1push',vd:'2027-01-11'},{a:'lwe',k:'b1push',vd:'2027-01-11'},
  {a:'lw',k:'h1',change:'100',tag:'input',type:'number',vd:'2027-01-11'},{a:'lwe',k:'h1',vd:'2027-01-11'},
  {a:'lw',k:'b1push',change:'',tag:'input',type:'number',vd:'2027-01-11'},
  {a:'lw',k:'b1pull',change:'40',tag:'input',type:'number',vd:'2027-01-13'},{a:'lwe',k:'b1pull',vd:'2027-01-13'},
  {a:'setv',k:'unit',v:'kg',vd:'2027-01-13'},{a:'lwe',k:'b1pull',vd:'2027-01-13'},{a:'lw',k:'b1squat',change:'60',tag:'input',type:'number',vd:'2027-01-13'},{a:'lwe',k:'b1carry',vd:'2027-01-13'},
  {a:'lw',k:'b1squat',change:'70',tag:'input',type:'number',vd:'2027-01-18'},{a:'lwe',k:'b1squat',vd:'2027-01-18'}]},
 {name:'lift_logging_easy_week_monday',today:'2027-01-11',state:{settings:{start:'2027-01-04',easy:{'2027-01-11':1}}},steps:[
  {a:'lw',k:'b1push',change:'52.5',tag:'input',type:'number',vd:'2027-01-11'},{a:'lwe',k:'b1push',vd:'2027-01-11'}]},
 {name:'benchmarks',today:'2027-01-04',state:{settings:{start:'2027-01-04'}},steps:[
  {a:'bench',c:'w0',k:'hang',change:'35',tag:'input',type:'number',vd:'2027-01-04'},{a:'bench',c:'w0',k:'toe',change:'Fingertips',tag:'select',type:'select-one',vd:'2027-01-04'},
  {a:'bench',c:'w8',k:'hang',change:'50',tag:'input',type:'number',vd:'2027-01-04'},{a:'bench',c:'w8',k:'hang',change:'',tag:'input',type:'number',vd:'2027-01-04'},{a:'bench',c:'w12',k:'vest',change:'Yes',tag:'select',type:'select-one',vd:'2027-01-04'}]},
 {name:'note',today:'2027-01-04',state:{settings:{start:'2027-01-04'}},steps:[{a:'note',change:'felt great',tag:'textarea',type:'textarea',vd:'2027-01-04'}]},
 {name:'actions_preserve_unknown_fields',today:'2027-01-04',state:{settings:{start:'2027-01-04',futureSetting:{x:[1,2,{y:null}]},unit:'lb'},'d2027-01-04':{t:{'ten:br':1},extra:'keep',nested:{a:[1,2,3]},sw:{gym:'weather'}},futureDoc:{a:1},bench:{w0:{hang:1,custom:'z'}}},steps:[
  {a:'tick',k:'ten:cc',vd:'2027-01-04'},{a:'bk',v:'g',vd:'2027-01-04'},{a:'swap',k:'gym',v:'busy',vd:'2027-01-04'},{a:'hs',v:'1',vd:'2027-01-04'},{a:'bench',c:'w0',k:'push',change:'5',tag:'input',type:'number',vd:'2027-01-04'},{a:'easyw',v:'2027-01-11',vd:'2027-01-04'}]},
];
const actOut=[];let nSteps=0;
for(const c of ACT){
  const res=await page.evaluate(async ([c])=>{
    const e=__etv,n=__n;
    const snap=()=>JSON.parse(JSON.stringify(e.getS()));
    n.setNow(c.today);e.setS(JSON.parse(JSON.stringify(c.state)));
    const after=[];
    for(const st of c.steps){
      n.setNow(st.now||c.today);e.setVD(st.vd);
      if(st.change===undefined){const b=document.createElement('button');b.dataset.a=st.a;for(const k of ['k','v','d','c'])if(st[k]!==undefined)b.dataset[k]=st[k];document.body.appendChild(b);b.click();b.remove()}
      else{let el;if(st.tag==='select'){el=document.createElement('select');const o=document.createElement('option');o.textContent=st.change;el.appendChild(o)}else{el=document.createElement(st.tag);if(st.tag==='input')el.type=st.type}
        el.dataset.a=st.a;for(const k of ['k','v','d','c'])if(st[k]!==undefined)el.dataset[k]=st[k];document.body.appendChild(el);el.value=st.change;
        el.dispatchEvent(new Event(st.a==='note'?'input':'change',{bubbles:true}));
        if(st.a==='note')await new Promise(r=>setTimeout(r,900));el.remove()}
      after.push(snap())}
    return after},[c]);
  actOut.push({name:c.name,today:c.today,initial:c.state,steps:c.steps,after:res});nSteps+=c.steps.length;
}
// ensureStart on boot (real boot path)
const boot=[];
for(const today of ['2027-01-03','2027-01-04','2027-01-05','2027-01-09']){
  const p2=await (await browser.newContext({timezoneId:process.env.ETV_TZ||'America/New_York'})).newPage();
  const [y,m,d]=today.split('-').map(Number);
  await p2.addInitScript(([ms])=>{const R=Date;window.__NOW=ms;class F extends R{constructor(...a){if(a.length)super(...a);else super(window.__NOW)}static now(){return window.__NOW}};window.Date=F},[Date.UTC(y,m-1,d,17)]);
  await p2.goto('file://'+path.resolve(html));await p2.waitForTimeout(300);
  boot.push({today,settings:JSON.parse(await p2.evaluate(()=>localStorage.getItem('etv-v1')))});await p2.context().close();
}
fs.writeFileSync(path.join(outDir,'actions.json'),JSON.stringify({sequences:actOut,boot}));
console.log('action sequences',actOut.length,'steps',nSteps,'boot',boot.length);

// ---------- misc cases: content strings via original templates ----------
fs.writeFileSync(path.join(outDir,'meta.json'),JSON.stringify({generated:'by Tools/make_golden.js from the web app internals',scenarios:scenarios.map(s=>s.name)}));
if(errs.length)console.log('PAGE ERRORS',[...new Set(errs)].slice(0,5));
await browser.close();
})();
