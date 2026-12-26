// Static procedural etching. The layers are reused across data refreshes.
// Motion is limited to compositor transforms, never a permanent drawing loop.
const landscape=(()=>{
 let cache=null, last='',frame=0,watched=null;
 function paint(canvas,w,h){
  const scale=Math.min(2,window.devicePixelRatio||1);
  canvas.width=Math.round(w*scale);canvas.height=Math.round(h*scale);
  const c=canvas.getContext('2d',{alpha:false});
  c.scale(scale,scale);
  let seed=38127;
  const rand=()=>{seed=(Math.imul(seed,1664525)+1013904223)>>>0;return seed/4294967296};
  const sx=w*.783,sy=h*.418,r=Math.min(h*.305,w*.108);
  const sky=c.createRadialGradient(sx,sy,r*.7,sx,sy,r*3.1);
  sky.addColorStop(0,'#616161');sky.addColorStop(.33,'#303030');sky.addColorStop(1,'#141414');
  c.fillStyle=sky;c.fillRect(0,0,w,h);
  for(let i=0;i<Math.round(w*.34);i++){
   const x=rand()*w,y=rand()*h*.72,s=rand();
   c.fillStyle='rgba(255,255,255,'+(.18+.58*s)+')';
   c.fillRect(x,y,s*1.35+.3,s*1.35+.3);
   if(s>.98){c.fillRect(x-2,y+.55,6,.45);c.fillRect(x+.55,y-2,.45,6)}
  }
  c.strokeStyle='#ffffff30';c.lineWidth=.65;
  for(const a of [1.32,1.9,2.52]){
   c.beginPath();c.arc(sx,sy,r*a,0,Math.PI*2);c.stroke();
  }
  const moon=c.createLinearGradient(0,sy-r,0,sy+r);
  moon.addColorStop(0,'#fff');moon.addColorStop(.5,'#ededed');moon.addColorStop(1,'#a9a9a9');
  c.fillStyle=moon;c.beginPath();c.arc(sx,sy,r,0,Math.PI*2);c.fill();
  c.save();c.clip();c.fillStyle='#21212165';
  for(let i=1;i<30;i++)c.fillRect(sx-r,sy+(i-3)*3.3,r*2,.23+i*.063);
  c.restore();
  // Layered horizon. Octaves add fine rock detail without loading artwork.
  const table=Array.from({length:1024},()=>rand()-.5);
  function n(x){
   const f=Math.floor(x),m=x-f;
   return table[f&1023]*(1-m)+table[(f+1)&1023]*m;
  }
  const peaks=[
   [[0,.5],[.45,.56],[.53,.39],[.57,.45],[.65,.23],[.733,.49],[.793,.58],[.868,.37],[.912,.44],[.986,.245],[1,.35]],
   [[0,.7],[.5,.51],[.555,.58],[.627,.405],[.722,.642],[.79,.67],[.866,.511],[.921,.48],[1,.37]],
   [[0,.78],[.51,.64],[.58,.54],[.645,.603],[.682,.552],[.776,.77],[.827,.683],[.92,.58],[1,.48]],
   [[0,.96],[.51,.74],[.63,.65],[.74,.81],[.836,.76],[.91,.735],[1,.585]]
  ];
  for(let layer=0;layer<peaks.length;layer++){
   const points=peaks[layer],heights=[],density=[.095,.072,.047,.03][layer];
   let j=0;
   for(let x=0;x<=w+1;x++){
    const u=x/w;
    if(j<points.length-2&&u>points[j+1][0])j++;
    const [u0,y0]=points[j],[u1,y1]=points[j+1];
    let rough=0;
    for(let k=1;k<=64;k*=2)rough+=n(u*k*18+124*layer)/Math.pow(k,.78);
    heights[x]=h*(y0+(y1-y0)*(u-u0)/(u1-u0)+rough*density);
   }
   c.beginPath();c.moveTo(0,h);
   heights.forEach((y,x)=>c.lineTo(x,y));
   c.lineTo(w+1,h);c.closePath();
   const grad=c.createLinearGradient(0,h*.27,0,h*.87);
   grad.addColorStop(0,['#747474','#393939','#222','#101010'][layer]);grad.addColorStop(1,'#101010');
   c.fillStyle=grad;c.fill();c.strokeStyle=['#ffffff99','#ffffff88','#ffffff55','#ffffff40'][layer];c.stroke();
   c.save();c.clip();
   for(let x=0;x<w;x++){
    const slope=(heights[x]-heights[Math.max(0,x-5)])/5;
    const sunlit=slope*(x<sx?1:-1)>0;
    const shade=(sunlit?.39:.085)*rand()*(1-layer*.23);
    const length=(8+rand()*65)*(1-layer*.12),dx=(x<sx?1:-1)*length*(.3+rand());
    c.strokeStyle='rgba(240,240,240,'+shade+')';c.lineWidth=.74;c.beginPath();c.moveTo(x,heights[x]);
    for(let q=1;q<9;q++)c.lineTo(x+q*dx/8+n(q+x)*3,heights[x]+length*q/8+n(q*17+x)*4);
    c.stroke();
   }
   c.restore();
  }
  // Fine topographic curves that fade into the panel.
  for(let j=0;j<26;j++){
   c.beginPath();
   for(let x=0;x<=w+3;x+=3){
    const u=x/w, a=j/25;
    const y=h*(.83+.28*a+.084*Math.sin(16*u-3*a)+.038*Math.cos(21*u+5*a)+.054*Math.sin(9*u+3*a));
    c.lineTo(x,y);
   }
   c.lineWidth=.6;c.strokeStyle='rgba(230,230,230,'+(.32-j*.01)+')';c.stroke();
  }
  const fog=c.createLinearGradient(0,0,w,0);
  fog.addColorStop(0,'#171717');fog.addColorStop(.265,'#171717f8');fog.addColorStop(.56,'#17171736');fog.addColorStop(.78,'#17171700');
  c.fillStyle=fog;c.fillRect(0,0,w,h);
  const grain=c.getImageData(0,0,canvas.width,canvas.height),pixels=grain.data;
  for(let i=0;i<pixels.length;i+=4){
   const noise=(rand()-.5)*Math.min(18,3+pixels[i]*.09);
   pixels[i]=pixels[i+1]=pixels[i+2]=pixels[i]+noise;
  }
  c.putImageData(grain,0,0);
 }
 function draw(){
  frame=0;
  if(!watched||!watched.isConnected)return;
  const w=Math.ceil(watched.clientWidth),h=Math.ceil(watched.clientHeight);
  if(!w||!h)return;
  const key=w+'-'+h+'-'+devicePixelRatio;
  if(!cache||last!==key){cache=document.createElement('canvas');paint(cache,w,h);last=key}
  watched.width=cache.width;watched.height=cache.height;
  watched.getContext('2d').drawImage(cache,0,0);
 }
 const observer=new ResizeObserver(()=>{if(!frame)frame=requestAnimationFrame(draw)});
 return ()=>{
  observer.disconnect();watched=$('.landscape');if(!watched)return;
  const panel=watched.parentElement;
  observer.observe(watched);draw();
  panel.addEventListener('pointermove',ev=>{
   if(quiet.matches||!motion||ev.pointerType!=='mouse')return;
   const box=panel.getBoundingClientRect();
   panel.style.setProperty('--shift',((ev.clientX-box.left)/box.width-.5)*15+'px');
  });
  panel.addEventListener('pointerleave',()=>panel.style.removeProperty('--shift'));
 };
})();
