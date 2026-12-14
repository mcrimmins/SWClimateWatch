const Progression={
 number:v=>typeof v==='number'&&Number.isFinite(v),
 format:v=>typeof v==='number'&&Number.isFinite(v)?v.toFixed(2):'Unavailable',
 path:(values,x,y)=>{let open=false;return values.map((v,i)=>{if(!Number.isFinite(v)){open=false;return '';}const p=`${open?'L':'M'}${x(i).toFixed(2)},${y(v).toFixed(2)}`;open=true;return p;}).join(' ');},
 csv:rows=>rows.map(row=>row.map(v=>`"${String(v??'').replace(/"/g,'""')}"`).join(',')).join('\r\n'),
 departure:(observed,mean)=>Number.isFinite(observed)&&Number.isFinite(mean)?observed-mean:null
};
if(typeof module!=='undefined')module.exports=Progression;
if(typeof document!=='undefined'){
 const data=JSON.parse(document.getElementById('payload').textContent),el=id=>document.getElementById(id),svg=el('chart');
 const make=(tag,text)=>{const n=document.createElement(tag);n.textContent=text;return n;};
 const shape=(tag,attributes,text)=>{const n=document.createElementNS('http://www.w3.org/2000/svg',tag);Object.entries(attributes).forEach(([k,v])=>n.setAttribute(k,String(v)));if(text!==undefined)n.textContent=text;return n;};
 let current=null;
 function detail(index){if(!current)return;const {ref,curve,x,yMax}=current;index=Math.max(0,Math.min(ref.md.length-1,index));el('day').value=index;
   const date=curve.dates[index],o=curve.observed[index],m=ref.mean[index],difference=Progression.departure(o,m);
   el('detail').textContent=`${date||ref.md[index]} | Observed: ${Progression.format(o)} in. | Reference mean: ${Progression.format(m)} in. | Difference: ${Progression.format(difference)} in. | Middle 50%: ${Progression.format(ref.p25[index])}-${Progression.format(ref.p75[index])} in. | ${ref.n[index]}/30 reference seasons`;
   const old=svg.querySelector('#cursor');if(old)old.remove();svg.append(shape('line',{id:'cursor',x1:x(index),x2:x(index),y1:20,y2:365,stroke:'#bf5e28','stroke-dasharray':'4 3'}));
 }
 function draw(){const region=el('region').value,season=el('season').value,year=Number(el('year').value),view=data.views[`${region}-${season}`],ref=view.reference,curve=view.curves.find(c=>c.year===year);
   const all=[...ref.p75,...ref.mean,...curve.observed].filter(Progression.number),yMax=Math.max(1,...all)*1.08;
   const x=i=>75+i*890/(ref.md.length-1),y=v=>365-v*335/yMax;current={ref,curve,x,yMax};svg.replaceChildren();
   for(let k=0;k<=4;k++){const v=yMax*k/4;svg.append(shape('line',{x1:75,x2:965,y1:y(v),y2:y(v),stroke:'#e0e8ec'}),shape('text',{x:65,y:y(v)+5,'text-anchor':'end','font-size':13,fill:'#526871'},v.toFixed(1)));}
   svg.append(shape('text',{x:75,y:13,'font-size':13,fill:'#526871'},'Cumulative regional mean precipitation (inches)'));
   // Draw each continuous supported reference segment independently.
   let start=0;while(start<ref.md.length){while(start<ref.md.length&&(!Progression.number(ref.p25[start])||!Progression.number(ref.p75[start])))start++;let end=start;while(end<ref.md.length&&Progression.number(ref.p25[end])&&Progression.number(ref.p75[end]))end++;
     if(end>start){const top=Array.from({length:end-start},(_,j)=>`${x(start+j)},${y(ref.p75[start+j])}`),bottom=Array.from({length:end-start},(_,j)=>`${x(end-1-j)},${y(ref.p25[end-1-j])}`);svg.append(shape('polygon',{points:[...top,...bottom].join(' '),fill:'#dce7ed'}));}start=end+1;}
   svg.append(shape('path',{d:Progression.path(ref.mean,x,y),fill:'none',stroke:'#6d8290','stroke-width':2,'stroke-dasharray':'6 4'}),shape('path',{d:Progression.path(curve.observed,x,y),fill:'none',stroke:'#087f8c','stroke-width':3}));
   ref.md.forEach((md,i)=>{if(i===0||md.endsWith('-01')){const label=new Date(`2000-${md}T12:00:00Z`).toLocaleDateString('en-US',{month:'short',...(i===0&&!md.endsWith('-01')?{day:'numeric'}:{})});svg.append(shape('text',{x:x(i),y:395,'text-anchor':'middle','font-size':13,fill:'#526871'},label));}});
   el('status').textContent=`${data.seasons[season].label} ending ${year}: ${curve.state==='NOT_STARTED'?'not started at the cached cutoff':curve.state==='IN_PROGRESS'?'season to date':'season ended'}. ${curve.supported}/${curve.expected} actual days support uninterrupted cumulative observations. Reference: seasons ending 1991-2020.`;
   el('day').max=ref.md.length-1;
   const available=curve.observed.map((v,i)=>Progression.number(v)?i:-1).filter(i=>i>=0);detail(available.length?available.at(-1):0);
   const body=el('table');body.replaceChildren();ref.md.forEach((md,i)=>{const tr=document.createElement('tr');[curve.dates[i]||md,Progression.format(curve.observed[i]),Progression.format(ref.mean[i]),`${Progression.format(ref.p25[i])}-${Progression.format(ref.p75[i])}`,`${ref.n[i]}/30`].forEach(t=>tr.append(make('td',t)));body.append(tr);});
   el('png').href=`figures/${region}-${season}.png`;el('png').textContent=`Download latest-year (${Math.max(...data.years)}) PNG`;
 }
 [...data.years].sort((a,b)=>b-a).forEach(year=>el('year').append(new Option(String(year),year)));
 el('cutoff').textContent=`PRISM through ${data.cutoff}. ${data.operational?'':'Local pilot; no downloads or publication. '}AZ/NM are area-weighted regional averages, not station averages.`;
 ['region','season','year'].forEach(id=>el(id).onchange=draw);el('day').oninput=()=>detail(Number(el('day').value));
 svg.onpointermove=e=>{if(!current)return;const rect=svg.getBoundingClientRect();detail(Math.round(((e.clientX-rect.left)*1000/rect.width-75)*(current.ref.md.length-1)/890));};
 el('csv').onclick=()=>{const {ref,curve}=current;const rows=[['date','region','season','ending_year','observed_cumulative_inches','reference_mean_inches','p25_inches','p75_inches','reference_seasons'],...ref.md.map((md,i)=>[curve.dates[i]||md,el('region').value,el('season').value,curve.year,curve.observed[i],ref.mean[i],ref.p25[i],ref.p75[i],ref.n[i]])];const url=URL.createObjectURL(new Blob([Progression.csv(rows)],{type:'text/csv;charset=utf-8'})),a=document.createElement('a');a.href=url;a.download=`regional-precipitation-${el('region').value}-${el('season').value}-${curve.year}.csv`;a.click();setTimeout(()=>URL.revokeObjectURL(url),1000);};draw();
 if(data.operational&&window.parent!==window){const resize=()=>window.parent.postMessage({kind:'swc-regional-progression-height',height:Math.ceil(document.querySelector('main').getBoundingClientRect().height)},location.protocol==='file:'?'*':location.origin);if(typeof ResizeObserver!=='undefined')new ResizeObserver(resize).observe(document.querySelector('main'));window.addEventListener('resize',resize);document.addEventListener('toggle',resize,true);resize();}
}
