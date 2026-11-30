const fs=require('node:fs'),assert=require('node:assert/strict'),path=require('node:path');
const M=require('../scripts/wildfire-assets/wildfire-model.js');
const root=process.argv[2]||'data/diagnostics/daily-explorer-wildfire',read=f=>JSON.parse(fs.readFileSync(f,'utf8'));
const catalog=read(path.join(root,'wildfire/wildfire-data.json')),parts=new Map(catalog.cases.map(c=>[c.id,read(path.join(root,'wildfire',c.data))]));
const context=read(path.join(root,'context-catalog.json'));let checks=0;
for(const file of Object.values(context.months)){
 const days=read(path.join(root,file)).days;
 for(const day of [days[0],days.at(-1)])for(const timing of ['prism','utc'])for(const n of [1,7,30]){
  const w=M.sharedWindow(day.date,n,timing),record=day.wildfire[`${n}|${timing}`],covered=M.covered(catalog.cases,w.start,w.end);assert.equal(record.available,covered);if(!covered)continue;
  const cases=catalog.cases.filter(c=>c.start+'T00:00:00.000Z'<w.end&&c.end_exclusive+'T00:00:00.000Z'>w.start),merged=new Map();
  for(const c of cases)for(const r of parts.get(c.id).incidents){const old=merged.get(r.id);if(!old||(r.updated||'')>(old.updated||''))merged.set(r.id,r);}
  for(const region of ['AZNM','AZ','NM']){
   const rows=[...merged.values()].filter(r=>r.type==='WF'&&(region==='AZNM'||r.state===region)&&M.inPeriod(r,w.start,w.end,false));
   const a=rows.map(r=>M.activity(r,w.start,w.end));for(const k of ['new','ongoing','out','unknown']){assert.equal(record.regions[region][k],a.filter(x=>x[k]).length,`${day.date} ${n} ${timing} ${region} ${k}`);checks++;}
  }
 }
}
assert.equal(M.covered(catalog.cases,'1899-01-01T00:00:00.000Z','1899-01-02T00:00:00.000Z'),false);
console.log(`PASS: ${checks} real-data timeline/widget count comparisons across month/year endpoints, regions, timing and 1/7/30-day intervals.`);
