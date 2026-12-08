(function(root){'use strict';
const valid=x=>typeof x==='number'&&Number.isFinite(x)&&![-999,-9999,-99999,-999999].includes(x);
const labels={action:'Action',minor:'Minor flood',moderate:'Moderate flood',major:'Major flood'};
function classification(g,now=Date.now()){
  const time=Date.parse(g.observed_time),age=(now-time)/3600000;
  if(g.match!=='MATCHED'||g.stale_reference||!g.observed_usable||!Number.isFinite(age)||age< -1/6||age>24)return 'Not assessed';
  // Only the same gauge's instantaneous observation and compatible threshold
  // units are compared. USGS daily means and forecast statuses are never used.
  for(const field of ['stage_ft','flow_cfs']){
    const ordered=field==='stage_ft'?g.stage_thresholds_ordered:g.flow_thresholds_ordered;
    const levels=(g.thresholds||[]).filter(t=>valid(t[field]));
    if(!ordered||!valid(g[field])||!levels.some(t=>t.category==='minor'))continue;
    const reached=levels.filter(t=>g[field]>=t[field]);
    return reached.length?labels[reached.at(-1).category]+' threshold reached':'Below minor flood threshold';
  }
  return 'Threshold comparison unavailable';
}
function dischargeReferences(g){
  if(!g||g.match!=='MATCHED'||g.stale_reference||!g.flow_thresholds_ordered)return [];
  const colors={action:'#806a19',minor:'#a96705',moderate:'#c44d12',major:'#9e2950'},groups=[];
  for(const t of g.thresholds||[]){
    if(!valid(t.flow_cfs)||t.flow_cfs<0||!labels[t.category])continue;
    const old=groups.find(g=>g.flow_cfs===t.flow_cfs);
    if(old){old.label+=' / '+labels[t.category];old.color=colors[t.category];}
    else groups.push({flow_cfs:t.flow_cfs,label:labels[t.category],color:colors[t.category]});
  }
  return groups;
}
function referenceMode(date,latest,inCoverage=true){
  if(!inCoverage||!/^\d{4}-\d{2}-\d{2}$/.test(date||'')||date>latest)return 'unavailable';
  return date===latest?'current':'historical';
}
const api={valid,labels,classification,dischargeReferences,referenceMode};if(typeof module==='object'&&module.exports)module.exports=api;else root.FloodContextModel=api;
})(typeof window!=='undefined'?window:globalThis);
