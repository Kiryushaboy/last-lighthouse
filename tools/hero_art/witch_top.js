// Ведьма, вид сверху, смотрит вправо (+x). Единицы: поле 128x128, центр (0,0).
// ph — фаза шага, amp — 0 стоит, 1 идёт, 1.7 бежит, t — время (сек).
const VI='#b98cff',PK='#ff5ac8',DK='#0e0620',DK2='#1a0c33',LAV='#d9c8ff';
function f(n){return (Math.round(n*100)/100)}
function batTop(x,y,a,flap,s){const w=7*(.55+.45*Math.abs(flap));
 return `<g transform="translate(${f(x)},${f(y)}) rotate(${f(a)}) scale(${s})"><path d="M3 0 L0 -2 Q-2 -${f(w*.6)} -1 -${f(w)} Q-3 -${f(w*.8)} -4 -${f(w*.5)} Q-4 -2 -5 -1 L-5 1 Q-4 2 -4 ${f(w*.5)} Q-3 ${f(w*.8)} -1 ${f(w)} Q-2 ${f(w*.6)} 0 2 Z" fill="#1b0a2c" stroke="${PK}" stroke-width="1.1" stroke-linejoin="round"/></g>`;}
function witchTop(ph,amp,t,atk,rng){
 const A=(atk==null?0:atk),pu=atk==null?0:(A<.16?Math.sin(A/.16*1.5708):Math.pow(Math.max(0,1-(A-.16)/.55),1.6));rng=rng||60;
 const s0=Math.sin(ph),s=Math.sign(s0)*Math.pow(Math.abs(s0),.7),c=Math.cos(ph),run=Math.max(0,amp-1)/.7;
 const stride=16*amp, tw=16*amp*s+10*pu, lean=2.5*run;
 const breathe=1+.025*Math.sin(t*2.1)*(1-Math.min(1,amp)), bob=1+.055*amp*Math.cos(ph*2);
 // cape: two bat wings swept back; wide when she stands, long and narrow when she runs
 const L=24+11*amp+1.5*Math.sin(t*2.1)+3.2*amp*Math.cos(ph*2+.8), sp=1-.30*Math.min(1.7,amp)/1.7, fl=(.5+amp*.9);
 const wing=sg=>{const j=(i,x,y)=>[x+2.6*fl*Math.sin(t*7+i*1.5-ph), sg*(y*sp+1.4*fl*Math.sin(t*5.3+i*2.2+(sg>0?1:0)))];
  const A=j(0,-L*.62,31),B=j(1,-L,21),C=j(2,-L*.86,8),m=(p,q,k)=>[(p[0]+q[0])/2+k,(p[1]+q[1])/2];
  const n1=m(A,B,7),n2=m(B,C,7);
  return `<path d="M-1 ${sg*14} Q${f(-L*.25)} ${f(sg*30*sp)} ${f(A[0])} ${f(A[1])} Q${f(n1[0]-2)} ${f(n1[1]+sg*2)} ${f(n1[0])} ${f(n1[1])} Q${f(n1[0]-3)} ${f(n1[1]-sg*3)} ${f(B[0])} ${f(B[1])} Q${f(n2[0]-2)} ${f(n2[1]+sg*2)} ${f(n2[0])} ${f(n2[1])} Q${f(n2[0]-3)} ${f(n2[1]-sg*3)} ${f(C[0])} ${f(C[1])} Q-13 ${f(sg*4)} -9 0 L-2 0 Z" fill="#120824" fill-opacity=".88" stroke="${VI}" stroke-width="1.9" stroke-linejoin="round"/>
  <path d="M-3 ${sg*11} L${f(A[0]+2)} ${f(A[1]-sg*1.5)} M-4 ${sg*8} L${f(B[0]+2)} ${f(B[1])} M-5 ${sg*4} L${f(C[0]+2)} ${f(C[1])}" stroke="${VI}" stroke-width=".9" opacity=".5" fill="none"/>`;};
 const capeS=wing(-1)+wing(1);
 // feet
 const boot=(y,k)=>{const x=3+stride*k*s+lean;const lift=Math.max(0,k*c)*amp; // передняя нога в воздухе чуть крупнее
  const sc=1+.24*lift;return `<g transform="translate(${f(x)},${y}) scale(${f(sc)})"><ellipse cx="0" cy="0" rx="8.5" ry="5.2" fill="#0b0518" stroke="${PK}" stroke-width="1.7"/><path d="M-6 -2.6 L-6 2.6" stroke="${PK}" stroke-width="1.2"/><ellipse cx="3.5" cy="-1.2" rx="3" ry="1.3" fill="${VI}" opacity=".35"/></g>`;};
 // arms (in torso space)
 const arm=(sy,k)=>{const hx=7-13.5*amp*k*s*(sy<0?1-pu:1)+1.5*run+(sy<0?12*pu:0), hy=sy*(20.5-1.5*run), ex=-2-3*amp*k*s, ey=sy*22.5;
  const d=`M0 ${sy*16.5} Q${f(ex)} ${f(ey)} ${f(hx)} ${f(hy)}`;
  return `<path d="${d}" stroke="${VI}" stroke-width="6.6" stroke-linecap="round" fill="none"/><path d="${d}" stroke="#150a2a" stroke-width="4" stroke-linecap="round" fill="none"/>`;};
 const w=Math.sin(t*3+ph*.5)*(1+amp)+3*pu;
 const bats=[0,1,2].map(i=>{const a=t*(1.6+i*.15)+i*2.09, r=40+5*Math.sin(t*1.3+i*2);let x=Math.cos(a)*r-6*amp, y=Math.sin(a)*r;
  if(atk!=null){const Ai=Math.min(1,Math.max(0,(A-i*.11)/.72));if(Ai>0&&Ai<1){
   const tx=rng,ty=(i-1)*9,x0=x,y0=y,side=(i-1)||.4;
   const P=u=>{const k=Math.pow(Math.sin(Math.PI*u),.75),bend=Math.sin(Math.PI*k)*side*22*(u<.5?1:-1);return [x0+(tx-x0)*k, y0+(ty-y0)*k+bend, k];};
   const p=P(Ai),p2=P(Math.min(1,Ai+.02));const dir=Math.atan2(p2[1]-p[1],p2[0]-p[0])*180/Math.PI;
   let fx='';for(let q=7;q>=1;q--){const a1=P(Math.max(0,Ai-q*.035)),a2=P(Math.max(0,Ai-(q-1)*.035));fx+=`<path d="M${f(a1[0])} ${f(a1[1])} L${f(a2[0])} ${f(a2[1])}" stroke="${q<3?'#ffd0f2':PK}" stroke-width="${f(3.4*(1-q/8))}" stroke-linecap="round" opacity="${f(.85*(1-q/8))}"/>`;}
   if(Ai>.42&&Ai<.8){const u=(Ai-.42)/.38;fx+=`<circle cx="${f(tx)}" cy="${f(ty)}" r="${f(3+13*u)}" fill="none" stroke="#fff" stroke-width="${f(2.6*(1-u))}" opacity="${f(1-u)}"/>`;for(let q=0;q<5;q++){const an=q*1.257+i;fx+=`<path d="M${f(tx+Math.cos(an)*(4+9*u))} ${f(ty+Math.sin(an)*(4+9*u))} l${f(Math.cos(an)*6*(1-u))} ${f(Math.sin(an)*6*(1-u))}" stroke="${PK}" stroke-width="1.6" stroke-linecap="round" opacity="${f(1-u)}"/>`;}}
   return fx+batTop(p[0],p[1],dir,Math.sin(t*34+i),1+.55*p[2])+`<circle cx="${f(p[0])}" cy="${f(p[1])}" r="${f(1.6*p[2])}" fill="#fff" opacity="${f(p[2])}"/>`;}}
  return batTop(x,y,a*180/Math.PI+90,Math.sin(t*16+i*2),1);}).join('')+(pu>.02?`<g transform="translate(${f(21+12*pu)},-21) rotate(${f(t*200)})" opacity="${f(pu)}"><path d="M-${f(7*pu)} 0 L${f(7*pu)} 0 M0 -${f(7*pu)} L0 ${f(7*pu)} M-${f(4*pu)} -${f(4*pu)} L${f(4*pu)} ${f(4*pu)} M-${f(4*pu)} ${f(4*pu)} L${f(4*pu)} -${f(4*pu)}" stroke="#fff" stroke-width="1.4" stroke-linecap="round"/></g>`:'');
 return `
 <ellipse cx="-4" cy="5" rx="24" ry="22" fill="#000" opacity="${(typeof BARE!='undefined')?0:.32}" filter="url(#sh)"/>
 ${pu>.02&&!(typeof BARE!='undefined')?`<g transform="rotate(${f(t*90)})" opacity="${f(Math.min(1,pu*1.3))}" filter="url(#bloom)"><circle r="${f(24+8*pu)}" fill="none" stroke="${VI}" stroke-width="1.6"/><circle r="${f(18+6*pu)}" fill="none" stroke="${PK}" stroke-width="1" stroke-dasharray="3 4"/><path d="M0 -${f(24+8*pu)} L${f((24+8*pu)*.866)} ${f((24+8*pu)*.5)} L-${f((24+8*pu)*.866)} ${f((24+8*pu)*.5)} Z M0 ${f(24+8*pu)} L${f((24+8*pu)*.866)} -${f((24+8*pu)*.5)} L-${f((24+8*pu)*.866)} -${f((24+8*pu)*.5)} Z" fill="none" stroke="${VI}" stroke-width=".9" opacity=".7"/></g>`:''}
 <g filter="url(#bloom)">
  ${capeS}
  ${boot(-8.5,1)}${boot(8.5,-1)}
  <g transform="translate(${f(1.3*amp*Math.cos(ph*2))},${f(-2*amp*s)}) scale(${f(bob*breathe)})">
   <g transform="rotate(${f(-tw*.45)})"><ellipse cx="${f(-1+lean*.4)}" cy="0" rx="12.5" ry="16.5" fill="#0d0618" stroke="${PK}" stroke-width="1.7"/><path d="M9.5 -9 Q13 0 9.5 9" stroke="${PK}" stroke-width="1" opacity=".5" fill="none"/></g>
   <g transform="translate(${f(lean)},0) rotate(${f(tw)})">
    ${arm(-1,1)}${arm(1,-1)}
    <ellipse cx="0" cy="-15.5" rx="6" ry="5" fill="url(#skin)"/><ellipse cx="0" cy="15.5" rx="6" ry="5" fill="url(#skin)"/><path d="M-4 -19.5 Q1 -22 5 -18.5 M-4 19.5 Q1 22 5 18.5" stroke="${PK}" stroke-width="1.6" fill="none" stroke-linecap="round"/>
    <ellipse cx="0" cy="0" rx="8.5" ry="14.5" fill="${DK}" stroke="${VI}" stroke-width="1.3"/>
    <path d="M5.5 -12.5 Q10.5 0 5.5 12.5" stroke="${PK}" stroke-width="1.8" fill="none" stroke-linecap="round"/>
   </g>
   <g transform="translate(${f(2+lean*1.6)},0) rotate(${f(-tw*.35+2*Math.sin(t*1.3)*(1-Math.min(1,amp)))})">
    <ellipse cx="1" cy="0" rx="13" ry="14.2" fill="url(#hair)" stroke="#efe6ff" stroke-width="1.1"/>
    <ellipse cx="10.5" cy="0" rx="8.2" ry="9.6" fill="url(#face)" stroke="#f3ecff" stroke-width=".9"/>
    <path d="M8.5 -10.5 Q6.5 0 8.5 10.5 L4 12 L4 -12 Z" fill="url(#hair)"/>
    <path d="M8.6 -10.4 Q6.8 0 8.6 10.4 M8 -6 L5 -6.4 M7.6 -2 L4.6 -2.2 M7.6 2 L4.6 2.2 M8 6 L5 6.4" stroke="#fff" stroke-width=".8" opacity=".85" fill="none"/>
    <g fill="#1b0a2c"><ellipse cx="12.4" cy="-4.3" rx="1.7" ry="2.3"/><ellipse cx="12.4" cy="4.3" rx="1.7" ry="2.3"/></g>
    <path d="M10.6 -6.6 L9.6 -8.4 M10.6 6.6 L9.6 8.4" stroke="#1b0a2c" stroke-width="1.1" stroke-linecap="round"/>
    <circle cx="12.9" cy="-4.8" r=".6" fill="#fff"/><circle cx="12.9" cy="3.8" r=".6" fill="#fff"/>
    <ellipse cx="16.4" cy="0" rx="1.1" ry="1.9" fill="${PK}"/>
    <ellipse cx="-6" cy="0" rx="13.6" ry="14.4" fill="${DK}" stroke="${VI}" stroke-width="2.1"/>
    <path d="M-16.5 -6 Q-12 -11.5 -5 -12 M-16.5 6 Q-12 11.5 -5 12" stroke="${VI}" stroke-width=".8" opacity=".4" fill="none"/>
    <circle cx="-6" cy="0" r="7.6" fill="${DK2}" stroke="${PK}" stroke-width="2.5"/>
    <path d="M-5 -5 Q-12 ${f(-4+w)} ${f(-20-run*3)} ${f(3+w*2.2)} Q-11 ${f(4.5+w)} -5 5 Z" fill="#170a30" stroke="${VI}" stroke-width="1.5" stroke-linejoin="round"/>
    <circle cx="-6" cy="0" r="2.8" fill="#241043" stroke="${VI}" stroke-width="1" opacity=".9"/>
    <path d="M3.4 -3.2 A3.4 3.4 0 1 0 3.4 3.2 A2.5 2.5 0 1 1 3.4 -3.2 Z" fill="#fff0fb" stroke="${PK}" stroke-width=".7"/>
   </g>
  </g>
  ${(typeof BARE!='undefined')?'':bats}
 </g>`;
}
const DEFS=`<defs>
 <filter id="bloom" x="-60%" y="-60%" width="220%" height="220%"><feGaussianBlur stdDeviation="2.6" result="b"/><feColorMatrix in="b" type="matrix" values="1.5 0 0 0 0  0 1.5 0 0 0  0 0 1.5 0 0  0 0 0 1 0" result="b2"/><feGaussianBlur in="SourceGraphic" stdDeviation=".7" result="s"/><feMerge><feMergeNode in="b2"/><feMergeNode in="s"/><feMergeNode in="SourceGraphic"/></feMerge></filter>
 <filter id="sh" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="4"/></filter>
 <radialGradient id="hair" cx=".7" cy=".5" r=".7"><stop offset="0" stop-color="#f1e9ff"/><stop offset=".6" stop-color="#b79cf0"/><stop offset="1" stop-color="#6f52b8"/></radialGradient>
 <radialGradient id="face" cx=".65" cy=".5" r=".8"><stop offset="0" stop-color="#efe6ff"/><stop offset="1" stop-color="#a48ee0"/></radialGradient>
 <radialGradient id="skin" cx=".6" cy=".5" r=".7"><stop offset="0" stop-color="#e6dcff"/><stop offset="1" stop-color="#8f78d0"/></radialGradient>
</defs>`;
if(typeof module!='undefined')module.exports={witchTop,DEFS};
