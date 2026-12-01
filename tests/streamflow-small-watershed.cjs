const assert=require('node:assert/strict'),M=require('../scripts/streamflow-small-watershed-assets/group-model.js');
assert.equal(M.includes('candidate',['candidate'],'candidate'),true);assert.equal(M.includes('regional',['candidate'],'candidate'),false);
assert.equal(M.includes('regional',['candidate'],'regional'),true);assert.equal(M.includes('candidate',['candidate'],'regional'),false);
assert.equal(M.includes('candidate',['candidate'],'all'),true);assert.equal(M.includes('regional',['candidate'],'all'),true);
assert.equal(M.includes('candidate',['candidate'],'invalid'),false);
console.log('PASS: candidate/regional/all populations are disjoint, exhaustive and reject invalid groups.');
