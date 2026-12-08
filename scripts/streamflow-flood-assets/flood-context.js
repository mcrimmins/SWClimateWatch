(async()=>{'use strict';
const $=id=>document.getElementById(id),M=window.FloodContextModel;
const text=(tag,value,cls)=>{const e=document.createElement(tag);e.textContent=value;if(cls)e.className=cls;return e;};
const value=(n,unit)=>M.valid(n)?n.toLocaleString('en-US',{maximumFractionDigits:2})+' '+unit:'Not supplied';
const time=s=>{const t=new Date(s);return Number.isFinite(t.getTime())?t.toLocaleString('en-US',{month:'short',day:'numeric',year:'numeric',hour:'numeric',minute:'2-digit',timeZone:'UTC',timeZoneName:'short'}):'Not supplied';};
let data=null,picked=new URL(location.href).searchParams.get('gauge'),viewDate=null,currentDate=null,inCoverage=true;
const mode=()=>M.referenceMode(viewDate||data?.daily_flow_cutoff,currentDate||data?.daily_flow_cutoff,inCoverage);
const panel=$('flood-context'),chartButton=$('flood-chart-button'),tip=$('flood-chart-tip'),lines=$('flood-chart-lines');
window.SWCFloodChart={levels:id=>lines.checked&&mode()==='current'?M.dischargeReferences(data?.gauges.find(g=>g.id===id)):[]};
document.addEventListener('swc:flood-date-selection',e=>{
 viewDate=e.detail?.date;inCoverage=e.detail?.valid===true;
 if(/^\d{4}-\d{2}-\d{2}$/.test(e.detail?.currentDate||''))currentDate=e.detail.currentDate;
 $('flood-availability').hidden=!inCoverage;tip.hidden=true;paint();redraw();
});
function redraw(){document.dispatchEvent(new CustomEvent('swc:flood-chart-change'));}
chartButton.addEventListener('click',()=>{tip.hidden=true;panel.open=true;panel.scrollIntoView({behavior:matchMedia('(prefers-reduced-motion: reduce)').matches?'instant':'smooth',block:'start'});});
chartButton.addEventListener('pointerenter',()=>{tip.hidden=false;});chartButton.addEventListener('pointerleave',()=>{tip.hidden=true;});
chartButton.addEventListener('focus',()=>{tip.hidden=false;});chartButton.addEventListener('blur',()=>{tip.hidden=true;});
chartButton.addEventListener('keydown',e=>{if(e.key==='Escape')tip.hidden=true;});
lines.addEventListener('change',()=>{updateChart(data?.gauges.find(g=>g.id===picked));redraw();});
function updateChart(g){
 tip.replaceChildren();tip.append(text('strong','NOAA reference thresholds'));
 const usable=g&&['MATCHED','OUT_OF_SERVICE'].includes(g.match);
 if(usable){
   const t=table(['Level','Stage','Discharge']);
   for(const level of g.thresholds||[]){const tr=document.createElement('tr');tr.append(text('td',M.labels[level.category]),text('td',value(level.stage_ft,'ft')),text('td',value(level.flow_cfs,'cfs')));t.body.append(tr);}tip.append(t.table);
   tip.append(text('p','Current reference levels; daily mean flow can hide flood peaks. Click for potential impacts.'));
 }else tip.append(text('p','NOAA flood references are unavailable for this gauge.'));
 const available=mode()==='current'&&M.dischargeReferences(g).length>0;$('flood-lines-control').hidden=!available;
 $('flood-chart-note').textContent=mode()!=='current'?'Current NOAA references only. Historical NOAA observations and threshold overlays are unavailable for the selected date.':
   !usable?'No NOAA flood references for this gauge.':
   !g.threshold_count?'No usable NOAA thresholds are supplied for this gauge.':
   !available?'Stage thresholds are in the Flood references table; they are not plotted on the cfs axis.':
   lines.checked?'Dashed lines: current NOAA discharge references. Daily means can hide flood peaks.':'Optional NOAA discharge references; enabling them expands the flow scale.';
}
document.addEventListener('swc:flood-gauge-selection',e=>{picked=e.detail?.id;paint();});
function table(headings){const table=document.createElement('table'),head=document.createElement('thead'),tr=document.createElement('tr');for(const h of headings){const th=text('th',h);th.scope='col';tr.append(th);}head.append(tr);const body=document.createElement('tbody');table.append(head,body);return {table,body};}
function paint(){
 if(!data)return;const g=data.gauges.find(g=>g.id===picked);if(!g)return;
 updateChart(g);
 const box=$('flood-detail');box.replaceChildren();
 if(g.match!=='MATCHED'&&g.match!=='OUT_OF_SERVICE'){
   box.append(text('p',g.match==='NO_NWPS_RECORD'?'No NOAA NWPS record was returned for this USGS gauge. Flood thresholds and impact descriptions are unavailable.':g.note||'NOAA flood context is unavailable.','flood-note'));
   box.append(text('p','The USGS daily-flow chart remains available. A missing NOAA record does not imply no flood risk.','muted'));return;
 }
 const heading=document.createElement('div');heading.className='flood-heading';heading.append(text('p',g.nwps_name+' · NOAA '+g.lid));
 const link=text('a','Open NOAA gauge, forecasts & alerts ↗','button');link.href=g.source_url;link.target='_blank';link.rel='noopener';heading.append(link);box.append(heading);
 const historical=mode()!=='current';
 const dated=text('p',(historical?'Current reference downloaded '+time(g.fetched_utc):'Latest NOAA snapshot (separate from the Explorer map date): '+time(g.observed_time)+' · reference downloaded '+time(g.fetched_utc))+'.','muted');box.append(dated);
 if(historical)box.append(text('p','Historical NOAA observations are not retained for '+(viewDate||'this date')+'. Current observation values and discharge overlays are hidden. The tables below describe current reference thresholds and potential impacts, not historical conditions.','flood-note'));
 const comparison=M.classification(g);
 if(!historical&&(g.stale_reference||g.match==='OUT_OF_SERVICE'||comparison==='Not assessed'))box.append(text('p',g.match==='OUT_OF_SERVICE'?'NOAA marks this gauge out of service. Reference thresholds are shown; current conditions are not assessed.':g.stale_reference?'Reference refresh is overdue or failed. Retained information is shown; current flood status is not assessed.':'A fresh usable NOAA observation is unavailable in this snapshot. Thresholds remain reference information.','flood-note'));
 const stats=document.createElement('div');stats.className='flood-snapshot';
 if(!historical){for(const [label,v]of [['NOAA observed stage',value(g.stage_ft,'ft')],['NOAA observed discharge',value(g.flow_cfs,'cfs')],['Observation / threshold comparison',comparison]]){const card=document.createElement('div');card.append(text('span',label),text('strong',v));stats.append(card);}box.append(stats);}
 const grid=document.createElement('div');grid.className='flood-grid';
 const threshold=document.createElement('section');threshold.append(text('h4','Published flood thresholds'));
 const t=table(['Level','Gauge stage','Discharge']);
 for(const level of g.thresholds||[]){const tr=document.createElement('tr');tr.className='flood-level '+level.category;const th=text('th',M.labels[level.category]);th.scope='row';tr.append(th,text('td',value(level.stage_ft,'ft')),text('td',value(level.flow_cfs,'cfs')));t.body.append(tr);}
 threshold.append(t.table);
 if(!g.threshold_count)threshold.append(text('p','No usable thresholds are supplied for this location.','muted'));
 threshold.append(text('p','Stage is the water level relative to this gauge’s local datum. It is not water depth or elevation above sea level. Missing discharge thresholds are not converted from stage.','muted'));
 const impacts=document.createElement('section');impacts.append(text('h4','Published potential impacts'));
 impacts.append(text('p','NOAA descriptions of what may occur at these reference levels. These are not reports of impacts occurring now.','muted'));
 const list=document.createElement('div');list.className='flood-impacts';
 for(const item of g.impacts||[]){const row=document.createElement('div');row.className='flood-impact';row.append(text('strong',M.valid(item.stage_ft)?value(item.stage_ft,'ft'):'Level not supplied'),text('p',item.statement));list.append(row);}
 if(!g.impacts?.length)list.append(text('p','No impact descriptions are supplied for this location.','muted'));
 impacts.append(list);grid.append(threshold,impacts);box.append(grid);
 box.append(text('p','The USGS hydrograph shows daily mean discharge ending on '+(viewDate||data.daily_flow_cutoff)+'. NOAA observations have their own timestamp. Forecast values are not displayed or used in these comparisons.','flood-note'));
 const details=document.createElement('details');details.append(text('summary','Source and matching notes'),text('p','Exact USGS ID '+g.id+' → '+g.lid+'; coordinate difference '+value(g.match_distance_km,'km')+'. Thresholds and impacts are the currently supplied reference snapshot, not historical definitions for the chart dates.','muted'));box.append(details);
}
try{
 const response=await fetch('flood-context.json',{cache:'no-cache'});if(!response.ok)throw Error('Could not load the flood-context snapshot.');data=await response.json();
 if(data.pilot!=='swc-flood-context'||data.schema_version!==1||!Array.isArray(data.gauges)||!data.gauges.length||data.gauges.some(g=>!/^USGS-\d{8}$/.test(g.id))||new Set(data.gauges.map(g=>g.id)).size!==data.gauges.length)throw Error('Unexpected flood-context payload.');
 const counts={matched:0,thresholds:0,impacts:0};for(const g of data.gauges){if(g.match==='MATCHED')counts.matched++;if(g.threshold_count)counts.thresholds++;if(g.impact_count)counts.impacts++;}
 $('flood-summary').textContent=counts.matched+'/'+data.gauges.length+' gauges matched · '+counts.thresholds+' with usable thresholds · '+counts.impacts+' with impact descriptions. Built '+time(data.built_utc)+'.';
 const body=$('flood-gauges');
 for(const g of data.gauges){const tr=document.createElement('tr'),cell=document.createElement('td'),button=text('button',g.name);button.type='button';button.addEventListener('click',()=>document.dispatchEvent(new CustomEvent('swc:flood-select',{detail:{id:g.id}})));cell.append(button);tr.append(cell,text('td',g.match==='MATCHED'?g.lid:g.match.replaceAll('_',' ').toLowerCase()),text('td',String(g.threshold_count)),text('td',String(g.impact_count)),text('td',g.observed_usable?'Current snapshot available':'Reference / unavailable'));body.append(tr);}
 if(!picked)picked=data.gauges[0].id;paint();redraw();
}catch(e){$('flood-detail').replaceChildren(text('p',e.message,'flood-note'));$('flood-summary').textContent='Flood-context data unavailable; see the assessment report.';}
})();
