// Остальные мобы в стиле B («хищные»). Все смотрят вправо (+x). fn(t, atk): atk null — ходьба, 0..1 — атака.
Object.assign(MOB,{
 ember:{c:'#ff7a2a',d:'#1e0a04',v:'#4a1c08',e:'#ffe06a'},
 leech:{c:'#b9dc4a',d:'#0f1406',v:'#2c3a10',e:'#ff5a5a'},
 eel:{c:'#3fe08e',d:'#04140c',v:'#0f3a24',e:'#eaffb0'},
 seahorse:{c:'#ff9a3c',d:'#1a0c04',v:'#42210a',e:'#fff0b0'},
 angler:{c:'#9a6cff',d:'#0a0618',v:'#221848',e:'#e9fff6'},
 ghost:{c:'#6ff5cf',d:'#04140f',v:'#123c33',e:'#d8fff4'},
 puffer:{c:'#ffbf3a',d:'#1a1204',v:'#42300c',e:'#fff3c0'},
 narwhal:{c:'#a9d4f2',d:'#06101a',v:'#1a3048',e:'#ffffff'},
 shell:{c:'#e6c98c',d:'#161008',v:'#3a2c16',e:'#ffe6a0'},
 weed:{c:'#9fd23e',d:'#0b1204',v:'#24360c',e:'#ffdf5a'},
 wisp:{c:'#ffd95a',d:'#1a1404',v:'#4a3a0c',e:'#ffffff'},
 ink:{c:'#b48cff',d:'#14082a',v:'#2c1450',e:'#ffffff'},
});
const B='B';
const BA=k=>bodyAttr(k,MOB[k],B);
// змеиное тело по точкам: контур с сужением
function snakePath(pts,w){const L=[],R=[];for(let i=0;i<pts.length;i++){const p=pts[i],q=pts[Math.min(i+1,pts.length-1)],o=pts[Math.max(i-1,0)];let dx=q[0]-o[0],dy=q[1]-o[1];const l=Math.hypot(dx,dy)||1;dx/=l;dy/=l;L.push([p[0]-dy*w[i],p[1]+dx*w[i]]);R.push([p[0]+dy*w[i],p[1]-dx*w[i]]);}
 const all=L.concat(R.reverse());let d='M'+f(all[0][0])+' '+f(all[0][1]);for(let i=1;i<all.length;i++)d+=' L'+f(all[i][0])+' '+f(all[i][1]);return d+' Z';}
function line(pts){return 'M'+pts.map(p=>f(p[0])+' '+f(p[1])).join(' L');}
function teethRing(x,y,r,n,c,rot){let s='';for(let i=0;i<n;i++){const a=i/n*6.283+(rot||0);s+=`<path d="M${f(x+Math.cos(a-.18)*r)} ${f(y+Math.sin(a-.18)*r)} L${f(x+Math.cos(a)*r*.55)} ${f(y+Math.sin(a)*r*.55)} L${f(x+Math.cos(a+.18)*r)} ${f(y+Math.sin(a+.18)*r)}" fill="#fff6e0" stroke="${c}" stroke-width=".3"/>`;}return s;}
function speedLines(x,y,n,len,c,k,t){let s='';for(let i=0;i<n;i++){const yy=y+(i-(n-1)/2)*4,o=((t*60+i*13)%len);s+=`<path d="M${f(x-o)} ${f(yy)} L${f(x-o-len*.5)} ${f(yy)}" stroke="${c}" stroke-width=".8" opacity="${f(k*.7)}" stroke-linecap="round"/>`;}return s;}
const G=(s)=>`<g filter="url(#bloom)">${s}</g>`;

// ---------- ЛАВОВЫЙ КРАБ ----------
function emberTop(t,atk){const glow=.6+.4*Math.sin(t*5);return crabTop(t,B,1,atk,'ember',(m,t,W,S)=>
 `<path d="M8 -3 L3 -1 L-2 -5 L-7 -3 M3 -1 L1 4 L-4 6 M-2 -5 L-4 -10 M1 4 L5 9" stroke="#ffe06a" stroke-width="${f(1+S)}" fill="none" opacity="${f(glow)}" stroke-linejoin="round"/>
  <circle cx="-5" cy="-1" r="${f(2+2*S)}" fill="#ff7a2a" opacity=".6" filter="url(#eg)"/>
  <path d="M-11 -6 l-3 -2 l1 3 M-12 4 l-3 2 l1 -3" stroke="#ff7a2a" stroke-width="1" fill="#2a0e04"/>`);}

// ---------- ПИЯВКА ----------
function leechTop(t,atk){const k='leech',m=MOB[k],{W,S}=AC(atk);let s=shadow(10,6,-6,4);
 const lunge=6*S-3*W,segs=[];for(let i=0;i<6;i++)segs.push([7+lunge*(1-i/6)-i*4.2*(1-.15*W),Math.sin(t*9-i*.9)*2.6*(i/5+.25)]);
 let b='';for(let i=5;i>=0;i--){const [x,y]=segs[i],r=4.6-i*.45;b+=`<ellipse cx="${f(x)}" cy="${f(y)}" rx="${f(r*.85)}" ry="${f(r)}" ${BA(k)}/><path d="M${f(x-r*.3)} ${f(y-r*.8)} Q${f(x+r*.25)} ${f(y)} ${f(x-r*.3)} ${f(y+r*.8)}" stroke="${m.c}" stroke-width=".5" fill="none" opacity=".6"/>`;if(i%2==0)b+=`<circle cx="${f(x-1)}" cy="${f(y)}" r=".7" fill="${m.c}" opacity="${f(.5+.5*Math.sin(t*6+i))}"/>`;}
 const [hx,hy]=segs[0],mo=1.6+2.6*Math.max(W,S);
 b+=`<circle cx="${f(hx+4)}" cy="${f(hy)}" r="${f(3.4+W)}" ${BA(k)}/><circle cx="${f(hx+4.6)}" cy="${f(hy)}" r="${f(mo)}" fill="#2a0408" stroke="#ff5a5a" stroke-width=".6"/>${teethRing(hx+4.6,hy,mo,8,'#ff5a5a',t)}`;
 b+=eye(hx+1.5,hy-3,m,B,.7,-20)+eye(hx+1.5,hy+3,m,B,.7,20);
 return s+G(b);}

// ---------- УГОРЬ ----------
function eelTop(t,atk){const k='eel',m=MOB[k],{W,S}=AC(atk);let s=shadow(20,8,-10,5);
 const n=10,pts=[],w=[];for(let i=0;i<n;i++){pts.push([17-i*4.6,Math.sin(t*6-i*.75)*(1+4*(i/n))*(1-.6*W)]);w.push(4.6*(1-i/(n+2))+.4);}
 let b=`<path d="${snakePath(pts,w)}" ${BA(k)} stroke-linejoin="round"/>`;
 b+=`<path d="${line(pts.slice(1,n-1).map(p=>[p[0],p[1]-0]))}" stroke="${m.c}" stroke-width=".6" fill="none" opacity=".5"/>`;
 for(let i=1;i<n-1;i++){const on=.3+.7*Math.max(0,Math.sin(t*12-i*1.1))+S;b+=`<rect x="${f(pts[i][0]-1.2)}" y="${f(pts[i][1]-.6)}" width="2.4" height="1.2" rx=".5" fill="#eaffb0" opacity="${f(Math.min(1,on))}"/>`;}
 // плавник-гребень
 b+=`<path d="${line(pts.slice(2,n).map((p,i)=>[p[0],p[1]-w[i+2]-(i%2?1.6:.4)]))}" stroke="${m.c}" stroke-width=".7" fill="none"/>`;
 const [hx,hy]=pts[0],jaw=1+3*Math.max(W,S);
 b+=`<path d="M${f(hx-2)} ${f(hy-4)} L${f(hx+5)} ${f(hy-jaw*.6)} M${f(hx-2)} ${f(hy+4)} L${f(hx+5)} ${f(hy+jaw*.6)}" stroke="${m.c}" stroke-width="1" fill="none"/>`;
 b+=eye(hx+.5,hy-2.6,m,B,.9,-15)+eye(hx+.5,hy+2.6,m,B,.9,15);
 if(W>.1||S>.05){const kk=Math.max(W*.6,S);for(let i=0;i<n;i+=2)b+=sparks(pts[i][0],pts[i][1],7,3,t+i,'#eaffb0',kk);}
 return s+G(b);}

// ---------- МОРСКОЙ КОНЁК (в игре стоит вертикально, вид сбоку) ----------
function seahorseTop(t,atk){const k='seahorse',m=MOB[k],{W,S}=AC(atk);let s=shadow(10,6,-3,16);
 const bob=Math.sin(t*2.5)*1.2,fl=Math.sin(t*24);
 const sp=[[3,-13],[0,-8],[2.5,-2],[3,4],[0,9]];for(let i=0;i<=12;i++){const a=i/12*Math.PI*1.8,r=5-i*.3;sp.push([2+Math.cos(3.6-a)*r,14+Math.sin(3.6-a)*r]);}
 for(const q of sp)q[1]+=bob;
 const w=sp.map((_,i)=>i<5?[4.2,4.6,5.6,5,3.6][i]:Math.max(.5,3.2-(i-5)*.25));
 let b=`<path d="M-3 -2 Q${f(-9+fl*1.2)} 0 -3 5 Z" fill="${m.d}" stroke="${m.c}" stroke-width=".8"/>`;
 b+=`<path d="${snakePath(sp,w)}" ${BA(k)} stroke-linejoin="round"/>`;
 for(let i=1;i<5;i++)b+=`<path d="M${f(sp[i][0]-w[i]+1)} ${f(sp[i][1])} L${f(sp[i][0]+w[i]-1)} ${f(sp[i][1]+.6)}" stroke="${m.c}" stroke-width=".5" opacity=".6"/>`;
 let cr='';for(let i=0;i<9;i++){const q=sp[i],ww=w[i];cr+=`M${f(q[0]-ww+.3)} ${f(q[1]-1)} l-2.2 .8 l2.2 1.2 `;}
 b+=`<path d="${cr}" stroke="${m.c}" stroke-width=".7" fill="none" stroke-linejoin="round"/>`;
 b+=`<ellipse cx="3" cy="${f(-14+bob)}" rx="4.6" ry="3.8" ${BA(k)}/><path d="M6 ${f(-15.2+bob)} L${f(14+2*S)} ${f(-14.4+bob)} L${f(14+2*S)} ${f(-12.6+bob)} L6 ${f(-12.4+bob)} Z" ${BA(k)}/>`;
 b+=`<path d="M1 ${f(-17.5+bob)} l-1 -3 l2.2 1.4 l.6 -2.6 l1.4 2.8" stroke="${m.c}" stroke-width=".8" fill="none" stroke-linejoin="round"/>`;
 b+=eye(4,-14.6+bob,m,B,1.1,0);
 if(W>.05)b+=`<circle cx="14" cy="${f(-13.5+bob)}" r="${f(1+2.4*W)}" fill="#fff0b0" opacity="${f(W)}" filter="url(#eg)"/>`;
 let out=`<g transform="rotate(${f(-8*W+22*S)}) translate(${f(-2*W+6*S)},0)">${b}</g>`;
 if(S>.05)out=speedLines(-8,-4,5,18,m.c,S,t)+out;
 return s+G(out);}

// ---------- УДИЛЬЩИК ----------
function anglerTop(t,atk){const k='angler',m=MOB[k],{W,S}=AC(atk);let s=shadow(17,15,-5,5);
 const gape=.25+.75*Math.max(W,S*.8),fin=Math.sin(t*6);
 let b=`<path d="M-15 0 L-24 ${f(-7+fin)} L-21 0 L-24 ${f(7+fin)} Z" ${BA(k)} stroke-linejoin="round"/>`;
 b+=`<path d="M-3 -12 Q-6 ${f(-18-fin*2)} -11 -14 Z M-3 12 Q-6 ${f(18+fin*2)} -11 14 Z" ${BA(k)}/>`;
 b+=`<ellipse cx="-2" cy="0" rx="15" ry="${f(13.5+gape)}" ${BA(k)}/>`;
 b+=`<path d="M-10 -8 Q-4 -11 3 -10 M-10 8 Q-4 11 3 10 M-12 0 L0 0" stroke="${m.c}" stroke-width=".6" fill="none" opacity=".6"/>`;
 for(let i=0;i<5;i++)b+=`<circle cx="${f(-8+i*2.6)}" cy="${f((i%2?-1:1)*5)}" r=".6" fill="${m.c}" opacity=".7"/>`;
 // пасть с клыками
 const jw=4+7*gape;b+=`<path d="M10 ${f(-10-gape*2)} Q${f(14+jw)} 0 10 ${f(10+gape*2)} Q${f(8+jw*.3)} 0 10 ${f(-10-gape*2)} Z" fill="#05020c" stroke="${m.c}" stroke-width="1"/>`;
 for(let i=0;i<7;i++){const yy=-8.5+i*2.85,xx=10+Math.cos((yy/10)*1.4)*jw*.55;b+=`<path d="M${f(xx)} ${f(yy-1)} L${f(xx-2.6-gape*1.5)} ${f(yy)} L${f(xx)} ${f(yy+1)}" fill="#f4f0ff" stroke="${m.c}" stroke-width=".25"/>`;}
 b+=eye(4,-8,m,B,1.1,-25)+eye(4,8,m,B,1.1,25);
 // удочка с огоньком
 const lx=22+3*Math.sin(t*2)+6*S,ly=2*Math.sin(t*1.6),fl2=.75+.25*Math.sin(t*9)+.6*W;
 b+=`<path d="M2 0 Q12 ${f(-12+ly)} ${f(lx)} ${f(ly)}" stroke="${m.c}" stroke-width=".9" fill="none"/><circle cx="${f(lx)}" cy="${f(ly)}" r="${f(7*fl2)}" fill="url(#glowR)" opacity="${f(.5*fl2)}"/><circle cx="${f(lx)}" cy="${f(ly)}" r="2" fill="#d6fff2"/><circle cx="${f(lx)}" cy="${f(ly)}" r="1" fill="#fff"/>`;
 return s+G(`<g transform="translate(${f(-3*W+6*S)},0)">${b}</g>`);}

// ---------- ПРИЗРАК МОРЯКА ----------
function ghostTop(t,atk){const k='ghost',m=MOB[k],{W,S}=AC(atk);let s=shadow(14,12,-6,6);
 // рваный плащ развевается назад
 const q=i=>Math.sin(t*4+i*1.9)*2;
 const cl=`M5 -10 C-5 -13 -14 -11 -21 ${f(-8+q(0))} L${f(-27+q(1))} ${f(-5+q(1))} L-21 ${f(-2.5+q(2))} L${f(-30+q(3))} ${f(1+q(3))} L-21 ${f(3+q(4))} L${f(-26+q(5))} ${f(7+q(5))} L-20 ${f(8+q(6))} C-13 11 -5 13 5 10 Q11 0 5 -10 Z`;
 let b=`<path d="${cl}" fill="url(#ghostV)" fill-opacity=".8" stroke="${m.c}" stroke-width="1.3" stroke-linejoin="round"/>`;
 b+=`<path d="M0 -6 L-14 -8 M0 0 L-17 0 M0 6 L-14 8" stroke="${m.c}" stroke-width=".5" opacity=".5"/>`;
 // цепь
 for(let i=0;i<6;i++){const x=-6-i*3.6,y=10+i*1.2+Math.sin(t*3+i)*1.2;b+=`<ellipse cx="${f(x)}" cy="${f(y)}" rx="1.6" ry="1" fill="none" stroke="#9fb8c0" stroke-width=".6" transform="rotate(${i%2?60:0} ${f(x)} ${f(y)})"/>`;}
 // руки тянутся
 const reach=4*Math.sin(t*2)+10*S-3*W;
 for(const sg of [-1,1]){b+=limb(`M3 ${sg*7} Q${f(9+reach*.5)} ${sg*10} ${f(13+reach)} ${f(sg*(7-2*S))}`,m,B,1.4);
  b+=`<path d="M${f(13+reach)} ${f(sg*(7-2*S))} l2.6 ${-sg*1.3} M${f(13+reach)} ${f(sg*(7-2*S))} l2.8 ${sg*.4} M${f(13+reach)} ${f(sg*(7-2*S))} l2 ${sg*2}" stroke="${m.c}" stroke-width=".7"/>`;}
 // капюшон
 b+=`<ellipse cx="4" cy="0" rx="7" ry="7.5" ${BA(k)}/><path d="M9 -5 Q12 0 9 5" fill="#020806" stroke="${m.c}" stroke-width=".6"/>`;
 b+=eye(8,-2.4,m,B,1,-10)+eye(8,2.4,m,B,1,10);
 if(S>.05)for(let i=1;i<=3;i++){const r=6+i*6*S;b+=`<path d="M${f(10+r*.3)} ${f(-r*.8)} Q${f(10+r)} 0 ${f(10+r*.3)} ${f(r*.8)}" stroke="${m.c}" stroke-width="${f(1.2*S)}" fill="none" opacity="${f(S*(1-i*.2))}"/>`;}
 return s+G(`<g opacity="${f(.85+.1*Math.sin(t*5))}">${b}</g>`);}

// ---------- РЫБА-ЁЖ ----------
function pufferTop(t,atk){const k='puffer',m=MOB[k],{W,S}=AC(atk);const inf=Math.max(W,S);const r=11+5*inf;let s=shadow(r+3,r+2,-5,5);
 const fin=Math.sin(t*10);
 let b=`<path d="M${f(-r+1)} 0 L${f(-r-7)} ${f(-5+fin)} L${f(-r-5)} 0 L${f(-r-7)} ${f(5+fin)} Z" ${BA(k)} stroke-linejoin="round"/>`;
 b+=`<path d="M2 ${f(-r+1)} Q-1 ${f(-r-5-fin*2)} -4 ${f(-r+.5)} Z M2 ${f(r-1)} Q-1 ${f(r+5+fin*2)} -4 ${f(r-.5)} Z" ${BA(k)}/>`;
 let sp='';const n=16;for(let i=0;i<n;i++){const a=i/n*6.283+.1,L=2.4+5*inf;sp+=`<path d="M${f(Math.cos(a-.12)*r*.96)} ${f(Math.sin(a-.12)*r*.96)} L${f(Math.cos(a)*(r+L))} ${f(Math.sin(a)*(r+L))} L${f(Math.cos(a+.12)*r*.96)} ${f(Math.sin(a+.12)*r*.96)}" fill="${m.d}" stroke="${m.c}" stroke-width=".7" stroke-linejoin="round"/>`;}
 b+=sp+`<circle r="${f(r)}" ${BA(k)}/>`;
 for(let i=0;i<7;i++){const a=i*.9+.4,rr=r*.55;b+=`<circle cx="${f(Math.cos(a)*rr-2)}" cy="${f(Math.sin(a)*rr)}" r=".8" fill="${m.c}" opacity=".75"/>`;}
 b+=`<path d="M${f(r*.2)} ${f(-r*.75)} Q${f(-r*.5)} 0 ${f(r*.2)} ${f(r*.75)}" stroke="${m.c}" stroke-width=".5" fill="none" opacity=".5"/>`;
 b+=eye(r*.55,-r*.45,m,B,1.3,-20)+eye(r*.55,r*.45,m,B,1.3,20)+`<ellipse cx="${f(r-.5)}" cy="0" rx="1" ry="${f(1.6+inf)}" fill="#2a1004" stroke="${m.c}" stroke-width=".5"/>`;
 return s+G(b);}

// ---------- НАРВАЛ ----------
function narwhalTop(t,atk){const k='narwhal',m=MOB[k],{W,S}=AC(atk);let s=shadow(26,11,-8,6);
 const fl=Math.sin(t*4),st=1+.15*S;
 let b=`<g transform="scale(${f(st)},${f(1-.12*S)})">`;
 b+=`<path d="M-20 0 Q-25 ${f(-2+fl*2)} -31 ${f(-9+fl*2)} Q-27 ${f(fl*2)} -31 ${f(9+fl*2)} Q-25 ${f(2+fl*2)} -20 0 Z" ${BA(k)} stroke-linejoin="round"/>`;
 b+=`<path d="M2 -8 Q-2 ${f(-15-fl)} -7 -14 Q-5 -10 -4 -8 Z M2 8 Q-2 ${f(15+fl)} -7 14 Q-5 10 -4 8 Z" ${BA(k)}/>`;
 b+=`<path d="M14 0 Q13 -9 0 -9.5 Q-14 -9 -21 0 Q-14 9 0 9.5 Q13 9 14 0 Z" ${BA(k)}/>`;
 for(let i=0;i<8;i++)b+=`<circle cx="${f(-14+i*3.4)}" cy="${f(((i*7)%5-2)*1.4)}" r="${f(.6+(i%3)*.25)}" fill="${m.c}" opacity=".55"/>`;
 b+=`<path d="M10 -5 Q0 -7 -14 -3 M10 5 Q0 7 -14 3" stroke="${m.c}" stroke-width=".5" fill="none" opacity=".5"/>`;
 b+=eye(8,-6,m,B,1,-10)+eye(8,6,m,B,1,10);
 // спиральный бивень
 const tl=26,tg=W>.05?`<path d="M14 0 L${14+tl} 0" stroke="#fff" stroke-width="${f(2+3*W)}" opacity="${f(.5*W)}" filter="url(#eg)"/>`:'';
 let tz='';for(let i=0;i<9;i++){const x=15+i*2.8;tz+=`M${f(x)} ${f(-1.5+i*.12)} L${f(x+1.6)} ${f(1.5-i*.12)} `;}
 b+=tg+`<path d="M13.5 -1.8 L${14+tl} 0 L13.5 1.8 Z" fill="#e8f4ff" stroke="${m.c}" stroke-width=".7" stroke-linejoin="round"/><path d="${tz}" stroke="${m.c}" stroke-width=".5" fill="none"/>`;
 b+='</g>';
 if(S>.05)b=speedLines(-26,0,5,26,m.c,S,t)+b;
 return s+G(`<g transform="translate(${f(-4*W+6*S)},0)">${b}</g>`);}

// ---------- РАКОВИНА (рак-отшельник в шипастой раковине) ----------
function shellTop(t,atk){const k='shell',m=MOB[k],{W,S}=AC(atk);let s=shadow(24,22,-6,6);
 const st=Math.sin(t*5);
 let b='';
 // ножки по бокам
 for(const sg of [-1,1])for(let i=0;i<3;i++){const o=Math.sin(t*8+i*2+(sg>0?3:0))*1.6;b+=limb(`M${f(6-i*5)} ${sg*16} L${f(8-i*5+o)} ${sg*23} L${f(5-i*5+o*1.3)} ${sg*27}`,m,B,1.7);}
 // спиральная раковина
 let sp='';const N=60;for(let i=0;i<=N;i++){const a=i/N*Math.PI*4.4,r=2+i*.36;sp+=(i?'L':'M')+f(-4+Math.cos(a)*r)+' '+f(Math.sin(a)*r);}
 b+=`<path d="M-26 0 Q-24 -20 -4 -22 Q16 -21 18 -6 L18 6 Q16 21 -4 22 Q-24 20 -26 0 Z" ${BA(k)} stroke-linejoin="round"/>`;
 b+=`<path d="${sp}" stroke="${m.c}" stroke-width=".9" fill="none" opacity=".85"/>`;
 let spk='';for(let i=0;i<9;i++){const a=-2.3+i*.575,x=-4+Math.cos(a)*21,y=Math.sin(a)*21;spk+=`<path d="M${f(x-Math.sin(a)*2)} ${f(y+Math.cos(a)*2)} L${f(x+Math.cos(a)*(5+2*W))} ${f(y+Math.sin(a)*(5+2*W))} L${f(x+Math.sin(a)*2)} ${f(y-Math.cos(a)*2)}" fill="${m.d}" stroke="${m.c}" stroke-width=".8" stroke-linejoin="round"/>`;}
 b=spk+b;
 b+=`<circle cx="-4" cy="0" r="${f(2+1.5*W)}" fill="#ffe6a0" opacity="${f(.5+.5*W)}" filter="url(#eg)"/>`;
 // житель выглядывает: клешни и глаза
 const jab=-2*W+10*S;
 b+=`<path d="M17 -9 Q22 0 17 9 Z" fill="#050302" stroke="${m.c}" stroke-width=".8"/>`;
 for(const sg of [-1,1]){const cx=22+jab,cy=sg*(6-2*S);b+=limb(`M16 ${sg*5} L${f(cx)} ${f(cy)}`,m,B,2);b+=`<g transform="translate(${f(cx)},${f(cy)}) rotate(${sg*-15})"><path d="M0 -2 Q5 -4 7 -.5 Q4 -.5 0 .5 Z M0 2 Q4 3.5 6 .8 Q3 .5 0 -.2 Z" ${BA(k)}/></g>`;}
 b+=limb('M18 -2.5 L22 -3.5',m,B,.8)+limb('M18 2.5 L22 3.5',m,B,.8)+eye(22.5,-3.8,m,B,1,-10)+eye(22.5,3.8,m,B,1,10);
 return s+G(b);}

// ---------- САРГАССОВЫЙ КОМ ----------
function weedTop(t,atk){const k='weed',m=MOB[k],{W,S}=AC(atk);let s=shadow(22,22,-6,6);
 const lash=Math.max(W*.4,S);let b='';
 const N=11;for(let i=0;i<N;i++){const a=i/N*6.283,L=17+((i*5)%4)*2+12*lash*((i%3==0)?1:.3),w=Math.sin(t*3+i*1.7)*3;
  const x1=Math.cos(a)*10,y1=Math.sin(a)*10,x2=Math.cos(a)*L,y2=Math.sin(a)*L,mx=Math.cos(a+.5)*L*.7+w,my=Math.sin(a+.5)*L*.7-w;
  b+=limb(`M${f(x1)} ${f(y1)} Q${f(mx)} ${f(my)} ${f(x2)} ${f(y2)}`,m,B,1.3);
  b+=`<ellipse cx="${f((mx+x2)/2)}" cy="${f((my+y2)/2)}" rx="2.4" ry="1" transform="rotate(${f(a*57+40)} ${f((mx+x2)/2)} ${f((my+y2)/2)})" fill="${m.d}" stroke="${m.c}" stroke-width=".6"/>`;
  if(i%3==1)b+=`<circle cx="${f(x2)}" cy="${f(y2)}" r="1.1" fill="#ffdf5a" opacity=".8"/>`;}
 b+=`<circle r="${f(14+W)}" ${BA(k)}/>`;
 for(let i=0;i<9;i++){const a=i*1.7,r=4+(i%3)*3;b+=`<path d="M${f(Math.cos(a)*r)} ${f(Math.sin(a)*r)} q2 -3 4 -1 q2 2 4 -1" stroke="${m.c}" stroke-width=".6" fill="none" opacity=".55" transform="rotate(${i*40} ${f(Math.cos(a)*r)} ${f(Math.sin(a)*r)})"/>`;}
 // пиявки внутри
 for(let i=0;i<3;i++){const a=i*2.09+t*.6;b+=`<path d="M${f(Math.cos(a)*7)} ${f(Math.sin(a)*7)} q2 ${f(Math.sin(t*6+i)*2)} 4 0" stroke="#b9dc4a" stroke-width="1.4" stroke-linecap="round" fill="none" opacity=".8"/>`;}
 b+=eye(4,-3.5,m,B,1.2,-10)+eye(4,3.5,m,B,1.2,10)+eye(-3,0,m,B,.9,90);
 return s+G(b);}

// ---------- ШТОРМОВОЙ ОГОНЁК ----------
function wispTop(t,atk){const k='wisp',m=MOB[k],{W,S}=AC(atk);const fl=1+.6*Math.max(W*.6,S);let b='';
 for(let j=0;j<3;j++){const L=(20-j*5)*fl,wd=(8-j*2)*fl,q=i=>Math.sin(t*11+i*2.1+j)*2.2;
  const d=`M6 ${f(-wd)} C${f(-4)} ${f(-wd*1.2)} ${f(-L*.5)} ${f(-wd*.9+q(1))} ${f(-L*.8)} ${f(-wd*1.1+q(2))} C${f(-L*.55)} ${f(-wd*.4)} ${f(-L*.7)} ${f(-wd*.3+q(3))} ${f(-L)} ${f(q(4))} C${f(-L*.7)} ${f(wd*.3+q(5))} ${f(-L*.55)} ${f(wd*.4)} ${f(-L*.8)} ${f(wd*1.1+q(6))} C${f(-L*.5)} ${f(wd*.9+q(7))} -4 ${f(wd*1.2)} 6 ${f(wd)} A${f(wd)} ${f(wd)} 0 0 0 6 ${f(-wd)} Z`;
  b+=`<path d="${d}" fill="${['#2a1e04','#7a4a08','#ffb13a'][j]}" fill-opacity="${[.92,.8,.75][j]}" stroke="${j?'#ffe8a0':m.c}" stroke-width="${j?.5:1.3}" stroke-linejoin="round"/>`;}
 b+=`<circle cx="3" cy="0" r="${f(6*fl)}" fill="url(#glowR)" opacity=".5"/><circle cx="3" cy="0" r="5" fill="#fff8d8" stroke="${m.c}" stroke-width="1"/>`;
 b+=`<ellipse cx="4" cy="0" rx="1" ry="${f(3.2-1.8*Math.max(W,0))}" fill="#2a1a04"/>`;
 // молнии вокруг
 for(let i=0;i<3;i++){const a=t*4+i*2.09,r=13*fl;let d=`M${f(Math.cos(a)*r)} ${f(Math.sin(a)*r)}`;for(let j=1;j<4;j++){const aa=a+j*.28,rr=r+((j+i+Math.floor(t*15))%2?2.5:-2.5);d+=` L${f(Math.cos(aa)*rr)} ${f(Math.sin(aa)*rr)}`;}b+=`<path d="${d}" stroke="#fff" stroke-width=".8" fill="none" opacity=".85"/>`;}
 if(S>.05)b+=sparks(3,0,16,8,t,m.c,S);
 return G(b);}

// ---------- ЧЕРНИЛЬНАЯ КЛЯКСА (снаряд) ----------
function inkTop(t){const m=MOB.ink;const w=Math.sin(t*10);return G(`<path d="M-4 0 L-14 ${f(-2+w)} L-11 0 L-14 ${f(2-w)} Z" fill="${m.c}" opacity=".5"/><ellipse rx="${f(5+w*.4)}" ry="${f(4.6-w*.4)}" fill="url(#inkV)" stroke="${m.c}" stroke-width="1.2"/><circle cx="1.5" cy="-1.3" r="1.1" fill="#efe4ff"/><circle cx="-1" cy="1.5" r=".6" fill="${m.c}"/>`);}

const RIG2={
 crab:(t,a)=>crabTop(t,B,1,a),squid:(t,a)=>squidTop(t,B,a),jelly:(t,a)=>jellyTop(t,B,a),
 ember:emberTop,leech:leechTop,eel:eelTop,seahorse:seahorseTop,angler:anglerTop,ghost:ghostTop,
 puffer:pufferTop,narwhal:narwhalTop,shell:shellTop,weed:weedTop,wisp:wispTop,ink:inkTop};
const NAME={crab:'Краб',squid:'Кальмар',jelly:'Медуза',ember:'Лавовый краб',leech:'Пиявка',eel:'Угорь',seahorse:'Морской конёк',angler:'Удильщик',ghost:'Призрак моряка',puffer:'Рыба-ёж',narwhal:'Нарвал',shell:'Раковина',weed:'Саргассовый ком',wisp:'Штормовой огонёк',ink:'Клякса (снаряд)'};
const ATKN={crab:'клешни',squid:'плевок чернил',jelly:'разряд',ember:'клешни + жар',leech:'присоска',eel:'электроудар',seahorse:'рывок',angler:'пасть',ghost:'вой',puffer:'раздувается',narwhal:'таран',shell:'клешни',weed:'хлещет',wisp:'вспышка',ink:'летит'};
