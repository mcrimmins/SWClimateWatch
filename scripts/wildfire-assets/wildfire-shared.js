// Same-origin bridge; the map never fetches a URL supplied by a message.
(()=>{'use strict';if(new URL(location.href).searchParams.get('embedded')!=='1'||parent===window)return;
window.addEventListener('message',e=>{
 if(e.origin!==location.origin||e.source!==parent||e.data?.type!=='swc:wildfire-selection')return;
 const m=e.data;try{WildfireModel.sharedWindow(m.date,m.days,m.timing);}catch(_){return;}
 if(!['AZNM','AZ','NM'].includes(m.region))return;
 document.dispatchEvent(new CustomEvent('swc:wildfire-context',{detail:m}));
});
document.addEventListener('swc:wildfire-state',e=>parent.postMessage({type:'swc:wildfire-state',state:e.detail},location.origin));
document.addEventListener('swc:wildfire-initialized',()=>parent.postMessage({type:'swc:wildfire-ready'},location.origin));
})();
