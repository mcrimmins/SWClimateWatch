const {test}=require('node:test'),assert=require('node:assert/strict'),vm=require('node:vm'),fs=require('node:fs');
const original=fs.readFileSync('scripts/station-explorer-assets/station-chart-tools.js','utf8');
// Run the same bounded adapter used by the isolated pilot.
let adapted=original.replaceAll('day.date<=station.as_of','day.date<=(station.period_end||station.as_of)')
 .replaceAll('station.period_start,station.as_of,day.date','station.period_start,(station.period_end||station.as_of),day.date')
 .replaceAll('${station.as_of}.csv','${station.period_end||station.as_of}.csv');
if(process.argv[2]){adapted=fs.readFileSync(`${process.argv[2]}/station-chart-tools.js`,'utf8');new vm.Script(fs.readFileSync(`${process.argv[2]}/explorer.js`,'utf8'));}
const context={window:{}};vm.runInNewContext(adapted,context);
test('completed monsoon CSV stops September 30 and keeps the snapshot identity',()=>{
 const station={uid:1,sid:'test',name:'Test',state:'AZ',role:'fixed',as_of:'2026-12-14',period:'monsoon',period_start:'2026-06-15',period_end:'2026-09-30'};
 const detail={uid:1,as_of:station.as_of,daily:[{date:'2026-06-14',pcpn:10},{date:'2026-06-15',pcpn:0},{date:'2026-09-30',pcpn:2},{date:'2026-10-01',pcpn:99}]};
 const csv=context.window.SWCStationChartTools.dailyCsv(station,detail);
 assert.ok(csv.includes('2026-06-15'));assert.ok(csv.includes('2026-09-30'));assert.ok(!csv.includes('2026-10-01'));assert.ok(!csv.includes('2026-06-14'));
 assert.equal(csv.trim().split('\r\n').length,3);assert.throws(()=>context.window.SWCStationChartTools.dailyCsv(station,{...detail,as_of:'2026-09-30'}));
});
test('legacy period exports retain their snapshot endpoint',()=>{
 const station={uid:1,as_of:'2026-12-14',period:'7day',period_start:'2026-12-08'};
 const csv=context.window.SWCStationChartTools.dailyCsv(station,{uid:1,as_of:station.as_of,daily:[{date:'2026-12-14',pcpn:0},{date:'2026-12-15',pcpn:9}]});
 assert.ok(csv.includes('2026-12-14'));assert.ok(!csv.includes('2026-12-15'));
});
if(process.argv[2])test('generated page uses matching preset endpoints and exports actual station dates',()=>{
 const root=process.argv[2],html=fs.readFileSync(`${root}/index.html`,'utf8');
 const payload=JSON.parse(html.match(/<script id="explorer-data" type="application\/json">([\s\S]*?)<\/script>/)[1]);
 assert.equal(payload.periods.length,7);
 for(const id of ['monsoon','water_year']){
  const p=payload.periods.find(p=>p.id===id),rows=payload.stations.filter(r=>r.period===id);
  assert.ok(rows.length>0);assert.ok(p.label);assert.ok(p.end<=payload.as_of);
  for(const row of rows){assert.equal(row.period_start,p.start);assert.equal(row.period_end,p.end);assert.equal(row.period_days,p.days);assert.equal(row.as_of,payload.as_of);}
  const row=rows[0],detail=JSON.parse(fs.readFileSync(`${root}/station-details/${row.uid}.json`,'utf8'));
  const csv=context.window.SWCStationChartTools.dailyCsv(row,detail);
  assert.equal(csv.trim().split('\r\n').length,p.days+1);
 }
});
