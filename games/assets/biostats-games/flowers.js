// The flowers on the Games page: one for each chapter, wildflowers for Chapters 1-21 (and a sweet pea) and cut flowers for the extra chapters.
// flowerSvg(chapter, solved) draws the chapter's plant, plus one more plant for each game solved there, and a frame around all of them after the fourth.
// Each flower is on a 120 by 120 square, and its petal colors are at the top of its own block below.
(function () {
const n1=v=>String(Math.round(v*10)/10).replace(/^(-?)0\./,'$1.');
function tf(d,{x=0,y=0,r=0,s=1,sx=s,sy=s}={}){const a=r*Math.PI/180,c=Math.cos(a),n=Math.sin(a);
 return d.replace(/([MLCQZ])([^MLCQZ]*)/g,(m,cmd,rest)=>{if(cmd==='Z')return 'Z';const v=(rest.match(/-?\d*\.?\d+(?:e-?\d+)?/g)||[]).map(Number),o=[];
  for(let i=0;i<v.length;i+=2){const X=v[i]*sx,Y=v[i+1]*sy;o.push(n1(x+X*c-Y*n)+' '+n1(y+X*n+Y*c));}return cmd+o.join(' ').replace(/ -/g,'-');});}
const S={
 round:'M0 0C-.3 -.12 -1 -.42 -1 -.7C-1 -.92 -.6 -1 0 -1C.6 -1 1 -.92 1 -.7C1 -.42 .3 -.12 0 0Z',
 oval:'M0 0C-.7 -.08 -1 -.35 -1 -.55C-1 -.82 -.55 -1 0 -1C.55 -1 1 -.82 1 -.55C1 -.35 .7 -.08 0 0Z',
 heart:'M0 0C-.3 -.12 -1 -.42 -1 -.74C-1 -.98 -.4 -1.08 0 -.9C.4 -1.08 1 -.98 1 -.74C1 -.42 .3 -.12 0 0Z',
 fan:'M0 0C-.4 -.2 -1 -.5 -1 -.74C-.98 -.94 -.5 -1.03 0 -1C.5 -1.03 .98 -.94 1 -.74C1 -.5 .4 -.2 0 0Z',
 lance:'M0 0C-1.2 -.25 -.9 -.68 0 -1C.9 -.68 1.2 -.25 0 0Z',
 point:'M0 0C-.75 -.08 -1.05 -.38 -.95 -.6C-.85 -.8 -.25 -.9 0 -1C.25 -.9 .85 -.8 .95 -.6C1.05 -.38 .75 -.08 0 0Z',
 strap:'M-.45 0C-1 -.35 -1.05 -.75 -.75 -.93C-.5 -1.03 .5 -1.03 .75 -.93C1.05 -.75 1 -.35 .45 0Z',
 xant:'M-.09 0C-.1 -.16 -.14 -.26 -.34 -.38C-.72 -.55 -1.08 -.7 -1 -.88C-.9 -1.04 -.46 -1.07 -.2 -.93L-.1 -.89L0 -1L.1 -.89L.2 -.93C.46 -1.07 .9 -1.04 1 -.88C1.08 -.7 .72 -.55 .34 -.38C.14 -.26 .1 -.16 .09 0Z',
 tooth3:'M-.3 0C-.52 -.3 -1 -.6 -1 -.86C-1 -1 -.7 -1 -.62 -.98C-.45 -.97 -.4 -.93 -.36 -.88C-.28 -1 -.15 -1.03 0 -1.03C.15 -1.03 .28 -1 .36 -.88C.4 -.93 .45 -.97 .62 -.98C.7 -1 1 -1 1 -.86C1 -.6 .52 -.3 .3 0Z',
};
const C={stem:'#557233',leaf:'#9aab6b',leafs:'#53702f',soil:'#a66b2e',gl:'#97b394',gls:'#4d7059'};
class Art{
 constructor(){this.o=[];}
 p(d,fill,stroke,sw=1.1,x=''){this.o.push('<path d="'+d+'"'+(fill?' fill="'+fill+'"':' fill="none"')+(stroke?' stroke="'+stroke+'" stroke-width="'+sw+'"':'')+x+'/>');return this;}
 s(d,sw=2.4,col=C.stem){return this.p(tf(d),null,col,sw);}                                   // a line
 tube(d,w,fill,line,edge=1.1){return this.s(d,w+2*edge,line).s(d,w,fill);}                    // a line with an outline
 sh(k,o,fill,stroke,sw){return this.p(tf(S[k]||k,o),fill,stroke,sw);}                          // a placed shape
 pet(k,x,y,r,L,W,fill,stroke,sw){return this.sh(k,{x,y,r,sx:W,sy:L},fill,stroke,sw);}
 e(x,y,rx,ry,fill,stroke,sw,r=0){return this.sh('M-1 0C-1 -.55 -.55 -1 0 -1C.55 -1 1 -.55 1 0C1 .55 .55 1 0 1C-.55 1 -1 .55 -1 0Z',{x,y,r,sx:rx,sy:ry},fill,stroke,sw);}
 dots(list,r,fill){return this.p(list.map(([x,y,q=r])=>tf('M-1 0C-1 -.55 -.55 -1 0 -1C.55 -1 1 -.55 1 0C1 .55 .55 1 0 1C-.55 1 -1 .55 -1 0Z',{x,y,s:q})).join(''),fill);}
 lines(list,sw,col){return this.p(list.map(([x0,y0,x1,y1])=>tf(`M${x0} ${y0}L${x1} ${y1}`)).join(''),null,col,sw);}
 soil(x0=36,x1=84,y=113){return this.s(`M${x0} ${y}Q${(x0+x1)/2} ${y-3.4} ${x1} ${y}`,2,C.soil);}
 leaf(x,y,r,L,W,{b=0,fill=C.leaf,line=C.leafs,sw=1.2,rib=true}={}){const d=`M0 0C${-1.15+b*.15} -.22 ${-.85+b*.62} -.7 ${b} -1C${.85+b*.62} -.7 ${1.15+b*.15} -.22 0 0Z`;this.sh(d,{x,y,r,sx:W,sy:L},fill,line,sw);
  if(rib)this.sh(`M0 0Q${b*.25} -.5 ${b*.8} -.86`,{x,y,r,sx:W,sy:L},null,line,sw*.6);return this;}
 blade(x0,y0,cx,cy,x1,y1,w,{fill=C.leaf,line=C.leafs,sw=1.2,rib=true}={}){const h=w/2;this.p(tf(`M${x0-h} ${y0}Q${cx-h*1.2} ${cy} ${x1} ${y1}Q${cx+h*1.2} ${cy} ${x0+h} ${y0}Z`),fill,line,sw);if(rib)this.p(tf(`M${x0} ${y0}Q${cx} ${cy} ${x1+(cx-x1)*.12} ${y1+(cy-y1)*.12}`),null,line,sw*.55);return this;}
 toothed(x,y,r,L,W,n=5,{fill=C.leaf,line=C.leafs,sw=1.1,depth=.16,wide=.85}={}){const pr=t=>Math.sin(Math.PI*Math.pow(t,wide)),l=[];
  for(let i=1;i<=n;i++){const t=(i-.28)/n,u=i/n;l.push([-(pr(t)*(1+depth)+.02),-(t+.02),-pr(u)*(1-depth*.25),-u]);}
  let d='M0 0';for(const [a,b,c,e] of l)d+=`L${a} ${b}L${c} ${e}`;for(const [a,b,c,e] of l.slice().reverse())d+=`L${-c} ${e}L${-a} ${b}`;this.sh(d+'Z',{x,y,r,sx:W,sy:L},fill,line,sw);
  let v='M0 0L0 -.88';for(let i=1;i<n;i++){const t=i/n*.82;v+=`M0 ${-t}L${-pr(t+.1)*.68} ${-(t+.13)}M0 ${-t}L${pr(t+.1)*.68} ${-(t+.13)}`;}return this.sh(v,{x,y,r,sx:W,sy:L},null,line,sw*.5);}
 lobed(x,y,r,L,W,n=3,{fill=C.leaf,line=C.leafs,sw=1.1}={}){let a=[],w0=.22;for(let i=0;i<n;i++){const t=.14+i*.62/n,h=.62/n,w=(i===0?.8:1)*(1-.08*i);a.push([t,h,w]);}
  let d='M0 0L'+(-w0*.6)+' -.1';for(const [t,h,w] of a)d+=`C${-w*.6} ${-t} ${-w*1.1} ${-t-.02} ${-w} ${-t-h*.75}C${-w*.8} ${-t-h*1.15} ${-w*.45} ${-t-h*.8} ${-w0} ${-t-h*.92}`;
  d+=`C${-.7} -.84 ${-.42} -1 0 -1C${.42} -1 .7 -.84 ${w0} ${-(a[n-1][0]+a[n-1][1]*.92)}`;for(const [t,h,w] of a.slice().reverse())d+=`C${w*.45} ${-t-h*.8} ${w*.8} ${-t-h*1.15} ${w} ${-t-h*.75}C${w*1.1} ${-t-.02} ${w*.6} ${-t} ${w0*.7} ${-t+.02}`;
  this.sh(d+'Z',{x,y,r,sx:W,sy:L},fill,line,sw);return this.sh('M0 0L0 -.86',{x,y,r,sx:W,sy:L},null,line,sw*.6);}
 g(){return '<g stroke-linecap="round" stroke-linejoin="round">'+this.o.join('')+'</g>';}
}
function at(x,y,r,L){const a=(r-90)*Math.PI/180;return [x+Math.cos(a)*L,y+Math.sin(a)*L];}      // the point L away in direction r (0 = up)
function rng(s){return ()=>{s=(s*16807)%2147483647;return (s-1)/2147483646;};}
const G={fill:C.gl,line:C.gls};                       // blue-green leaves
const FLOWERS = {};
function flower(n, name, latin, draw, turn) { FLOWERS[n] = {name, latin, draw, turn}; }   // turn: in a bed, every second plant faces the other way

// 1. Getting started with R: the book's own flower
flower(1, 'Clarkia', 'Clarkia xantiana', a => { const P='#ec9fc4',L='#b1467c';
 a.soil().s('M57 112C60 92 68 76 71 54C72.5 41 76 27 85 21',2.4).s('M85 21Q91 18.5 93 25M77 33Q83 31 85 37',1.5);
 a.leaf(58.6,101,56,23,3.3,{b:.6}).leaf(61.2,91,-54,26,3.4,{b:-.5}).leaf(64.6,79.5,56,25,3.3,{b:.6}).leaf(68,69,-62,20,3,{b:-.5}).leaf(70.6,58,58,19,2.8,{b:.7});
 for(const [x,y,r,l,w] of [[93,25,170,15,3.3],[85,37,172,17,3.8]])a.pet('lance',x,y,r,l,w,'#c5718c','#7d2f50',1.1).p(tf(`M0 0Q.2 -.5 0 -.85`,{x,y,r,sx:w,sy:l}),null,'#7d2f50',.6);
 a.tube('M71 57Q66 48 54 41',2.2,'#b0707d','#7d2f50',.9);
 for(const [r,l,w] of [[-112,26,12.5],[122,26,12.5],[-34,29,14],[33,29,14]]){const o={x:47,y:39,r,sx:w,sy:l};a.sh('xant',o,P,L,1.15).sh('M0 -.05C-.16 -.3 -.3 -.45 -.34 -.55C-.2 -.52 -.1 -.5 0 -.56C.1 -.5 .2 -.52 .34 -.55C.3 -.45 .16 -.3 0 -.05Z',o,'#d9709f');a.sh('M0 -.3L0 -.82M-.12 -.36Q-.38 -.58 -.52 -.84M.12 -.36Q.38 -.58 .52 -.84',o,null,'#cf6a9b',.7);}
 for(const [r,l] of [[196,15],[172,15.5],[150,13],[222,12]]){const [x,y]=at(47,39,r,l);a.lines([[47,39,x,y]],.9,'#f7dbe8').e(x,y,1.25,2.9,'#8d2756','#5f1739',.5,r+22);}
 for(const [r,l] of [[208,8],[185,8.5],[162,8]]){const [x,y]=at(47,39,r,l);a.lines([[47,39,x,y]],.8,'#f7dbe8').e(x,y,1,1.9,'#e7c3e2','#9a5a8c',.5,r);}
 const [sx,sy]=at(47,39,238,19);a.lines([[47,39,sx,sy]],1.1,'#fbe9f1');for(const r of [-20,60,150,240])a.pet('oval',sx,sy,r,3.6,1.3,'#fffafc','#a65a80',.6);
 a.e(47,39,2.2,2.2,'#b5406f');
});

// 2. Introduction to ggplot: stacked in layers
flower(2, 'Chinese houses', 'Collinsia heterophylla', a => { 
 a.soil().s('M60 112C59 86 61 50 60 12',2.2);
 a.leaf(60,99,-58,25,4.4,{b:-.5}).leaf(60,99,58,25,4.4,{b:.5}).leaf(60,86,-66,14,2.8,{b:-.4}).leaf(60,86,66,14,2.8,{b:.4});
 const fl=(x,y,r,s,sq=1)=>{const U='#f3ecf8',UL='#8f6fae',V='#a45cc0',VL='#6d2f8a';
  for(const q of [-24,24])a.sh('round',{x,y,r:r+q*sq,sx:4.4*s*sq,sy:10*s},U,UL,.95); for(const q of [150,210])a.sh('round',{x,y,r:r+180+(q-180)*sq,sx:5*s*sq,sy:11.5*s},V,VL,.95);
  const d=[];for(const q of [-26,-10,10,26]){const [u,v]=at(x,y,r+q*sq,4.6*s);d.push([u,v]);}a.dots(d,.6*s,'#7b3f99'); a.e(x,y,1.7*s*sq,1.5*s,'#e9d06a','#6d2f8a',.6);};
 const tier=(y,w,s,bract)=>{ a.leaf(60,y+7*s,-74,bract,2,{rib:false}).leaf(60,y+7*s,74,bract,2,{rib:false}); for(const k of [-1,1])a.lines([[60,y+6*s,60+k*w*.78,y+1]],1.2,C.stem);
  fl(60-w,y+1.5,-58,s,.8);fl(60+w,y+1.5,58,s,.8);fl(60-w*.52,y+.5,-22,s,.95);fl(60+w*.52,y+.5,22,s,.95);fl(60,y+2,0,s,1);};
 for(const [x,r] of [[56,-32],[64,32],[60,0]])a.pet('oval',x,16,r,8,2.5,'#c99ad8','#6d2f8a',.95).pet('lance',x,17,r,4,2.2,C.leaf,C.leafs,.8);
 tier(29,11,.72,9);tier(47,15.5,.92,11);tier(69,19,1.1,13);
});

// 3. Reproducible Science: runners make copies of the plant
flower(3, 'Wild strawberry', 'Fragaria virginiana', a => { 
 a.soil(14,108); a.s('M46 110C60 92 86 90 98 108',1.6,'#b4543f');
 a.s('M44 110C36 96 28 88 24 76',1.7).s('M46 110C50 96 60 86 66 80',1.7).s('M45 110C46 84 42 62 40 46',1.7).s('M46 96C54 78 66 66 74 56M50 88C46 78 78 62 88 70',1.5);
 const tri=(x,y,r,s)=>{for(const [q,k] of [[-78,.94],[78,.94],[0,1]])a.toothed(x,y,r+q,19*s*k,8.6*s*k,5,{wide:1.35,depth:.14,sw:1.05});};
 tri(24,77,-14,1);tri(66,81,30,.92);
 a.s('M98 108L97 103',1.3);tri(97,103,0,.42);
 const fl=(x,y,R,t)=>{for(let i=0;i<5;i++)a.pet('lance',x,y,t+36+i*72,R*.94,R*.2,C.leaf,C.leafs,.8);for(let i=0;i<5;i++)a.pet('oval',x,y,t+i*72,R,R*.5,'#fffefa','#93908a',1.1);
  a.e(x,y,R*.3,R*.3,'#eec63c','#a8801a',.9);const d=[];for(let i=0;i<11;i++){const q=at(x,y,i*32.7,R*.4);d.push([q[0],q[1]]);}a.dots(d,R*.055+.25,'#b98a1d');a.dots([[x-1,y-1],[x+1.2,y+.4],[x-.3,y+1.4]],.55,'#a8801a');};
 fl(39,30,18,-6);fl(76,46,14,14);
 a.sh('M0 0C-.55 -.05 -1 -.28 -1 -.55C-1 -.85 -.35 -1 0 -1C.35 -1 1 -.85 1 -.55C1 -.28 .55 -.05 0 0Z',{x:90,y:88,r:0,sx:7.4,sy:17},'#d23b34','#8d1f1d',1.1);
 a.dots([[87,79],[91,76.5],[93.6,80.5],[89.4,82.6],[86.6,75],[90.6,85.4]],.65,'#f6d98a');for(const r of [-70,-28,28,70])a.pet('lance',90,71.5,180+r,6.4,1.7,C.leaf,C.leafs,.8);
});

// 4. Data in R: tidy data
flower(4, 'Tidy tips', 'Layia platyglossa', a => { const Y='#f4c62c',YL='#b98713';
 a.soil().s('M60 112C61 92 58 70 56 42',2.4).s('M60 90C68 82 80 76 87 62',1.9);
 a.leaf(60.2,106,-56,28,3.1,{b:-.9}).leaf(60.2,97,52,23,2.9,{b:.8}).leaf(59.6,85,-48,22,2.7,{b:-.7}).leaf(58,70,42,14,2.2,{b:.6});
 for(const [r,l] of [[-54,8],[-30,10],[-8,11],[14,11],[36,10],[58,8]]){const o={x:88,y:58,r:r+6,sx:3.6,sy:l+3};a.sh('tooth3',o,'#fffdf4',YL,.9).sh('M-.3 0C-.45 -.25 -.72 -.42 -.76 -.55Q0 -.7 .76 -.55C.72 -.42 .45 -.25 .3 0Z',o,Y);}
 a.p(tf('M81 57Q88 53.5 95 58Q95 66 88 67Q81.5 66 81 57Z'),C.leaf,C.leafs,1.1);
 const x=54,y=36,N=12;for(let k=0;k<2;k++)for(let i=k;i<N;i+=2){const o={x,y,r:i*360/N+4,sx:7.9,sy:28-(k?0:1)};a.sh('tooth3',o,'#fffdf6','#a98b45',1).sh('M-.3 0C-.5 -.28 -.86 -.52 -.93 -.66Q-.45 -.75 0 -.7Q.45 -.75 .93 -.66C.86 -.52 .5 -.28 .3 0Z',o,Y).sh('M0 -.3L0 -.66M-.3 -.36L-.42 -.64M.3 -.36L.42 -.64',o,null,'#dba51c',.7);}
 a.e(x,y,9,9,'#e3a01e','#8c6212',1.1);const d=[],q=rng(7);for(let i=0;i<15;i++){const [u,v]=at(x,y,i*24,7);d.push([u,v]);}a.dots(d,1.05,'#5a3a1c');const g=[];for(let i=0;i<9;i++){const [u,v]=at(x,y,i*40+10,3.7);g.push([u,v]);}a.dots(g,.8,'#b9790f');a.dots([[x,y]],1,'#b9790f');
});

// 5. Simple Summaries: the five-number summary
flower(5, 'Fivespot', 'Nemophila maculata', a => { const O='#8e86a6',V='#5b3a93';
 a.soil().s('M58 112C62 92 56 74 53 48',2.2).s('M60 96C70 88 84 84 90 70',1.7);
 a.lobed(59,106,-66,30,8,3).lobed(60,100,66,30,8,3).lobed(59,84,-54,24,6.6,3);
 const fl=(x,y,R,t,sq)=>{const M=(o)=>o;for(const i of [0,2,4,1,3]){const r=t+i*72,o={x,y,r,sx:R*.62,sy:R};a.sh('fan',o,'#fffefb',O,1.15).sh('M0 -.24L0 -.66M-.12 -.26L-.3 -.64M.12 -.26L.3 -.64M-.2 -.3L-.52 -.6M.2 -.3L.52 -.6',o,null,'#c9bfe0',.75).sh('M-.34 -.92C-.4 -.74 -.2 -.64 0 -.64C.2 -.64 .4 -.74 .34 -.92C.2 -.99 -.2 -.99 -.34 -.92Z',o,V);}
  a.e(x,y,R*.2,R*.2,'#e6ecc9','#8b9a55',.9);for(let i=0;i<5;i++){const [u,v]=at(x,y,t+36+i*72,R*.34);a.lines([[x,y,u,v]],.9,'#b7b0c6').e(u,v,R*.052+.35,R*.075+.4,'#40276b',null,0,t+36+i*72);}};
 fl(52,34,28,2);fl(90,62,15,20);
 a.s('M58 92Q42 82 34 74',1.4).pet('point',34,75,-30,9,4,'#f6f3fb',O,1).pet('lance',34,76,-44,7,2,C.leaf,C.leafs,.9).pet('lance',35,76,-12,7,2,C.leaf,C.leafs,.9);
});

// 6. Associations: Part I: lives with nitrogen-fixing bacteria
flower(6, 'Lupine', 'Lupinus nanus', a => { const B='#8090e0',BL='#39439a',W='#5560c0';
 a.soil().s('M60 112C61 90 60 60 60 14',2.6);
 const palm=(x,y,r,s)=>{for(const q of [-128,-94,-62,-31,0,31,62,94,128])a.leaf(x,y,r+q,16.5*s,2.9*s,{sw:1});a.dots([[x,y]],1.3,C.leafs);};
 a.s('M60 106Q44 100 27 85',1.6).s('M60 100Q78 96 93 78',1.6);palm(27,85,-22,1);palm(94,77,20,1);
 const fr=(x,y,s,r)=>a.sh('heart',{x,y,r,sx:5.6*s,sy:9.4*s},B,BL,1).sh('oval',{x,y:y-1.2*s,r,sx:2*s,sy:5*s},'#fdf3cf').e(x,y+1.6*s,4.3*s,3*s,W,BL,1,r);
 const sd=(x,y,s,k)=>a.sh('round',{x,y,r:k*20,sx:4.2*s,sy:9.4*s},B,BL,1).sh('oval',{x:x+k*.5,y:y-1*s,r:k*20,sx:1.4*s,sy:5*s},'#fdf3cf').sh('oval',{x:x-k*1.6*s,y:y+1.4*s,r:k*100,sx:3.3*s,sy:9.6*s},W,BL,1);
 for(const [x,y,r] of [[60,12,0],[57,17,-26],[63,17,26],[60,20,0]])a.pet('oval',x,y,r,7.4,2.4,'#aab2ea',BL,.95);
 for(const [y,w,s] of [[29,5.2,.66],[38.5,7.8,.84],[50,10.2,1],[63,12.6,1.16]]){sd(60-w,y,s,-1);sd(60+w,y,s,1);fr(60,y+1.5,s*1.02,0);}
});

// 7. Associations: Part II: taps its neighbors' roots, often lupine's
flower(7, 'Paintbrush', 'Castilleja', a => { const R=['#e0452e','#ea5a36','#d63b2a'],L='#94210f';
 a.soil().s('M60 112C59 92 61 72 60 50',2.6,'#6b6a35');
 a.leaf(60,106,-44,27,3.2,{b:-.7}).leaf(60,102,46,26,3.2,{b:.7}).leaf(60,90,-38,23,2.9,{b:-.6}).leaf(60,84,40,21,2.8,{b:.6}).leaf(60,74,-42,16,2.6,{b:-.5});
 const br=(x,y,r,l,w,i)=>{a.sh('M-.3 0C-.62 -.3 -.85 -.5 -.95 -.78C-.72 -.78 -.55 -.7 -.42 -.6C-.36 -.8 -.2 -.92 0 -1C.2 -.92 .36 -.8 .42 -.6C.55 -.7 .72 -.78 .95 -.78C.85 -.5 .62 -.3 .3 0Z',{x,y,r,sx:w,sy:l},R[i%3],L,1.05).sh('M0 -.12L0 -.66M-.2 -.2Q-.4 -.42 -.62 -.6M.2 -.2Q.4 -.42 .62 -.6',{x,y,r,sx:w,sy:l},null,'#b02c1a',.6);};
 const bk=(x,y,r,l)=>a.pet('lance',x,y,r,l,1.5,'#c2cc68','#6d7a2a',.8);
 const rows=[[26,[[0,17,5]]],[31,[[-20,17,5.4],[20,17,5.4]]],[37,[[-34,18,6],[0,17,6],[34,18,6]]],[45,[[-46,19,6.4],[-16,18,6.4],[18,18,6.4],[47,19,6.4]]],[54,[[-58,20,6.8],[-30,19,6.8],[0,18,6.8],[31,19,6.8],[58,20,6.8]]],[63,[[-66,19,6.6],[-40,18,6.8],[-13,17,6.8],[14,17,6.8],[41,18,6.8],[66,19,6.6]]]];
 let i=0;for(const [y,l] of rows){for(const [r,len,w] of l){if(Math.abs(r)>10)bk(60+r*.05,y,r*.84,len*1.12);}for(const [r,len,w] of l)br(60+r*.07,y,r,len,w,i++);}
});

// 8. Intro to Sampling: covers whole hillsides, so you count a sample
flower(8, 'California poppy', 'Eschscholzia californica', a => { const O='#f39a26',D='#e17a10',L='#a94f05';
 a.soil().s('M57 112C60 96 58 80 57 60',2.3,'#6d8a6a').s('M60 106C74 96 84 78 88 52',1.8,'#6d8a6a');
 const fern=(x,y,r,l,k)=>{const seg=[],go=(x,y,r,l,k)=>{const [u,v]=at(x,y,r,l);seg.push([x,y,u,v]);if(k>0){go(u,v,r-34,l*.6,k-1);go(u,v,r+34,l*.6,k-1);go(u,v,r,l*.66,k-1);}};go(x,y,r,l,k);a.lines(seg,1.5,'#7d9c7c');};
 fern(57,109,-52,14,3);fern(58,109,58,13,3);fern(57,94,-44,9,2);fern(58,106,8,9,2);
 a.pet('lance',88,53,2,27,4.6,'#a9b46a','#66733a',1.1).p(tf('M0 0Q.2 -.5 0 -.84',{x:88,y:53,r:2,sx:4.6,sy:27}),null,'#66733a',.6).e(88,53,3.4,1.3,'#d98a7a','#94503f',.8).p(tf('M85.6 54L90.4 54L88.6 59L87.4 59Z'),'#8fa87a','#56704f',.8);
 a.pet('fan',57,59,2,43,17,D,L,1.2);a.pet('fan',57,59,-46,42,18,O,L,1.2).pet('fan',57,59,47,42,18,O,L,1.2);
 for(const s of [-46,47])a.sh('M0 -.3L0 -.86M-.12 -.32Q-.36 -.58 -.5 -.84M.12 -.32Q.36 -.58 .5 -.84',{x:57,y:59,r:s,sx:18,sy:42},null,'#d9790f',.8);a.sh('M0 -.4L0 -.9M-.14 -.4L-.4 -.88M.14 -.4L.4 -.88',{x:57,y:59,r:2,sx:17,sy:43},null,'#bf620a',.8);
 const st=[];for(const r of [-34,-24,-14,-5,5,14,24,34])st.push(r);a.lines(st.map(r=>{const [u,v]=at(57,52,r,16+(Math.abs(r)%3));return [57,52,u,v];}),1,'#a94f05');for(const r of st){const [u,v]=at(57,52,r,17+(Math.abs(r)%3));a.e(u,v,1.1,2.4,'#ffd25a','#a95f05',.5,r);}
 a.sh('M0 0C-.5 -.12 -1.02 -.42 -1 -.86C-.7 -.98 -.3 -1.02 0 -.9C.3 -1.02 .7 -.98 1 -.86C1.02 -.42 .5 -.12 0 0Z',{x:57,y:60,r:0,sx:19,sy:24},'#f9ab3d',L,1.2).sh('M0 -.2L0 -.78M-.14 -.22Q-.4 -.5 -.5 -.82M.14 -.22Q.4 -.5 .5 -.82M-.24 -.22Q-.64 -.46 -.78 -.76M.24 -.22Q.64 -.46 .78 -.76',{x:57,y:60,r:0,sx:19,sy:24},null,'#e0851c',.8);
 a.p(tf('M53 61L61 61L58.6 68L55.6 68Z'),'#8fa87a','#56704f',1).e(57,60.6,5.4,1.7,'#e0897c','#94503f',.9);
});

// 9. Uncertainty: famously variable from plant to plant
flower(9, 'Mariposa lily', 'Calochortus venustus', a => { const P='#fdf5ec',L='#a98088',M='#6f1a2c';
 a.soil().s('M58 112C60 90 57 74 57 44',2.1).s('M58.5 84C64 74 80 72 88 56',1.6);
 a.blade(56,112,40,84,16,70,4,{fill:C.gl,line:C.gls}).blade(60,112,78,96,104,92,3.6,{fill:C.gl,line:C.gls}).blade(58.4,86,70,82,78,86,2.4,{fill:C.gl,line:C.gls,rib:false}).blade(58,92,46,86,38,90,2.4,{fill:C.gl,line:C.gls,rib:false});
 a.pet('point',88,57,8,20,5.4,'#f6ead9',L,1).p(tf('M-.4 -.1Q-.5 -.5 0 -.94M.4 -.1Q.5 -.5 0 -.94',{x:88,y:57,r:8,sx:5.4,sy:20}),null,L,.7).pet('lance',88,58,-10,14,2,C.leaf,C.leafs,.9).pet('lance',88,58,26,14,2,C.leaf,C.leafs,.9);
 const x=55,y=37;for(const r of [58,178,298])a.pet('lance',x,y,r+2,28,3.4,'#d8c79d','#8a7446',1).pet('lance',x,y,r+2,12,2.2,'#a8565e');
 for(const r of [120,240,0]){const o={x,y,r:r+2,sx:18,sy:30};a.sh('M0 0C-.45 -.16 -1.06 -.5 -1 -.78C-.94 -.98 -.35 -.98 0 -1.06C.35 -.98 .94 -.98 1 -.78C1.06 -.5 .45 -.16 0 0Z',o,P,L,1.15).sh('M0 -.08C-.26 -.16 -.4 -.24 -.46 -.36Q0 -.44 .46 -.36C.4 -.24 .26 -.16 0 -.08Z',o,'#f3dfa0');
  a.sh('M-.36 -.55C-.36 -.4 .36 -.4 .36 -.55C.34 -.72 -.34 -.72 -.36 -.55Z',o,'#efc04e').sh('M-.25 -.55C-.25 -.44 .25 -.44 .25 -.55C.23 -.67 -.23 -.67 -.25 -.55Z',o,M).sh('M-.2 -.86C-.2 -.8 .2 -.8 .2 -.86C.18 -.93 -.18 -.93 -.2 -.86Z',o,'#cf8b8b');
  const d=[];for(const [u,v] of [[-.2,.2],[.2,.2],[0,.26],[-.34,.34],[.34,.34],[-.12,.34],[.12,.34]]){const q=(r+2)*Math.PI/180;d.push([x+u*18*Math.cos(q)+v*30*Math.sin(q),y+u*18*Math.sin(q)-v*30*Math.cos(q)]);}a.dots(d,.7,'#8c2a3a');}
 for(let i=0;i<6;i++){const r=i*60+32,[u,v]=at(x,y,r,8);a.lines([[x,y,u,v]],1,'#b98a96').e(u,v,1.3,3,'#f3e3c8','#9b7a4e',.7,r);}for(const r of [2,122,242])a.pet('strap',x,y,r,5,1.3,'#e9b9c4','#a15a6b',.7);
});

// 10. Null Hypothesis Significance Testing: the null: no green at all
flower(10, 'Ghost pipe', 'Monotropa uniflora', a => { const W='#f8f5f6',L='#978d98',SH='#e6dde3';
 a.p(tf('M22 113C24 106 34 104 42 108C38 113 30 115 22 113Z'),'#c39a63','#8a6230',1).p(tf('M78 112C84 104 96 104 102 110C96 115 86 116 78 112Z'),'#b98b52','#8a6230',1).p(tf('M24 112L39 108.6M81 111.4L99 110'),null,'#8a6230',.7);
 const pipe=(d,sc,x,y,r,s)=>{a.tube(d,4.6*s,W,L,1.1);for(const [u,v,q] of sc)a.pet('lance',u,v,q,9*s,2.6*s,SH,L,.95);
  const o={x,y,r:r+180,sx:9.4*s,sy:22*s};a.sh('M-.3 -.62C-.5 -.8 -.5 -.98 -.2 -1.06L.2 -1.06C.5 -.98 .5 -.8 .3 -.62Z',o,'#ecd9a6','#a98d55',.9);
  a.sh('M-.36 .02C-.85 -.1 -.95 -.4 -.86 -.72C-.84 -.86 -.98 -.94 -1.04 -.98C-.8 -1.04 -.56 -1 -.4 -.9C-.2 -1.04 .2 -1.04 .4 -.9C.56 -1 .8 -1.04 1.04 -.98C.98 -.94 .84 -.86 .86 -.72C.95 -.4 .85 -.1 .36 .02Q0 .12 -.36 .02Z',o,W,L,1.15);
  a.sh('M-.4 -.9C-.34 -.6 -.34 -.3 -.24 -.02M.4 -.9C.34 -.6 .34 -.3 .24 -.02',o,null,L,.85).sh('M-.82 -.36C-.8 -.62 -.74 -.78 -.62 -.93C-.52 -.72 -.56 -.4 -.62 -.12C-.74 -.18 -.8 -.26 -.82 -.36Z',o,SH);};
 pipe('M42 111C40 92 34 74 32 58C30.5 48 33 42 26 43',[[39,92,-24],[40,84,20],[35,70,-26],[34,62,22]],25,43,14,.82);
 pipe('M80 111C80 96 84 84 86 74C88 66 92 62 97 65',[[80,98,24],[82,90,-24],[85,78,24]],97,65,-12,.74);
 pipe('M61 112C63 88 59 60 58 34C57.6 18 64 13 72 17',[[62,98,-22],[62,90,22],[60,76,-22],[60,66,22],[58,50,-22],[58.5,42,24]],73,18,-14,1.12);
});

// 11. Shuffling: its scientific name got shuffled
flower(11, 'Monkeyflower', 'Erythranthe guttata', a => { const Y='#f7d232',YD='#efbf1f',L='#a67a10',R='#b8361f';
 a.soil().s('M60 112C62 92 60 70 56 48',3).s('M60 86C68 82 72 80 75 75',2);
 for(const k of [-1,1])a.toothed(60.5,95,k*64,30,10,6,{depth:.12,wide:.75});for(const k of [-1,1])a.toothed(60,76,k*58,18,6.6,5,{depth:.12,wide:.75});
 a.sh('M-.3 0C-.42 -.4 -.9 -.6 -1 -.86L-.5 -1.02L.5 -1.02L1 -.86C.9 -.6 .42 -.4 .3 0Z',{x:81,y:67,r:44,sx:8,sy:20},YD,L,1.1).pet('round',93,53,-6,14,7,Y,L,1.1).pet('round',95,55,104,14,7,Y,L,1.1).pet('round',94,54,48,9,5.5,Y,L,1);
 a.sh('M-.5 0C-1.05 -.2 -1.05 -.7 -.8 -.94L-.4 -.84L0 -1.05L.4 -.84L.8 -.94C1.05 -.7 1.05 -.2 .5 0Z',{x:74,y:75,r:44,sx:6,sy:16},C.leaf,C.leafs,1.1).p(tf('M-.2 -.05L-.36 -.8M.2 -.05L.36 -.8M0 -.05L0 -.86',{x:74,y:75,r:44,sx:6,sy:16}),null,C.leafs,.6);
 a.pet('oval',55,50,-168,13,6,C.leaf,C.leafs,1.1);
 const x=52,y=38;for(const r of [-36,36])a.pet('heart',x,y,r,24,13,YD,L,1.15);for(const r of [-106,106])a.pet('heart',x,y,r,25,12.5,Y,L,1.15);a.pet('heart',x,y+1,180,29,14,Y,L,1.15);
 a.e(x,y+.5,8.6,5.6,'#a65a12','#7d420c',.9).sh('M-1 0C-1.1 -.5 -.5 -.95 -.12 -.55Q0 -.4 .12 -.55C.5 -.95 1.1 -.5 1 0C.9 .7 .4 1 0 .9C-.4 1 -.9 .7 -1 0Z',{x,y:y+7,sx:8,sy:6.4},'#ffe36a',L,1);
 a.dots([[-4.6,5],[-2.4,8.4],[-5.4,8.8],[4.6,5],[2.4,8.4],[5.4,8.8],[-3.6,12.2],[3.6,12.2],[0,14.8],[-1.6,18],[2.4,17.2],[-5.6,15.4],[6,15.2]].map(([u,v])=>[x+u,y+v]),.95,R);a.dots([[x,y+21.4],[x-13,y+5.6],[x+13.4,y+5]],.8,R);
});

// 12. Study Design: the pollinator experiments with turned flowers
flower(12, 'Red columbine', 'Aquilegia formosa', a => { const R='#dc4430',L='#8f1f16',Y='#f6c63d';
 const lf='M0 0C-.3 -.2 -1 -.34 -1 -.62C-1 -.84 -.62 -.88 -.44 -.76C-.56 -1 -.22 -1.06 0 -.98C.22 -1.06 .56 -1 .44 -.76C.62 -.88 1 -.84 1 -.62C1 -.34 .3 -.2 0 0Z';
 const tern=(x,y,r,s)=>{for(const q of [-68,68,0])a.sh(lf,{x,y,r:r+q,sx:7.6*s,sy:15*s},G.fill,G.line,1.1).sh('M0 0L0 -.7M0 -.3L-.5 -.62M0 -.3L.5 -.62',{x,y,r:r+q,sx:7.6*s,sy:15*s},null,G.line,.55);};
 a.soil().s('M55 112C55 84 50 44 54 20C56 8 67 8 68 19',2.2,'#7a6a3c').s('M54 78C50 62 32 48 28 62',1.6,'#7a6a3c').s('M54 88C66 80 92 66 95 76',1.6,'#7a6a3c');
 a.s('M55 110Q42 104 34 100',1.5,G.line).s('M55 108Q70 106 80 101',1.5,G.line);tern(33,100,-52,1);tern(81,101,52,1);
 const fl=(x,y,s)=>{ const by=y+20*s; const sp=(tx,ty,w)=>{const bx=x+tx*.52*s,ex=x+tx*s,ey=y+ty*s;a.p(tf(`M${bx-w*s} ${by}Q${bx+(ex-bx)*.35-w*.7*s} ${(by+ey)/2} ${ex-.8*s} ${ey}L${ex+.8*s} ${ey}Q${bx+(ex-bx)*.35+w*.7*s} ${(by+ey)/2} ${bx+w*s} ${by}Z`),R,L,1).e(ex,ey-.4,1.9*s,1.8*s,'#f0a03c',L,.8);};
  sp(-7,-7,2.6);sp(7,-7,2.6);
  for(const [r,l] of [[-112,23],[112,23]])a.pet('lance',x,by-1*s,r,l*s,5.6*s,'#e5573c',L,1.05);
  const st=[],N=s>.8?9:5,h=(N-1)/2;for(let i=0;i<N;i++){const k=(i-h)/h,[u,v]=at(x+k*2.2*s,by+4*s,180-k*18.4,(24+(i%3)*3)*s);st.push([x+k*2.2*s,by+4*s,u,v]);}a.lines(st,s>.8?1:.8,'#cf9a1e');for(const [,,u,v] of st)a.e(u,v,1.35*s+.15,2*s+.15,'#f8d558','#a87713',.6);
  for(const [q,k] of [[-26,.86],[26,.86],[0,1]])a.pet('round',x+q*.16*s,by-.5*s,180-q*.7,11.5*s*k,5.4*s,Y,'#a87713',1);
  sp(-14,-1,2.9);sp(14,-1,2.9);sp(0,-9,3.1); a.pet('lance',x,by-3*s,180,17*s,5*s,'#ea6244',L,1.05);};
 fl(68,24,1);fl(28,65,.6);
 a.pet('oval',95,77,180,14,5,R,L,1).s('M92 78L90.5 70.5M98 78L99.6 70.5M95 77L95 69.5',2.2,L).s('M92 78L90.6 71M98 78L99.4 71',1,R);
});

// 13. Linear Models: "line" comes from linum, Latin for flax
flower(13, 'Blue flax', 'Linum lewisii', a => { const B='#97bdf0',L='#3f6bb2',V='#6a97d8';
 a.soil().s('M59 112C61 92 66 62 57 40',1.9).s('M62.6 80C72 66 84 50 90 42Q94 38 95 46',1.4).s('M61.6 94C52 86 40 80 28 72',1.4);
 for(let i=0;i<10;i++){const y=106-i*6.2,t=(112-y)/72,x=59+t*6.4*(1-t)*2.2+(t>.75?-(t-.75)*18:0);a.leaf(x,y,(i%2?1:-1)*(38-i*.8),13-i*.35,1.55,{sw:.9,rib:false});}
 for(const [x,y,r] of [[74,65,44],[82,54,-6],[47,83,-76],[42,80,4]])a.leaf(x,y,r,9,1.3,{sw:.85,rib:false});
 a.pet('oval',95,47,176,8.6,3,'#8fb0dd',L,.95).pet('lance',94.6,46,166,6.4,1.8,C.leaf,C.leafs,.8).pet('lance',95.6,46,192,6.4,1.8,C.leaf,C.leafs,.8);
 a.s('M85 49Q82 44 79 49',1.2).pet('oval',79,49,186,7,2.4,'#8fb0dd',L,.9).pet('lance',79,48.6,176,5.4,1.7,C.leaf,C.leafs,.8);
 for(const r of [-58,22,-18])a.pet('fan',27,70,r-10,15,7.6,r===-18?'#a5c6f4':B,L,1.05);a.p(tf('M0 -.25L0 -.8M-.2 -.28L-.45 -.74M.2 -.28L.45 -.74',{x:27,y:70,r:-28,sx:7.6,sy:15}),null,V,.6).pet('oval',28,73,-28,7,3,C.leaf,C.leafs,1);
 const x=57,y=33,R=27;for(const i of [0,2,4,1,3]){const o={x,y,r:4+i*72,sx:R*.5,sy:R};a.sh('M0 0C-.34 -.2 -1 -.48 -1 -.76C-.98 -.95 -.62 -1.02 -.34 -.98Q-.16 -1.03 0 -.97Q.16 -1.03 .34 -.98C.62 -1.02 .98 -.95 1 -.76C1 -.48 .34 -.2 0 0Z',o,i%2?B:'#a5c6f4',L,1.15).sh('M0 -.2L0 -.88M-.12 -.24Q-.26 -.5 -.36 -.88M.12 -.24Q.26 -.5 .36 -.88M-.22 -.28Q-.52 -.5 -.68 -.8M.22 -.28Q.52 -.5 .68 -.8',o,null,V,.75).sh('M0 0C-.2 -.08 -.42 -.18 -.44 -.26Q0 -.34 .44 -.26C.42 -.18 .2 -.08 0 0Z',o,'#fbf4c4');}
 a.e(x,y,3,3,'#b9c878','#6d7f33',.8);for(let i=0;i<5;i++){const [u,v]=at(x,y,40+i*72,7);a.lines([[x,y,u,v]],.9,'#5d86c4').e(u,v,1.3,2.1,'#fffdf4','#3f6bb2',.7,130+i*72);}
});

// 14. Normal distribution: the bell curve
flower(14, 'Harebell', 'Campanula rotundifolia', a => { const B='#9793e2',BD='#6f69c6',L='#443d96';
 a.soil().s('M58 112C55 84 62 52 59 30C60 14 78 6 82 17',1.8).s('M59 52C60 30 40 14 36 27',1.6).s('M58.4 78C66 58 88 54 90 66',1.5).s('M57.4 88C50 78 34 70 32 78',1.4);
 for(const [x,y,r,l] of [[58.6,70,-34,23],[59,60,32,19],[57.6,92,42,24],[57.8,101,-46,22]])a.leaf(x,y,r,l,1.5,{sw:.9,rib:false,b:r>0?.9:-.9});
 for(const [x,y,r] of [[47,108,-62],[71,108,62]])a.sh('M0 0C-.3 .2 -1.1 .1 -1 -.4C-.9 -.8 -.4 -.95 0 -1C.4 -.95 .9 -.8 1 -.4C1.1 .1 .3 .2 0 0Z',{x,y,r,sx:6,sy:10},C.leaf,C.leafs,1.1);
 const bell=(x,y,r,s)=>{const o={x,y,r:180+r,sx:14*s,sy:27*s};a.sh('M-.92 -.86L-.5 -1.08L-.1 -.86L.1 -.86L.5 -1.08L.92 -.86L.5 -.6L-.5 -.6Z',o,BD,L,1);
  const [u,v]=at(x,y,180+r,30*s);a.lines([[x,y,u,v]],1.5,'#fbf6e4');
  a.sh('M0 .02C-.46 .02 -.7 -.16 -.72 -.42C-.74 -.64 -.86 -.8 -1.12 -.95C-.86 -1.04 -.6 -1 -.43 -.84C-.3 -1 -.14 -1.12 0 -1.17C.14 -1.12 .3 -1 .43 -.84C.6 -1 .86 -1.04 1.12 -.95C.86 -.8 .74 -.64 .72 -.42C.7 -.16 .46 .02 0 .02Z',o,B,L,1.2).sh('M0 -.1L0 -1.02M-.34 -.12Q-.46 -.5 -.78 -.9M.34 -.12Q.46 -.5 .78 -.9M-.2 -.1Q-.3 -.5 -.43 -.8M.2 -.1Q.3 -.5 .43 -.8',o,null,BD,.75);
  for(const q of [-66,66,-30,30])a.pet('lance',x,y+1*s,180+r+q,10*s,1.4*s,C.leaf,C.leafs,.8);a.e(x,y,3*s,2.4*s,C.leaf,C.leafs,.9,r);};
 bell(82,18,-8,1);bell(36,28,8,1);bell(90,67,-6,.72); a.pet('lance',32,79,178,13,2.6,B,L,1).pet('lance',32,78,164,8,1.3,C.leaf,C.leafs,.8).pet('lance',32,78,194,8,1.3,C.leaf,C.leafs,.8);
});

// 15. The t distribution: Student (Gosset) worked at the Guinness brewery
flower(15, 'Hop', 'Humulus lupulus', a => { const H='#d5df92',HD='#bccb6c',L='#74852e';
 a.soil().s('M60 5L60 112',1.3,'#b99a6a');
 a.s('M58 112C71 106 70 97 60 92C50 87 50 78 60 73C70 68 70 59 60 54C50 49 50 40 60 35C70 30 69 18 62 8Q59 4 64 3',2.4);
 a.s('M54 45Q44 40 38 37',1.5).s('M67 64Q76 60 82 57',1.5).s('M52 82Q42 78 36 80',1.4).s('M66 26Q76 18 84 24',1.4).s('M68 26Q74 22 72 32',1.2).s('M53 83Q44 82 48 90',1.2);
 const hl=(x,y,r,R)=>{let d='';const N=66;for(let i=0;i<=N;i++){const th=-150+300*i/N,q=Math.abs(th),lob=Math.max(Math.pow(Math.max(0,Math.cos(th*Math.PI/180*1.0)),6),.86*Math.pow(Math.max(0,Math.cos((q-74)*Math.PI/180)),7),.56*Math.pow(Math.max(0,Math.cos((q-136)*Math.PI/180)),6));const rr=(.40+.60*lob)*(i%2?1.07:.95);const [u,v]=at(0,0,th,rr);d+=(i?'L':'M')+u.toFixed(3)+' '+v.toFixed(3);}
  a.sh(d+'L0 .1Z',{x,y,r,sx:R,sy:R},C.leaf,C.leafs,1.1).sh('M0 .08L0 -.82M0 0L-.68 -.2M0 0L.68 -.2M0 -.3L-.2 -.52M0 -.3L.2 -.52M0 -.52L-.13 -.68M0 -.52L.13 -.68',{x,y,r,sx:R,sy:R},null,C.leafs,.7);};
 hl(33,35,-38,24);hl(88,56,48,23);
 const cone=(x,y,r,Ln,W)=>{const [ux,uy]=at(0,0,r,1),px=-uy,py=ux;const rows=6;for(let i=rows-1;i>=0;i--){const t=i/rows,w=W*Math.sin(Math.PI*Math.min(.96,(t*.86+.2)));const k=i===rows-1?1:i%2?3:2;const xs=k===1?[0]:k===2?[-.46,.46]:[-.8,.8,0];for(const q of xs){const bx=x+ux*Ln*t*.86+px*q*w,by=y+uy*Ln*t*.86+py*q*w;a.pet('point',bx,by,r-q*20,Ln*.36,W*.52,(i+Math.round(q))%2?HD:H,L,.95);}}
  for(const q of [-60,60,-20,20])a.pet('lance',x,y,r+q,5,1.4,C.leaf,C.leafs,.8);};
 cone(34,80,180,27,8.6);cone(49,90,176,21,7);cone(86,25,176,25,8);cone(72,33,184,18,6);
});

// 16. Comparing two means: two flowers to a stalk
flower(16, 'Twinflower', 'Linnaea borealis', a => { const P='#f9d3de',PD='#dc6f95',L='#a84569';
 a.soil(12,108).s('M12 111C34 103 84 105 108 110',1.8,'#8a5a3c').s('M60 107C61 84 59 62 60 44',1.7,'#7d7a3e').s('M60 44C58 22 38 14 34 32',1.5,'#7d7a3e').s('M60 44C62 22 84 12 88 30',1.5,'#7d7a3e');
 for(const k of [-1,1])a.leaf(60,44,k*58,7,1.4,{sw:.8,rib:false});
 for(const [x,y,s] of [[24,107,.95],[44,105,1.1],[78,105,1.1],[98,108,.9]])for(const k of [-1,1]){const o={x,y,r:k*47,sx:6.4*s,sy:14.5*s};a.sh('M0 0C-.72 -.1 -1.02 -.38 -.98 -.6L-.86 -.64L-.78 -.8L-.6 -.84C-.36 -1.02 .36 -1.02 .6 -.84L.78 -.8L.86 -.64L.98 -.6C1.02 -.38 .72 -.1 0 0Z',o,C.leaf,C.leafs,1.1).sh('M0 0L0 -.82M0 -.3L-.5 -.56M0 -.3L.5 -.56',o,null,C.leafs,.55);}
 const bell=(x,y,r,s)=>{const o={x,y,r:180+r,sx:14*s,sy:32*s};
  a.sh('M-.86 -.84C-.8 -1.04 -.4 -1.12 -.2 -.92C-.1 -.98 .1 -.98 .2 -.92C.4 -1.12 .8 -1.04 .86 -.84L.4 -.66L-.4 -.66Z',o,PD,L,1);
  const [u,v]=at(x,y,180+r,32*s);a.lines([[x,y,u,v]],1.1,'#fff3f6');
  a.sh('M-.18 0C-.22 -.26 -.42 -.42 -.62 -.6C-.78 -.74 -1.02 -.8 -1.06 -.92C-1.02 -1.06 -.66 -1.08 -.5 -.94C-.38 -1.14 .38 -1.14 .5 -.94C.66 -1.08 1.02 -1.06 1.06 -.92C1.02 -.8 .78 -.74 .62 -.6C.42 -.42 .22 -.26 .18 0Z',o,P,L,1.15).sh('M0 -.24L0 -.98M-.12 -.28Q-.28 -.6 -.38 -.94M.12 -.28Q.28 -.6 .38 -.94M-.22 -.36Q-.52 -.66 -.76 -.9M.22 -.36Q.52 -.66 .76 -.9',o,null,PD,.85);
  for(const q of [-44,44,-14,14])a.pet('lance',x,y+.6,180+r+q,7*s,1.2*s,'#b2566c','#7a3244',.7);a.e(x,y-1.4,2.6*s,3*s,'#a9a75a','#6d5a30',.9,r);};
 bell(34,34,9,1);bell(88,32,-9,1);
});

// 17. F this!: F, and in Clarkia's family
flower(17, 'Fireweed', 'Chamerion angustifolium', a => { const M='#dd6bb2',L='#8c2468',D='#a23a72';
 a.soil().s('M60 112C61 88 60 50 60 10',2.4,'#7f5a48');
 [[108,-56,31],[105,54,31],[100,-48,31],[96,46,30],[91,-46,27],[88,44,24]].forEach(([y,r,l])=>a.leaf(60,y,r,l,3.1,{b:r>0?.7:-.7}));
 for(const [y,r] of [[86,-52],[84,50]])a.s(tf(`M0 0Q.2 -.5 0 -1`,{x:60,y,r,sx:4,sy:20}),1.9,'#a8456a');
 const fl=(x,y,s,t)=>{a.lines([[60,y+6*s,x,y]],1.5,'#a8456a');for(const q of [45,135,225,315])a.pet('lance',x,y,t+q,10.4*s,1.5*s,D,L,.7);for(const q of [0,90,180,270])a.pet('fan',x,y,t+q,10.6*s,5.4*s,M,L,1);
  const d=[];for(const q of [150,172,194,216]){const [u,v]=at(x,y,q,5.8*s);a.lines([[x,y,u,v]],.7,'#fbe3f1');d.push([u,v]);}a.dots(d,.95*s,'#7a2f60');const [u,v]=at(x,y,186,9*s);a.lines([[x,y,u,v]],1,'#fff').dots([[u,v]],1.2,'#fff');a.dots([[x,y]],1.2,'#b03f86');};
 for(const [y,r,l] of [[13,-150,5.4],[13,150,5.4],[17,-140,6.8],[18,140,6.8],[23,-134,8.4],[24,134,8.4],[29,-128,9.6],[30,128,9.6]])a.pet('lance',60+(r<0?-1.4:1.4),y,r,l,l*.24,'#c2487f',L,.9);a.pet('lance',60,13,0,6,1.5,'#c2487f',L,.9);
 fl(50,39,.78,14);fl(70.6,44,.84,-10);fl(47.6,55,.96,-8);fl(72.6,61.5,1.02,10);fl(49,73,1.08,6);fl(69,78.5,1.06,-14);
});

// 18. More than two groups: one of the three species in the iris data
flower(18, 'Blue flag', 'Iris versicolor', a => { const V='#8172d2',VL='#40328c',ST='#ab9fe9';
 a.soil();a.blade(43,112,37,72,22,40,8,G).blade(79,112,86,78,101,54,7.4,G).blade(50,112,48,88,40,70,5.6,G);
 a.s('M60 112C61 96 60 80 60 60',3.2);a.pet('lance',60,84,-7,27,4.6,C.leaf,C.leafs,1.1).pet('lance',61,82,11,23,4,C.leaf,C.leafs,1.1);
 a.pet('oval',60,46,0,33,6.6,'#9a8de0',VL,1.1);for(const k of [-1,1])a.sh('oval',{x:60+k*1.5,y:46,r:k*25,sx:6.6,sy:33},ST,VL,1.1).sh('M0 -.15L0 -.86M-.1 -.2Q-.4 -.5 -.36 -.82M.1 -.2Q.4 -.5 .36 -.82',{x:60+k*1.5,y:46,r:k*25,sx:6.6,sy:33},null,'#7667c6',.7);
 for(const k of [-1,1]){const m=d=>d.replace(/([MLCQZ])([^MLCQZ]*)/g,(q,c,r)=>c==='Z'?'Z':c+(r.match(/-?\d*\.?\d+/g).map((v,i)=>i%2?v:String(60+k*(+v))).join(' ')));
  a.p(tf(m('M1 49C14 40 27 36 37 42C47 49 47 63 41 68C34 72 24 64 17 56C12 52 6 50 1 49Z')),V,VL,1.2).p(tf(m('M5 48.4C13 44 21 42.6 27 46C23 50 13 51 5 48.4Z')),'#fbf4dc').p(tf(m('M4 48.4C10 45.6 15 44.8 19 46.4C15 49 9 49.6 4 48.4Z')),'#f2c23b')
   .p(tf(m('M10 47.4Q26 43 36 48M12 48.6Q28 47 40 56M14 49.6Q28 53 38 64')),null,'#54449f',.8).p(tf(m('M1 48C8 41 14 38 21 40C17 45 8 49 1 48Z')),'#c9c0f4',VL,.95);}
 a.pet('round',60,48,180,36,14,V,VL,1.2).pet('round',60,48,180,20,7,'#fbf4dc').pet('lance',60,48,180,16,3.4,'#f2c23b');
 a.sh('M0 -.2L0 -.92M-.12 -.24Q-.3 -.55 -.34 -.9M.12 -.24Q.3 -.55 .34 -.9M-.2 -.3Q-.58 -.55 -.7 -.8M.2 -.3Q.58 -.55 .7 -.8',{x:60,y:48,r:180,sx:14,sy:36},null,'#54449f',.85).sh('heart',{x:60,y:46,r:180,sx:5,sy:12},'#c9c0f4',VL,1);
});

// 19. Regression: Galton's first regression line was for sweet peas
flower(19, 'Sweet pea', 'Lathyrus odoratus', a => { const M='#b0326f',ML='#6b1545',W='#8a72d6',WL='#4a3594',PK='#d25d93';
 a.s('M60 114C58 92 64 62 61 30',2.4).s('M62 58Q52 54 45 48',1.7).s('M62.6 50Q72 48 80 42',1.7);
 a.s('M59.6 98Q46 94 38 88C28 80 14 86 18 94C21 99 27 94 23 91M38 88C32 74 24 70 18 74C13 78 18 83 21 79',1.3);a.leaf(43,91,-14,24,6.8).leaf(45,92.5,-128,20,6.2).leaf(60,99,34,15,3.6,{b:.5}).leaf(59.6,99,152,9,2.4,{rib:false});
 const fl=(x,y,r,s)=>{const o={x,y,r,sx:18*s,sy:27*s};a.sh('M0 .06C-.5 .12 -1.08 -.06 -1.06 -.5C-1.02 -.8 -.86 -.86 -.74 -.9C-.5 -1.02 -.26 -.98 0 -.84C.26 -.98 .5 -1.02 .74 -.9C.86 -.86 1.02 -.8 1.06 -.5C1.08 -.06 .5 .12 0 .06Z',o,M,ML,1.2).sh('M0 -.2L0 -.8M-.2 -.24Q-.5 -.44 -.62 -.8M.2 -.24Q.5 -.44 .62 -.8M-.3 -.16Q-.72 -.24 -.92 -.48M.3 -.16Q.72 -.24 .92 -.48',o,null,PK,.85);
  for(const k of [-1,1])a.sh('M0 .1C-.7 .16 -1.1 -.2 -1 -.56C-.88 -.9 -.3 -.98 .12 -.78C.5 -.56 .5 -.1 0 .1Z',{x:x+k*.4*s,y:y+1.6*s,r:r+k*24,sx:k*-7.6*s,sy:15.4*s},W,WL,1.1);a.sh('oval',{x,y:y+2.4*s,r,sx:2.7*s,sy:10*s},'#e9def8',WL,.95);
  const [u,v]=at(x,y,r+180,2.4*s);a.sh('M-1 0C-.8 -.7 .8 -.7 1 0L.5 .7L0 .3L-.5 .7Z',{x:u,y:v,r,sx:4.6*s,sy:4*s},C.leaf,C.leafs,1);};
 fl(41,47,-24,1);fl(84,41,24,.96);fl(61,29,2,.92);
});

// 20. Multiple Predictors: many flowers, one stalk
flower(20, 'Shooting star', 'Primula clevelandii', a => { const M='#dc6db4',L='#8d2a6c',BK='#4b1c3c';
 a.soil();for(const [r,l,w,b] of [[-80,30,6.4,-.3],[80,30,6.4,.3],[-46,28,6.2,-.4],[48,28,6.2,.4],[-14,20,5.4,-.2]])a.sh(`M-.2 0C-.42 -.3 -1.05 -.48 -1 -.72C-.94 -.92 -.4 -1 ${b*.3} -1C.4 -1 .94 -.92 1 -.72C1.05 -.48 .42 -.3 .2 0Z`,{x:60,y:111,r,sx:w,sy:l},C.leaf,C.leafs,1.15).sh('M0 0L0 -.9',{x:60,y:111,r,sx:w,sy:l},null,C.leafs,.6);
 a.s('M60 110C61 84 59 54 60 32',2.4,'#7a5a48');
 const F2=[[26,46,206,.94,'M60 32C54 16 30 14 27 38'],[96,45,154,.94,'M60 32C66 14 92 12 95 37'],[43,33,194,.98,'M60 32C58 12 44 8 43 26'],[79,32,166,.98,'M60 32C63 10 78 8 79 25'],[61,52,181,1.05,'M60 32Q60 38 61 44']];
 for(const [,,,,d] of F2)a.s(d,1.4,'#8d4a5c');
 for(const [x,y,r,s] of F2){for(const q of [-58,58,-31,31,0])a.sh('M-.34 0C-.7 -.2 -1.1 -.55 -.9 -.78C-.7 -.98 -.2 -1 .06 -1C.4 -1 .86 -.9 .95 -.7C1.05 -.45 .7 -.2 .34 0Z',{x,y,r:r+180+q,sx:4.1*s,sy:17.5*s},M,L,1.05);
  a.e(x,y,5.4*s,3.2*s,'#fbeaa0','#8d2a6c',.95,r).e(...at(x,y,r,1.5*s),4*s,1.7*s,'#8d2a6c',null,0,r);a.pet('lance',...at(x,y,r,1.6*s),r,14*s,3.4*s,BK,'#2c0f24',.9).lines([[...at(x,y,r,14*s),...at(x,y,r,18*s)]],1,'#b56a92');}
});

// 21. Interactions: Clausen, Keck and Hiesey: genotype by environment
flower(21, 'Yarrow', 'Achillea millefolium', a => { 
 a.soil().s('M60 112C61 94 60 76 60 60',2.5);
 const fe=(x,y,r,l,w)=>{const s=[[x,y,...at(x,y,r,l)]];for(let i=1;i<11;i++){const t=i/11,[u,v]=at(x,y,r,l*t),k=w*Math.sin(Math.PI*Math.pow(t,.7))+1.4;for(const q of [-52,52]){const [m,n]=at(u,v,r+q,k);s.push([u,v,m,n]);const [c,d]=at(u,v,r+q,k*.5);s.push([c,d,...at(c,d,r+q-34,k*.42)],[c,d,...at(c,d,r+q+34,k*.42)]);}}a.lines(s,1.15,'#6f8f4b');};
 fe(60,108,-58,34,8);fe(60,103,56,34,8);fe(60,88,-46,24,6);fe(60,82,46,20,5);
 const H=[],r=rng(5);for(const [y0,x0,x1,n] of [[17,42,78,5],[23.5,31,89,7],[31,25,95,8],[38.5,34,86,6]])for(let i=0;i<n;i++){const x=x0+(x1-x0)*i/(n-1),y=y0+Math.pow((x-60)/36,2)*6+(r()-.5)*1.8;H.push([x+(r()-.5)*1.6,y]);}
 for(const [x,y] of H.filter((_,i)=>i%2===0||i>18))a.s(`M60 ${(64-Math.abs(x-60)*.12).toFixed(1)}Q${(60+(x-60)*.55).toFixed(1)} ${(52).toFixed(1)} ${x.toFixed(1)} ${(y+3).toFixed(1)}`,1.2);
 for(const [x,y] of H){const t=r()*72;a.p([0,1,2,3,4].map(i=>tf(S.round,{x,y,r:t+i*72,sx:2.9,sy:5.4})).join(''),'#fffefa','#85867c',.85).e(x,y,1.9,1.9,'#efdf9d','#a08d45',.8);}
});

// 22. Model Evaluation: judged at flower shows
flower(22, 'Dahlia', 'Dahlia × hortensis', a => { const L='#96350f';
 a.s('M60 114C61 98 60 82 60 62',3).s('M60 92C70 88 82 84 89 74',2);
 for(const k of [-1,1])a.toothed(60,98,k*58,30,9.6,6,{depth:.13,wide:.8});
 a.e(90,69,7.4,7,'#ee8a45',L,1.1).sh('M-1 .1C-1 .8 -.5 1 0 1C.5 1 1 .8 1 .1C.8 -.4 .7 -.5 .55 -.6C.45 -.2 .3 0 .2 .06C.1 -.3 0 -.6 -.1 -.7C-.2 -.3 -.25 0 -.35 .06C-.5 -.2 -.6 -.4 -.68 -.5C-.8 -.3 -1 -.1 -1 .1Z',{x:90,y:69.6,sx:7.8,sy:7.6},C.leaf,C.leafs,1.1);
 const W=[[15,31,5.9,'#f39a55'],[15,26.4,5.6,'#f08c45'],[13,21.6,5.2,'#ec7d38'],[11,16.6,4.7,'#e46e2e'],[9,11.8,4,'#d75f25'],[6,7.4,3.1,'#c5501c']];
 W.forEach(([n,R,w,c],k)=>{for(let i=0;i<n;i++){const r=i*360/n+k*11;a.pet('point',60,36,r,R,w,c,L,1);if(k<4)a.p(tf('M0 -.62L0 -.9',{x:60,y:36,r,sx:w,sy:R}),null,'#c95f22',.8);}});a.e(60,36,2.5,2.5,'#a93f14',L,.8);
});

// 23. Causal Inference: a flower that acts on the heart
flower(23, 'Foxglove', 'Digitalis purpurea', a => { const P='#dd93cb',PD='#cb77b8',L='#7f2f74',IN='#fbeaf5',SP='#7b1f55';
 a.s('M60 114C61 90 60 50 60 10',3);
 a.leaf(60,109,-56,37,8.2,{b:-.35}).leaf(60,101,54,35,7.8,{b:.35}).leaf(60,92,-48,25,5.8,{b:-.4});
 const B='M0 .02C-.42 .02 -.56 -.14 -.62 -.4C-.68 -.62 -.76 -.78 -1 -.9C-.96 -1.06 -.56 -1.1 -.34 -1.02C-.18 -1.16 .18 -1.16 .34 -1.02C.56 -1.1 .96 -1.06 1 -.9C.76 -.78 .68 -.62 .62 -.4C.56 -.14 .42 .02 0 .02Z';
 const bell=(x,y,r,l,w,front)=>{const o={x,y,r,sx:w,sy:l};a.pet('lance',x,y-1,r-34,l*.42,w*.3,C.leaf,C.leafs,.8).pet('lance',x,y-1,r+34,l*.42,w*.3,C.leaf,C.leafs,.8);a.sh(B,o,front?P:PD,L,1.1);const [u,v]=at(x,y,r,l*.9);
  if(front){a.e(u,v-.4,w*.72,l*.17,IN,L,.85);a.dots([[-.4,-.02],[-.12,.05],[.16,-.03],[.42,.03],[0,-.09]].map(([p,q])=>[u+p*w,v+q*l]),w*.075+.25,SP);}else{a.e(u,v,w*.74,l*.13,IN,L,.85,r);a.dots([-.36,0,.36].map(q=>[u+Math.cos((r)*Math.PI/180)*q*w,v+Math.sin((r)*Math.PI/180)*q*w]),w*.075+.2,SP);}};
 for(const [x,y,r,l] of [[60,11,0,7],[57,15,-40,6.5],[63,15,40,6.5],[56.6,20,-104,8],[63.4,20,104,8],[56.6,26,-128,9.4],[63.4,26,128,9.4],[60,22,180,8]])a.pet('oval',x,y,r,l,l*.34,y<18?'#c9d49a':'#e3b3d6',y<18?C.leafs:L,.95);
 for(const [y,l,w] of [[32,13,5],[43,16,6.2],[55,19,7.4],[68,21,8.4]]){bell(57,y,214,l,w);bell(63,y,146,l,w);bell(60,y+3.4,180,l*.96,w*1.02,true);}
});

// 24. Probability and Likelihood: fritillus is Latin for dice box
flower(24, 'Checkered lily', 'Fritillaria meleagris', a => { const D='#8d3f7c',L='#561f49',B='#ecd0e2';
 a.s('M52 114C55 88 57 62 56 38C56 16 68 4 78 16',2.4,'#6b7a4a');
 a.blade(53,104,36,88,22,58,3.6,G).blade(55,92,74,86,96,88,3.6,G).blade(56,72,44,58,34,34,3.2,G).blade(56,60,62,52,48,20,2.4,{...G,rib:false});
 const x=80,y=16,r=184,W=21,H=46,O='M0 0C-.6 .02 -.98 -.1 -1.02 -.34C-1.05 -.6 -1 -.82 -.86 -1.02C-.7 -.98 -.56 -.96 -.46 -.94C-.3 -1.02 -.12 -1.06 0 -1.07C.12 -1.06 .3 -1.02 .46 -.94C.56 -.96 .7 -.98 .86 -1.02C1 -.82 1.05 -.6 1.02 -.34C.98 -.1 .6 .02 0 0Z',o={x,y,r,sx:W,sy:H};
 a.sh(O,o,B,L,1.3);
 const hw=v=>v<.3?Math.sin(Math.PI/2*Math.pow(v/.3,.55))*1:1.0-.14*Math.pow((v-.3)/.7,2),U=[-1,-.82,-.56,-.28,0,.28,.56,.82,1],V=[.03,.14,.26,.38,.5,.62,.74,.86,.96];let d='';
 for(let j=0;j<V.length-1;j++)for(let i=0;i<U.length-1;i++)if((i+j)%2){const g=.94,p=(u,v)=>[u*hw(v)*g,-(v+.055*(1-u*u))],q=[p(U[i],V[j]),p(U[i+1],V[j]),p(U[i+1],V[j+1]),p(U[i],V[j+1])];d+='M'+q.map(([a,b])=>a.toFixed(3)+' '+b.toFixed(3)).join('L')+'Z';}
 a.sh(d,o,D).sh('M-.12 -.01C-.56 -.1 -.62 -.5 -.46 -.94M.12 -.01C.56 -.1 .62 -.5 .46 -.94',o,null,L,1.1).sh(O,o,null,L,1.3).e(79.6,16.4,4,2.4,'#7d6a52',L,.9);
});

// 25. Generalized Linear Models: daisy chains: the link function
flower(25, 'Daisy', 'Leucanthemum × superbum', a => { const L='#8b8d94';
 a.s('M58 114C62 92 58 70 55 44',2.6).s('M60 94C70 86 82 78 88 66',2);
 a.toothed(59.6,104,-54,30,7,6,{depth:.16,wide:1.25}).toothed(60,99,50,25,6,5,{depth:.16,wide:1.25}).toothed(59.6,82,-46,20,4.8,5,{depth:.16,wide:1.2});
 for(const [r,l] of [[-76,15],[-58,17],[-40,18],[-22,18.5],[-5,18],[12,18.5],[30,18],[48,17],[66,15]])a.pet('strap',90,60,r+6,l,2.8,'#fffefb',L,.95);a.p(tf('M81.6 59C82 55 98 55.6 98.6 60C98 67 94 68.4 90 68.2C86 68 82 66 81.6 59Z'),C.leaf,C.leafs,1.1);
 const x=52,y=35;for(let k=0;k<2;k++)for(let i=0;i<14;i++){const r=i*360/14+k*12.86+((i*7+k*3)%5-2)*1.3,l=29.5-k*1.4-((i*5+k)%3)*.8,o={x,y,r,sx:3.7,sy:l};a.sh('strap',o,'#fffefb',L,1).p(tf('M-.2 -.4L-.28 -.88M.24 -.4L.3 -.88',o),null,'#c9cbd1',.6);}
 a.e(x,y,9.4,9.4,'#f4bd2b','#a2720c',1.15);const d=[],e=[];for(let i=0;i<34;i++){const r=i*137.5,q=1.5*Math.sqrt(i+.4);const [u,v]=at(x,y,r,q);(i%2?d:e).push([u,v]);}a.dots(d,.72,'#c98a10').dots(e,.72,'#fbdc7a');
});

// 26. Random Effects: a virus striped them at random
flower(26, 'Broken tulip', 'Tulipa', a => { const W='#fff6e2',L='#8a2338',R='#c22a45';
 a.s('M60 114C61 96 60 82 60 62',3.4);
 a.sh('M-.3 0C-1.1 -.25 -1.1 -.7 -.5 -1C.7 -.75 1.05 -.3 .5 0Z',{x:58,y:112,r:-24,sx:9.4,sy:66},G.fill,G.line,1.25).sh('M0 0C-.3 -.4 -.4 -.7 -.42 -.9M.24 -.02C.3 -.4 .1 -.66 -.2 -.86M-.4 -.12C-.7 -.4 -.7 -.7 -.52 -.9',{x:58,y:112,r:-24,sx:9.4,sy:66},null,G.line,.6);
 a.sh('M-.5 0C-1.05 -.3 -.7 -.75 .5 -1C1.1 -.7 1.1 -.25 .3 0Z',{x:63,y:111,r:32,sx:9,sy:54},G.fill,G.line,1.25).sh('M0 0C.3 -.4 .4 -.7 .42 -.9M-.24 -.02C-.3 -.4 -.1 -.66 .2 -.86',{x:63,y:111,r:32,sx:9,sy:54},null,G.line,.6);
 const PT='M0 0C-.8 -.02 -1.12 -.32 -1.04 -.6C-.96 -.82 -.36 -.88 0 -1C.36 -.88 .96 -.82 1.04 -.6C1.12 -.32 .8 -.02 0 0Z',FL='M0 -.02C-.1 -.22 -.62 -.24 -.84 -.5C-.66 -.44 -.56 -.44 -.46 -.48C-.62 -.58 -.74 -.66 -.74 -.76C-.56 -.68 -.44 -.66 -.32 -.7C-.38 -.76 -.42 -.82 -.36 -.87C-.24 -.8 -.12 -.8 -.07 -.84L0 -.98L.07 -.84C.12 -.8 .24 -.8 .36 -.87C.42 -.82 .38 -.76 .32 -.7C.44 -.66 .56 -.68 .74 -.76C.74 -.66 .62 -.58 .46 -.48C.56 -.44 .66 -.44 .84 -.5C.62 -.24 .1 -.22 0 -.02Z';
 const pt=(x,y,r,l,w)=>{const o={x,y,r,sx:w,sy:l};a.sh(PT,o,W,L,1.2).sh(FL,o,R).sh('M0 -.2L0 -.72M-.16 -.3Q-.2 -.5 -.12 -.66M.16 -.3Q.2 -.5 .12 -.66',o,null,'#f4c9b8',.9).sh(PT,o,null,L,1.2);};
 pt(60,60,-11,50,14);pt(60,60,11,50,14);pt(56,62,-22,50,13.4);pt(64,62,22,50,13.4);pt(60,64,0,48,15.6);
});

// 27. Better Figures: Nightingale's rose chart
flower(27, 'Rose', 'Rosa', a => { const L='#7a1226',c=['#e4566b','#dc4159','#cf2f4a','#bd2440','#a81b36'];
 a.s('M60 114C61 98 59 84 60 62',3);for(const [x,y,r] of [[59,103,-70],[61.4,94,70],[59,80,-70]])a.sh('M-.5 0L.1 -1L.5 0Z',{x,y,r,sx:3,sy:4.4},'#8f5a45','#5d3423',.8);
 const lv=(x,y,r,s)=>{const e=at(x,y,r,24*s);a.lines([[x,y,...e]],1.5,C.stem);const m=at(x,y,r,13*s);for(const [p,q] of [[m,-62],[m,62],[e,0]])a.toothed(p[0],p[1],r+q,16.5*s,6.6*s,6,{depth:.12,wide:.85});};
 lv(60,94,-60,1);lv(60.6,88,60,.94);
 const x=60,y=36,pet=(r,l,w,f)=>{const o={x,y,r,sx:w,sy:l};a.sh('M0 0C-.4 -.1 -1.06 -.4 -1.04 -.72C-1 -.94 -.5 -1.02 0 -1C.5 -1.02 1 -.94 1.04 -.72C1.06 -.4 .4 -.1 0 0Z',o,f,L,1.15).sh('M-.86 -.76C-.6 -.92 -.3 -.93 0 -.92C.3 -.93 .6 -.92 .86 -.76C.6 -.84 .3 -.86 0 -.85C-.3 -.86 -.6 -.84 -.86 -.76Z',o,'#f49aa6');};
 for(let i=0;i<5;i++)pet(i*72+20,31,19,c[0]);for(let i=0;i<5;i++)pet(i*72+56,24.5,15.6,c[1]);for(let i=0;i<4;i++)pet(i*90+14,18,12.6,c[2]);
 a.e(x,y,10.6,10.4,c[3],L,1.1).p(tf('M-9.4 2C-8 -7 4 -11 8.4 -3.6C11 3.4 4 9.6 -2.6 7.4C-7.6 5 -6.4 -2.8 -.8 -4.2C4 -4.8 6 .2 3.2 3C.6 5 -2.6 3 -1.8 .4C-1.2 -1 .6 -1 .9 .3',{x,y}),null,L,1.2).p(tf('M-7.2 -4C-3 -8.6 3.4 -8.8 6.6 -5.6',{x,y}),null,'#f08a99',1);
});

// 28. Better Figures in R: Viola, for the violin plot
flower(28, 'Pansy', 'Viola × wittrockiana', a => { const V='#7450bd',VL='#38216f',Y='#f8d04a',YL='#a5760f',K='#43184f';
 a.s('M60 114C64 96 68 78 60 58',2.6).s('M63 92C74 88 84 82 88 74Q90 70 94 76',1.7);
 a.toothed(62.6,100,-62,30,9,6,{depth:.08,wide:.95,round:false}).toothed(62,104,58,26,8,6,{depth:.08,wide:.95}).toothed(64.4,84,-50,15,5,5,{depth:.08,wide:.95});
 a.pet('oval',94,77,168,14,5,V,VL,1.1).pet('lance',94,76,150,9,2.2,C.leaf,C.leafs,.9).pet('lance',94,76,190,9,2.2,C.leaf,C.leafs,.9);
 const x=57,y=39;for(const r of [-31,31])a.pet('fan',x,y,r,33,20,V,VL,1.2).p(tf('M0 -.45L0 -.92M-.2 -.45L-.42 -.9M.2 -.45L.42 -.9M-.36 -.44L-.76 -.78M.36 -.44L.76 -.78',{x,y,r,sx:20,sy:33}),null,'#5d3aa6',.85);
 const low=(r,l,w)=>{const o={x,y,r,sx:w,sy:l};a.sh('heart',o,Y,YL,1.2).sh('M0 0C-.3 -.12 -.78 -.34 -.74 -.6C-.62 -.66 -.56 -.58 -.48 -.6C-.4 -.72 -.3 -.62 -.2 -.64C-.1 -.76 .1 -.76 .2 -.64C.3 -.62 .4 -.72 .48 -.6C.56 -.58 .62 -.66 .74 -.6C.78 -.34 .3 -.12 0 0Z',o,K).sh('M-.4 -.6L-.5 -.78M-.2 -.64L-.24 -.84M0 -.72L0 -.88M.2 -.64L.24 -.84M.4 -.6L.5 -.78',o,null,K,.9);};
 low(-100,29,15.6);low(100,29,15.6);low(180,32,20);
 a.sh('M-1 .2C-.8 -.6 -.3 -.8 0 -.4C.3 -.8 .8 -.6 1 .2C.6 .1 .3 .4 0 1C-.3 .4 -.6 .1 -1 .2Z',{x,y:y+.4,sx:5.4,sy:4.4},'#fff7dd',YL,.8).e(x,y+2.2,1.9,2.2,'#8db04a','#5a7226',.7);
});

// 29. Chi-Squared Tests: red by white: 1 red : 2 pink : 1 white in the F2
flower(29, 'Snapdragon', 'Antirrhinum majus', a => { 
 const spike=(x0,y0,x1,y1,s,P,D,L)=>{ // stem from (x0,y0) to the tip (x1,y1)
  a.s(`M${x0} ${y0}Q${x1} ${(y0+y1)/2} ${x1} ${y1}`,2.2*Math.max(.8,s));const X=y=>{const t=(y0-y)/(y0-y1);return 2*(1-t)*t*x1+(1-t)*(1-t)*x0+t*t*x1;};
  for(const [dy,r,l,g] of [[0,0,5,1],[4,-38,5.4,1],[4,38,5.4,1],[9,-56,6.4,0],[9,56,6.4,0],[12,0,6,0]])a.pet('oval',X(y1+dy*s)+Math.sign(r)*1.2*s,y1+dy*s+3*s,r,l*s*1.1,l*s*.42,g?'#b9c786':P,g?C.leafs:L,.95);
  const sd=(y,k,z)=>{const x=X(y)+k*3*z;a.pet('oval',X(y),y+2*z,k*74,9*z,3.2*z,D,L,.95).sh('heart',{x:x+k*3.4*z,y:y+.2*z,r:k*38,sx:4.4*z,sy:9*z},P,L,1).sh('heart',{x:x+k*3.4*z,y:y+.6*z,r:k*128,sx:5.2*z,sy:9.6*z},P,L,1).e(x+k*5.6*z,y+.6*z,2.1*z,1.9*z,'#f7d64a',L,.7);};
  const fr=(y,z)=>{const x=X(y);a.sh('heart',{x,y,r:0,sx:6*z,sy:9.4*z},D,L,1).sh('M0 .3C-.6 .3 -1.05 0 -1 -.45C-.95 -.8 -.6 -.92 -.42 -.8C-.3 -1.08 .3 -1.08 .42 -.8C.6 -.92 .95 -.8 1 -.45C1.05 0 .6 .3 0 .3Z',{x,y:y+.6*z,r:180,sx:7*z,sy:9*z},P,L,1).e(x,y+1.4*z,3*z,2.1*z,'#f7d64a',L,.75);};
  for(const [dy,z] of [[21,.72],[32,.88],[45,1.02]]){const y=y1+dy*s;sd(y,-1,z*s);sd(y,1,z*s);fr(y+5*z*s,z*s);}};
 for(const [x,y,r,l] of [[59,104,-60,24],[61,104,60,24],[58,94,-40,20],[62,94,40,20]])a.leaf(x,y,r,l,2.8,{b:r>0?.6:-.6});
 spike(58,113,30,22,.92,'#d3374a','#b32439','#7a1023');spike(62,113,90,22,.92,'#fffdf6','#eef0e6','#8d8f83');spike(60,114,60,6,1.16,'#f3a3bb','#e383a2','#a13e62');
}, true);

const drawn = {};
window.flowerSvg = function (n, solved = 0) {
 const f = FLOWERS[n]; if (!f) return '';
 if (!drawn[n]) { const art = new Art(); f.draw(art); drawn[n] = art.g(); }
 const k = Math.max(0, Math.min(4, solved)), w = k ? 200 : 120, size = [1, .84, .74, .66, .6][k], ground = k === 4 ? 107 : 113;
 const step = k ? Math.min(84 * size, (w - 16 - 104 * size) / k) : 0;
 let bed = drawn[n];
 if (k) {
  bed = '<defs><g id="flower-' + n + '">' + drawn[n] + '</g></defs>' + (k === 4 ? '<rect class="frame" x="1.5" y="1.5" width="197" height="117" rx="6"/>' : '');
  for (let i = 0; i <= k; i++) bed += '<use href="#flower-' + n + '" transform="translate(' + n1(w / 2 + (i - k / 2) * step) + ' ' + ground + ') rotate(' + [-2, 2, 0, 2.5, -1.5][i] + ') scale(' + (f.turn && i % 2 ? '-1 1) scale(' : '') + n1(100 * size * [1, .92, 1.04, .94, 1][i]) / 100 + ') translate(-60 -113)"/>';
 }
 return '<svg class="chapter-flower" aria-hidden="true" viewBox="0 0 ' + w + ' 120" xmlns="http://www.w3.org/2000/svg"><title>' + f.name + ' (' + f.latin + ')</title>' + bed + '</svg>';
};
})();
