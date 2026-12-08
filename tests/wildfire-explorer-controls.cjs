// Exercise the real wildfire host and accepted Streamflow adapter together.
const assert=require('node:assert/strict'),fs=require('node:fs'),vm=require('node:vm');
const M=require('../scripts/wildfire-assets/wildfire-model.js');
const controls={},docEvents={},winEvents={},outgoing=[],flowMessages=[];
class Event{constructor(type,extra={}){this.type=type;Object.assign(this,extra);}}
function el(value='',options=[]){const handlers={},attributes={};return{value,options:options.map(value=>({value})),style:{},dataset:{},open:false,textContent:'',children:[],
 addEventListener(t,f){(handlers[t]??=[]).push(f);},dispatchEvent(e){for(const f of handlers[e.type]||[])f(e);this['on'+e.type]?.(e);},
 append(n){this.children.push(n);if(n.tag==='option'){this.options.push(n);if(!this.value)this.value=n.value;}},after(){},before(){},closest(){return null;},querySelectorAll(){return[];},querySelector(){return null;},
 setAttribute(k,v){attributes[k]=v;},getAttribute(k){return attributes[k]??(k==='src'?this.src:null);},
 set innerHTML(v){this.html=v;if(v.includes('summary-window'))controls['summary-window']=el('1',['1','7','30']);if(v.includes('context-metric'))controls['context-metric']=el();},get innerHTML(){return this.html||'';},
 classList:{contains(){return false;}},setRadius(){},scrollIntoView(){}};}
for(const [id,value,options]of [['date','2026-10-05'],['compare','single',['single','7','30']],['region','AZNM',['AZNM','AZ','NM']],['storm-window','1',['1','7','30']],['storm-timing','prism',['prism','utc']],['circulation-period','7',['1','7','30']],['streamflow-view-window','7',['1','7','30','90']],['streamflow-view-region','AZNM',['AZNM','AZ','NM']]])controls[id]=el(value,options);
for(const id of ['wildfire-panel','wildfire-frame','streamflow-panel','streamflow-frame','timeline','timeline-title','wildfire-shared-caption'])controls[id]=el();
controls['timeline-title'].parentElement=el();controls['wildfire-frame'].contentWindow={postMessage:m=>outgoing.push(m)};controls['streamflow-frame'].contentWindow={postMessage:m=>flowMessages.push(m)};
const document={getElementById:id=>controls[id]||null,querySelector:s=>s.startsWith('script')?({src:s.includes('explorer-streamflow')?'http://local.test/explorer-streamflow.js':'http://local.test/explorer-context.js'}):null,createElement:tag=>{const x=el();x.tag=tag;return x;},
 addEventListener(t,f){(docEvents[t]??=[]).push(f);},dispatchEvent(e){for(const f of docEvents[e.type]||[])f(e);}};
const window={addEventListener(t,f){(winEvents[t]??=[]).push(f);}},parent={postMessage(){},document:{getElementById:()=>({max:'2026-10-05'})}};
const emit=()=>document.dispatchEvent(new Event('swc:daily-selection',{detail:{date:controls.date.value,region:controls.region.value}}));
for(const id of ['compare','region'])controls[id].addEventListener('change',emit);document.addEventListener('swc:request-selection',emit);
const context={document,window,parent,location:{origin:'http://local.test',href:'http://local.test/current/index.html?archiveToken=1'},URL,Event,CustomEvent:Event,
 WildfireModel:M,requestAnimationFrame:f=>f(),MutationObserver:class{observe(){}},fetch:async()=>({ok:true,json:async()=>({months:{}})}),console};
vm.createContext(context);
vm.runInContext(fs.readFileSync('scripts/streamflow-assets/explorer-streamflow.js','utf8'),context);
vm.runInContext(fs.readFileSync('scripts/wildfire-assets/explorer-context.js','utf8'),context);
function message(source,data,origin='http://local.test'){for(const f of winEvents.message||[])f({origin,source,data});}
assert.equal(controls['summary-window'],undefined,'No redundant summary selector');assert.equal(controls['context-metric'],undefined,'No extra activity selector');
assert.equal(controls['wildfire-frame'].src,undefined,'Closed wildfire panel must not load its iframe');
controls['wildfire-panel'].open=true;controls['wildfire-panel'].dispatchEvent(new Event('toggle'));
assert.ok(controls['wildfire-frame'].src.endsWith('wildfire/index.html?embedded=1'));
message(controls['wildfire-frame'].contentWindow,{type:'swc:wildfire-ready'});
assert.equal(outgoing.at(-1).date,'2026-10-05');assert.equal(outgoing.at(-1).days,1);
controls.compare.value='7';controls.compare.dispatchEvent(new Event('change'));
assert.equal(controls.compare.value,'7');assert.equal(controls['storm-window'].value,'7');assert.equal(controls['streamflow-view-window'].value,'7');assert.equal(outgoing.at(-1).days,7);assert.equal(controls.date.value,'2026-10-05');
controls['storm-window'].value='30';controls['storm-window'].dispatchEvent(new Event('change'));
assert.equal(controls.compare.value,'30');assert.equal(controls['streamflow-view-window'].value,'30');assert.equal(outgoing.at(-1).days,30);
assert.equal(controls['circulation-period'].value,'7','Weather mean period remains an explicitly separate choice');
controls.compare.value='single';controls.compare.dispatchEvent(new Event('change'));
assert.equal(controls['streamflow-view-window'].value,'7','Accepted single-day flow default is seven days');
controls['streamflow-view-window'].value='90';controls['streamflow-view-window'].dispatchEvent(new Event('change'));
assert.equal(controls.compare.value,'single');assert.equal(outgoing.at(-1).days,1,'90-day flow is not sent to other products');
controls['streamflow-view-region'].value='NM';controls['streamflow-view-region'].dispatchEvent(new Event('change'));
assert.equal(controls.region.value,'NM');assert.equal(outgoing.at(-1).region,'NM');
controls['storm-timing'].value='utc';controls['storm-timing'].dispatchEvent(new Event('change'));assert.equal(outgoing.at(-1).timing,'utc');
controls.date.value='2025-01-31';emit();assert.equal(outgoing.at(-1).date,'2025-01-31');
const before=outgoing.length;message({}, {type:'swc:wildfire-ready'});message(controls['wildfire-frame'].contentWindow,{type:'swc:wildfire-ready'},'https://bad.example');assert.equal(outgoing.length,before);
message(controls['wildfire-frame'].contentWindow,{type:'swc:wildfire-state',state:{type:'RX',activity:'out',minimum:'100',search:'Test'}});emit();assert.equal(outgoing.at(-1).state.type,'RX');assert.equal(outgoing.at(-1).state.activity,'out');
assert.deepEqual(M.sharedWindow('2025-01-01',1,'prism'),{start:'2024-12-31T12:00:00.000Z',end:'2025-01-01T12:00:00.000Z'});
assert.deepEqual(M.sharedWindow('2024-03-01',7,'utc'),{start:'2024-02-24T00:00:00.000Z',end:'2024-03-02T00:00:00.000Z'});
assert.throws(()=>M.sharedWindow('2025-02-30',7,'utc'));assert.throws(()=>M.sharedWindow('2025-01-01',90,'utc'));
assert.equal(M.inPeriod({discovered:'2024-01-01T00:00:00Z',out:null},'2026-09-29T12:00:00Z','2026-10-06T12:00:00Z',false),false,'Loading the previous source year must not import older unknown-out fires into the summary');
assert.equal(M.covered([{start:'2024-10-01',end_exclusive:'2025-10-01'},{start:'2025-10-01',end_exclusive:'2026-10-01'}],'2025-09-25T00:00:00.000Z','2025-10-02T00:00:00.000Z'),true);
assert.equal(M.covered([{start:'2024-10-01',end_exclusive:'2025-09-01'},{start:'2025-10-01',end_exclusive:'2026-10-01'}],'2025-08-25T00:00:00.000Z','2025-10-02T00:00:00.000Z'),false);
console.log('PASS: real shared-period/region adapters, lazy wildfire loading, independent weather means/90-day flow, timing, calendar boundaries and message-source guards.');
