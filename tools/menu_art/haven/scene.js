// Островок «Тихая гавань» у маяка, вид сверху: картинки главного экрана. Всё рисуется кодом (canvas).
function rng(seed){let a=seed>>>0;return()=>{a|=0;a=a+0x6D2B79F5|0;let t=Math.imul(a^a>>>15,1|a);t=t+Math.imul(t^t>>>7,61|t)^t;return((t^t>>>14)>>>0)/4294967296}}
const TAU=Math.PI*2;
const GOLD='#ffc85a',CYAN='#62e0ff',MINT='#6ff0c8';
const LH={x:-8,y:-34};
function shoreR(t){return 150*(1+0.10*Math.sin(2*t+1)+0.07*Math.sin(3*t+2.3)+0.035*Math.sin(5*t+.7))}
function shoreP(t,k=1,wob=0,ph=0){const r=shoreR(t)*k+wob*Math.sin(7*t+ph)+wob*.6*Math.sin(11*t+ph*2);return[Math.cos(t)*r,Math.sin(t)*r*1.1]}
function shorePath(c,k=1,wob=0,ph=0){c.beginPath();for(let i=0;i<=180;i++){const p=shoreP(i/180*TAU,k,wob,ph);i?c.lineTo(p[0],p[1]):c.moveTo(p[0],p[1])}c.closePath()}
function glow(c,col,blur,fn){c.save();c.shadowColor=col;c.shadowBlur=blur;fn();c.restore()}
function away(x,y,d){const dx=x-LH.x,dy=y-LH.y,l=Math.hypot(dx,dy)||1;return[dx/l*d,dy/l*d]}

function drawSea(c,W,H,o){
  const g=c.createRadialGradient(o.sx,o.sy,20,o.sx,o.sy,620);g.addColorStop(0,'#0c1d3a');g.addColorStop(.45,'#07122a');g.addColorStop(1,'#030711');
  c.fillStyle=g;c.fillRect(0,0,W,H);
  const r=rng(7);c.lineCap='round';
  for(let i=0;i<70;i++){const x=r()*W,y=r()*H,l=18+r()*40,a=.03+r()*.05;c.strokeStyle=`rgba(110,200,255,${a})`;c.lineWidth=1+r()*1.5;c.beginPath();
    for(let k=0;k<=10;k++){const px=x+k/10*l,py=y+Math.sin(k*.9+i)*3;k?c.lineTo(px,py):c.moveTo(px,py)}c.stroke()}
  for(let i=0;i<60;i++){const x=r()*W,y=r()*H,s=.5+r()*1.2;c.fillStyle=`rgba(140,230,255,${.15+r()*.35})`;c.beginPath();c.arc(x,y,s,0,TAU);c.fill()}
}

function rock(c,x,y,s,seed){
  const r=rng(seed),n=6+Math.floor(r()*2),pts=[];
  for(let i=0;i<n;i++){const a=i/n*TAU+r()*.35,rr=s*(.8+r()*.35);pts.push([x+Math.cos(a)*rr,y+Math.sin(a)*rr])}
  const [sx,sy]=away(x,y,s*.9);
  c.save();c.filter='blur(3px)';c.fillStyle='rgba(4,6,14,.55)';c.beginPath();c.ellipse(x+sx,y+sy,s*1.25,s*.8,Math.atan2(sy,sx),0,TAU);c.fill();c.restore();
  const poly=(p)=>{c.beginPath();p.forEach((q,i)=>i?c.lineTo(q[0],q[1]):c.moveTo(q[0],q[1]));c.closePath()};
  poly(pts);c.fillStyle='#171a27';c.fill();
  const [lx,ly]=away(x,y,-s*.22);const top=pts.map(q=>[x+lx+(q[0]-x)*.55,y+ly+(q[1]-y)*.55]);
  // грани: светлая к маяку, тёмная от него
  for(let i=0;i<n;i++){const j=(i+1)%n,mx=(pts[i][0]+pts[j][0])/2-x,my=(pts[i][1]+pts[j][1])/2-y;const d=-(mx*(x-LH.x)+my*(y-LH.y))/(Math.hypot(mx,my)*Math.hypot(x-LH.x,y-LH.y)+.01);
    const v=Math.round(34+d*26);c.fillStyle=`rgb(${v},${v+4},${v+18})`;c.beginPath();c.moveTo(pts[i][0],pts[i][1]);c.lineTo(pts[j][0],pts[j][1]);c.lineTo(top[j][0],top[j][1]);c.lineTo(top[i][0],top[i][1]);c.closePath();c.fill();
    c.strokeStyle='rgba(98,224,255,.22)';c.lineWidth=.6;c.beginPath();c.moveTo(pts[i][0],pts[i][1]);c.lineTo(top[i][0],top[i][1]);c.stroke()}
  poly(top);c.fillStyle='#5a6178';c.fill();c.strokeStyle='rgba(98,224,255,.35)';c.lineWidth=.6;c.stroke();
  glow(c,CYAN,7,()=>{poly(pts);c.strokeStyle='#58d6f2';c.lineWidth=1.3;c.stroke()});
}

function tuft(c,x,y,s,col){c.strokeStyle=col;c.lineWidth=1.1;c.lineCap='round';glow(c,col,5,()=>{for(const a of[-.75,-.1,.6]){c.beginPath();c.moveTo(x+a*1.5,y);c.quadraticCurveTo(x+a*1.5,y-s*.6,x+Math.sin(a)*s*1.1,y-Math.cos(a)*s*(a<-.5?.75:a>.5?.9:1.15));c.stroke()}})}

function lamp(c,x,y,on,big){
  c.fillStyle='rgba(4,6,14,.5)';c.beginPath();c.ellipse(x+1.5,y+2,3.2,2,0,0,TAU);c.fill();
  if(on){c.save();c.globalCompositeOperation='lighter';const g=c.createRadialGradient(x,y,0,x,y,big?26:17);g.addColorStop(0,'rgba(255,205,110,.75)');g.addColorStop(.3,'rgba(255,170,70,.28)');g.addColorStop(1,'rgba(255,150,50,0)');c.fillStyle=g;c.beginPath();c.arc(x,y,big?26:17,0,TAU);c.fill();c.restore();
    c.fillStyle='#1b1d28';c.beginPath();c.arc(x,y,3.4,0,TAU);c.fill();glow(c,'#ffb84a',8,()=>{c.fillStyle='#fff2c4';c.beginPath();c.arc(x,y,2.1,0,TAU);c.fill()});c.strokeStyle=GOLD;c.lineWidth=.9;c.beginPath();c.arc(x,y,3.4,0,TAU);c.stroke()}
  else{c.fillStyle='#161a28';c.beginPath();c.arc(x,y,3.2,0,TAU);c.fill();c.strokeStyle='rgba(150,180,230,.85)';c.lineWidth=1;c.beginPath();c.arc(x,y,3.2,0,TAU);c.stroke()}
}

function house(c,x,y){
  const w=74,h=58,x0=x-w/2,y0=y-h/2;
  const [sx,sy]=away(x,y,12);c.save();c.filter='blur(4px)';c.fillStyle='rgba(3,5,12,.6)';c.fillRect(x0+sx,y0+sy,w,h);c.restore();
  // крыльцо и ступени
  c.fillStyle='#20232e';c.fillRect(x-11,y0+h,22,9);c.fillStyle='#2c303c';c.fillRect(x-14,y0+h+9,28,4);
  glow(c,GOLD,5,()=>{c.strokeStyle=GOLD;c.lineWidth=1;c.strokeRect(x-11,y0+h,22,9)});
  for(let i=0;i<3;i++){c.fillStyle='#262a36';c.beginPath();c.roundRect(x-7+i*1.5,y0+h+18+i*11,13,7,3);c.fill()}
  // скаты
  const rl=14,ry=y-3,A=[x0,y0],B=[x0+w,y0],C=[x0+w,y0+h],D=[x0,y0+h],R1=[x0+rl+8,ry],R2=[x0+w-rl-8,ry];
  const face=(p,col)=>{c.beginPath();p.forEach((q,i)=>i?c.lineTo(q[0],q[1]):c.moveTo(q[0],q[1]));c.closePath();c.fillStyle=col;c.fill()};
  face([A,B,R2,R1],'#4b5062');face([B,C,R2],'#5d6274');face([C,D,R1,R2],'#252835');face([D,A,R1],'#2f3341');
  // черепица
  c.save();c.beginPath();c.rect(x0,y0,w,h);c.clip();c.strokeStyle='rgba(10,12,22,.35)';c.lineWidth=.7;for(let yy=y0+5;yy<y0+h;yy+=5.5){c.beginPath();c.moveTo(x0,yy);c.lineTo(x0+w,yy);c.stroke()}
  for(let xx=x0+6;xx<x0+w;xx+=9){c.beginPath();c.moveTo(xx,y0);c.lineTo(xx,y0+h);c.globalAlpha=.4;c.stroke();c.globalAlpha=1}c.restore();
  glow(c,GOLD,7,()=>{c.strokeStyle=GOLD;c.lineWidth=1.5;c.strokeRect(x0,y0,w,h);c.lineWidth=1;c.beginPath();
    c.moveTo(...A);c.lineTo(...R1);c.lineTo(...D);c.moveTo(...B);c.lineTo(...R2);c.lineTo(...C);c.moveTo(...R1);c.lineTo(...R2);c.stroke()});
  // слуховые окна со светом
  for(const dx of[-18,18]){c.fillStyle='#1b1e29';c.fillRect(x+dx-7,y+8,14,13);c.fillStyle='#3a3e4d';c.fillRect(x+dx-7,y+8,14,5);
    glow(c,'#ffc24d',8,()=>{c.fillStyle='#ffd873';c.fillRect(x+dx-4.5,y+17,9,3.2)});c.strokeStyle=GOLD;c.lineWidth=.9;c.strokeRect(x+dx-7,y+8,14,13)}
  // труба с огоньком и дымком
  const cx=x0+15,cy=y0+13;c.fillStyle='#1a1c26';c.fillRect(cx-6,cy-6,12,12);glow(c,'#ff9a3d',8,()=>{c.fillStyle='#ffb347';c.fillRect(cx-2.6,cy-2.6,5.2,5.2)});c.strokeStyle=GOLD;c.lineWidth=1;c.strokeRect(cx-6,cy-6,12,12);
  for(let i=0;i<4;i++){c.fillStyle=`rgba(190,205,235,${.13-i*.025})`;c.beginPath();c.arc(cx-5-i*6,cy-8-i*7,4+i*2.2,0,TAU);c.fill()}
  // поленница и бочки
  for(let r=0;r<2;r++)for(let i=0;i<4;i++){const px=x0-17+i*4.2*0+r*6,py=y0+8+i*6;c.fillStyle='#23262f';c.beginPath();c.arc(x0-12+r*6.5,py,3,0,TAU);c.fill();c.strokeStyle='rgba(150,160,185,.6)';c.lineWidth=.7;c.stroke();c.beginPath();c.arc(x0-12+r*6.5,py,1.2,0,TAU);c.stroke()}
  for(const q of[[x0+w+8,y+4,5],[x0+w+9,y+17,6]]){c.fillStyle='#14161f';c.beginPath();c.arc(q[0],q[1],q[2],0,TAU);c.fill();c.strokeStyle='rgba(255,200,90,.7)';c.lineWidth=1;c.stroke();c.strokeStyle='rgba(150,160,185,.5)';c.beginPath();c.arc(q[0],q[1],q[2]*.55,0,TAU);c.stroke()}
  lamp(c,x-17,y0+h+7,true,true);
}

function lighthouse(c){
  const {x,y}=LH;
  c.save();c.filter='blur(4px)';c.fillStyle='rgba(3,5,12,.5)';c.beginPath();c.arc(x+3,y+4,33,0,TAU);c.fill();c.restore();
  c.fillStyle='#262a37';c.beginPath();c.arc(x,y,32,0,TAU);c.fill();
  c.strokeStyle='rgba(10,12,20,.5)';c.lineWidth=.8;for(let i=0;i<16;i++){const a=i/16*TAU;c.beginPath();c.moveTo(x+Math.cos(a)*24,y+Math.sin(a)*24);c.lineTo(x+Math.cos(a)*32,y+Math.sin(a)*32);c.stroke()}
  glow(c,'#ffb84a',10,()=>{c.strokeStyle=GOLD;c.lineWidth=1.6;c.beginPath();c.arc(x,y,32,0,TAU);c.stroke()});
  c.fillStyle='#343949';c.beginPath();c.arc(x,y,24,0,TAU);c.fill();
  glow(c,'#ffb84a',6,()=>{c.strokeStyle=GOLD;c.lineWidth=1.1;c.beginPath();c.arc(x,y,24,0,TAU);c.stroke();c.setLineDash([3,3.3]);c.beginPath();c.arc(x,y,19.5,0,TAU);c.stroke();c.setLineDash([])});
  const g=c.createRadialGradient(x,y,0,x,y,15);g.addColorStop(0,'#fffdf2');g.addColorStop(.45,'#ffe9a8');g.addColorStop(1,'#f5a524');
  glow(c,'#ffcf6a',22,()=>{c.fillStyle=g;c.beginPath();c.arc(x,y,14,0,TAU);c.fill()});
  glow(c,'#fff',14,()=>{c.fillStyle='#fff';c.beginPath();c.arc(x,y,6.5,0,TAU);c.fill()});
}

function pier(c,ang,len){
  // начинается у берега, уходит в море
  const t=ang,p=shoreP(t,.9);c.save();c.translate(p[0],p[1]);c.rotate(Math.atan2(Math.sin(t)*1.1,Math.cos(t)));
  c.save();c.filter='blur(3px)';c.fillStyle='rgba(2,4,10,.55)';c.fillRect(4,-9,len,26);c.restore();
  c.fillStyle='#1d2029';c.fillRect(0,-12,len,24);c.strokeStyle='rgba(8,9,16,.7)';c.lineWidth=.8;for(let i=5;i<len;i+=5.5){c.beginPath();c.moveTo(i,-12);c.lineTo(i,12);c.stroke()}
  c.fillStyle='rgba(120,130,160,.10)';c.fillRect(0,-12,len,7);
  glow(c,GOLD,7,()=>{c.strokeStyle=GOLD;c.lineWidth=1.4;c.strokeRect(0,-12,len,24)});
  for(const px of[0,len/2,len])for(const py of[-12,12]){c.fillStyle='#12141c';c.beginPath();c.arc(px,py,3.2,0,TAU);c.fill();c.strokeStyle=GOLD;c.lineWidth=1;c.stroke()}
  lamp(c,len-3,0,true,true);
  // лодка у конца причала
  c.translate(len-34,27);
  const hull=()=>{c.beginPath();c.moveTo(-22,-8);c.lineTo(14,-9);c.quadraticCurveTo(30,-4,33,0);c.quadraticCurveTo(30,4,14,9);c.lineTo(-22,8);c.quadraticCurveTo(-26,0,-22,-8);c.closePath()};
  c.save();c.filter='blur(3px)';c.translate(3,4);hull();c.fillStyle='rgba(2,4,10,.6)';c.fill();c.restore();
  hull();c.fillStyle='#161821';c.fill();glow(c,GOLD,6,()=>{hull();c.strokeStyle=GOLD;c.lineWidth=1.3;c.stroke()});
  c.beginPath();c.moveTo(-18,-5);c.lineTo(13,-5.5);c.quadraticCurveTo(24,-2,26,0);c.quadraticCurveTo(24,2,13,5.5);c.lineTo(-18,5);c.closePath();c.fillStyle='#262a36';c.fill();
  c.fillStyle='#3a3f4f';c.fillRect(-10,-5,4,10);c.fillRect(4,-5.3,4,10.6);
  c.strokeStyle='rgba(255,200,90,.5)';c.lineWidth=.7;c.beginPath();c.moveTo(-2,-9);c.lineTo(-6,-15);c.stroke();
  c.restore();
  return{base:p,end:[p[0]+Math.cos(Math.atan2(Math.sin(t)*1.1,Math.cos(t)))*len,p[1]+Math.sin(Math.atan2(Math.sin(t)*1.1,Math.cos(t)))*len]};
}

function tilesPath(c,a,b,n,seed){const r=rng(seed);for(let i=0;i<n;i++){const k=(i+.5)/n,x=a[0]+(b[0]-a[0])*k+(r()-.5)*3,y=a[1]+(b[1]-a[1])*k+(r()-.5)*3;c.save();c.translate(x,y);c.rotate(Math.atan2(b[1]-a[1],b[0]-a[0])+(r()-.5)*.35);
  c.fillStyle='rgba(60,58,62,.75)';c.fillRect(-4.6,-4.6,9.2,9.2);c.strokeStyle='rgba(255,200,90,.75)';c.lineWidth=.9;c.strokeRect(-4.6,-4.6,9.2,9.2);c.restore()}}

function campfire(c,x,y){
  c.save();c.globalCompositeOperation='lighter';const g=c.createRadialGradient(x,y,0,x,y,44);g.addColorStop(0,'rgba(255,150,60,.55)');g.addColorStop(.35,'rgba(255,120,40,.2)');g.addColorStop(1,'rgba(255,100,30,0)');c.fillStyle=g;c.beginPath();c.arc(x,y,44,0,TAU);c.fill();c.restore();
  for(let i=0;i<8;i++){const a=i/8*TAU;c.fillStyle='#2b2e3a';c.beginPath();c.arc(x+Math.cos(a)*8.5,y+Math.sin(a)*8.5,2.6,0,TAU);c.fill();c.strokeStyle='rgba(255,170,80,.55)';c.lineWidth=.6;c.stroke()}
  c.strokeStyle='#3a2a22';c.lineWidth=2.6;c.lineCap='round';c.beginPath();c.moveTo(x-5,y-4);c.lineTo(x+5,y+4);c.moveTo(x-5,y+4);c.lineTo(x+5,y-4);c.stroke();
  glow(c,'#ff8a2a',12,()=>{c.fillStyle='#ffb347';c.beginPath();c.arc(x,y,4.2,0,TAU);c.fill();c.fillStyle='#fff1b8';c.beginPath();c.arc(x,y,2,0,TAU);c.fill()});
  // брёвна-скамьи
  for(const q of[[x-17,y+6,1.1],[x+8,y+17,-.35]]){c.save();c.translate(q[0],q[1]);c.rotate(q[2]);c.fillStyle='#1d1f29';c.beginPath();c.roundRect(-9,-3,18,6,3);c.fill();c.strokeStyle='rgba(255,180,90,.6)';c.lineWidth=.8;c.stroke();c.restore()}
}

function chest(c,x,y){
  c.save();c.translate(x,y);c.rotate(-.25);
  c.save();c.globalCompositeOperation='lighter';const g=c.createRadialGradient(0,0,0,0,0,26);g.addColorStop(0,'rgba(170,120,255,.5)');g.addColorStop(1,'rgba(140,90,255,0)');c.fillStyle=g;c.beginPath();c.arc(0,0,26,0,TAU);c.fill();c.restore();
  c.fillStyle='rgba(3,5,12,.5)';c.fillRect(-10,-6,24,17);
  c.fillStyle='#1a2146';c.beginPath();c.roundRect(-12,-8.5,24,17,3);c.fill();c.fillStyle='#2a3470';c.beginPath();c.roundRect(-12,-8.5,24,7,3);c.fill();
  glow(c,GOLD,6,()=>{c.strokeStyle=GOLD;c.lineWidth=1.2;c.beginPath();c.roundRect(-12,-8.5,24,17,3);c.stroke();c.beginPath();c.moveTo(-6,-8.5);c.lineTo(-6,8.5);c.moveTo(6,-8.5);c.lineTo(6,8.5);c.stroke();c.fillStyle='#ffe08a';c.fillRect(-2,-1.5,4,5)});
  c.restore();
}

function buoy(c,x,y){
  for(const r of[15,23]){c.strokeStyle=`rgba(111,240,200,${r==15?.3:.14})`;c.lineWidth=1;c.beginPath();c.ellipse(x,y,r,r*.92,0,0,TAU);c.stroke()}
  c.save();c.globalCompositeOperation='lighter';const g=c.createRadialGradient(x,y,0,x,y,24);g.addColorStop(0,'rgba(111,240,200,.5)');g.addColorStop(1,'rgba(111,240,200,0)');c.fillStyle=g;c.beginPath();c.arc(x,y,24,0,TAU);c.fill();c.restore();
  c.fillStyle='#141a26';c.beginPath();c.arc(x,y,8.5,0,TAU);c.fill();glow(c,MINT,7,()=>{c.strokeStyle=MINT;c.lineWidth=1.4;c.beginPath();c.arc(x,y,8.5,0,TAU);c.stroke();c.fillStyle='#eafff7';c.beginPath();c.arc(x,y,2.6,0,TAU);c.fill()});
  c.strokeStyle='rgba(111,240,200,.7)';c.lineWidth=.9;for(let i=0;i<4;i++){const a=i/4*TAU+.78;c.beginPath();c.moveTo(x+Math.cos(a)*4.5,y+Math.sin(a)*4.5);c.lineTo(x+Math.cos(a)*8.5,y+Math.sin(a)*8.5);c.stroke()}
}

// o: {W,H,cam:[sx,sy],zoom,pierAng} — только неподвижная часть островка; фонари, луч, маяк, герой, буй и сундук
// рисуются отдельными картинками (см. make_haven.js) и оживают в игре (scripts/ui/haven_scene.gd).
function drawScene(cv,o,heroImg){
  const W=o.W,H=o.H,c=cv.getContext('2d');cv.width=W*2;cv.height=H*2;c.scale(2,2);
  drawSea(c,W,H,{sx:o.cam[0],sy:o.cam[1]});
  c.save();c.translate(o.cam[0],o.cam[1]);c.scale(o.zoom,o.zoom);
  // прибой
  for(const [k,w,a,wb,ph] of[[1.3,10,.05,5,1],[1.2,7,.09,4,2.2],[1.115,5,.16,3,.4],[1.06,3,.3,2,3]]){shorePath(c,k,wb,ph);c.strokeStyle=`rgba(90,210,255,${a})`;c.lineWidth=w;c.stroke()}
  glow(c,'#39c8ff',26,()=>{shorePath(c,1.0);c.fillStyle='#0d2a44';c.fill()});
  // суша
  shorePath(c);const gg=c.createRadialGradient(LH.x,LH.y,10,LH.x,LH.y,230);gg.addColorStop(0,'#5b5560');gg.addColorStop(.3,'#3d3c4b');gg.addColorStop(.7,'#2a2b3b');gg.addColorStop(1,'#1f2131');c.fillStyle=gg;c.fill();
  c.save();shorePath(c);c.clip();
  // мокрая кромка
  shorePath(c,.985);c.strokeStyle='rgba(8,14,28,.55)';c.lineWidth=12;c.stroke();shorePath(c,.93,2,1);c.strokeStyle='rgba(120,200,235,.10)';c.lineWidth=2;c.stroke();
  const r=rng(42);
  for(let i=0;i<170;i++){const a=r()*TAU,d=Math.sqrt(r())*.93,p=shoreP(a,d);c.fillStyle=`rgba(12,13,24,${.18+r()*.25})`;c.beginPath();c.ellipse(p[0],p[1],1+r()*2.6,.8+r()*1.8,r()*3,0,TAU);c.fill()}
  for(let i=0;i<9;i++){const a=r()*TAU,d=.25+r()*.6,p=shoreP(a,d);c.strokeStyle='rgba(10,11,20,.45)';c.lineWidth=1;c.beginPath();c.moveTo(p[0],p[1]);let x=p[0],y=p[1];for(let k=0;k<4;k++){x+=(r()-.5)*16;y+=(r()-.5)*16;c.lineTo(x,y)}c.stroke()}
  // тёплый круг света маяка
  c.globalCompositeOperation='lighter';let g=c.createRadialGradient(LH.x,LH.y,0,LH.x,LH.y,140);g.addColorStop(0,'rgba(255,205,130,.34)');g.addColorStop(.5,'rgba(255,180,100,.10)');g.addColorStop(1,'rgba(255,170,90,0)');c.fillStyle=g;c.beginPath();c.arc(LH.x,LH.y,140,0,TAU);c.fill();c.globalCompositeOperation='source-over';
  c.restore();
  glow(c,'#7fe9ff',9,()=>{shorePath(c);c.strokeStyle='#8fefff';c.lineWidth=1.6;c.stroke()});
  // трава
  for(let i=0;i<46;i++){const a=r()*TAU,d=.2+r()*.68,p=shoreP(a,d);if(Math.hypot(p[0]-LH.x,p[1]-LH.y)<42)continue;if(Math.abs(p[0]+78)<48&&Math.abs(p[1]-52)<44)continue;tuft(c,p[0],p[1],4+r()*3,'rgba(95,225,255,.8)')}
  // дорожки
  const pa=o.pierAng,pb=shoreP(pa,.9);
  tilesPath(c,[LH.x+Math.cos(Math.atan2(pb[1]-LH.y,pb[0]-LH.x))*36,LH.y+Math.sin(Math.atan2(pb[1]-LH.y,pb[0]-LH.x))*36],pb,Math.round(Math.hypot(pb[0]-LH.x,pb[1]-LH.y)/13)-2,5);
  tilesPath(c,[LH.x-26,LH.y+26],[-66,22],4,9);
  // камни
  for(const q of(o.rocks||[[-100,-84,17,3],[66,-108,14,8],[-126,2,13,11],[112,-36,12,14],[-30,-128,10,17],[30,128,13,21],[-112,96,10,25],[124,40,9,31]]))rock(c,...q);
  const pr=pier(c,pa,o.pierLen||78);
  house(c,-78,52);
  campfire(c,16,52);
  // герой
  const hx=-8,hy=48;c.fillStyle='rgba(3,5,12,.5)';c.beginPath();c.ellipse(hx+4,hy+5,10,6,.5,0,TAU);c.fill();
  c.save();c.globalCompositeOperation='lighter';g=c.createRadialGradient(hx+8,hy-6,0,hx+8,hy-6,30);g.addColorStop(0,'rgba(255,200,110,.4)');g.addColorStop(1,'rgba(255,180,90,0)');c.fillStyle=g;c.beginPath();c.arc(hx+8,hy-6,30,0,TAU);c.fill();c.restore();
  // светлячки
  for(let i=0;i<16;i++){const a=r()*TAU,d=.3+r()*.6,p=shoreP(a,d);glow(c,'#ffd27a',6,()=>{c.fillStyle=`rgba(255,225,150,${.5+r()*.5})`;c.beginPath();c.arc(p[0],p[1],.9+r()*.6,0,TAU);c.fill()})}
  c.restore();
  // виньетка вокруг островка
  const v=c.createRadialGradient(o.cam[0],o.cam[1],o.vin0,o.cam[0],o.cam[1],o.vin1);v.addColorStop(0,'rgba(2,4,10,0)');v.addColorStop(1,'rgba(2,4,10,.78)');c.fillStyle=v;c.fillRect(0,0,W,H);
  const w2s=(x,y)=>[o.cam[0]+x*o.zoom,o.cam[1]+y*o.zoom];
  return{c,w2s,pierEnd:w2s(...pr.end)};
}
