const assert=require('node:assert/strict'),fs=require('node:fs'),vm=require('node:vm');
for(const [file,type]of [['scripts/wildfire-assets/wildfire-shared.js','swc:wildfire-height'],['scripts/nws-hazards-assets/hazards.js','swc:hazard-height']]){
 let height=1100,next=0,observed;const pending=new Map(),messages=[],events={};
 const main={getBoundingClientRect:()=>({height})};
 const window={addEventListener:(name,cb)=>{events[name]=cb}},parent={postMessage:(m,origin)=>messages.push({m,origin})};
 const document={querySelector:selector=>selector==='main'?main:null,getElementById:()=>null,body:{classList:{add(){}}},addEventListener:(name,cb)=>{events[name]=cb}};
 const context={window,parent,document,URL,URLSearchParams,location:{href:'https://example.test/viewer/?embedded=1',search:'?embedded=1',origin:'https://example.test'},
  requestAnimationFrame:cb=>{const id=++next;pending.set(id,cb);return id},getComputedStyle:()=>({marginTop:'0px',marginBottom:'0px'}),
  ResizeObserver:class{constructor(cb){this.cb=cb;events.observe=cb}observe(node){observed=node}},
  L:{map(){throw Error('stop after bridge setup')}}};
 try{vm.runInNewContext(fs.readFileSync(file,'utf8'),context)}catch(e){if(e.message!=='stop after bridge setup')throw e}
 const flush=()=>{const callbacks=[...pending.values()];pending.clear();callbacks.forEach(cb=>cb())};
 assert.equal(observed,main,'Observe intrinsic main content rather than the viewport');
 flush();assert.equal(messages.at(-1).m.type,type);assert.equal(messages.at(-1).m.height,1100);assert.equal(messages.at(-1).origin,'https://example.test');
 height=700;events.observe();events.resize();assert.equal(pending.size,1,'Batch duplicate layout notifications');flush();assert.equal(messages.at(-1).m.height,700,'Shrink after filtering or closing details');
 const count=messages.length;events.resize();flush();assert.equal(messages.length,count,'Parent resize must not create a feedback loop');
 height=701;events.observe();flush();assert.equal(messages.length,count,'Ignore subpixel/tiny differences');
 height=0;events.observe();flush();assert.equal(messages.length,count,'Do not collapse a temporarily hidden frame to zero');
 height=1700;events.toggle();flush();assert.equal(messages.at(-1).m.height,1700,'Expanded help or incident details remain visible');
}
console.log('PASS: intrinsic frame growth/shrink, hidden frames, batched updates and resize-loop guards.');
