// Боссы в стиле B, но «по-особенному»: крупнее, золотые акценты, двойной контур, много глаз,
// пульсирующее сердце-ядро и вращающийся знак-печать под ними. Смотрят вправо (+x).
// fn(t, W, S): W — замах, S — удар (0..1). Обёртка bossTop добавляет печать, тень, залп и удар.
Object.assign(MOB,{
 king:{c:'#ff4a3a',d:'#1e0806',v:'#521610',e:'#ffe08a'},
 octopus:{c:'#ff4f8f',d:'#1c0610',v:'#4c1430',e:'#ffe08a'},
 serpent:{c:'#36e0a6',d:'#041610',v:'#0f4232',e:'#ffe08a'},
 whale:{c:'#8fd2ff',d:'#06121e',v:'#1a3a58',e:'#ffffff'},
 kraken:{c:'#a066ff',d:'#0e0620',v:'#2c1858',e:'#ffe08a'},
 jqueen:{c:'#ff86c8',d:'#1c0818',v:'#4a1a44',e:'#ffffff'},
 ship:{c:'#66f5c9',d:'#04140f',v:'#123c33',e:'#d8fff4'},
 turtle:{c:'#ff8a2a',d:'#1e0c04',v:'#4e2208',e:'#ffe06a'},
 hydra:{c:'#b0e040',d:'#0e1404',v:'#2c3c0c',e:'#ffe08a'},
 levi:{c:'#6aa0ff',d:'#060c20',v:'#16285a',e:'#ffffff'},
});
const GOLD='#ffd76a';
const BB=k=>`fill="url(#${k}V)" stroke="${MOB[k].c}" stroke-width="2.2"`;
const BIN=(k,o)=>`stroke="${MOB[k].c}" stroke-width=".9" fill="none" opacity="${o||.6}"`;
function bossEye(x,y,r,ang,W){return `<g transform="translate(${f(x)},${f(y)}) rotate(${f(ang||0)})"><circle r="${f(r*2.4)}" fill="${GOLD}" opacity="${f(.35+.4*W)}" filter="url(#eg)"/><ellipse rx="${f(r*1.3)}" ry="${f(r*.9)}" fill="#fff4c8"/><ellipse rx="${f(r*.32)}" ry="${f(r*.85)}" fill="#1a0604"/></g>`;}
function core(x,y,r,c,t,W){const p=1+.15*Math.sin(t*4)+.5*W;return `<circle cx="${f(x)}" cy="${f(y)}" r="${f(r*2*p)}" fill="${c}" opacity="${f(.35+.4*W)}" filter="url(#eg)"/><circle cx="${f(x)}" cy="${f(y)}" r="${f(r)}" fill="#fff" stroke="${GOLD}" stroke-width="1"/>`;}
function sigil(R,c,t,k){let s=`<g opacity="${f(.35+.45*k)}" transform="rotate(${f(t*12)})"><circle r="${R}" fill="none" stroke="${c}" stroke-width="1.6"/><circle r="${R-7}" fill="none" stroke="${c}" stroke-width=".8" stroke-dasharray="6 4"/>`;
 for(let i=0;i<12;i++){const a=i*Math.PI/6;s+=`<path d="M${f(Math.cos(a)*(R-6))} ${f(Math.sin(a)*(R-6))} L${f(Math.cos(a+.13)*(R-1))} ${f(Math.sin(a+.13)*(R-1))} L${f(Math.cos(a+.26)*(R-6))} ${f(Math.sin(a+.26)*(R-6))}" stroke="${i%3?c:GOLD}" stroke-width="1.1" fill="none"/>`;}
 return s+'</g>';}
function tentacle(x0,y0,a,L,t,ph,w,k,suck){const pts=[],ws=[];for(let i=0;i<=12;i++){const u=i/12,aa=a+Math.sin(t*2.2+ph-u*3)*.5*u+u*u*.6*Math.sin(ph);pts.push([x0+Math.cos(aa)*L*u,y0+Math.sin(aa)*L*u]);ws.push(w*(1-u*.85));}
 for(let i=1;i<pts.length;i++){const aa=Math.atan2(pts[i][1]-pts[i-1][1],pts[i][0]-pts[i-1][0]);pts[i]=[pts[i-1][0]+Math.cos(aa)*L/12,pts[i-1][1]+Math.sin(aa)*L/12];}
 let s=`<path d="${snakePath(pts,ws)}" ${BB(k)} stroke-width="1.6" stroke-linejoin="round"/>`;
 if(suck)for(let i=2;i<11;i+=2)s+=`<circle cx="${f(pts[i][0])}" cy="${f(pts[i][1])}" r="${f(ws[i]*.35)}" fill="none" stroke="${GOLD}" stroke-width=".6" opacity=".8"/>`;
 return s;}

// --- 1. Краб-король ---
function bKing(t,W,S,A){return `<g transform="scale(2.5)">${crabTop(t,B,1,A,'king',(m,t,W2,S2)=>
 `<path d="M-6 -7 L-3 -3 L-1 -8 L1.5 -3 L4 -7 L4.5 0 L4 7 L1.5 3 L-1 8 L-3 3 L-6 7 L-5 0 Z" fill="#2a1a04" stroke="${GOLD}" stroke-width=".8" stroke-linejoin="round"/>
  <circle cx="-1" cy="0" r="1.6" fill="#ff5a6e" stroke="${GOLD}" stroke-width=".4"/><circle cx="2.8" cy="-4.5" r=".6" fill="${GOLD}"/><circle cx="2.8" cy="4.5" r=".6" fill="${GOLD}"/>
  <path d="M-9 -9 L-5 -12 M-10 9 L-7 11" stroke="#fff" stroke-width=".5" opacity=".6"/>`)}</g>`;}

// --- 2. Спрут из тумана: круглый, щупальца во все стороны ---
function bOctopus(t,W,S){const k='octopus';let s='';
 for(let i=0;i<5;i++){const a=t*.4+i*1.3,r=48+8*Math.sin(t+i);s+=`<circle cx="${f(Math.cos(a)*r)}" cy="${f(Math.sin(a)*r)}" r="${f(16+4*Math.sin(t*1.3+i))}" fill="#ff9fc4" opacity=".07"/>`;}
 for(let i=0;i<8;i++){const a=i/8*6.283+.39;s+=tentacle(Math.cos(a)*18,Math.sin(a)*18,a,72*(1-.25*W+.2*S),t,i*1.7,10,k,true);}
 s+=`<ellipse cx="-4" cy="0" rx="${f(30-3*W)}" ry="${f(28-3*W)}" ${BB(k)}/><path d="M-22 -8 Q-8 -14 10 -10 M-24 6 Q-8 13 10 10 M-26 0 L6 0" ${BIN(k)}/>`;
 for(let i=0;i<6;i++)s+=`<circle cx="${f(-16+i*4.4)}" cy="${f((i%2?-1:1)*4)}" r="1.1" fill="${MOB[k].c}" opacity=".8"/>`;
 s+=core(-10,0,3.2,MOB[k].c,t,W)+bossEye(16,-11,3.8,-20,W)+bossEye(16,11,3.8,20,W);
 return G(s);}

// --- 3. Морской змей: S-образное тело, гребень-веер, молнии ---
function bSerpent(t,W,S){const k='serpent';const n=22,pts=[],w=[];for(let i=0;i<n;i++){const u=i/n;pts.push([44-i*5.4+8*S-6*W,Math.sin(t*3-i*.45)*26*(.25+u)*(1-.4*W)]);w.push(12*(1-u*.8)+1);}
 let s=`<path d="${snakePath(pts,w)}" ${BB(k)} stroke-linejoin="round"/>`;
 s+=`<path d="${line(pts.slice(1,n-1))}" ${BIN(k,.5)}/>`;
 for(let i=2;i<n-2;i+=2){const p=pts[i];s+=`<path d="M${f(p[0])} ${f(p[1]-w[i]*.5)} l-2.5 ${f(-w[i]*.5-3)} l-1 ${f(w[i]*.5+3)}" fill="#05140e" stroke="${GOLD}" stroke-width=".8"/>`;}
 for(let i=1;i<n-1;i++){const on=.3+.7*Math.max(0,Math.sin(t*10-i*.8))+W;s+=`<circle cx="${f(pts[i][0])}" cy="${f(pts[i][1])}" r="1.3" fill="#eaffd0" opacity="${f(Math.min(1,on))}"/>`;}
 const [hx,hy]=pts[0];
 for(const sg of [-1,1]){let fan='';for(let j=0;j<4;j++)fan+=`M${f(hx-4)} ${f(hy+sg*5)} L${f(hx-14-j*3)} ${f(hy+sg*(14+j*2-j*j*.6))} `;s+=`<path d="M${f(hx-4)} ${f(hy+sg*5)} L${f(hx-14)} ${f(hy+sg*14)} Q${f(hx-24)} ${f(hy+sg*18)} ${f(hx-23)} ${f(hy+sg*10)} Z" fill="#05140e" stroke="${MOB[k].c}" stroke-width="1.2"/><path d="${fan}" stroke="${GOLD}" stroke-width=".6" opacity=".7"/>`;}
 const jaw=3+8*Math.max(W,S);
 s+=`<path d="M${f(hx-6)} ${f(hy-10)} Q${f(hx+10)} ${f(hy-9)} ${f(hx+16)} ${f(hy-jaw*.5)} L${f(hx+16)} ${f(hy+jaw*.5)} Q${f(hx+10)} ${f(hy+9)} ${f(hx-6)} ${f(hy+10)} Z" ${BB(k)}/>`;
 s+=`<path d="M${f(hx+4)} ${f(hy-8)} l-6 -7 l9 4 M${f(hx+4)} ${f(hy+8)} l-6 7 l9 -4" stroke="${GOLD}" stroke-width="1.2" fill="#2a1a04"/>`;
 s+=bossEye(hx+6,hy-5,2.2,-15,W)+bossEye(hx+6,hy+5,2.2,15,W)+bossEye(hx-1,hy,1.4,0,W);
 if(W>.1||S>.05)for(let i=0;i<n;i+=3)s+=sparks(pts[i][0],pts[i][1],14,3,t+i,'#eaffd0',Math.max(W*.6,S));
 return G(s);}

// --- 4. Ледяной кит ---
function bWhale(t,W,S){const k='whale';const fl=Math.sin(t*2);let s='';
 s+=`<path d="M-50 0 Q-62 ${f(-4+fl*4)} -74 ${f(-22+fl*4)} Q-64 ${f(fl*4)} -74 ${f(22+fl*4)} Q-62 ${f(4+fl*4)} -50 0 Z" ${BB(k)} stroke-linejoin="round"/>`;
 s+=`<path d="M8 -22 Q0 ${f(-40-fl*3)} -14 -38 Q-10 -28 -8 -22 Z M8 22 Q0 ${f(40+fl*3)} -14 38 Q-10 28 -8 22 Z" ${BB(k)}/>`;
 s+=`<path d="M44 0 Q42 -26 6 -28 Q-34 -26 -52 0 Q-34 26 6 28 Q42 26 44 0 Z" ${BB(k)}/>`;
 s+=`<path d="M38 -12 Q10 -20 -36 -8 M38 12 Q10 20 -36 8" ${BIN(k,.5)}/>`;
 // ледяные шипы по спине
 const sh=[[-30,-6,10],[-18,4,13],[-6,-5,16],[8,5,12],[20,-3,9],[-40,3,7]];
 for(const [x,y,h] of sh){const hh=h*(1+.25*W);s+=`<path d="M${x-4} ${y} L${x-1} ${f(y-hh*.5)} L${x+2} ${f(y-hh*.2)} L${x+4} ${f(y-hh*.7)} L${x+6} ${y} L${x+3} ${y+4} Z" fill="#dff4ff" fill-opacity=".85" stroke="#fff" stroke-width=".8" stroke-linejoin="round"/>`;}
 s+=core(26,0,2.4,'#bfe8ff',t,W)+bossEye(30,-15,2.6,-15,W)+bossEye(30,15,2.6,15,W);
 // иней из дыхала
 for(let i=0;i<6;i++){const q=(t*.8+i/6)%1;s+=`<circle cx="${f(26-q*24+Math.sin(i*3)*4)}" cy="${f(Math.cos(i*5)*q*12)}" r="${f(1+q*3)}" fill="#e8f8ff" opacity="${f((1-q)*.6)}"/>`;}
 return G(s);}

// --- 5. Кракен: гигантский кальмар, щупальца вперёд, клюв, шесть глаз ---
function bKraken(t,W,S){const k='kraken';let s='';
 for(let i=0;i<10;i++){const a=(i/9-.5)*2.4,ln=(i==2||i==7)?78:56;s+=tentacle(16,Math.sin(a)*8,a,ln*(1-.2*W+.25*S),t,i*1.3,6.5,k,true);}
 s+=`<path d="M-30 0 L-60 -24 L-66 0 L-60 24 Z" ${BB(k)} stroke-linejoin="round"/>`;
 s+=`<path d="M-66 0 Q-50 -22 -16 -24 Q14 -24 20 -10 Q24 0 20 10 Q14 24 -16 24 Q-50 22 -66 0 Z" ${BB(k)}/>`;
 for(let i=0;i<7;i++){const x=-54+i*9;s+=`<path d="M${x} -${f(16-i)} l3 -5 l2 5 M${x} ${f(16-i)} l3 5 l2 -5" stroke="${GOLD}" stroke-width=".8" fill="none"/>`;}
 s+=`<path d="M-60 0 L14 0 M-40 -12 Q-20 -18 6 -16 M-40 12 Q-20 18 6 16" ${BIN(k,.5)}/>`;
 s+=core(-24,0,3.4,MOB[k].c,t,W);
 s+=`<path d="M20 -4 L${f(28+4*S)} 0 L20 4 Z" fill="#fff0c8" stroke="${GOLD}" stroke-width=".8"/>`;
 for(const [x,y,r] of [[10,-14,2.6],[10,14,2.6],[2,-18,1.8],[2,18,1.8],[-6,-20,1.4],[-6,20,1.4]])s+=bossEye(x,y,r,y<0?-20:20,W);
 return G(s);}

// --- 6. Королева медуз ---
function bJQueen(t,W,S){const k='jqueen';const p=1+.08*Math.sin(t*2.6)-.12*W+.1*S;let s='';
 for(let i=0;i<14;i++){const a=Math.PI+(i/13-.5)*2.6,L=50+(i%3)*14;const pts=[];for(let j=0;j<=10;j++){const u=j/10;pts.push([Math.cos(a)*34+Math.cos(a)*L*u-8*u,Math.sin(a)*34+Math.sin(a)*L*u*.7+Math.sin(t*3+i+u*5)*5*u]);}
  s+=`<path d="${line(pts)}" stroke="${MOB[k].c}" stroke-width="1.4" fill="none" opacity=".85"/><circle cx="${f(pts[10][0])}" cy="${f(pts[10][1])}" r="1.3" fill="#fff" opacity="${f(.5+.5*Math.sin(t*4+i))}"/>`;}
 let edge='';for(let i=0;i<=24;i++){const a=i/24*6.283,r=i%2?36:39;edge+=(i?'L':'M')+f(Math.cos(a)*r)+' '+f(Math.sin(a)*r);}
 s+=`<g transform="scale(${f(p)})"><path d="${edge}Z" ${BB(k)} fill-opacity=".9" stroke-linejoin="round"/><circle r="27" ${BIN(k,.5)}/>`;
 for(let i=0;i<6;i++){const a=i/6*6.283+t*.2;s+=`<ellipse cx="${f(Math.cos(a)*14)}" cy="${f(Math.sin(a)*14)}" rx="8" ry="4" transform="rotate(${f(a*57.3)} ${f(Math.cos(a)*14)} ${f(Math.sin(a)*14)})" fill="none" stroke="#ff5ac8" stroke-width="1.1"/>`;}
 // корона
 let cr='';for(let i=0;i<10;i++){const a=i/10*6.283,r=i%2?6:10.5;cr+=(i?'L':'M')+f(Math.cos(a)*r)+' '+f(Math.sin(a)*r);}
 s+=`<path d="${cr}Z" fill="#2a1a04" stroke="${GOLD}" stroke-width="1"/>`+core(0,0,2.6,'#ff5ac8',t,W);
 for(let i=0;i<12;i++){const a=i/12*6.283;s+=`<circle cx="${f(Math.cos(a)*38)}" cy="${f(Math.sin(a)*38)}" r="1.2" fill="${GOLD}"/>`;}
 s+='</g>';
 // свита
 for(let i=0;i<4;i++){const a=t*.9+i*1.57,r=56;s+=`<g transform="translate(${f(Math.cos(a)*r)},${f(Math.sin(a)*r)}) rotate(${f(a*57.3+90)}) scale(.7)">${jellyTop(t+i,B,null).replace(/<ellipse cx="-4" cy="6"[^>]*\/>/,'')}</g>`;}
 if(S>.05)s+=sparks(0,0,48,14,t,'#ffc8ec',S);
 return G(s);}

// --- 7. Летучий голландец ---
function bShip(t,W,S){const k='ship',c=MOB[k].c;const rk=Math.sin(t*1.5)*3;let s='';
 for(let i=0;i<8;i++){const q=(t*.6+i/8)%1;s+=`<circle cx="${f(-58-q*40)}" cy="${f(Math.sin(i*2.3+t)*10*q)}" r="${f(3+q*8)}" fill="${c}" opacity="${f((1-q)*.15)}"/>`;}
 s+=`<g transform="rotate(${f(rk)})">`;
 s+=`<path d="M60 0 Q40 -24 -10 -24 L-56 -20 Q-62 0 -56 20 L-10 24 Q40 24 60 0 Z" ${BB(k)}/>`;
 s+=`<path d="M52 0 Q36 -18 -8 -18 L-50 -15 Q-55 0 -50 15 L-8 18 Q36 18 52 0 Z" ${BIN(k,.6)}/>`;
 for(let i=0;i<9;i++)s+=`<path d="M${f(-46+i*10)} -16 L${f(-46+i*10)} 16" stroke="${c}" stroke-width=".5" opacity=".35"/>`;
 for(let i=0;i<5;i++)for(const sg of [-1,1])s+=`<rect x="${-36+i*14}" y="${sg>0?21:-25}" width="5" height="4" fill="${W>.1?GOLD:'#041410'}" stroke="${c}" stroke-width=".6"/>`;
 // мачты и рваные паруса
 for(const [x,h] of [[24,26],[-4,34],[-32,28]]){const bl=Math.sin(t*2+x)*3+6*S;
  s+=`<path d="M${x} ${-h} Q${f(x-8-bl)} ${f(-h*.5)} ${f(x-6-bl)} 0 Q${f(x-8-bl)} ${f(h*.5)} ${x} ${h} L${x+3} ${f(h*.6)} L${x+1} ${f(h*.3)} L${x+3} 0 L${x+1} ${f(-h*.4)} Z" fill="${c}" fill-opacity=".12" stroke="${c}" stroke-width="1"/>`;
  s+=`<path d="M${x} ${-h} L${x} ${h}" stroke="${GOLD}" stroke-width="1.6"/><circle cx="${x}" cy="0" r="3.6" fill="#041410" stroke="${GOLD}" stroke-width="1.2"/>`;}
 // фонари
 for(const [x,y] of [[50,0],[-54,-12],[-54,12]])s+=`<circle cx="${x}" cy="${y}" r="${f(6+2*Math.sin(t*7+x))}" fill="url(#glowR)" opacity=".5"/><circle cx="${x}" cy="${y}" r="1.8" fill="#d8fff4"/>`;
 // носовая фигура-череп
 s+=`<circle cx="56" cy="0" r="4.4" fill="#e6fff8" stroke="${c}" stroke-width=".8"/>`+bossEye(57,-1.5,.9,0,W).replace(/#fff4c8/,'#66f5c9')+bossEye(57,1.5,.9,0,W).replace(/#fff4c8/,'#66f5c9');
 s+=core(-4,0,2.4,c,t,W);
 s+='</g>';
 if(S>.05)for(let i=0;i<10;i++){const sg=i%2?1:-1,x=-36+Math.floor(i/2)*14+2,q=S;s+=`<circle cx="${x}" cy="${f(sg*(26+q*20))}" r="${f(4*q)}" fill="${GOLD}" opacity="${f(q)}" filter="url(#eg)"/>`;}
 return G(s);}

// --- 8. Огненная черепаха ---
function bTurtle(t,W,S){const k='turtle',c=MOB[k].c;let s='';
 for(const [x,sg,ph] of [[22,-1,0],[22,1,Math.PI],[-24,-1,Math.PI],[-24,1,0]]){const st=Math.sin(t*3+ph)*6;s+=`<ellipse cx="${f(x+st)}" cy="${sg*36}" rx="12" ry="6.5" transform="rotate(${sg*(x>0?-25:25)} ${f(x+st)} ${sg*36})" ${BB(k)}/>`;}
 s+=`<path d="M-44 0 L-54 -4 L-54 4 Z" ${BB(k)}/>`;
 const hx=50+5*S-3*W;s+=`<ellipse cx="${f(hx-6)}" cy="0" rx="13" ry="10" ${BB(k)}/><path d="M${f(hx+5)} -4 L${f(hx+10)} 0 L${f(hx+5)} 4" fill="#2a1004" stroke="${GOLD}" stroke-width="1"/>`+bossEye(hx-2,-5.5,1.8,-15,W)+bossEye(hx-2,5.5,1.8,15,W);
 s+=`<ellipse cx="0" cy="0" rx="44" ry="38" ${BB(k)}/>`;
 // шестигранные пластины с лавой в щелях
 const lv=.6+.4*Math.sin(t*3)+.5*W;let hx2='';
 for(const [x,y,r] of [[-24,-14,10],[-24,14,10],[24,-14,10],[24,14,10],[0,-26,10],[0,26,10],[-34,0,7],[34,0,8]]){let d='';for(let i=0;i<6;i++){const a=i/6*6.283;d+=(i?'L':'M')+f(x+Math.cos(a)*r)+' '+f(y+Math.sin(a)*r);}hx2+=`<path d="${d}Z" fill="#2a1206" stroke="#ffe06a" stroke-width="1.1" opacity="${f(Math.min(1,lv))}"/>`;}
 s+=hx2;
 // вулкан
 s+=`<circle r="15" fill="#1a0a04" stroke="${c}" stroke-width="1.6"/><circle r="${f(8+2*W+3*S)}" fill="#ff5a1a" opacity=".7" filter="url(#eg)"/><circle r="${f(5+2*W)}" fill="#ffe06a" stroke="${GOLD}" stroke-width=".8"/>`;
 for(let i=0;i<7;i++){const q=(t*.7+i/7)%1,a=i*.9;s+=`<circle cx="${f(Math.cos(a)*q*22-q*10)}" cy="${f(Math.sin(a)*q*22)}" r="${f(2+q*5)}" fill="#3a2a22" opacity="${f((1-q)*.5)}"/>`;}
 if(S>.05)for(let i=0;i<9;i++){const a=i*.7,r=10+S*40;s+=`<circle cx="${f(Math.cos(a)*r)}" cy="${f(Math.sin(a)*r)}" r="${f(3*(1-S*.5))}" fill="#ffe06a" opacity="${f(S)}"/>`;}
 return G(s);}

// --- 9. Гидра: три шеи ---
function bHydra(t,W,S){const k='hydra',c=MOB[k].c;let s='';
 s+=`<path d="M-44 0 Q-62 ${f(Math.sin(t*2)*10)} -76 ${f(Math.sin(t*2+1)*16)}" stroke="${c}" stroke-width="9" fill="none" stroke-linecap="round"/><path d="M-44 0 Q-62 ${f(Math.sin(t*2)*10)} -76 ${f(Math.sin(t*2+1)*16)}" stroke="#0e1404" stroke-width="6.4" fill="none" stroke-linecap="round"/>`;
 for(const sg of [-1,1])s+=`<ellipse cx="-14" cy="${sg*30}" rx="11" ry="6" transform="rotate(${sg*-30} -14 ${sg*30})" ${BB(k)}/>`;
 s+=`<ellipse cx="-20" cy="0" rx="30" ry="27" ${BB(k)}/>`;
 for(let i=0;i<10;i++){const a=i*.63,r=10+(i%3)*5;s+=`<path d="M${f(-20+Math.cos(a)*r-2)} ${f(Math.sin(a)*r)} q2 -2.5 4 0" stroke="${c}" stroke-width=".8" fill="none" opacity=".6"/>`;}
 s+=core(-24,0,3,c,t,W);
 for(let h=0;h<3;h++){const by=(h-1)*13,ph=h*2.1,pts=[],w=[];const tx=48+6*Math.sin(t*1.7+ph)+12*S-8*W,ty=(h-1)*36+8*Math.sin(t*1.3+ph);
  for(let i=0;i<=10;i++){const u=i/10;pts.push([-2+(tx+2)*u,by+(ty-by)*u+Math.sin(t*2.5+ph+u*4)*6*Math.sin(u*Math.PI)]);w.push(7-u*2.4);}
  s+=`<path d="${snakePath(pts,w)}" ${BB(k)} stroke-width="1.8" stroke-linejoin="round"/>`;
  for(let i=2;i<10;i+=2)s+=`<path d="M${f(pts[i][0])} ${f(pts[i][1]-w[i])} l-2 -3 l-1 3" stroke="${GOLD}" stroke-width=".7" fill="none"/>`;
  const a=Math.atan2(pts[10][1]-pts[9][1],pts[10][0]-pts[9][0])*57.3,jaw=2+6*Math.max(W,S);
  s+=`<g transform="translate(${f(tx)},${f(ty)}) rotate(${f(a)})"><path d="M-6 -7 Q6 -7 13 ${f(-jaw*.5)} L13 ${f(jaw*.5)} Q6 7 -6 7 Z" ${BB(k)}/>`;
  s+=`<path d="M2 -6 l-7 -5 l9 2 M2 6 l-7 5 l9 -2" stroke="${GOLD}" stroke-width="1" fill="#2a1a04"/>`;
  if(jaw>4)s+=`<path d="M13 ${f(-jaw*.5)} L7 -1.5 M13 ${f(jaw*.5)} L7 1.5" stroke="#fff" stroke-width="1"/>`;
  s+=bossEye(4,-4,1.6,-10,W)+bossEye(4,4,1.6,10,W)+'</g>';}
 return G(s);}

// --- 10. Левиафан: дракон бури ---
function bLevi(t,W,S){const k='levi',c=MOB[k].c;const n=24,pts=[],w=[];
 for(let i=0;i<n;i++){const u=i/n;pts.push([46-i*5.2+6*S-5*W,Math.sin(t*2.4-i*.4)*20*(.15+u)*(1-.3*W)]);w.push(15*(1-u*.8)+1.5);}
 let s='';
 for(let i=0;i<4;i++){const a=t*3+i*1.57,r=62;let d=`M${f(Math.cos(a)*r)} ${f(Math.sin(a)*r)}`;for(let j=1;j<5;j++){const aa=a+j*.12,rr=r+((i+j+Math.floor(t*12))%2?6:-6);d+=` L${f(Math.cos(aa)*rr)} ${f(Math.sin(aa)*rr)}`;}s+=`<path d="${d}" stroke="#dfe8ff" stroke-width="1.2" fill="none" opacity=".7"/>`;}
 // вторая пара плавников-крыльев на теле
 for(const sg of [-1,1]){const q=pts[11],bx=q[0],by=q[1]+sg*w[11]*.8,fl2=Math.sin(t*3+1)*4+6*W;s+=`<path d="M${f(bx+6)} ${f(by)} L${f(bx-8)} ${f(by+sg*(24+fl2))} L${f(bx-2)} ${f(by+sg*(16+fl2*.6))} L${f(bx+2)} ${f(by+sg*(22+fl2))} L${f(bx+8)} ${f(by+sg*(12+fl2*.5))} Z" fill="${c}" fill-opacity=".15" stroke="${c}" stroke-width="1.2" stroke-linejoin="round"/>`;}
 s+=`<path d="${snakePath(pts,w)}" ${BB(k)} stroke-linejoin="round"/>`;
 for(let i=3;i<n-2;i+=3){const p=pts[i];s+=`<path d="M${f(p[0]+2)} ${f(p[1]-w[i]*.4)} l-4 ${f(-w[i]*.5-4)} l-1 ${f(w[i]*.5+4)} M${f(p[0]+2)} ${f(p[1]+w[i]*.4)} l-4 ${f(w[i]*.5+4)} l-1 ${f(-w[i]*.5-4)}" fill="#060c20" stroke="${GOLD}" stroke-width=".7"/>`;}
 for(let i=4;i<n-1;i++){const on=.4+.6*Math.max(0,Math.sin(t*8-i*.6))+W;s+=`<circle cx="${f(pts[i][0])}" cy="${f(pts[i][1])}" r="${f(1.2+w[i]*.12)}" fill="#dfe8ff" opacity="${f(Math.min(1,on))}"/>`;}
 // крылья-плавники
 const [hx,hy]=pts[0],fl=Math.sin(t*3)*4+8*W;
 for(const sg of [-1,1]){const bx=hx-14,by=hy+sg*9;s+=`<path d="M${bx} ${by} L${f(bx-14)} ${f(by+sg*(30+fl))} L${f(bx-6)} ${f(by+sg*(22+fl*.6))} L${f(bx-2)} ${f(by+sg*(32+fl))} L${f(bx+4)} ${f(by+sg*(20+fl*.5))} L${f(bx+8)} ${f(by+sg*(26+fl))} L${f(bx+8)} ${by} Z" fill="${c}" fill-opacity=".15" stroke="${c}" stroke-width="1.3" stroke-linejoin="round"/>`;}
 const jaw=3+9*Math.max(W,S);
 s+=`<path d="M${f(hx-10)} ${f(hy-12)} Q${f(hx+10)} ${f(hy-11)} ${f(hx+20)} ${f(hy-jaw*.5)} L${f(hx+20)} ${f(hy+jaw*.5)} Q${f(hx+10)} ${f(hy+11)} ${f(hx-10)} ${f(hy+12)} Z" ${BB(k)}/>`;
 for(let i=0;i<5;i++){const x=hx-8+i*3.5;s+=`<path d="M${f(x)} ${f(hy-10+i*.6)} l${f(-4-i)} ${f(-6+i*.5)} M${f(x)} ${f(hy+10-i*.6)} l${f(-4-i)} ${f(6-i*.5)}" stroke="${GOLD}" stroke-width="1.2"/>`;}
 s+=bossEye(hx+6,hy-6,2.4,-15,W)+bossEye(hx+6,hy+6,2.4,15,W)+bossEye(hx-2,hy-3,1.4,0,W)+bossEye(hx-2,hy+3,1.4,0,W);
 s+=core(pts[6][0],pts[6][1],3.4,c,t,W);
 if(S>.05||W>.2)s+=sparks(hx,hy,30,8,t,'#dfe8ff',Math.max(S,W*.5));
 return G(s);}

const BOSS={crab_king:[bKing,'king','Краб-король'],octopus:[bOctopus,'octopus','Спрут из тумана'],serpent:[bSerpent,'serpent','Морской змей'],whale:[bWhale,'whale','Ледяной кит'],kraken:[bKraken,'kraken','Кракен'],
 jelly_queen:[bJQueen,'jqueen','Королева медуз'],ghost_ship:[bShip,'ship','Летучий голландец'],lava_turtle:[bTurtle,'turtle','Огненная черепаха'],hydra:[bHydra,'hydra','Гидра'],leviathan:[bLevi,'levi','Левиафан']};
// mode: null ходьба, 'barrage' залп (сжимается, мигает, выпускает волну), 'slam' удар (поднимается и бьёт)
function bossTop(kind,t,A,mode){const [fn,key]=BOSS[kind],c=MOB[key].c;let W=0,S=0;if(A!=null){const r=AC(A);W=r.W;S=r.S;}
 let sc=1,shx=-8,shy=12,shs=1,extra='';
 const BK=typeof BARE!='undefined';if(BK){shx=0;shy=0;}
 if(mode=='barrage'){sc=1-.12*W+.08*S;if(S>.02&&!BK){for(let i=0;i<16;i++){const a=i/16*6.283,r=40+S*0+(1-S)*60;extra+=`<g transform="translate(${f(Math.cos(a)*r)},${f(Math.sin(a)*r)}) rotate(${f(a*57.3)})">${inkTop(t)}</g>`;}extra+=`<circle r="${f(50+(1-S)*50)}" fill="none" stroke="${c}" stroke-width="${f(5*S)}" opacity="${f(S)}"/>`;}}
 if(mode=='slam'){sc=1+.14*W-.06*S;if(!BK){shx=-8-22*W;shy=12+26*W;}shs=1-.25*W;if(S>.02&&!BK)extra+=`<circle r="${f(60+(1-S)*70)}" fill="none" stroke="#ff6a5a" stroke-width="${f(8*S)}" opacity="${f(S)}"/><circle r="${f(40+(1-S)*40)}" fill="none" stroke="#fff" stroke-width="${f(3*S)}" opacity="${f(S*.7)}"/>`;}
 const fl=mode=='barrage'&&W>0?.5+.5*Math.sin(t*40):0;
 return `${sigil(82,c,t,Math.max(W,S))}<ellipse cx="${f(shx)}" cy="${f(shy)}" rx="${f(64*shs)}" ry="${f(52*shs)}" fill="#000" opacity=".5" filter="url(#sh)"/>
  ${extra}<g transform="scale(${f(sc)})" ${fl?`style="filter:brightness(${f(1+.6*fl)})"`:''}>${fn(t,W,S,A)}</g>`;}
