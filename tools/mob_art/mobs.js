// Риги мобов для листов кадров (tools/mob_art/make.js). Стили A/C остались от макетов, в игре — B.
// Мобы, вид сверху, смотрят вправо (+x). Единицы = игровые единицы. Центр (0,0).
// st: 'A' неон как у героев, 'B' хищные с деталями, 'C' тени из глубины.
function f(n){return Math.round(n*100)/100}
// атака: A 0..1 (null — нет). W замах 0..1, S удар 0..1
function AC(A){if(A==null)return{W:0,S:0};const W=A<.35?Math.sin(A/.35*1.5708):Math.max(0,1-(A-.35)/.1);const S=A<.35?0:A<.45?(A-.35)/.1:Math.max(0,1-(A-.45)/.5);return{W,S};}
const MOB={
 crab:{c:'#ff5a4a',d:'#1c0a0d',v:'#4a1a1e',e:'#ffd76a'},
 squid:{c:'#3fe6ee',d:'#06161c',v:'#123c48',e:'#eaffff'},
 jelly:{c:'#c08cff',d:'#120a22',v:'#2e1c52',e:'#ffffff'},
};
function mobDefs(){let s='<defs><filter id="bloom" x="-60%" y="-60%" width="220%" height="220%"><feGaussianBlur stdDeviation="1.6" result="b"/><feColorMatrix in="b" type="matrix" values="1.6 0 0 0 0  0 1.6 0 0 0  0 0 1.6 0 0  0 0 0 1 0" result="b2"/><feMerge><feMergeNode in="b2"/><feMergeNode in="SourceGraphic"/></feMerge></filter><filter id="sh" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="3"/></filter><filter id="eg" x="-200%" y="-200%" width="500%" height="500%"><feGaussianBlur stdDeviation="1.4"/></filter>';
 for(const k in MOB){const m=MOB[k];s+=`<radialGradient id="${k}V" cx=".38" cy=".36" r=".75"><stop offset="0" stop-color="${m.v}"/><stop offset="1" stop-color="${m.d}"/></radialGradient><radialGradient id="${k}VC" cx=".38" cy=".36" r=".75"><stop offset="0" stop-color="#16121c"/><stop offset="1" stop-color="#030205"/></radialGradient>`;}
 return s+'<radialGradient id="glowR"><stop offset="0" stop-color="#fff" stop-opacity="1"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></radialGradient></defs>';}
// двойная линия: неоновый край + тёмная сердцевина (как руки героев)
function limb(d,m,st,w){if(st=='C')return `<path d="${d}" stroke="${m.c}" stroke-opacity=".55" stroke-width="${f(w+1.2)}" fill="none" stroke-linecap="round" stroke-linejoin="round"/><path d="${d}" stroke="#050308" stroke-width="${f(w)}" fill="none" stroke-linecap="round" stroke-linejoin="round"/>`;
 return `<path d="${d}" stroke="${m.c}" stroke-width="${f(w+1.6)}" fill="none" stroke-linecap="round" stroke-linejoin="round"/><path d="${d}" stroke="${m.d}" stroke-width="${f(w)}" fill="none" stroke-linecap="round" stroke-linejoin="round"/>`;}
function bodyAttr(k,m,st){return st=='C'?`fill="url(#${k}VC)" stroke="${m.c}" stroke-opacity=".6" stroke-width="1"`:`fill="url(#${k}V)" stroke="${m.c}" stroke-width="1.5"`;}
// глаза: A — светящиеся точки, B — злые щёлки, C — горящие угли
function eye(x,y,m,st,r,ang){r=r||1.6;
 if(st=='C')return `<circle cx="${f(x)}" cy="${f(y)}" r="${f(r*2.6)}" fill="#ff8a2a" opacity=".55" filter="url(#eg)"/><circle cx="${f(x)}" cy="${f(y)}" r="${f(r*1.1)}" fill="#ffd27a"/><circle cx="${f(x)}" cy="${f(y)}" r="${f(r*.5)}" fill="#fff"/>`;
 if(st=='B')return `<g transform="translate(${f(x)},${f(y)}) rotate(${f(ang||0)})"><circle r="${f(r*2.2)}" fill="${m.e}" opacity=".35" filter="url(#eg)"/><ellipse rx="${f(r*1.25)}" ry="${f(r*.85)}" fill="${m.e}"/><ellipse rx="${f(r*.3)}" ry="${f(r*.8)}" fill="#120406"/></g>`;
 return `<circle cx="${f(x)}" cy="${f(y)}" r="${f(r*2)}" fill="${m.e}" opacity=".35" filter="url(#eg)"/><circle cx="${f(x)}" cy="${f(y)}" r="${f(r)}" fill="${m.e}"/><circle cx="${f(x+r*.25)}" cy="${f(y)}" r="${f(r*.45)}" fill="#fff"/>`;}
function shadow(rx,ry,dx,dy){if(typeof BARE!='undefined')return '';return `<ellipse cx="${dx||-3}" cy="${dy||5}" rx="${rx}" ry="${ry}" fill="#000" opacity=".45" filter="url(#sh)"/>`;}

// ---------- КРАБ ----------
function crabTop(t,st,walk,atk,key,ex){const k=key||'crab',m=MOB[k];const {W,S}=AC(atk);walk=walk==null?1:walk;const ph=t*16;let s=shadow(17,19);
 let legs='';
 for(const sg of [-1,1])for(let i=0;i<4;i++){const o=Math.sin(ph+i*1.7+(sg>0?Math.PI:0))*2.6*walk, lf=Math.max(0,Math.cos(ph+i*1.7+(sg>0?Math.PI:0)))*walk;
  const x=4-i*4.2,y=sg*11.5, kx=x+(1.5-i)*1.8+o, ky=sg*(19+lf), tx=x-2-i*2+o*1.4, ty=sg*(25-i*.6);
  legs+=limb(`M${f(x)} ${f(y)} L${f(kx)} ${f(ky)} L${f(tx)} ${f(ty)}`,m,st,st=='B'?2.1:1.9);
  if(st=='B')legs+=`<circle cx="${f(kx)}" cy="${f(ky)}" r=".9" fill="${m.c}"/>`;}
 // клешни
 let claws='';const snap=atk==null?.18+.22*Math.max(0,Math.sin(t*3.2)):Math.max(0,.15+.75*W-.15*S);
 for(const sg of [-1,1]){const sw=Math.sin(t*2.1+(sg>0?1.3:0))*1.2;
  const rx=-3*W+7*S,ax=8,ay=sg*8, ex=14+sw+rx*.6,ey=sg*(15+3*W-4*S), cx=19+sw+rx,cy=sg*(13.5+4*W-6*S);
  claws+=limb(`M${ax} ${ay} L${f(ex)} ${f(ey)} L${f(cx)} ${f(cy)}`,m,st,2.6);
  const a=sg>0?-22:22, op=sg*snap*57;
  const big=st=='B'?1.45:1.3;
  const up=`M1 -2.6 Q${f(7*big)} ${f(-6.5*big)} ${f(11.5*big)} -.4 Q${f(6*big)} .2 1 .7 Z`, lo=`M1 2.6 Q${f(6*big)} ${f(5.5*big)} ${f(9.5*big)} 1.1 Q${f(5*big)} -.2 1 -.5 Z`;
  const palm=`<ellipse cx="0" cy="0" rx="${f(3.2*big)}" ry="${f(2.8*big)}" ${bodyAttr(k,m,st)}/>`;
  const teeth=st=='B'?`<path d="M5 -1.6 l1 -.9 l1 .9 l1 -.9 M5 1.4 l1 .8 l1 -.8" stroke="${m.c}" stroke-width=".5" fill="none"/>`:'';
  claws+=`<g transform="translate(${f(cx)},${f(cy)}) rotate(${a})"><g transform="rotate(${f(-op)} 1.5 0)"><path d="${up}" ${bodyAttr(k,m,st)} stroke-linejoin="round"/></g><g transform="rotate(${f(op*.6)} 1.5 0)"><path d="${lo}" ${bodyAttr(k,m,st)} stroke-linejoin="round"/></g>${palm}${teeth}</g>`;}
 // панцирь
 const bob=1+.03*Math.sin(ph*2)*walk;
 let shell=`<g transform="scale(${f(bob)},1)"><path d="M12 0 Q12 -13 2 -15 Q-9 -16 -12 -8 Q-14 0 -12 8 Q-9 16 2 15 Q12 13 12 0 Z" ${bodyAttr(k,m,st)} stroke-linejoin="round"/>`;
 if(st=='A')shell+=`<path d="M6 -9 Q-2 -11 -7 -5 M6 9 Q-2 11 -7 5" stroke="${m.c}" stroke-width=".8" fill="none" opacity=".75"/><path d="M-9 0 L3 0" stroke="${m.c}" stroke-width=".7" opacity=".5"/>`;
 if(st=='B')shell+=`<path d="M11 -6 l2.4 -1 l-1 2.6 M11 6 l2.4 1 l-1 -2.6 M7 -12 l1.5 -2.6 l.6 2.6 M7 12 l1.5 2.6 l.6 -2.6 M-2 -15 l0 -2.6 l1.6 2.2 M-2 15 l0 2.6 l1.6 -2.2" stroke="${m.c}" stroke-width=".9" fill="none" stroke-linejoin="round"/>
  <path d="M7 -8 Q0 -11 -6 -6 Q-9 0 -6 6 Q0 11 7 8 Q9 0 7 -8 Z" fill="none" stroke="${m.c}" stroke-width=".7" opacity=".7"/><path d="M5 0 L-7 0 M2 -4 L-4 -6 M2 4 L-4 6" stroke="${m.c}" stroke-width=".6" opacity=".6"/>
  <circle cx="-3" cy="-3" r=".8" fill="${m.c}"/><circle cx="-3" cy="3" r=".8" fill="${m.c}"/><circle cx="1" cy="0" r=".9" fill="#ffd76a"/>`;
 if(ex)shell+=ex(m,t,W,S);
 if(st=='C')shell+=`<circle cx="-4" cy="-5" r=".7" fill="#ff8a2a" opacity=".7"/><circle cx="-6" cy="2" r=".6" fill="#ff8a2a" opacity=".6"/><circle cx="-2" cy="6" r=".6" fill="#ff8a2a" opacity=".5"/>`;
 shell+='</g>';
 const eyes=limb('M10 -3.5 L13.5 -5',m,st,1.1)+limb('M10 3.5 L13.5 5',m,st,1.1)+eye(14,-5.2,m,st,1.5,-15)+eye(14,5.2,m,st,1.5,15);
 return s+`<g filter="url(#bloom)" transform="translate(${f(4*S-2*W)},0)">${legs}${claws}${shell}${eyes}</g>`;}

// ---------- КАЛЬМАР ----------
function squidTop(t,st,atk){const {W,S}=AC(atk);const k='squid',m=MOB[k];let s=shadow(22,14,-6,5);
 const pul=1+.09*Math.sin(t*4)*(atk==null?1:.3)-.16*W+.12*S;
 let arms='';const n=st=='B'?8:6;
 for(let i=0;i<n;i++){const a=(i/(n-1)-.5)*1.2, w=Math.sin(t*5+i*1.3);
  const x0=7,y0=Math.sin(a)*5, L=12+(i%2)*2, x1=x0+Math.cos(a)*L*.5, y1=y0+Math.sin(a)*L*.5+w*1.5, x2=x0+Math.cos(a)*L, y2=y0+Math.sin(a)*L*1.1-w*1.8;
  arms+=limb(`M${f(x0)} ${f(y0)} Q${f(x1)} ${f(y1)} ${f(x2)} ${f(y2)}`,m,st,1.3);
  if(st=='B')arms+=`<circle cx="${f(x1)}" cy="${f(y1)}" r=".55" fill="${m.c}"/>`;}
 // две ловчих щупальца
 for(const sg of [-1,1]){const w=Math.sin(t*3.3+(sg>0?1.5:0));arms+=limb(`M7 ${sg*2} Q${f(18)} ${f(sg*(4+w*4))} ${f(25+w)} ${f(sg*(2+w*2))}`,m,st,1.1)+(st!='C'?`<ellipse cx="${f(25+w)}" cy="${f(sg*(2+w*2))}" rx="2" ry="1.2" fill="${m.d}" stroke="${m.c}" stroke-width=".8"/>`:'');}
 // мантия + плавники
 const fin=`<path d="M-17 0 L-24 ${f(-9*pul)} L-26 0 L-24 ${f(9*pul)} Z" ${bodyAttr(k,m,st)} stroke-linejoin="round"/>`;
 let mant=`<g transform="scale(1,${f(pul)})"><path d="M-26 0 Q-20 -7 -8 -8.5 Q3 -9 7 -6 Q9 0 7 6 Q3 9 -8 8.5 Q-20 7 -26 0 Z" ${bodyAttr(k,m,st)} stroke-linejoin="round"/>`;
 if(st=='A')mant+=`<path d="M-22 0 L2 0" stroke="${m.c}" stroke-width=".8" opacity=".6"/><path d="M-6 -6 Q-14 -4 -20 -1.5 M-6 6 Q-14 4 -20 1.5" stroke="${m.c}" stroke-width=".6" fill="none" opacity=".5"/>`;
 if(st=='B'){mant+=`<path d="M-22 0 L3 0" stroke="${m.c}" stroke-width=".7" opacity=".5"/>`;for(let i=0;i<7;i++){const x=-19+i*3.4,on=.45+.55*Math.max(0,Math.sin(t*6-i*.9));mant+=`<circle cx="${f(x)}" cy="-3.3" r=".75" fill="${m.c}" opacity="${f(on)}"/><circle cx="${f(x)}" cy="3.3" r=".75" fill="${m.c}" opacity="${f(on)}"/>`;}
  mant+=`<ellipse cx="-6" cy="0" rx="3.2" ry="2" fill="#6a2cff" opacity=".8" filter="url(#eg)"/><ellipse cx="-6" cy="0" rx="1.8" ry="1" fill="#b48cff"/>`;}
 if(st=='C')mant+=`<circle cx="-12" cy="-2" r=".6" fill="#ff8a2a" opacity=".6"/><circle cx="-16" cy="1.5" r=".5" fill="#ff8a2a" opacity=".5"/>`;
 mant+='</g>';
 const head=`<ellipse cx="6" cy="0" rx="4.5" ry="7" ${bodyAttr(k,m,st)}/>`;
 const eyes=eye(6,-5.3,m,st,1.9,-10)+eye(6,5.3,m,st,1.9,10);
 let ink='';if(typeof BARE=='undefined'&&atk!=null&&atk>.35){const q=Math.min(1,(atk-.35)/.6);ink=`<g transform="translate(${f(12+40*q)},0) scale(${f(1-.3*q)})"><circle r="4" fill="#1a0830" stroke="#b48cff" stroke-width="1.2"/><path d="M-4 0 L-11 -1.5 L-9 0 L-11 1.5 Z" fill="#b48cff" opacity=".6"/><circle cx="1.2" cy="-1.2" r="1" fill="#e6d4ff"/></g>`;}
 return s+`<g filter="url(#bloom)" transform="translate(${f(-3*W)},0)">${arms}${fin}${mant}${head}${eyes}${ink}</g>`;}

// ---------- МЕДУЗА ----------
function jellyTop(t,st,atk){const k='jelly',m=MOB[k];const {W,S}=AC(atk);const p=1+.11*Math.sin(t*3.2)*(atk==null?1:.3)-.18*W+.14*S;let s=shadow(15,15,-4,6);
 let ten='';const nt=st=='B'?10:7;
 for(let i=0;i<nt;i++){const a=Math.PI+(i/(nt-1)-.5)*2.2, w=Math.sin(t*4+i*1.1), L=14+(i%3)*3;
  const x0=Math.cos(a)*11,y0=Math.sin(a)*11, x2=x0+Math.cos(a)*L-4, y2=y0+Math.sin(a)*L*.7+w*3;
  const d=`M${f(x0)} ${f(y0)} Q${f((x0+x2)/2+w*2)} ${f((y0+y2)/2-w*2)} ${f(x2)} ${f(y2)}`;
  ten+=st=='C'?`<path d="${d}" stroke="${m.c}" stroke-width=".7" opacity=".45" fill="none"/>`:`<path d="${d}" stroke="${m.c}" stroke-width="${st=='B'?.9:1.1}" opacity=".85" fill="none" stroke-linecap="round"/>`;
  if(st=='B')ten+=`<circle cx="${f(x2)}" cy="${f(y2)}" r=".8" fill="${m.c}" opacity="${f(.5+.5*Math.sin(t*5+i))}"/>`;}
 let bell=`<g transform="scale(${f(p)})">`;
 let edge='';const nl=st=='B'?16:12;for(let i=0;i<=nl;i++){const a=i/nl*Math.PI*2,r=i%2?12.5:13.6;edge+=(i?'L':'M')+f(Math.cos(a)*r)+' '+f(Math.sin(a)*r);}
 const fillA=st=='C'?`fill="url(#${k}VC)" fill-opacity=".9" stroke="${m.c}" stroke-opacity=".55" stroke-width=".9"`:`fill="url(#${k}V)" fill-opacity=".88" stroke="${m.c}" stroke-width="1.5"`;
 bell+=`<path d="${edge}Z" ${fillA} stroke-linejoin="round"/>`;
 if(st!='C'){bell+=`<circle r="8.5" fill="none" stroke="${m.c}" stroke-width=".6" opacity=".55"/>`;
  for(let i=0;i<4;i++){const a=i*Math.PI/2+t*.3;bell+=`<ellipse cx="${f(Math.cos(a)*4)}" cy="${f(Math.sin(a)*4)}" rx="2.8" ry="1.6" transform="rotate(${f(a*180/Math.PI)} ${f(Math.cos(a)*4)} ${f(Math.sin(a)*4)})" fill="none" stroke="${st=='B'?'#ff7ad9':m.c}" stroke-width="${st=='B'?.9:.7}"/>`;}}
 if(st=='B'){for(let i=0;i<8;i++){const a=i*Math.PI/4;bell+=`<path d="M${f(Math.cos(a)*8.5)} ${f(Math.sin(a)*8.5)} L${f(Math.cos(a)*12.5)} ${f(Math.sin(a)*12.5)}" stroke="${m.c}" stroke-width=".5" opacity=".6"/><circle cx="${f(Math.cos(a)*13)}" cy="${f(Math.sin(a)*13)}" r=".7" fill="#fff"/>`;}
  bell+=`<circle r="${f(2.4+.5*Math.sin(t*6))}" fill="#ff7ad9" opacity=".6" filter="url(#eg)"/><circle r="1.3" fill="#ffd6f4"/>`;}
 if(st=='A')bell+=`<ellipse cx="-3" cy="-4" rx="4" ry="2.4" fill="#fff" opacity=".12"/>`;
 if(st=='C')bell+=`<circle r="${f(3+.6*Math.sin(t*5))}" fill="#ff8a2a" opacity=".5" filter="url(#eg)"/><circle r="1.4" fill="#ffd27a"/>`;
 bell+='</g>';
 let zap='';if(S>.05)zap=sparks(0,0,17,8,t,m.c,S);
 return s+`<g filter="url(#bloom)">${ten}${bell}${zap}</g>`;}
// электрические разряды по кругу
function sparks(x,y,r,n,t,c,k){let z='';for(let i=0;i<n;i++){const a=i/n*6.283+Math.floor(t*20)*.7;let d=`M${f(x+Math.cos(a)*r*.6)} ${f(y+Math.sin(a)*r*.6)}`;for(let j=1;j<=3;j++){const rr=r*(.6+j*.22),aa=a+((j*7+i*3+Math.floor(t*20))%5-2)*.08;d+=` L${f(x+Math.cos(aa)*rr)} ${f(y+Math.sin(aa)*rr)}`;}
 z+=`<path d="${d}" stroke="${i%2?'#fff':c}" stroke-width="${f(.9*k+.2)}" fill="none" opacity="${f(k)}" stroke-linejoin="round"/>`;}return z;}
const RIG={crab:crabTop,squid:squidTop,jelly:jellyTop};
