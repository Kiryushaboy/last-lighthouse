// Смотритель, вид сверху, смотрит вправо (+x). Поле 128x128, центр (0,0).
// ph — фаза шага, amp — 0 стоит, 1 идёт, t — время (сек), atk — 0..1 выстрел, rng — дальность.
(function(){
const GD='#ffc64a',TL='#3ff0d0',DK='#05121a',DK2='#0b1f2a',SK='#ffe9b0';
function gullTop(x,y,a,flap,s){const w=7+2.5*flap;return `<g transform="translate(${f(x)},${f(y)}) rotate(${f(a)}) scale(${s})"><path d="M-1 ${f(-w)} Q${f(3-2*flap)} ${f(-w*.45)} 1.5 0 Q${f(3-2*flap)} ${f(w*.45)} -1 ${f(w)}" fill="none" stroke="${TL}" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/><path d="M-3 0 L3.6 0" stroke="${GD}" stroke-width="1.6" stroke-linecap="round"/></g>`;}
window.keeperTop=function(ph,amp,t,atk,rng){
 const A=(atk==null?0:atk),pu=atk==null?0:(A<.1?Math.sin(A/.1*1.5708):Math.pow(Math.max(0,1-(A-.1)/.5),1.8));rng=rng||60;
 const s0=Math.sin(ph),s=Math.sign(s0)*Math.pow(Math.abs(s0),.7),c=Math.cos(ph);
 const stride=16*amp, tw=15*amp*s;
 const still=1-Math.min(1,amp);
 const breathe=1+.025*Math.sin(t*2.1)*still, bob=1+.05*amp*Math.cos(ph*2)-.05*pu;
 // полы плаща: тянутся назад, на ходу развеваются
 const L=17+8*amp+1.2*Math.sin(t*1.8)+2.5*amp*Math.cos(ph*2+.8)+5*pu;
 const wv=k=>(2.2*Math.sin(t*2.6-k*2.4)*(.5+.5*still)+3.4*amp*Math.sin(ph-k*2.6));
 const coat=`<path d="M-2 -15.5 Q${f(-8-L*.5)} ${f(-19+wv(1))} ${f(-9-L)} ${f(-12+wv(2))} L${f(-6-L*.82)} ${f(-5+wv(2.4))} L${f(-10-L)} ${f(wv(3))} L${f(-6-L*.82)} ${f(5+wv(3.4))} L${f(-9-L)} ${f(12+wv(4))} Q${f(-8-L*.5)} ${f(19+wv(5))} -2 15.5 Z" fill="${DK}" fill-opacity=".94" stroke="${TL}" stroke-width="1.8" stroke-linejoin="round"/>
  <path d="M-5 -9 L${f(-5-L*.7)} ${f(-8+wv(2))} M-6 0 L${f(-6-L*.74)} ${f(wv(3))} M-5 9 L${f(-5-L*.7)} ${f(8+wv(4))}" stroke="${GD}" stroke-width=".8" opacity=".5" fill="none"/>`;
 const boot=(y,k)=>{const x=3+stride*k*s;const lift=Math.max(0,k*c)*amp,sc=1+.24*lift;
  return `<g transform="translate(${f(x)},${y}) scale(${f(sc)})"><ellipse cx="0" cy="0" rx="9" ry="5.2" fill="${DK}" stroke="${GD}" stroke-width="1.6"/><path d="M-4 -5 Q-6.5 0 -4 5" stroke="${TL}" stroke-width="2.2" fill="none" stroke-linecap="round"/><path d="M4.5 -3.4 Q8 0 4.5 3.4" stroke="${GD}" stroke-width="1" fill="none" opacity=".7"/></g>`;};
 // левая рука (y<0) несёт фонарь: он качается на ходу
 const lsw=-9*amp*s, lx=13+lsw, ly=-21;
 const lq=3*Math.sin(t*2.4)*still+5*amp*c;
 const fl=.75+.15*Math.sin(t*9)+.1*Math.sin(t*23+1);
 const armL=`<path d="M0 -16.5 Q${f(2+lsw*.3)} -23 ${f(lx-2)} ${ly}" stroke="${TL}" stroke-width="6.6" stroke-linecap="round" fill="none"/><path d="M0 -16.5 Q${f(2+lsw*.3)} -23 ${f(lx-2)} ${ly}" stroke="${DK}" stroke-width="4.2" stroke-linecap="round" fill="none"/><path d="M${f(lx-5)} ${ly-3.2} L${f(lx-5)} ${ly+3.2}" stroke="${TL}" stroke-width="1.6" stroke-linecap="round"/><circle cx="${f(lx-1)}" cy="${ly}" r="2.6" fill="url(#kskin)"/>`;
 const lamp=`<g transform="translate(${f(lx+5)},${f(ly-1+lq*.4)}) rotate(${f(lq*2)})"><circle r="${f(15+3*fl)}" fill="url(#klamp)" opacity="${f(.55*fl)}"/><circle r="5.4" fill="${DK}" stroke="${GD}" stroke-width="1.5"/><path d="M-5.4 0 L5.4 0 M0 -5.4 L0 5.4" stroke="${GD}" stroke-width=".7" opacity=".7"/><circle r="${f(2.4+.5*fl)}" fill="#fff6d8"/><circle r="1.2" fill="#fff"/></g>`;
 // правая рука (y>0) держит гарпунное ружьё вдоль взгляда
 const rec=-7*pu, gsw=2.5*amp*s+rec, gy=17.5;
 const loaded=atk==null||A>.72||A<.03;
 const armR=`<path d="M0 16.5 Q2 23.5 ${f(9+gsw)} ${gy+1.5}" stroke="${TL}" stroke-width="6.6" stroke-linecap="round" fill="none"/><path d="M0 16.5 Q2 23.5 ${f(9+gsw)} ${gy+1.5}" stroke="${DK}" stroke-width="4.2" stroke-linecap="round" fill="none"/><path d="M${f(5+gsw)} ${gy-2} L${f(5+gsw)} ${gy+5}" stroke="${TL}" stroke-width="1.6" stroke-linecap="round"/>`;
 const harp=x=>`<path d="M${f(x)} 0 L${f(x+13)} 0" stroke="${GD}" stroke-width="1.5" stroke-linecap="round"/><path d="M${f(x+17)} 0 L${f(x+10.5)} -3.4 L${f(x+12)} 0 L${f(x+10.5)} 3.4 Z" fill="#fff3c8" stroke="${GD}" stroke-width="1" stroke-linejoin="round"/>`;
 const gun=`<g transform="translate(${f(gsw)},${gy}) rotate(${f(-2-4*pu)})">
   <path d="M-13 -2.6 L-4 -3 L-4 3 L-13 3.6 Q-15.5 .5 -13 -2.6 Z" fill="${DK2}" stroke="${GD}" stroke-width="1.4" stroke-linejoin="round"/>
   <rect x="-4" y="-2.5" width="24" height="5" rx="2" fill="${DK}" stroke="${GD}" stroke-width="1.5"/>
   <path d="M2 -2.5 L2 2.5 M14 -2.5 L14 2.5" stroke="${TL}" stroke-width="1.6"/>
   <circle cx="-1" cy="5.6" r="3.4" fill="${DK}" stroke="${TL}" stroke-width="1.3"/><circle cx="-1" cy="5.6" r="1" fill="${TL}"/>
   ${loaded?harp(18):''}
   <circle cx="9" cy="1.5" r="2.6" fill="url(#kskin)"/>
  </g>`;
 // выстрел: вспышка у ствола, гарпун на тросе летит к цели, в конце искры
 let shot='';
 if(atk!=null&&A>.02){const mx=20+gsw,my=gy-1;
  if(A<.22){const k=A/.22;shot+=`<circle cx="${f(mx+4)}" cy="${my}" r="${f(4+9*k)}" fill="#fff6d8" opacity="${f(.9*(1-k))}"/>`;for(let q=0;q<6;q++){const an=(q-2.5)*.42;shot+=`<path d="M${f(mx+3)} ${my} l${f(Math.cos(an)*(6+12*k))} ${f(Math.sin(an)*(6+12*k))}" stroke="${GD}" stroke-width="${f(1.8*(1-k))}" stroke-linecap="round"/>`;}}
  const fly=Math.min(1,A/.42), e=1-Math.pow(1-fly,1.6), hx=mx+(rng-mx)*e;
  if(A<.72){const ra=A<.42?1:1-(A-.42)/.3;
   shot+=`<path d="M${f(mx)} ${my} Q${f((mx+hx)/2)} ${f(my+5*Math.sin(A*14)*(1-fly)+3*(1-ra))} ${f(hx)} ${my}" stroke="${TL}" stroke-width="1" fill="none" opacity="${f(.75*ra)}" stroke-dasharray="3 2"/>`;
   if(A<.42)shot+=`<g transform="translate(0,${my})"><path d="M${f(hx-16)} 0 L${f(hx)} 0" stroke="#fff6d8" stroke-width="3.4" stroke-linecap="round" opacity=".35"/>${harp(hx-4)}</g>`;}
  if(A>=.42&&A<.9){const k=(A-.42)/.48,x=rng+13;
   shot+=`<circle cx="${f(x)}" cy="${my}" r="${f(4+13*k)}" fill="none" stroke="${GD}" stroke-width="${f(3*(1-k))}" opacity="${f(1-k)}"/><circle cx="${f(x)}" cy="${my}" r="${f(6*(1-k))}" fill="#fff6d8" opacity="${f(1-k)}"/>`;
   for(let q=0;q<8;q++){const an=q*.785+.3;shot+=`<path d="M${f(x+Math.cos(an)*(5+12*k))} ${f(my+Math.sin(an)*(5+12*k))} l${f(Math.cos(an)*6*(1-k))} ${f(Math.sin(an)*6*(1-k))}" stroke="${q%2?TL:GD}" stroke-width="1.4" stroke-linecap="round" opacity="${f(1-k)}"/>`;}}}
 const gulls=[0,1].map(i=>{const a=-t*(1.1+i*.15)+i*3.14, r=42+4*Math.sin(t*1.2+i*2);return gullTop(Math.cos(a)*r-3,Math.sin(a)*r,a*180/Math.PI-90,Math.sin(t*8+i*2),1);}).join('');
 return `
 <ellipse cx="-4" cy="5" rx="23" ry="21" fill="#000" opacity="${(typeof BARE!='undefined')?0:.32}" filter="url(#sh)"/>
 <g filter="url(#bloom)">
  ${boot(-8.5,1)}${boot(8.5,-1)}
  <g transform="translate(${f(1.3*amp*Math.cos(ph*2)+rec*.25)},${f(-2*amp*s)}) scale(${f(bob*breathe)})">
   <g transform="rotate(${f(-tw*.4)})">${coat}</g>
   <g transform="rotate(${f(tw)})">
    ${armL}${armR}
    <ellipse cx="0" cy="-15.5" rx="6.2" ry="5" fill="${DK}" stroke="${TL}" stroke-width="1.5"/><ellipse cx="0" cy="15.5" rx="6.2" ry="5" fill="${DK}" stroke="${TL}" stroke-width="1.5"/>
    <ellipse cx="0" cy="0" rx="9" ry="15" fill="${DK}" stroke="${TL}" stroke-width="1.5"/>
    <path d="M3 -8.5 Q9.5 0 3 8.5 Z" fill="${DK2}" stroke="${GD}" stroke-width="1"/>
    <path d="M4.6 -5 L4.6 5 M6.4 -3.4 L6.4 3.4" stroke="${GD}" stroke-width="1" opacity=".9"/>
    <path d="M-6 -13 Q-9.5 0 -6 13" stroke="${TL}" stroke-width="1.2" fill="none" opacity=".7"/>
    ${lamp}${gun}
   </g>
   <g transform="translate(3,0) rotate(${f(-tw*.35+2*Math.sin(t*1.3)*still)})">
    <path d="M-3 -8.4 Q-10 -10 -13 -5 Q-10.5 -3.2 -14 0 Q-10.5 3.2 -13 5 Q-10 10 -3 8.4 Z" fill="#3a2a08" stroke="${GD}" stroke-width="1.5" stroke-linejoin="round"/>
    <path d="M-5 -6 Q-9 -6.5 -11 -3.5 M-5 0 L-11.5 0 M-5 6 Q-9 6.5 -11 3.5" stroke="#fff3c8" stroke-width=".8" opacity=".8" fill="none"/>
    <ellipse cx="6.5" cy="0" rx="9" ry="9.2" fill="url(#kface)" stroke="#fff3c8" stroke-width=".9"/>
    <g fill="${DK}"><ellipse cx="11.6" cy="-4" rx="1.4" ry="2"/><ellipse cx="11.6" cy="4" rx="1.4" ry="2"/></g>
    <path d="M9.6 -6.4 L12.6 -6.9 M9.6 6.4 L12.6 6.9" stroke="#7a4a10" stroke-width="1.2" stroke-linecap="round"/>
    <circle cx="12" cy="-4.4" r=".55" fill="#fff"/><circle cx="12" cy="3.6" r=".55" fill="#fff"/>
    <path d="M14.4 -2.6 Q15.6 0 14.4 2.6" stroke="#a8691c" stroke-width="1.1" fill="none" stroke-linecap="round"/>
    <path d="M2 -9.4 Q9.5 -9 10.4 0 Q9.5 9 2 9.4 Q5 0 2 -9.4 Z" fill="${DK}" stroke="${GD}" stroke-width="1.4" stroke-linejoin="round"/>
    <ellipse cx="-2.5" cy="0" rx="9" ry="9.8" fill="${DK}" stroke="${GD}" stroke-width="1.8"/>
    <ellipse cx="-2" cy="0" rx="6.2" ry="6.8" fill="${DK2}" stroke="${TL}" stroke-width="1.6"/>
    <path d="M-2 -3.2 L-.2 -1.3 L-.2 2.8 L-3.8 2.8 L-3.8 -1.3 Z" fill="none" stroke="${GD}" stroke-width="1" stroke-linejoin="round"/><circle cx="-2" cy="-.2" r=".9" fill="#fff6d8"/>
   </g>
  </g>
  ${(typeof BARE!='undefined')?'':shot+gulls}
 </g>`;
};
window.KEEPER_DEFS=`<radialGradient id="kface" cx=".7" cy=".5" r=".8"><stop offset="0" stop-color="#fff6d8"/><stop offset="1" stop-color="#d9a040"/></radialGradient><radialGradient id="kskin" cx=".6" cy=".5" r=".7"><stop offset="0" stop-color="#fff3c8"/><stop offset="1" stop-color="#d9a040"/></radialGradient><radialGradient id="klamp" cx=".5" cy=".5" r=".5"><stop offset="0" stop-color="#ffd27a" stop-opacity=".9"/><stop offset=".4" stop-color="#ffb840" stop-opacity=".35"/><stop offset="1" stop-color="#ffb840" stop-opacity="0"/></radialGradient>`;
})();
