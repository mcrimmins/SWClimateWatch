const {test}=require('node:test');const assert=require('node:assert/strict');
const h=require('./home-impact-maps-pilot.js');
test('coordinates preserve zero and exclude unavailable/out-of-range locations',()=>{
 assert.equal(h.mapped({lat:0,lon:0}),true);assert.equal(h.mapped({lat:null,lon:-110}),false);
 assert.equal(h.mapped({lat:91,lon:0}),false);assert.equal(h.mapped({lat:32,lon:181}),false);
});
test('fire sizes distinguish zero, missing and class boundaries',()=>{
 assert.equal(h.radius(0),4);assert.equal(h.radius(null),5);assert.equal(h.radius(10),7);
 assert.equal(h.radius(100),10);assert.equal(h.radius(1000),14);
});
test('type filtering and reset preserve counts; source links exclude unsafe protocols',()=>{
 const c={reports:{rows:[{type:'HAIL'},{type:'RAIN'}]}};
 assert.equal(h.reports(c,'HAIL').length,1);assert.equal(h.reports(c,'').length,2);
 assert.equal(h.safeURL('javascript:alert(1)'),null);assert.equal(h.safeURL('https://example.org/x'),'https://example.org/x');
 assert.notEqual(h.color('HAIL'),h.color('FLASH FLOOD'));assert.notEqual(h.color('TORNADO'),h.color('RAIN'));
});
test('page initializes counts, selectors, markers and linked selection',()=>{
 const fs=require('node:fs'),vm=require('node:vm');
 class Element{constructor(){this.children=[];this.textContent='';this._value=undefined;}append(...items){this.children.push(...items);}replaceChildren(...items){this.children=items;this._value=undefined;}get value(){return this._value??this.children[0]?.value??'';}set value(v){this._value=String(v);}scrollIntoView(){}}
 const ids=['payload','case','type','layout','window','coverage','note','report-count','fire-count','types','selected','reports-table','fires-table','explorer','separate','combined'];
 const elements=Object.fromEntries(ids.map(id=>[id,new Element()]));
 const report={type:'RAIN',lat:32,lon:-110,valid:'2026-09-07T12:00:00Z',city:'Test',state:'AZ',source:'Public'};
 const fire={name:'Test fire',lat:33,lon:-109,acres:0,discovered:'2026-09-07T12:00:00Z'};
 elements.payload.textContent=JSON.stringify({cases:[{label:'Fixture',window:{date:'2026-09-08',start:'2026-09-01T12:00:00Z',end_exclusive:'2026-09-08T12:00:00Z'},reports:{rows:[report],count:1,complete:true,available_days:8,expected_days:8},fires:{rows:[fire],count:1,complete:true,unmapped:0}}]});
 const markers=[];const layer=()=>({addTo(){return this;},clearLayers(){},bindTooltip(){return this;},on(){return this;}});
 const L={map:()=>({setView(){return this;},removeLayer(){},invalidateSize(){}}),tileLayer:layer,layerGroup:layer,control:{layers:layer},circleMarker:()=>{const m=layer();markers.push(m);return m;}};
 vm.runInNewContext(fs.readFileSync(require.resolve('./home-impact-maps-pilot.js'),'utf8'),{document:{getElementById:id=>elements[id],createElement:()=>new Element()},L,URL,requestAnimationFrame:f=>f(),Option:function(text,value){const e=new Element();e.textContent=text;e.value=value;return e;}});
 assert.equal(elements.type.children.length,2);assert.match(elements['report-count'].textContent,/1 shown/);assert.match(elements.coverage.textContent,/complete/);assert.equal(markers.length,4);
 elements['reports-table'].children[0].children[0].children[0].onclick();assert.equal(elements.selected.children[0].textContent,'RAIN');
 elements.layout.value='combined';elements.layout.onchange();assert.equal(elements.separate.hidden,true);assert.equal(elements.combined.hidden,false);
});
