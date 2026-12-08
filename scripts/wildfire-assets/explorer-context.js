/* Local integration: authoritative date, linked summary span and lazy wildfire UI. */
(()=>{'use strict';
const $=id=>document.getElementById(id),origin=location.origin,M=WildfireModel,mainFrame=$('connected-viewer');
const script=document.querySelector('script[src*="explorer-context"]'),root=new URL('.',script.src);
if(mainFrame){
 let saved={open:false,activity:'all',type:'WF',minimum:'0',search:''};
 const button=document.createElement('button');button.textContent='Wildfire events';button.disabled=true;
 function refresh(){button.disabled=!mainFrame.contentDocument?.getElementById('wildfire-panel');}
 function jump(){const target=mainFrame.contentDocument?.getElementById('wildfire-panel');if(!target)return;target.open=true;requestAnimationFrame(()=>{const heading=target.querySelector('summary');heading.tabIndex=-1;heading.focus({preventScroll:true});let y=heading.getBoundingClientRect().top,view=heading.ownerDocument.defaultView;try{while(view.frameElement){y+=view.frameElement.getBoundingClientRect().top;view=view.frameElement.ownerDocument.defaultView;}}catch(_){}view.scrollTo({top:Math.max(0,view.scrollY+y-70),behavior:view.matchMedia('(prefers-reduced-motion: reduce)').matches?'instant':'smooth'});});}
 button.onclick=jump;(document.querySelector('.explorer-jump-nav')||document.querySelector('.archive-controls')).append(button);
 mainFrame.addEventListener('load',refresh);
 window.addEventListener('message',e=>{if(e.origin!==origin||e.source!==mainFrame.contentWindow)return;const token=new URL(mainFrame.src,location.href).searchParams.get('archiveToken'),m=e.data;if(m?.token!==token)return;
  if(m.type==='swc:wildfire-host-ready'){refresh();mainFrame.contentWindow.postMessage({type:'swc:wildfire-restore',state:saved},origin);}
  if(m.type==='swc:wildfire-host-state'&&typeof m.state?.open==='boolean')saved={...saved,...m.state};
 });return;
}
const panel=$('wildfire-panel'),frame=$('wildfire-frame');if(!panel||!frame)return;
let ready=false,context=null,restored=false,syncing=false,lastSent='',state={},catalogPromise=null,contextEpoch=0;
const cache=new Map(),token=new URL(location.href).searchParams.get('archiveToken');
function remember(){if(parent!==window)parent.postMessage({type:'swc:wildfire-host-state',token,state:{...state,open:panel.open}},origin);}
function send(force=false){if(!panel.open||!ready||!context)return;const m={type:'swc:wildfire-selection',...context,state};const encoded=JSON.stringify(m);if(force||encoded!==lastSent){lastSent=encoded;frame.contentWindow.postMessage(m,origin);}}
function activate(){if(!panel.open)return;if(!frame.getAttribute('src')){const url=new URL('wildfire/index.html',root);url.searchParams.set('embedded','1');frame.src=url.href;}send(true);}
// Keep activity context in two fixed rows, leaving the existing header compact.
const layout=$('timeline').closest('.event-timeline-layout');
if(layout){layout.classList.add('has-context-rows');const labels=document.createElement('div');labels.className='context-row-labels';labels.setAttribute('aria-hidden','true');
for(const [name,kind]of [['Fires','fire'],['High flow','flow']]){const label=document.createElement('span');label.textContent=name;label.className='context-label-'+kind;labels.append(label);}layout.append(labels);}
// Standardize only product disclosures; retain legacy date nodes for existing controllers.
const productHeadings=[];
for(const [selector,title,kind]of [['#streamflow-panel','Streamflow and flood context','regional'],['#wildfire-panel','Wildfire events','regional'],['#storm-panel','Local storm reports','regional'],['#hazard-panel','NWS watches, warnings and advisories','regional'],['#circulation-panel','Weather maps','utc'],['details.discussions','Forecast discussions','utc']]){
 const section=document.querySelector(selector),heading=section?.querySelector('summary');if(!heading)continue;
 const legacy=document.createElement('span');legacy.className='product-heading-legacy';legacy.setAttribute('aria-hidden','true');
 while(heading.firstChild)legacy.append(heading.firstChild);
 const name=document.createElement('span');name.className='product-heading-title';name.textContent=title;
 const meta=document.createElement('span');meta.className='product-heading-meta';heading.append(name,meta,legacy);section.classList.add('explorer-product');productHeadings.push({meta,kind});
}
function updateProductHeadings(){if(!context)return;const date=new Date(context.date+'T00:00:00Z').toLocaleDateString('en-US',{month:'short',day:'numeric',year:'numeric',timeZone:'UTC'}),region={AZNM:'Arizona + New Mexico',AZ:'Arizona',NM:'New Mexico'}[context.region];
 for(const {meta,kind}of productHeadings)meta.textContent=kind==='utc'?` · ${date} UTC`:` · ${date} · ${region}`;
}
function synchronize(n){if(syncing||![1,7,30].includes(n))return;syncing=true;for(const [id,value]of [['compare',n===1?'single':String(n)],['storm-window',String(n)]]){const el=$(id);if(el&&el.value!==value){el.value=value;el.dispatchEvent(new Event('change',{bubbles:true}));}}syncing=false;}
function sync(detail){const date=detail?.date||$('date')?.value,region=detail?.region||$('region')?.value,n=$('compare')?.value==='single'?1:Number($('compare')?.value),timing=$('storm-timing')?.value||'prism';try{M.sharedWindow(date,n,timing);}catch(_){return;}if(!['AZNM','AZ','NM'].includes(region))return;
 if(!syncing)synchronize(n);context={date,days:n,region,timing};updateProductHeadings();$('wildfire-shared-caption').textContent=`Shared date ${date} · ${n} day(s) ending on that date · ${region} · ${timing==='prism'?'12 UTC precipitation endpoints':'UTC calendar dates'}. Archived size/footprints are latest records, not daily growth.`;send();renderContext();}
function catalog(){return catalogPromise??=fetch(new URL('context-catalog.json',root),{cache:'no-store'}).then(r=>{if(!r.ok)throw Error('Context catalog unavailable');return r.json();}).catch(e=>{catalogPromise=null;throw e;});}
async function loadMonth(date){const c=await catalog(),month=date.slice(0,7),path=c.months[month];if(!path)return null;if(!cache.has(path))cache.set(path,fetch(new URL(path,root),{cache:'no-store'}).then(r=>{if(!r.ok)throw Error('Context unavailable');return r.json();}).catch(e=>{cache.delete(path);throw e;}));const p=await cache.get(path);return p.days.find(d=>d.date===date)||null;}
let latestDays=new Map();
function detail(day){
 const f=day?.wildfire?.[`1|${context.timing}`],fires=f?.available?f.regions[context.region]:null,flow=day?.flow?.[context.region];
 return {fires,flow:flow?.available&&flow.eligible>0?flow:null};
}
function alignRows(){
 const timeline=$('timeline'),box=timeline.closest('.event-timeline-layout');if(!box)return;
 const day=timeline.querySelector('.day');if(!day)return;const top=box.getBoundingClientRect().top;
 const pairs=[['.event-row-labels span:first-child','.storm-day-summary'],['.event-row-labels span:last-child','.hazard-day-summary'],['.context-label-fire','.context-day-fire'],['.context-label-flow','.context-day-flow']];
 for(const [labelSelector,rowSelector]of pairs){const label=box.querySelector(labelSelector),row=day.querySelector(rowSelector);if(!label||!row)continue;const rect=row.getBoundingClientRect();label.style.top=(rect.top-top+rect.height/2-9)+'px';}
 const selected=timeline.querySelector('.day.selected');if(selected)timeline.scrollLeft=Math.max(0,selected.offsetLeft-timeline.offsetLeft-(timeline.clientWidth-selected.offsetWidth)/2);
}
if(typeof ResizeObserver!=='undefined')new ResizeObserver(()=>requestAnimationFrame(alignRows)).observe($('timeline'));
function decorate(){for(const button of $('timeline').querySelectorAll('.day')){
 const date=button.dataset.reportDate||button.dataset.contextDate||button.title?.slice(0,10);if(!/^\d{4}-\d{2}-\d{2}$/.test(date||''))continue;
 button.dataset.contextDate=date;const {fires,flow}=detail(latestDays.get(date));
 for(const [kind,count,label]of [['fire',fires?.new??null,'New wildfires reported'],['flow',flow?.high??null,'Gauges above 90th percentile']]){
 let row=button.querySelector('.context-day-'+kind);if(!row){row=document.createElement('span');row.className='context-day context-day-'+kind;row.setAttribute('aria-hidden','true');}
 row.textContent=count===null?'?':String(count);button.append(row);
 }
 button.dataset.contextDescription=`New wildfires: ${fires?.new??'unavailable'}. Gauges above 90th percentile: ${flow?`${flow.high} of ${flow.eligible}`:'unavailable'}`;
 const base=(button.getAttribute('aria-label')||date).split(' Activity context:')[0];button.setAttribute('aria-label',base+' Activity context: '+button.dataset.contextDescription+'.');
}requestAnimationFrame(alignRows);}
async function renderContext(){if(!context)return;const epoch=++contextEpoch,selected={...context};const dates=[...$('timeline').querySelectorAll('.day')].map(b=>b.dataset.reportDate).filter(Boolean);dates.push(selected.date);
 try{const pairs=await Promise.all([...new Set(dates)].map(async d=>[d,await loadMonth(d)]));if(epoch!==contextEpoch)return;latestDays=new Map(pairs);decorate();
 }catch(e){if(epoch===contextEpoch){latestDays=new Map();decorate();}}}
function tip(event){const button=event.target.closest?.('.day');if(!button)return;requestAnimationFrame(()=>{
 const tooltip=$('event-timeline-tooltip');if(!tooltip||tooltip.hidden)return;tooltip.querySelector('.context-tip')?.remove();
 const {fires,flow}=detail(latestDays.get(button.dataset.contextDate));const section=document.createElement('section');section.className='context-tip';
 const list=document.createElement('dl');
 for(const [label,count]of [['New wildfires reported',fires?.new??'Unavailable'],['Ongoing at endpoint (dated)',fires?.ongoing??'Unavailable'],['Fires reported out',fires?.out??'Unavailable'],['Out date unknown',fires?.unknown??'Unavailable'],['Flow above 90th percentile',flow?`${flow.high} / ${flow.eligible} gauges`:'Unavailable'],['Flow below 10th percentile',flow?`${flow.low} / ${flow.eligible} gauges`:'Unavailable']]){
 const dt=document.createElement('dt'),dd=document.createElement('dd');dt.textContent=label;dd.textContent=String(count);list.append(dt,dd);}
 section.append(list);const note=document.createElement('small');note.textContent='Daily counts; fire categories overlap. Flow uses eligible gauges and calendar-day statistics. ? means unavailable.';section.append(note);tooltip.append(section);
 const rect=tooltip.getBoundingClientRect();if(rect.bottom>innerHeight-12)tooltip.style.top=Math.max(12,innerHeight-rect.height-12)+'px';
 });}
for(const event of ['mouseover','focusin'])$('timeline').addEventListener(event,tip);
new MutationObserver(records=>{if(records.some(r=>[...r.addedNodes].some(n=>n.nodeType===1&&['day','storm-day-summary','hazard-day-summary'].some(c=>n.classList.contains(c)))))renderContext();}).observe($('timeline'),{childList:true,subtree:true});
for(const id of ['show-report-row','show-hazard-row'])$(id)?.addEventListener('change',()=>requestAnimationFrame(alignRows));
$('storm-window')?.addEventListener('change',()=>{if(!syncing){synchronize(Number($('storm-window').value));sync();}});
for(const id of ['compare','region','storm-timing'])$(id)?.addEventListener('change',()=>sync());
document.addEventListener('swc:daily-selection',e=>sync(e.detail));
panel.addEventListener('toggle',()=>{activate();remember();});
window.addEventListener('message',e=>{if(e.origin!==origin)return;const m=e.data;
 if(e.source===parent&&m?.type==='swc:wildfire-restore'&&!restored){restored=true;state=m.state||{};panel.open=state.open===true;sync();activate();return;}
 if(e.source!==frame.contentWindow)return;
 if(m?.type==='swc:wildfire-height'&&Number.isFinite(m.height)){
  const height=Math.max(100,Math.min(20000,m.height));
  if(Math.abs(parseFloat(frame.style.height||'0')-height)>=3)frame.style.height=height+'px';
  return;
 }
 if(m?.type==='swc:wildfire-ready'){ready=true;send(true);}
 if(m?.type==='swc:wildfire-state'&&m.state){state={...state,...m.state};remember();}
});
if(parent!==window)parent.postMessage({type:'swc:wildfire-host-ready',token},origin);else restored=true;
document.dispatchEvent(new CustomEvent('swc:request-selection'));sync();
})();
