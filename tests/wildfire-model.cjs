const assert=require('node:assert/strict');
const M=require('../scripts/wildfire-assets/wildfire-model.js');
const base={state:'all',type:'all',search:'',minimum:0,ascending:false};
const rows=[{id:'a',name:'Zero fire',state:'AZ',type:'WF',acres:0,containment:0,perimeter:false},
{id:'b',name:'Unknown',state:'NM',type:'WF',acres:null,perimeter:false},
{id:'c',name:'Prescribed',state:'AZ',type:'RX',acres:200,perimeter:true},
{id:'d',name:'Large',state:'NM',type:'WF',acres:1000,perimeter:true}];
assert.deepEqual(M.filter(rows,base).map(r=>r.id),['d','c','a','b']);
assert.deepEqual(M.filter(rows,{...base,ascending:true}).map(r=>r.id),['a','c','d','b']);
assert.equal(M.filter(rows,{...base,type:'WF'}).length,3);
assert.equal(M.filter(rows,{...base,state:'AZ'}).length,2);
assert.equal(M.filter(rows,{...base,minimum:1000}).length,1);
assert.equal(M.filter(rows,{...base,search:'ZERO'}).length,1);
assert.deepEqual(M.summary(rows),{total:4,wildfire:3,prescribed:1,noPerimeter:2,largest:rows[3]});
assert.equal(M.summary([]).largest,null);
const csv=M.csv([{...rows[0],name:'Fire, "test"',discovered:'2025-01-01T00:00:00Z'}]);
assert.ok(csv.includes('"Fire, ""test"""'));assert.ok(csv.includes('"0","0","false"'));assert.ok(csv.includes('2025-01-01T00:00:00Z'));
console.log('PASS: wildfire filters, missing/zero distinctions, ordering, unique-incident summaries and CSV quoting.');
const end='2025-09-01T00:00:00Z',fire={discovered:'2025-05-01T00:00:00Z',containment:100};
assert.equal(M.status({...fire,out:'2025-08-31T23:59:59Z'},end),'out');
assert.equal(M.status({...fire,out:end},end),'later');
assert.equal(M.status({...fire,out:'2025-09-03T00:00:00Z'},end),'later');
assert.equal(M.status({...fire,out:null},end),'unknown'); // 100% containment is not "out".
assert.equal(M.status({...fire,out:'2025-04-30T00:00:00Z'},end),'conflict');
assert.equal(M.status({...fire,discovered:end},end),'conflict');
assert.equal(M.status({...fire,current:true,out:'2025-09-03T00:00:00Z'},end),'conflict');
assert.equal(M.size(null).label,'Unknown acreage');
for(const [n,r]of [[0,4],[9.99,4],[10,6],[99.99,6],[100,9],[999.99,9],[1000,12],[9999.99,12],[10000,16],[1000000,16]])assert.equal(M.size(n).radius,r);
const big={...rows[3],period_status:'later'},small={...rows[0],period_status:'out'};
assert.ok(M.style(big).radius>M.style(small).radius);
assert.equal(M.style(big,true).radius,M.style(big).radius+2);
assert.ok(M.style(small).fillOpacity<M.style(big).fillOpacity);
assert.equal(M.style({...big,period_status:'unknown'}).dashArray,'2 3');
assert.notEqual(M.style(big).fillColor,M.style({...big,type:'RX'}).fillColor);
assert.equal(M.filter([{...big,period_status:'later'},small],{...base,status:'later'}).length,1);
assert.ok(M.csv([{...fire,period_status:'out',period_end:end}]).includes('period_status,period_start,period_end,period_membership,carry_in'));
console.log('PASS: fire size classes, unknown acreage, status endpoints, contradictory dates, containment independence and persistent selection sizes.');
const start='2025-05-01T00:00:00Z';
let a=M.activity({...fire,out:'2025-08-01T00:00:00Z'},start,end);
assert.equal(a.new,true);assert.equal(a.out,true);assert.equal(a.ongoing,false); // Categories intentionally overlap.
a=M.activity({...fire,discovered:'2025-04-01T00:00:00Z',out:end},start,end);
assert.equal(a.new,false);assert.equal(a.ongoing,true);assert.equal(a.out,false);
a=M.activity({...fire,discovered:'2025-04-01T00:00:00Z',out:start},start,end);
assert.equal(a.out,true);assert.equal(a.ongoing,false); // Out event at inclusive start belongs to the period.
a=M.activity({...fire,out:null},start,end);assert.equal(a.unknown,true);assert.equal(a.ongoing,false);
a=M.activity({...fire,out:'2025-04-01T00:00:00Z'},start,end);assert.equal(a.conflict,true);assert.equal(a.out,false);
const before=M.activity({...fire,out:'2025-06-01T00:00:00Z'},start,end);
const after=M.activity({...fire,out:'2025-06-01T00:00:00Z'},start,'2025-06-01T00:00:00Z');
assert.equal(before.out,true);assert.equal(after.ongoing,true);assert.equal(after.out,false);
const annotated=[{...rows[0],activities:{new:true,out:true}},{...rows[1],activities:{unknown:true}},{...rows[3],activities:{ongoing:true}}];
assert.equal(M.filter(annotated,{...base,activity:'out'}).length,1);
assert.equal(M.filter(annotated,{...base,activity:'all'}).length,3);
assert.equal(M.filter(annotated,{...base,activity:'unknown'}).length,1);
assert.equal(M.inPeriod({...fire,discovered:end},start,end),false);
assert.equal(M.inPeriod({...fire,discovered:'2025-04-01T00:00:00Z',out:'2025-04-20T00:00:00Z'},start,end),false);
assert.equal(M.inPeriod({...fire,discovered:'2025-04-01T00:00:00Z',out:start},start,end),true);
assert.equal(M.filter([{...rows[0],in_period:false}],base).length,0);
console.log('PASS: period-linked activity filters, overlapping categories, carry-in dates, unknown separation and inclusive/exclusive endpoints.');
