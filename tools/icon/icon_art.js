// Иконка приложения «Маяк в щупальцах»: крупный маяк, толстый контур, тёмно-фиолетовый фон, неоновые акценты.
// Рисуется на canvas 1024x1024 (видимая часть значка), фон и волны продолжаются на E пикселей за край
// для адаптивного значка Android. Собирает tools/icon/make_icon.js.
const E=300;
const INK='#170b3d', PINK='#dd2f75', PINKD='#cf1f6c', WHITE='#d5cdf0', WSH='#cdc3f3', GOLD='#ffc93c', CY='#3fe3ff';
function rnd(seed){let s=seed;return()=>{s=(s*16807)%2147483647;return (s-1)/2147483646;};}
function bloom(c,x,y,r,col,a=1){ c.save(); c.globalCompositeOperation='lighter'; let g=c.createRadialGradient(x,y,0,x,y,r); g.addColorStop(0,col); g.addColorStop(1,'rgba(0,0,0,0)'); c.globalAlpha=a; c.fillStyle=g; c.fillRect(x-r,y-r,2*r,2*r); c.restore(); }
function shape(c,path,fill,lw=16,stroke=INK){ c.beginPath(); path(c); c.fillStyle=fill; c.fill(); if(lw){ c.lineJoin='round'; c.lineCap='round'; c.lineWidth=lw; c.strokeStyle=stroke; c.stroke(); } }
function neon(c,path,col,w,bl,core='#fff'){ c.save(); c.globalCompositeOperation='lighter'; c.lineJoin='round'; c.lineCap='round'; c.strokeStyle=col; c.filter=`blur(${bl}px)`; c.lineWidth=w*2.4; c.beginPath(); path(c); c.stroke(); c.filter=`blur(${bl/3}px)`; c.lineWidth=w*1.3; c.beginPath(); path(c); c.stroke(); c.filter='none'; c.restore(); c.save(); c.lineJoin='round'; c.lineCap='round'; c.strokeStyle=col; c.lineWidth=w; c.beginPath(); path(c); c.stroke(); c.strokeStyle=core; c.globalAlpha=0.85; c.lineWidth=w*0.4; c.beginPath(); path(c); c.stroke(); c.restore(); }
const NEON=1;
function clipTo(c,path,fn){ c.save(); c.beginPath(); path(c); c.clip(); fn(); c.restore(); }
function stars(c,S,seed,n,maxY){ const R=rnd(seed); c.fillStyle='#fff'; for(let i=0;i<n;i++){ c.globalAlpha=0.3+R()*0.6; const r=2+R()*4; c.beginPath(); c.arc(R()*S,R()*maxY,r,0,7); c.fill(); } c.globalAlpha=1; }
// Маяк: начало координат — центр галереи (балкона). Башня уходит вниз на L, фонарь вверх.
function lighthouse(c,o={}){ const L=o.L||700, wt=115, wb=wt+L*0.105, lw=o.lw||16;
  const body=c=>{ c.moveTo(-wt,0); c.lineTo(wt,0); c.lineTo(wb,L); c.lineTo(-wb,L); c.closePath(); };
  shape(c,body,WHITE,0);
  clipTo(c,body,()=>{ c.fillStyle=PINK; for(const [y,h] of (o.bands||[[90,130],[350,130],[610,130]])) c.fillRect(-wb,y,2*wb,h);
    c.fillStyle='rgba(60,30,140,0.26)'; c.beginPath(); c.moveTo(wt*0.3,0); c.lineTo(wb,0); c.lineTo(wb,L); c.lineTo(wb*0.3,L); c.closePath(); c.fill();
    c.fillStyle='rgba(255,255,255,0.5)'; c.beginPath(); c.moveTo(-wt*0.72,0); c.lineTo(-wt*0.52,0); c.lineTo(-wb*0.52,L); c.lineTo(-wb*0.72,L); c.closePath(); c.fill();
    let g=c.createLinearGradient(0,0,0,110); g.addColorStop(0,'rgba(30,10,90,0.45)'); g.addColorStop(1,'rgba(30,10,90,0)'); c.fillStyle=g; c.fillRect(-wb,0,2*wb,110); });
  c.beginPath(); body(c); c.lineJoin='round'; c.lineWidth=lw; c.strokeStyle=INK; c.stroke();
  if(o.win!==false) for(const y of (o.wins||[270])){ shape(c,c=>c.roundRect(-30,y-44,60,88,30),'#ffe27a',lw*0.75); }
  // фонарь
  const lh=170, lx=92; 
  shape(c,c=>c.roundRect(-lx,-lh-30,2*lx,lh,14),'#ffe680',lw);
  clipTo(c,c=>c.roundRect(-lx,-lh-30,2*lx,lh,14),()=>{ let g=c.createRadialGradient(0,-lh/2-30,10,0,-lh/2-30,130); g.addColorStop(0,'#ffffff'); g.addColorStop(0.5,'#fff3a8'); g.addColorStop(1,'#ffb52e'); c.fillStyle=g; c.fillRect(-lx,-lh-30,2*lx,lh); });
  c.strokeStyle=INK; c.lineWidth=lw*0.7; for(const x of [-lx/3,lx/3]){ c.beginPath(); c.moveTo(x,-lh-30); c.lineTo(x,-30); c.stroke(); }
  // крыша
  const ry=-lh-30; const roof=c=>{ c.moveTo(-lx-34,ry); c.quadraticCurveTo(-lx,ry-120,0,ry-150); c.quadraticCurveTo(lx,ry-120,lx+34,ry); c.closePath(); };
  shape(c,roof,PINK,0); clipTo(c,roof,()=>{ c.fillStyle='rgba(90,10,80,0.3)'; c.fillRect(30,ry-160,200,170); c.fillStyle='rgba(255,255,255,0.4)'; c.beginPath(); c.ellipse(-52,ry-70,18,46,0.5,0,7); c.fill(); });
  c.beginPath(); roof(c); c.lineWidth=lw; c.strokeStyle=INK; c.lineJoin='round'; c.stroke();
  shape(c,c=>c.arc(0,ry-168,24,0,7),GOLD,lw*0.8);
  // галерея
  shape(c,c=>c.roundRect(-wt-52,-34,2*(wt+52),52,22),'#3a2a9a',lw);
  c.fillStyle='rgba(255,255,255,0.28)'; c.beginPath(); c.roundRect(-wt-36,-26,2*(wt+36),14,7); c.fill();
  if(NEON>=1){ neon(c,c=>{c.moveTo(-wt-34,-18);c.lineTo(wt+34,-18);},CY,7,12);
    for(const [y,h] of (o.bands||[])){ const hw=y=>wt+(wb-wt)*y/L; neon(c,c=>{c.moveTo(-hw(y)+16,y);c.lineTo(hw(y)-16,y);},'#ff7ab8',5,10); neon(c,c=>{c.moveTo(-hw(y+h)+16,y+h);c.lineTo(hw(y+h)-16,y+h);},'#ff7ab8',5,10); }
    neon(c,c=>{c.moveTo(-lx-22,ry);c.lineTo(lx+22,ry);},GOLD,6,10); }
  if(NEON>=2){ neon(c,c=>{c.moveTo(-wt,10);c.lineTo(-wb,L);},CY,6,12); neon(c,c=>{c.moveTo(wt,10);c.lineTo(wb,L);},CY,6,12);
    neon(c,c=>{ c.moveTo(-lx-34,ry-8); c.quadraticCurveTo(-lx,ry-120,0,ry-150); c.quadraticCurveTo(lx,ry-120,lx+34,ry-8); },'#ff7ab8',6,12); }
}
function lampLight(c,x,y,rot,o={}){ c.save(); c.translate(x,y); c.rotate(rot); c.globalAlpha=0.72;
  const cone=(dir,len,w1,a)=>{ let g=c.createLinearGradient(0,0,dir*len,0); g.addColorStop(0,'rgba(255,246,190,1)'); g.addColorStop(0.45,'rgba(255,226,120,0.85)'); g.addColorStop(1,'rgba(255,205,90,0.4)'); c.fillStyle=g; c.beginPath(); c.moveTo(0,-30); c.lineTo(dir*len,-w1-(o.up||70)); c.lineTo(dir*len,w1-(o.up||70)); c.lineTo(0,30); c.closePath(); c.fill(); };
  if(o.left!==false) cone(-1,o.len||900,o.w||170,o.a||0.75); if(o.right!==false) cone(1,o.len||900,o.w||170,o.a||0.75);
  c.restore(); bloom(c,x,y,o.r||330,'rgba(255,190,80,0.55)',0.62); }
function burst(c,x,y,n,r0,r1,a){ c.save(); c.translate(x,y); c.globalCompositeOperation='lighter'; for(let i=0;i<n;i++){ const t=i/n*6.283, w=6.283/n*0.5; let g=c.createRadialGradient(0,0,r0,0,0,r1); g.addColorStop(0,`rgba(255,235,170,${a})`); g.addColorStop(1,'rgba(255,235,170,0)'); c.fillStyle=g; c.beginPath(); c.moveTo(Math.cos(t-w/2)*r0,Math.sin(t-w/2)*r0); c.lineTo(Math.cos(t-w/2)*r1,Math.sin(t-w/2)*r1); c.lineTo(Math.cos(t+w/2)*r1,Math.sin(t+w/2)*r1); c.lineTo(Math.cos(t+w/2)*r0,Math.sin(t+w/2)*r0); c.fill(); } c.restore(); }
// Щупальце по кривой Безье с сужением
function tentacle(c,P,w0,w1,o={}){ const N=48, L=[],Rr=[],C=[]; for(let i=0;i<=N;i++){ const t=i/N, u=1-t;
    const x=u*u*u*P[0]+3*u*u*t*P[2]+3*u*t*t*P[4]+t*t*t*P[6], y=u*u*u*P[1]+3*u*u*t*P[3]+3*u*t*t*P[5]+t*t*t*P[7];
    const dx=3*u*u*(P[2]-P[0])+6*u*t*(P[4]-P[2])+3*t*t*(P[6]-P[4]), dy=3*u*u*(P[3]-P[1])+6*u*t*(P[5]-P[3])+3*t*t*(P[7]-P[5]); const d=Math.hypot(dx,dy)||1, w=w0+(w1-w0)*Math.pow(t,0.8);
    L.push([x-dy/d*w,y+dx/d*w]); Rr.push([x+dy/d*w,y-dx/d*w]); C.push([x,y,w,dx/d,dy/d]); }
  const path=c=>{ c.moveTo(...L[0]); for(const p of L) c.lineTo(...p); const e=C[N]; c.arc(e[0],e[1],e[2],Math.atan2(e[3],-e[4]),Math.atan2(-e[3],e[4]),true); for(let i=N;i>=0;i--) c.lineTo(...Rr[i]); c.closePath(); };
  let g=c.createLinearGradient(P[0],P[1],P[6],P[7]); g.addColorStop(0,o.c0||'#2a1470'); g.addColorStop(1,o.c1||'#7a3cf0'); shape(c,path,g,o.lw||16);
  const side=o.flip?L:Rr, sgn=o.flip?-1:1;
  clipTo(c,path,()=>{ c.strokeStyle='rgba(255,255,255,0.28)'; c.lineWidth=10; c.lineCap='round'; c.beginPath(); const oth=o.flip?Rr:L; for(let i=3;i<N-3;i++){ const q=C[i], p=oth[i]; const x=q[0]+(p[0]-q[0])*0.62, y=q[1]+(p[1]-q[1])*0.62; if(i==3) c.moveTo(x,y); else c.lineTo(x,y);} c.stroke(); });
  if(NEON>=1){ const oth=o.flip?Rr:L; const rim=c=>{ for(let i=2;i<N-1;i++){ const q=C[i], p=oth[i]; const x=q[0]+(p[0]-q[0])*0.62, y=q[1]+(p[1]-q[1])*0.62; if(i==2) c.moveTo(x,y); else c.lineTo(x,y);} }; clipTo(c,path,()=>neon(c,rim,NEON>=2?'#c58bff':'#b57bff',NEON>=2?8:6,12)); }
  if(NEON>=2){ neon(c,path,'#ff5aa8',5,12); }
  for(let i=5;i<N-2;i+=5){ const q=C[i], p=side[i]; const x=q[0]+(p[0]-q[0])*0.5, y=q[1]+(p[1]-q[1])*0.5, r=q[2]*0.3; if(NEON>=1) bloom(c,x,y,r*2.6,'rgba(255,80,160,0.7)'); c.fillStyle=o.sc||'#ff7ab8'; c.beginPath(); c.arc(x,y,r,0,7); c.fill(); c.fillStyle='rgba(120,10,80,0.5)'; c.beginPath(); c.arc(x,y,r*0.45,0,7); c.fill(); } }
function wavesFront(c,S,y,amp,len,ph,fill,line){ const p=(c,close)=>{ c.moveTo(-E-30,y); for(let x=-E-30;x<=S+E+30;x+=6) c.lineTo(x,y+Math.sin(x/len*6.283+ph)*amp); if(close){ c.lineTo(S+E+30,S+E+30); c.lineTo(-E-30,S+E+30); c.closePath(); } };
  c.beginPath(); p(c,true); c.fillStyle=fill; c.fill(); c.beginPath(); p(c,false); c.strokeStyle=INK; c.lineWidth=26; c.lineCap='round'; c.stroke(); if(NEON>=1) neon(c,c=>p(c,false),line,10,14); else { c.beginPath(); p(c,false); c.strokeStyle=line; c.lineWidth=12; c.stroke(); } }
function vivid(c,S,cx,cy,c0,c1,c2){ let g=c.createRadialGradient(cx,cy,0,cx,cy,S*0.95); g.addColorStop(0,c0); g.addColorStop(0.5,c1); g.addColorStop(1,c2); c.fillStyle=g; c.fillRect(-E,-E,S+2*E,S+2*E); }

const ART={
 // A. Маяк-герой: крупно, под наклоном, щупальца лезут снизу
 A(c,S){ vivid(c,S,470,300,'#33198a','#170b50','#05031c'); stars(c,S,4,26,600);
  const X=500,Y=470,rot=-0.14; 
  burst(c,X+16,Y-112,18,120,760,0.035); lampLight(c,X+16,Y-112,rot,{len:820,w:130,up:60,a:0.8});
  tentacle(c,[1090,1010, 900,560, 720,470, 800,300],95,26,{flip:true});
  c.save(); c.translate(X,Y); c.rotate(rot); lighthouse(c,{L:760,bands:[[110,150],[420,150]],wins:[330]}); c.restore();
  bloom(c,X+16,Y-112,210,'rgba(255,250,210,0.9)',0.62);
  tentacle(c,[-70,1000, 120,640, 330,720, 420,880],100,30,{});
  tentacle(c,[300,1100, 520,980, 700,940, 640,760],80,24,{flip:true});
  wavesFront(c,S,930,22,330,0.8,'#170d54',CY); },
};


// Одноцветный слой для «тематических значков» Android 13+: белый силуэт на прозрачном фоне,
// цвет подставляет система. Тот же сюжет, но без света и фона; рисунок вписан в круг в центральных 62%.
function monoIcon(c, S) {
	const W = '#fff';
	const cut = fn => { c.save(); c.globalCompositeOperation = 'destination-out'; fn(); c.restore(); };
	const k = S * 0.62 / 1024; c.save(); c.translate((S - 1024 * k) / 2, (S - 1024 * k) / 2); c.scale(k, k);
	c.beginPath(); c.arc(512, 512, 500, 0, 7); c.clip();
	const X = 500, Y = 470, rot = -0.14;
	const tube = (P, w0, w1) => { const N = 48, L = [], R = [];
		for (let i = 0; i <= N; i++) { const t = i / N, u = 1 - t;
			const x = u*u*u*P[0] + 3*u*u*t*P[2] + 3*u*t*t*P[4] + t*t*t*P[6], y = u*u*u*P[1] + 3*u*u*t*P[3] + 3*u*t*t*P[5] + t*t*t*P[7];
			const dx = 3*u*u*(P[2]-P[0]) + 6*u*t*(P[4]-P[2]) + 3*t*t*(P[6]-P[4]), dy = 3*u*u*(P[3]-P[1]) + 6*u*t*(P[5]-P[3]) + 3*t*t*(P[7]-P[5]);
			const d = Math.hypot(dx, dy) || 1, w = w0 + (w1 - w0) * Math.pow(t, 0.8);
			L.push([x - dy/d*w, y + dx/d*w, x, y, w]); R.push([x + dy/d*w, y - dx/d*w]); }
		c.beginPath(); c.moveTo(L[0][0], L[0][1]); for (const p of L) c.lineTo(p[0], p[1]);
		const e = L[N]; c.arc(e[2], e[3], e[4], 0, 7); for (let i = N; i >= 0; i--) c.lineTo(R[i][0], R[i][1]); c.closePath(); c.fillStyle = W; c.fill();
		cut(() => { for (let i = 6; i < N - 3; i += 6) { const p = L[i]; c.beginPath(); c.arc(p[2], p[3], p[4] * 0.32, 0, 7); c.fill(); } });
	};
	tube([1090,1010, 900,560, 720,470, 800,300], 95, 26);
	// маяк
	c.save(); c.translate(X, Y); c.rotate(rot);
	cut(() => { c.lineWidth = 36; c.lineJoin = 'round'; c.beginPath(); c.moveTo(-115,0); c.lineTo(115,0); c.lineTo(195,760); c.lineTo(-195,760); c.closePath(); c.stroke(); });
	c.fillStyle = W; c.beginPath(); c.moveTo(-115,0); c.lineTo(115,0); c.lineTo(195,760); c.lineTo(-195,760); c.closePath(); c.fill();
	cut(() => { for (const [y, h] of [[110,40],[220,40],[420,40],[530,40]]) { const hw = 115 + 80 * y / 760; c.fillRect(-hw - 10, y, 2 * hw + 20, h); }
		c.beginPath(); c.roundRect(-30, 286, 60, 88, 30); c.fill(); });
	c.beginPath(); c.roundRect(-167, -34, 334, 52, 22); c.fill();
	c.beginPath(); c.roundRect(-92, -200, 184, 170, 14); c.fill();
	cut(() => { c.fillRect(-92/3 - 6, -186, 12, 142); c.fillRect(92/3 - 6, -186, 12, 142); });
	c.beginPath(); c.moveTo(-126, -200); c.quadraticCurveTo(-92, -320, 0, -350); c.quadraticCurveTo(92, -320, 126, -200); c.closePath(); c.fill();
	c.beginPath(); c.arc(0, -368, 24, 0, 7); c.fill();
	c.restore();
	tube([-70,1000, 120,640, 330,720, 420,880], 100, 30);
	// волна
	c.lineWidth = 34; c.lineCap = 'round'; c.strokeStyle = W; c.beginPath();
	for (let x = -40; x <= 1064; x += 6) { const y = 930 + Math.sin(x / 330 * 6.283 + 0.8) * 22; x === -40 ? c.moveTo(x, y) : c.lineTo(x, y); } c.stroke();
	c.restore();
}
