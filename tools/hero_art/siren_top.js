// Сирена, вид сверху, смотрит вправо (+x). Поле 128x128, центр (0,0).
// ph — фаза шага, amp — 0 стоит, 1 идёт, t — время (сек).
(function(){
const TL='#3ff0d0',PK='#ff5ac8',DK='#04161a',DK2='#0a2a30';
function fishTop(x,y,a,wig,s){return `<g transform="translate(${f(x)},${f(y)}) rotate(${f(a)}) scale(${s})"><path d="M5 0 Q1 -3.4 -3 ${f(-.5+wig)} L-6.5 ${f(-3+wig*2.2)} L-5.5 ${f(wig*2)} L-6.5 ${f(3+wig*2.2)} L-3 ${f(.5+wig)} Q1 3.4 5 0 Z" fill="#06222a" stroke="${TL}" stroke-width="1.1" stroke-linejoin="round"/><circle cx="2.6" cy="-.6" r=".6" fill="#eafffb"/></g>`;}
window.fishTop=fishTop;
window.sirenTop=function(ph,amp,t,atk,rng){
 const A=(atk==null?0:atk),pu=atk==null?0:(A<.16?Math.sin(A/.16*1.5708):Math.pow(Math.max(0,1-(A-.16)/.55),1.6));rng=rng||60;
 const s0=Math.sin(ph),s=Math.sign(s0)*Math.pow(Math.abs(s0),.7),c=Math.cos(ph);
 const stride=15*amp, tw=14*amp*s;
 const breathe=1+.025*Math.sin(t*2.1)*(1-Math.min(1,amp)), bob=1+.05*amp*Math.cos(ph*2)+.09*pu;
 // длинный хвост волос: тянется назад, волной; на шаге подпрыгивает
 const L=30+9*amp+7*pu+1.5*Math.sin(t*2)+3*amp*Math.cos(ph*2+.8), fl=.6+amp*.9;
 const P=i=>{const k=i/5;return [-6-L*k, (5.5*Math.sin(t*3.2-k*4.2)+4*amp*Math.sin(ph-k*3.5))*k*fl];};
 const pts=[0,1,2,3,4,5].map(P), wd=[6.2,6.6,6,5,3.6,.6];
 let up='',dn='';pts.forEach((p,i)=>{up+=(i?'L':'M')+f(p[0])+' '+f(p[1]-wd[i]);});for(let i=5;i>=0;i--)dn+='L'+f(pts[i][0])+' '+f(pts[i][1]+wd[i]);
 const tail=`<path d="${up}${dn}Z" fill="#06222a" fill-opacity=".9" stroke="${TL}" stroke-width="1.8" stroke-linejoin="round"/>
  <path d="M${f(pts[0][0])} ${f(pts[0][1]-2.4)} ${pts.slice(1,5).map((p,i)=>'L'+f(p[0])+' '+f(p[1]-2.4*(1-i/5))).join(' ')} M${f(pts[0][0])} ${f(pts[0][1]+2.4)} ${pts.slice(1,5).map((p,i)=>'L'+f(p[0])+' '+f(p[1]+2.4*(1-i/5))).join(' ')}" stroke="${TL}" stroke-width=".8" opacity=".55" fill="none"/>
  <path d="M${f(pts[3][0])} ${f(pts[3][1]-wd[3])} L${f(pts[4][0])} ${f(pts[4][1]-wd[4])} L${f(pts[5][0])} ${f(pts[5][1])} L${f(pts[4][0])} ${f(pts[4][1]+wd[4])} L${f(pts[3][0])} ${f(pts[3][1]+wd[3])}" stroke="${PK}" stroke-width="2" fill="none" stroke-linejoin="round" stroke-linecap="round"/>`;
 const boot=(y,k)=>{const x=3+stride*k*s;const lift=Math.max(0,k*c)*amp,sc=1+.24*lift;
  return `<g transform="translate(${f(x)},${y}) scale(${f(sc)})"><ellipse cx="0" cy="0" rx="8.5" ry="5" fill="#04161a" stroke="${TL}" stroke-width="1.6"/><path d="M-5 -4 L-10.5 -5.5 L-8 -2 M-5 4 L-10.5 5.5 L-8 2" stroke="${TL}" stroke-width="1.1" fill="none" stroke-linejoin="round"/><path d="M4.5 -3.6 Q8.6 0 4.5 3.6" stroke="${PK}" stroke-width="1.5" fill="none"/></g>`;};
 // руки: левая (y<0) машет, правая держит стойку-трезубец перед собой
 const armL=()=>{const hx=7-13*amp*s, hy=-20.5, ex=-2-3*amp*s, d=`M0 -16.5 Q${f(ex)} -22.5 ${f(hx)} ${hy}`;
  return `<path d="${d}" stroke="${TL}" stroke-width="6.4" stroke-linecap="round" fill="none"/><path d="${d}" stroke="#06222a" stroke-width="4" stroke-linecap="round" fill="none"/><path d="M${f(ex-1)} -24 l-4 -3.5 l1 3.5 l-3 -.5" stroke="${TL}" stroke-width="1" fill="none" stroke-linejoin="round"/><circle cx="${f(hx)}" cy="${hy}" r="2.2" fill="#bff7ee"/>`;};
 const sw=2.5*amp*s+6*pu, mx=12+sw, my=17;
 const armR=()=>{const d=`M0 16.5 Q3 23 ${f(mx-1)} ${my+1}`;
  return `<path d="${d}" stroke="${TL}" stroke-width="6.4" stroke-linecap="round" fill="none"/><path d="${d}" stroke="#06222a" stroke-width="4" stroke-linecap="round" fill="none"/><path d="M1 24 l-4 3.5 l1 -3.5 l-3 .5" stroke="${TL}" stroke-width="1" fill="none" stroke-linejoin="round"/>`;};
 // стойка-трезубец с микрофоном: лежит вдоль взгляда справа
 const mic=`<g transform="translate(${f(sw)},0)"><path d="M-12 ${my+3} L22 ${my-1}" stroke="${TL}" stroke-width="1.8" stroke-linecap="round"/><path d="M-12 ${my+3} l-7 1 M-13 ${my+3} q-3 -4 -8 -3.4 M-13 ${my+3.4} q-2 4.4 -7 5.4" stroke="${TL}" stroke-width="1.5" fill="none" stroke-linecap="round"/><ellipse cx="25.5" cy="${my-1.5}" rx="5" ry="3.8" fill="#06222a" stroke="${TL}" stroke-width="1.5"/><path d="M22.5 ${my-4} L22.5 ${my+1} M25.5 ${my-5.2} L25.5 ${my+2.2} M28.5 ${my-4} L28.5 ${my+1}" stroke="${TL}" stroke-width=".8" opacity=".8"/><circle cx="${f(mx-1)}" cy="${my+1}" r="2.3" fill="#bff7ee"/></g>`;
 // песня: кольца от микрофона
 let rings='';for(let j=0;j<2;j++){const u=((t*.8)+j*.5)%1;rings+=`<circle cx="${f(26+sw)}" cy="${my-1.5}" r="${f(5+15*u)}" fill="none" stroke="${TL}" stroke-width="${f(1.4*(1-u))}" opacity="${f(.7*(1-u))}"/>`;}
 if(atk!=null){const e=1-Math.pow(1-A,2.2),r=14+(rng-14)*e,al=Math.pow(1-A,.8);
  rings+=`<circle cx="0" cy="0" r="${f(r)}" fill="none" stroke="${TL}" stroke-width="${f(1+4.5*al)}" opacity="${f(al)}"/><circle cx="0" cy="0" r="${f(r*.84)}" fill="none" stroke="${PK}" stroke-width="${f(.6+2*al)}" opacity="${f(al*.8)}"/><circle cx="0" cy="0" r="${f(r*.66)}" fill="none" stroke="${TL}" stroke-width="${f(.5+1.4*al)}" opacity="${f(al*.5)}"/>`;
  for(let q=0;q<10;q++){const an=q*.628+.3,rr=r+3;rings+=`<path d="M${f(Math.cos(an)*rr)} ${f(Math.sin(an)*rr)} l${f(Math.cos(an)*7*al)} ${f(Math.sin(an)*7*al)}" stroke="#eafffb" stroke-width="1.3" stroke-linecap="round" opacity="${f(al)}"/>`;}
  if(A<.3)rings+=`<circle cx="${f(26+sw)}" cy="${my-1.5}" r="${f(6+10*A/.3)}" fill="#eafffb" opacity="${f(.5*(1-A/.3))}"/>`;}
 const fishR=40+ (atk!=null?10*pu:0);
 const fish=[0,1,2].map(i=>{const a=-t*(1.3+i*.12)+i*2.09, r=fishR+5*Math.sin(t*1.3+i*2);return fishTop(Math.cos(a)*r-3,Math.sin(a)*r,a*180/Math.PI-90,Math.sin(t*9+i*2)*1.2,1);}).join('');
 return `
 <ellipse cx="-4" cy="5" rx="22" ry="21" fill="#000" opacity="${(typeof BARE!='undefined')?0:.32}" filter="url(#sh)"/>
 <g filter="url(#bloom)">
  ${boot(-8.5,1)}${boot(8.5,-1)}
  <g transform="translate(${f(1.3*amp*Math.cos(ph*2))},${f(-2*amp*s)}) scale(${f(bob*breathe)})">
   <g transform="rotate(${f(-tw*.45)})"><ellipse cx="-1" cy="0" rx="12" ry="16" fill="${DK}" stroke="${PK}" stroke-width="1.7"/>
    <path d="M-9 -8 q3 3 6 0 q3 3 6 0 q3 3 6 0 M-10 0 q3.5 3 7 0 q3.5 3 7 0 q3.5 3 7 0 M-9 8 q3 3 6 0 q3 3 6 0 q3 3 6 0" stroke="${TL}" stroke-width=".8" opacity=".55" fill="none"/></g>
   <g transform="rotate(${f(tw)})">
    ${armL()}${armR()}${mic}
    <ellipse cx="0" cy="-15.5" rx="5.8" ry="4.8" fill="url(#sskin)"/><ellipse cx="0" cy="15.5" rx="5.8" ry="4.8" fill="url(#sskin)"/>
    <ellipse cx="0" cy="0" rx="8.5" ry="14" fill="${DK}" stroke="${TL}" stroke-width="1.3"/>
    <path d="M-5 -7 q2.5 2.6 5 0 q2.5 2.6 5 0 M-5 0 q2.5 2.6 5 0 q2.5 2.6 5 0 M-5 7 q2.5 2.6 5 0 q2.5 2.6 5 0" stroke="${TL}" stroke-width=".8" opacity=".6" fill="none"/>
    <path d="M6 -9 Q9.5 0 6 9" stroke="${PK}" stroke-width="1.8" fill="none" stroke-linecap="round"/>
   </g>
   <g transform="translate(3,0) rotate(${f(-tw*.35+2*Math.sin(t*1.3)*(1-Math.min(1,amp)))})">
    ${tail}
    <path d="M-1 -10.5 l-3.5 -6.5 l5 3.5 l1 -4.5 l3 6 M-1 10.5 l-3.5 6.5 l5 -3.5 l1 4.5 l3 -6" fill="#06222a" stroke="${TL}" stroke-width="1.2" stroke-linejoin="round"/>
    <ellipse cx="6" cy="0" rx="9.4" ry="10.2" fill="url(#sface)" stroke="#d9fff8" stroke-width=".9"/>
    <path d="M9 -10.4 Q-2 -14 -9.5 -6 Q-13 0 -9.5 6 Q-2 14 9 10.4 Q4.5 5 5 0 Q4.5 -5 9 -10.4 Z" fill="${DK2}" stroke="${TL}" stroke-width="1.8" stroke-linejoin="round"/>
    <path d="M6 -9.5 Q-2 -11 -8 -5 M5 -6 Q-2 -7 -9 -1.5 M5 6 Q-2 7 -9 1.5 M6 9.5 Q-2 11 -8 5 M4.6 0 L-10 0" stroke="${TL}" stroke-width=".8" opacity=".65" fill="none"/>
    <path d="M-3 7.5 Q1 10.5 6 10 M-4 9.6 Q1 12.4 5 12" stroke="${TL}" stroke-width=".7" opacity=".5" fill="none" stroke-dasharray="1.2 1.2"/>
    <circle cx="-8" cy="0" r="3.4" fill="#06222a" stroke="${PK}" stroke-width="1.6"/>
    <g fill="#04161a"><ellipse cx="9.4" cy="-4.2" rx="1.6" ry="2.2"/><ellipse cx="9.4" cy="4.2" rx="1.6" ry="2.2"/></g>
    <path d="M7.8 -6.4 L6.6 -8.2 M7.8 6.4 L6.6 8.2" stroke="#04161a" stroke-width="1.1" stroke-linecap="round"/>
    <circle cx="9.9" cy="-4.7" r=".6" fill="#fff"/><circle cx="9.9" cy="3.7" r=".6" fill="#fff"/>
    <ellipse cx="13.6" cy="0" rx="1.1" ry="1.9" fill="${PK}"/>
   </g>
  </g>
  ${(typeof BARE!='undefined')?'':rings+fish}
 </g>`;
};
window.SIREN_DEFS=`<radialGradient id="sface" cx=".65" cy=".5" r=".8"><stop offset="0" stop-color="#d8fff6"/><stop offset="1" stop-color="#4fb5ac"/></radialGradient><radialGradient id="sskin" cx=".6" cy=".5" r=".7"><stop offset="0" stop-color="#c9fff3"/><stop offset="1" stop-color="#3d9c96"/></radialGradient>`;
})();
