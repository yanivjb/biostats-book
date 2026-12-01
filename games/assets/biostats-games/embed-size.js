// Share content height with the book, including after filters or puzzle navigation.
(() => {
 if (parent === window) return;
 let pending=false,last=0;
 const report=()=>{pending=false;const shell=document.querySelector('.shell')||document.querySelector('main');if(!shell)return;
 const height=Math.ceil(shell.getBoundingClientRect().bottom+scrollY+24);
 if(height===last)return;last=height;
 parent.postMessage({type:'biostats-cards-height',height},location.origin==='null'?'*':location.origin);
 };
 const schedule=()=>{if(!pending){pending=true;requestAnimationFrame(report);}};
 new ResizeObserver(schedule).observe(document.querySelector('.shell')||document.body);
 new MutationObserver(schedule).observe(document.body,{childList:true,subtree:true,attributes:true});
 addEventListener('load',schedule);document.fonts?.ready.then(schedule);schedule();
})();
