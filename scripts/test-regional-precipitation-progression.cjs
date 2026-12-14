const {test}=require('node:test'),assert=require('node:assert/strict'),p=require('./regional-precipitation-progression.js');
test('chart gaps and unavailable values do not become zero',()=>{
 assert.equal(p.path([0,1,null,3],x=>x,y=>y),'M0.00,0.00 L1.00,1.00  M3.00,3.00');
 assert.equal(p.format(null),'Unavailable');assert.equal(p.format(0),'0.00');assert.equal(p.departure(null,1),null);
});
test('CSV escapes strings, preserves zero and leaves missing blank',()=>{
 assert.equal(p.csv([['a"b',0,null]]),'"a""b","0",""');
});
