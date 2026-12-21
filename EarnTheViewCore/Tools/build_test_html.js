// Usage: node build_test_html.js <stripped.html> <out.html>
// Makes a test copy of the web app whose main script exposes its internals as window.__etv.
// No plan logic is changed; only an export block is inserted before the closing brace of the main script block.
const fs=require('fs');
const [,, inp, out]=process.argv;
let h=fs.readFileSync(inp,'utf8');
const tail='\n}\n</script>\n</body>';
const i=h.lastIndexOf(tail);
if(i<0) throw new Error('tail not found');
const expose=`
window.__etv={plan,P,cfg,runFor,runBack,weekOf,weekMon,dn,add,monday,dow,nextMon,today,short,dayCount,sessCount,swapOf,lineFor,lastLifts,liftRow,hvRow,conv,hingeCtl,runCtl,vCheck,vToday,vBack,vGuide,vSetup,vWhy,vPlan,vWeek,hikeDow,
 BLK,HINGE,STAGES,RUN,LONG,TEN,PRE,POST,TENV,VID,YOGA,SWN,SW,BK,SH,CHK,BENCH,TRIP,PREP,RULES,EXC,BL,VIDS,DEMO,GIF,GIFSRC,GIFAR,
 lastBk,ivPh,ensureStart,getS:()=>S,setS:o=>{S=o;saveLocal()},setVD:v=>{VD=v},getVD:()=>VD,paint,dayDoc,setCfg};`;
h=h.slice(0,i)+expose+h.slice(i);
fs.writeFileSync(out,h);
