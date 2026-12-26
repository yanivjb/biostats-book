// Inside a page of the book: tell the page how tall the game is, and open pop-ups on the part of the game that is on the screen.
(() => {
 if (parent === window) return;
 let pending=false,last=0;
 const report=()=>{pending=false;const shell=document.querySelector('.shell')||document.querySelector('main');if(!shell)return;
 const height=Math.ceil(shell.getBoundingClientRect().bottom+scrollY+(document.body.classList.contains('compact-cards')?0:24));
 if(height===last)return;last=height;
 parent.postMessage({type:'biostats-cards-height',height},location.origin==='null'?'*':location.origin);
 };
 const schedule=()=>{if(!pending){pending=true;requestAnimationFrame(report);}};
 new ResizeObserver(schedule).observe(document.querySelector('.shell')||document.body);
 new MutationObserver(schedule).observe(document.body,{childList:true,subtree:true,attributes:true});
 addEventListener('load',schedule);document.fonts?.ready.then(schedule);schedule();

 // The frame is taller than the screen, so the middle of it can be out of sight. Open every pop-up where the reader is looking.
 const place=box=>{
  let frame,bar;
  try{frame=frameElement.getBoundingClientRect();bar=parent.document.getElementById('quarto-header')?.getBoundingClientRect().bottom||0;}catch(e){return;}
  const top=Math.max(0,bar-frame.top),bottom=Math.min(innerHeight,parent.innerHeight-frame.top),seen=bottom-top;
  if(seen<200)return;
  document.documentElement.style.setProperty('--seen',seen+'px');
  box.style.maxHeight=seen-24+'px';box.style.marginBottom='auto';
  box.style.marginTop=top+Math.max(12,(seen-box.offsetHeight)/2)+'px';
 };
 const sizes=new ResizeObserver(list=>list.forEach(({target})=>target.matches(':modal')&&place(target)));
 const find=()=>document.querySelectorAll('dialog').forEach(box=>sizes.observe(box));
 new MutationObserver(find).observe(document.body,{childList:true});find();
})();
