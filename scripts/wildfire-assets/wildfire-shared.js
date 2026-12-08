// Same-origin bridge; the map never fetches a URL supplied by a message.
(()=>{'use strict';if(new URL(location.href).searchParams.get('embedded')!=='1'||parent===window)return;
// Measure intrinsic content, never viewport/scrollHeight (which cannot shrink).
const main=document.querySelector('main');let heightFrame=0,lastHeight=0;
function reportHeight(){
 if(heightFrame)return;
 heightFrame=requestAnimationFrame(()=>{
  heightFrame=0;if(!main)return;
  const style=getComputedStyle(main),height=Math.ceil(main.getBoundingClientRect().height+(parseFloat(style.marginTop)||0)+(parseFloat(style.marginBottom)||0));
  if(height>0&&Math.abs(height-lastHeight)>=3){lastHeight=height;parent.postMessage({type:'swc:wildfire-height',height},location.origin);}
 });
}
if(main)new ResizeObserver(reportHeight).observe(main);
window.addEventListener('resize',reportHeight);
document.addEventListener('toggle',reportHeight,true);
reportHeight();
window.addEventListener('message',e=>{
 if(e.origin!==location.origin||e.source!==parent||e.data?.type!=='swc:wildfire-selection')return;
 const m=e.data;try{WildfireModel.sharedWindow(m.date,m.days,m.timing);}catch(_){return;}
 if(!['AZNM','AZ','NM'].includes(m.region))return;
 document.dispatchEvent(new CustomEvent('swc:wildfire-context',{detail:m}));
});
document.addEventListener('swc:wildfire-state',e=>parent.postMessage({type:'swc:wildfire-state',state:e.detail},location.origin));
document.addEventListener('swc:wildfire-initialized',()=>{reportHeight();parent.postMessage({type:'swc:wildfire-ready'},location.origin);});
})();
