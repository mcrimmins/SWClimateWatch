/* Local data only. Base tiles are the only automatic browser network requests. */
const HomeImpact = {
  mapped:r=>Number.isFinite(r.lat)&&Math.abs(r.lat)<=90&&Number.isFinite(r.lon)&&Math.abs(r.lon)<=180,
  radius:acres=>!Number.isFinite(acres)?5:acres<10?4:acres<100?7:acres<1000?10:14,
  color:type=>/TORNADO/.test(type)?'#b32b3c':/FLOOD|RAIN/.test(type)?'#146fba':/HAIL/.test(type)?'#278047':/SNOW|ICE/.test(type)?'#7657af':/WND|WIND|DUST|DOWNBURST/.test(type)?'#93601f':'#596b75',
  reports:(c,type)=>c.reports.rows.filter(r=>!type||r.type===type),
  text:v=>v===null||v===undefined?'Unavailable':String(v),
  safeURL:url=>{try{const u=new URL(url);return u.protocol==='https:'?u.href:null;}catch{return null;}}
};
if(typeof module!=='undefined')module.exports=HomeImpact;
if(typeof document!=='undefined'){
const data=JSON.parse(document.getElementById('payload').textContent),el=id=>document.getElementById(id);
const maps=['reports-map','fires-map','combined-map'].map(id=>L.map(id).setView([34,-109],5));
const tiles=maps.map(()=>L.tileLayer('https://tile.openstreetmap.org/{z}/{x}/{y}.png',{maxZoom:18,attribution:'&copy; OpenStreetMap contributors'}));
tiles[0].addTo(maps[0]);tiles[1].addTo(maps[1]);
const layers=maps.map(m=>[L.layerGroup().addTo(m),L.layerGroup().addTo(m)]);
L.control.layers(null,{'Storm reports':layers[2][0],'Wildfire discoveries':layers[2][1]},{collapsed:false}).addTo(maps[2]);
const make=(tag,text)=>{const n=document.createElement(tag);n.textContent=HomeImpact.text(text);return n;};
function select(r,fire){
 const d=el('selected');d.replaceChildren(make('strong',fire?r.name:r.type));
 const lines=fire?[['State',r.state],['Discovery (UTC)',r.discovered],['Latest reported acres',r.acres],['Recorded out (UTC)',r.out],['Record updated (UTC)',r.updated]]:
 [['Location',`${r.city}, ${r.state}`],['Event time (UTC)',r.valid],['Reported magnitude',`${r.magnitude??'Unavailable'} ${r.unit??''}`],['Reporting source',r.source],['Report text',r.remark]];
 lines.forEach(([k,v])=>d.append(make('p',`${k}: ${HomeImpact.text(v)}`)));
 const url=HomeImpact.safeURL(fire?r.source_url:r.source_record);
 if(url){const a=make('a','Open source record');a.href=url;a.target='_blank';a.rel='noopener';d.append(a);}
}
function point(r,fire){const options={radius:fire?HomeImpact.radius(r.acres):5,color:fire?'#a84216':HomeImpact.color(r.type),fillColor:fire?'#df6b20':HomeImpact.color(r.type),fillOpacity:.7,weight:2,dashArray:fire&&!Number.isFinite(r.acres)?'3 3':null};
 const p=L.circleMarker([r.lat,r.lon],options);p.bindTooltip(make('span',fire?`${r.name} - ${HomeImpact.text(r.acres)} latest acres`:`${r.type} - ${r.city}`));p.on('click',()=>select(r,fire));return p;}
function table(id,rows,fire){const body=el(id);body.replaceChildren();rows.forEach(r=>{const tr=document.createElement('tr');const td=document.createElement('td');const b=make('button',fire?r.name:r.type);b.type='button';b.onclick=()=>{select(r,fire);el('selected').scrollIntoView({block:'nearest'});};td.append(b);tr.append(td);
 (fire?[r.discovered,r.acres,r.out]:[r.valid,`${r.city}, ${r.state}`,r.source]).forEach(v=>tr.append(make('td',v)));body.append(tr);});if(!rows.length){const tr=document.createElement('tr'),td=make('td','No records in available coverage. See coverage status above.');td.colSpan=4;tr.append(td);body.append(tr);}}
function draw(){const c=data.cases[Number(el('case').value)],rows=HomeImpact.reports(c,el('type').value),fires=c.fires.rows;
 el('window').textContent=`Seven-day window: ${c.window.start} through ${c.window.end_exclusive}. Start included; end excluded (12 UTC / 5 a.m. MST endpoints).`;
 el('coverage').textContent=`Storm reports: ${c.reports.complete?'complete':'PARTIAL / UNAVAILABLE'} (${c.reports.available_days}/${c.reports.expected_days} UTC-day files). Wildfire discoveries: ${c.fires.complete?'covered':'UNAVAILABLE'}. Missing coverage is not zero.`;
 el('note').textContent=c.partial_demo?'Controlled partial-coverage demonstration: one cached UTC-day file is omitted in memory only. Original caches are unchanged.':'AZ/NM records only. Lower storm-report activity does not necessarily mean lower wildfire activity.';
 el('report-count').textContent=`${rows.length} shown / ${c.reports.count} available; ${rows.filter(r=>!HomeImpact.mapped(r)).length} without map locations`;
 el('fire-count').textContent=`${c.fires.count} discoveries; ${c.fires.unmapped} without map locations`;
 const counts={};rows.forEach(r=>counts[r.type]=(counts[r.type]||0)+1);el('types').textContent=Object.entries(counts).map(([t,n])=>`${t}: ${n}`).join(' | ')||'No records in available coverage';
 layers.forEach(ls=>ls.forEach(l=>l.clearLayers()));
 rows.filter(HomeImpact.mapped).forEach(r=>{point(r,false).addTo(layers[0][0]);point(r,false).addTo(layers[2][0]);});
 fires.filter(HomeImpact.mapped).forEach(r=>{point(r,true).addTo(layers[1][1]);point(r,true).addTo(layers[2][1]);});
 table('reports-table',rows,false);table('fires-table',fires,true);el('selected').textContent='Click a map point or table button.';
 const wy=Number(c.window.date.slice(0,4))+(Number(c.window.date.slice(5,7))>=10?1:0);
 el('explorer').href=[2025,2026].includes(wy)?`https://cales.arizona.edu/climate/watch/daily-explorer/archive/wy${wy}/`:'https://cales.arizona.edu/climate/watch/pages/daily-explorer.html';
}
function changeCase(){const c=data.cases[Number(el('case').value)];el('type').replaceChildren(new Option('All types',''),...[...new Set(c.reports.rows.map(r=>r.type))].sort().map(t=>new Option(t,t)));draw();}
data.cases.forEach((c,i)=>el('case').append(new Option(`${c.label} - ${c.window.date}`,i)));
el('case').onchange=changeCase;el('type').onchange=draw;el('layout').onchange=()=>{const combined=el('layout').value==='combined';el('separate').hidden=combined;el('combined').hidden=!combined;maps.forEach((m,i)=>{if(combined?i===2:i<2){tiles[i].addTo(m);}else{m.removeLayer(tiles[i]);}});requestAnimationFrame(()=>maps.forEach(m=>m.invalidateSize()));};changeCase();
}
