// Usage: node gen_content.js <test.html> <out content.json> <out Content.generated.swift>
// Extracts the web app's static content (via the exposed window.__etv internals and the rendered
// Back care / Guide pages), writes a golden content.json and the Swift source that carries the same data.
const fs=require('fs');
const {chromium}=require(process.env.PW||'/opt/node22/lib/node_modules/playwright');
const [,,html,outJson,outSwift]=process.argv;

class T{constructor(t,o){this.t=t;this.o=o}}
const mk=(t,o)=>new T(t,o);
const plain=v=>v instanceof T?Object.fromEntries(Object.entries(v.o).filter(([,x])=>x!==undefined).map(([k,x])=>[k,plain(x)])):Array.isArray(v)?v.map(plain):(v&&typeof v==='object')?Object.fromEntries(Object.entries(v).map(([k,x])=>[k,plain(x)])):v;
const sw=s=>'"'+s.replace(/\\/g,'\\\\').replace(/"/g,'\\"').replace(/\n/g,'\\n').replace(/\r/g,'\\r').replace(/\t/g,'\\t')+'"';
const em=(v,ind)=>{
  if(v===undefined)return null;
  if(v===null)return 'nil';
  if(typeof v==='string')return sw(v);
  if(typeof v==='number')return Number.isInteger(v)?String(v):String(v);
  if(typeof v==='boolean')return String(v);
  const pad='  '.repeat(ind+1),end='  '.repeat(ind);
  if(Array.isArray(v)){ if(!v.length)return '[]'; return '[\n'+v.map(x=>pad+em(x,ind+1)).join(',\n')+'\n'+end+']'}
  if(v instanceof T){const parts=Object.entries(v.o).filter(([,x])=>x!==undefined).map(([k,x])=>pad+k+': '+em(x,ind+1));return v.t+'(\n'+parts.join(',\n')+'\n'+end+')'}
  // plain dict
  const ents=Object.entries(v);if(!ents.length)return '[:]';
  return '[\n'+ents.map(([k,x])=>pad+sw(k)+': '+em(x,ind+1)).join(',\n')+'\n'+end+']';
};

(async()=>{
const b=await chromium.launch();const p=await (await b.newContext({timezoneId:process.env.ETV_TZ||'America/New_York'})).newPage();
p.on('pageerror',e=>{console.error('pageerror',e.message)});
await p.goto('file://'+require('path').resolve(html));
const R=await p.evaluate(()=>{
  const e=__etv;
  const vidIdByUrl={};for(const k in e.VID)vidIdByUrl[e.VID[k][0]]=k;
  const walk=(card)=>{
    const blocks=[];let title='',red=card.classList.contains('flag');
    const li2b=li=>{const c=li.cloneNode(true);const vids=[...c.querySelectorAll('.vids a')].map(a=>vidIdByUrl[a.getAttribute('href')]).filter(Boolean);c.querySelectorAll('.vids,.gs').forEach(x=>x.remove());return{html:c.innerHTML.trim(),videos:vids}};
    for(const ch of card.children){
      const tg=ch.tagName;
      if(tg==='H2'){title=ch.textContent}
      else if(tg==='H3')blocks.push({kind:'subheading',text:ch.innerHTML});
      else if(tg==='P'&&ch.classList.contains('lead'))blocks.push({kind:'lead',text:ch.innerHTML});
      else if(tg==='P'&&ch.classList.contains('hint'))blocks.push({kind:'hint',text:ch.innerHTML});
      else if(tg==='UL'&&ch.classList.contains('plain'))blocks.push({kind:'list',items:[...ch.children].map(li2b)});
      else if(tg==='DETAILS'){const ul=ch.querySelector('ul');const pp=ch.querySelector('p');blocks.push(ul?{kind:'details',summary:ch.querySelector('summary').innerHTML,items:[...ul.children].map(li2b)}:{kind:'details',summary:ch.querySelector('summary').innerHTML,text:pp.innerHTML})}
      else if(tg==='DIV'&&ch.classList.contains('lights'))blocks.push({kind:'lights',lights:[...ch.children].map(d=>({tone:d.className,html:d.querySelector('p').innerHTML}))});
      else if(tg==='TABLE'||tg==='DIV'&&ch.classList.contains('row')){}
      else console.warn('skipped',tg,ch.className);
    }
    return{title,isRedFlag:red,blocks};
  };
  const page=(htmlText,skip)=>{
    const d=document.createElement('div');d.innerHTML=htmlText;
    const band=d.querySelector('.band');
    return{kicker:band.querySelector('.k').innerHTML,title:band.querySelector('h1').innerHTML,lineHTML:band.querySelector('.ln').innerHTML,
      cards:[...d.querySelectorAll('.wrap.sec > .card')].map(walk).filter(c=>!skip.includes(c.title))};
  };
  const pick=(htmlText,titles)=>{const d=document.createElement('div');d.innerHTML=htmlText;return [...d.querySelectorAll('.card')].map(walk).filter(c=>titles.includes(c.title))};
  const raw={};
  for(const k of ['BLK','HINGE','STAGES','RUN','LONG','TEN','PRE','POST','TENV','VID','YOGA','SWN','SW','BK','SH','CHK','BENCH','TRIP','PREP','RULES','EXC','BL','VIDS','DEMO','GIF','GIFSRC','GIFAR'])raw[k]=k==='GIF'?Object.keys(e.GIF):e[k];
  raw.back=page(e.vBack(),[]);
  raw.guide=page(e.vGuide(),['Every exercise, demonstrated','Follow-along videos, in order']);
  e.setS({});e.setVD('2027-01-04');
  raw.extra=[...pick(e.vWhy(),['How hard is “easy”?']),...pick(e.vPlan(),['Hinge rebuild','After Week 12'])];
  return raw;
});
await b.close();
const o=R;
const C={};
C.blocks=o.BLK.slice(1).map((x,i)=>mk('TrainingBlock',{number:i+1,name:x.n,theme:x.th,month:x.mo,machine:x.m,machineDemos:x.mv,funThing:x.fun,
  lifts:mk('BlockLifts',{push:x.L.push,pull:x.L.pull,squat:x.L.squat,carry:x.L.carry,carryDose:x.L.cd,finisher:x.L.fin,pushDemos:x.L.pv,pullDemos:x.L.lv,squatDemos:x.L.sv,carryDemos:x.L.cv,finisherDemos:x.L.fv})}));
C.hingeStages=o.HINGE.slice(1).map(([name,cue])=>mk('HingeStageInfo',{name,cue}));
C.hingeRoadmap=o.STAGES.map(([stage,when,what,moveOn])=>mk('HingeStageRow',{stage,when,what,moveOn}));
C.runTable=o.RUN.slice(1).map(r=>mk('RunTableRow',{reps:r[0],minutes:r[1],maxMinutes:r[2]}));
C.longestRunMinutes=o.LONG.slice(1);
C.morningExercises=o.TEN.map(([id,name,dose,cue,why,t,hold])=>mk('MorningExercise',{id,name,dose,cue,why,timerSeconds:t,isHold:!!hold,demo:o.TENV[id]}));
const flow=a=>a.map(([text,demos])=>mk('FlowStep',{text,demos}));
C.preHikeFlow=flow(o.PRE);C.postHikeFlow=flow(o.POST);
C.videos=Object.entries(o.VID).map(([id,[url,shortName,title]])=>mk('VideoRef',{id,url,shortName,title}));
C.yogaVideos=o.YOGA.map(([title,url])=>mk('YogaVideo',{title,url}));
C.swapLabels=o.SWN;
C.swapGroups=Object.entries(o.SW).map(([id,g])=>mk('SwapGroup',{id,why:g.why,options:Object.keys(g).filter(k=>k!=='why').map(k=>{const x=g[k];return mk('SwapOption',{key:k,label:o.SWN[k],text:x[0],keepsSession:!!x[1],intervals:Array.isArray(x[2])?x[2]:undefined,demos:x[3]})})}));
C.backLights=o.BK.map(([key,name,text])=>mk('TrafficLight',{key,name,text}));
C.shinLights=o.SH.map(([key,name,text])=>mk('TrafficLight',{key,name,text}));
C.checkInQuestions=o.CHK.map(([key,name,action])=>mk('CheckInQuestion',{key,name,action}));
C.benchmarks=o.BENCH.map(([key,name,type,tip])=>mk('BenchmarkDef',{key,name,type,tip}));
C.tripMarkers=o.TRIP;
C.prepItems=o.PREP.map(([text,why])=>mk('PrepItem',{text,why}));
C.rules=o.RULES.map(([title,text,chapter])=>mk('Rule',{title,text,chapter}));
C.excuses=o.EXC.map(([quote,reply])=>mk('Excuse',{quote,reply}));
C.chapters=o.BL.map(([number,title,bullets])=>mk('Chapter',{number,title,bullets}));
C.followAlongVideos=o.VIDS.map(([label,description,url])=>mk('FollowAlongVideo',{label,description,url}));
C.exerciseMedia=o.GIF.map(id=>mk('ExerciseMedia',{id,isIllustration:o.GIFSRC[id]==='drawn',aspectRatio:o.GIFAR[id]}));
C.demoGroups=o.DEMO.map(([title,ids])=>mk('DemoGroup',{title,ids}));
const blk=x=>mk('PageBlock',{kind:x.kind,text:x.text,summary:x.summary,items:x.items&&x.items.map(i=>mk('PageBullet',{html:i.html,videos:i.videos})),lights:x.lights&&x.lights.map(l=>mk('PageLight',{tone:l.tone,html:l.html}))});
const card=c=>mk('PageCard',{title:c.title,isRedFlag:c.isRedFlag,blocks:c.blocks.map(blk)});
const pg=p=>mk('InfoPage',{kicker:p.kicker,title:p.title,lineHTML:p.lineHTML,cards:p.cards.map(card)});
C.backCare=pg(o.back);C.guide=pg(o.guide);C.extraCards=o.extra.map(card);

fs.writeFileSync(outJson,JSON.stringify(plain(C),null,1));
const doc={blocks:'Training blocks 1–3.',hingeStages:'Hinge exercise per stage (index = stage − 1).',hingeRoadmap:'The hinge-rebuild roadmap, stages 0–4.',runTable:'Run/walk table, rows 1–13 (index = row − 1).',longestRunMinutes:'Longest run per table row, rows 1–13.',morningExercises:'The 10, in order.',preHikeFlow:'Pre-hike warm-up flow.',postHikeFlow:'Post-hike cool-down.',videos:'Demo videos by exercise id.',yogaVideos:'The four evening yoga videos, in rotation.',swapLabels:'Swap option key → label.',swapGroups:'Swap options per session kind.',backLights:'Back traffic light.',shinLights:'Shin check-in lights.',checkInQuestions:'Sunday check-in questions.',benchmarks:'Benchmark tests.',tripMarkers:'Trip-ready markers.',prepItems:'“Before Week 1” list.',rules:'The twelve rules.',excuses:'The excuse audit.',chapters:'Chapter bottom lines.',followAlongVideos:'Follow-along video list.',exerciseMedia:'Photo/illustration metadata per exercise animation.',demoGroups:'Exercise demo groups for the guide.',backCare:'Back care page.',guide:'Videos + Outdoors page (cards other than the demos and follow-along lists).',extraCards:'Other static cards: easy-scale, hinge rebuild notes, after week 12.'};
const types={blocks:'[TrainingBlock]',hingeStages:'[HingeStageInfo]',hingeRoadmap:'[HingeStageRow]',runTable:'[RunTableRow]',longestRunMinutes:'[Double]',morningExercises:'[MorningExercise]',preHikeFlow:'[FlowStep]',postHikeFlow:'[FlowStep]',videos:'[VideoRef]',yogaVideos:'[YogaVideo]',swapLabels:'[String: String]',swapGroups:'[SwapGroup]',backLights:'[TrafficLight]',shinLights:'[TrafficLight]',checkInQuestions:'[CheckInQuestion]',benchmarks:'[BenchmarkDef]',tripMarkers:'[String]',prepItems:'[PrepItem]',rules:'[Rule]',excuses:'[Excuse]',chapters:'[Chapter]',followAlongVideos:'[FollowAlongVideo]',exerciseMedia:'[ExerciseMedia]',demoGroups:'[DemoGroup]',backCare:'InfoPage',guide:'InfoPage',extraCards:'[PageCard]'};
let s='// GENERATED by Tools/gen_content.js from the web app. Do not edit by hand.\n// Text is verbatim from the JavaScript original (HTML fragments keep their <b>/<a> markup).\nimport Foundation\n\n/// All static text content of the app (verbatim from the web app).\npublic enum Content {\n';
for(const k of Object.keys(types)){s+='  /// '+doc[k]+'\n  public static let '+k+': '+types[k]+' = '+em(C[k],1)+'\n\n'}
s+='}\n';
fs.writeFileSync(outSwift,s);
// Also the ContentBundle struct source
console.log('keys',Object.keys(types).join(','));
})();
