// Механик, вид сверху, смотрит вправо (+x). Поле 128x128, центр (0,0).
// ph — фаза шага, amp — 0 стоит, 1 идёт, t — время (сек), atk — 0..1 удар молнией, rng — дальность.
(function(){
const BL='#6fd8ff',OR='#ff9a4a',DK='#05121a',DK2='#0b1f2a';
const rn=i=>{const x=Math.sin(i*127.1+11.7)*43758.5453;return x-Math.floor(x)};
function nutTop(x,y,a,s){let d='';for(let k=0;k<6;k++){const an=k*1.0472;d+=(k?'L':'M')+f(Math.cos(an)*4.2)+' '+f(Math.sin(an)*4.2);}return `<g transform="translate(${f(x)},${f(y)}) rotate(${f(a)}) scale(${s})"><path d="${d}Z" fill="${DK}" stroke="${BL}" stroke-width="1.3" stroke-linejoin="round"/><circle r="1.5" fill="none" stroke="${OR}" stroke-width="1"/></g>`;}
// ломаная молния от (x0,y0) до (x1,y1), seed меняет излом
function bolt(x0,y0,x1,y1,seed,amp,n){let d='M'+f(x0)+' '+f(y0);const dx=x1-x0,dy=y1-y0,L=Math.hypot(dx,dy)||1,nx=-dy/L,ny=dx/L;for(let i=1;i<n;i++){const k=i/n,o=(rn(seed+i*7.3)-.5)*2*amp*Math.sin(k*3.1416);d+=' L'+f(x0+dx*k+nx*o)+' '+f(y0+dy*k+ny*o);}return d+' L'+f(x1)+' '+f(y1);}
window.mechanicTop=function(ph,amp,t,atk,rng){
 const A=(atk==null?0:atk),pu=atk==null?0:(A<.12?Math.sin(A/.12*1.5708):Math.pow(Math.max(0,1-(A-.12)/.6),1.5));rng=rng||60;
 const s0=Math.sin(ph),s=Math.sign(s0)*Math.pow(Math.abs(s0),.7),c=Math.cos(ph);
 const stride=16*amp, tw=15*amp*s, still=1-Math.min(1,amp);
 const breathe=1+.025*Math.sin(t*2.1)*still, bob=1+.05*amp*Math.cos(ph*2)+.06*pu;
 const sd=Math.floor(t*18);
 // концы завязанного комбинезона тянутся назад и болтаются
 const L=9+6*amp+1.2*Math.sin(t*2)+2*amp*Math.cos(ph*2+.8), wv=k=>(1.8*Math.sin(t*3-k*2)*(.4+.6*still)+3*amp*Math.sin(ph-k*2.4));
 const tails=`<path d="M-7 -4 Q${f(-9-L*.5)} ${f(-6+wv(1))} ${f(-9-L)} ${f(-4+wv(2))} L${f(-8-L)} ${f(-.5+wv(2))} Q${f(-9-L*.5)} ${f(-1+wv(1))} -7 0 Z M-7 4 Q${f(-9-L*.5)} ${f(6+wv(3))} ${f(-9-L)} ${f(4+wv(4))} L${f(-8-L)} ${f(.5+wv(4))} Q${f(-9-L*.5)} ${f(1+wv(3))} -7 0 Z" fill="${DK}" stroke="${BL}" stroke-width="1.4" stroke-linejoin="round"/>`;
 const boot=(y,k)=>{const x=3+stride*k*s;const lift=Math.max(0,k*c)*amp,sc=1+.24*lift;
  return `<g transform="translate(${f(x)},${y}) scale(${f(sc)})"><ellipse cx="0" cy="0" rx="9.4" ry="5.6" fill="${DK}" stroke="${OR}" stroke-width="1.7"/><ellipse cx="-.5" cy="0" rx="6.4" ry="3.4" fill="${DK2}" stroke="${BL}" stroke-width="1.1"/><path d="M-1 -2.6 L-1 2.6 M2 -2.4 L2 2.4" stroke="${BL}" stroke-width=".7" opacity=".7"/></g>`;};
 // левая рука (y<0): гаечный ключ, на ходу машет им
 const wsw=-10*amp*s-4*pu, wx=9+wsw, wy=-20.5;
 const armL=`<path d="M0 -16 Q${f(1+wsw*.3)} -22.5 ${f(wx)} ${wy}" stroke="${BL}" stroke-width="6.6" stroke-linecap="round" fill="none"/><path d="M0 -16 Q${f(1+wsw*.3)} -22.5 ${f(wx)} ${wy}" stroke="url(#mskin)" stroke-width="4.6" stroke-linecap="round" fill="none"/>`;
 const wrench=`<g transform="translate(${f(wx)},${wy}) rotate(${f(-14-10*amp*s)})"><path d="M-9 0 L13 0" stroke="${BL}" stroke-width="4.6" stroke-linecap="round"/><path d="M-9 0 L13 0" stroke="${DK}" stroke-width="2.6" stroke-linecap="round"/><path d="M13 -3.4 Q20 -6.5 21.5 -2 L17 -1.6 L17 1.6 L21.5 2 Q20 6.5 13 3.4 Z" fill="${DK}" stroke="${BL}" stroke-width="1.5" stroke-linejoin="round"/><circle cx="-9" cy="0" r="2.4" fill="${DK}" stroke="${BL}" stroke-width="1.3"/><circle cx="1" cy="0" r="2.9" fill="${DK}" stroke="${OR}" stroke-width="1.3"/></g>`;
 // правая рука (y>0): перчатка-катушка, искрит; при ударе выбрасывается вперёд
 const gsw=3*amp*s+9*pu, gx=14+gsw, gy=18-2*pu;
 const armR=`<path d="M0 16 Q3 23 ${f(gx-4)} ${f(gy+1)}" stroke="${BL}" stroke-width="6.6" stroke-linecap="round" fill="none"/><path d="M0 16 Q3 23 ${f(gx-4)} ${f(gy+1)}" stroke="url(#mskin)" stroke-width="4.6" stroke-linecap="round" fill="none"/>`;
 let arcs='';for(let j=0;j<3;j++){const an=(rn(sd+j*5)-.5)*2.6,r=6+5*rn(sd+j*9)+6*pu;arcs+=`<path d="${bolt(gx+3,gy,gx+3+Math.cos(an)*r,gy+Math.sin(an)*r,sd+j*13,2.2,4)}" stroke="${j==1?OR:'#e6f8ff'}" stroke-width="1" fill="none" stroke-linecap="round" stroke-linejoin="round" opacity="${f(.55+.45*rn(sd+j))}"/>`;}
 const glove=`<g><circle cx="${f(gx+2)}" cy="${f(gy)}" r="${f(9+2*rn(sd)+8*pu)}" fill="url(#mglow)" opacity="${f(.5+.3*rn(sd+3)+.2*pu)}"/><rect x="${f(gx-7)}" y="${f(gy-4)}" width="8" height="8" rx="2.4" fill="${DK}" stroke="${BL}" stroke-width="1.4"/><path d="M${f(gx-5)} ${f(gy-4)} L${f(gx-5)} ${f(gy+4)} M${f(gx-2.6)} ${f(gy-4)} L${f(gx-2.6)} ${f(gy+4)}" stroke="${OR}" stroke-width="1.3"/><circle cx="${f(gx+2.4)}" cy="${f(gy)}" r="3.6" fill="${DK}" stroke="${BL}" stroke-width="1.5"/><circle cx="${f(gx+2.4)}" cy="${f(gy)}" r="1.5" fill="#e6f8ff"/>${arcs}</g>`;
 // удар: молния в цель и два перескока, вспышки в точках
 let shot='';
 if(atk!=null&&A>.04&&A<.8){const al=A<.5?1:1-(A-.5)/.3, x0=gx+5,y0=gy, T=[[rng+14,gy-2],[rng+2,gy-34],[rng-20,gy+26]];
  const seg=(a,b,k,w)=>`<path d="${bolt(a[0],a[1],b[0],b[1],sd*3+k*17,7,7)}" stroke="${BL}" stroke-width="${f(w+3)}" fill="none" stroke-linejoin="round" stroke-linecap="round" opacity="${f(.35*al)}"/><path d="${bolt(a[0],a[1],b[0],b[1],sd*3+k*17,7,7)}" stroke="#f2fbff" stroke-width="${f(w)}" fill="none" stroke-linejoin="round" stroke-linecap="round" opacity="${f(al)}"/>`;
  shot+=seg([x0,y0],T[0],0,2.2);
  if(A>.14)shot+=seg(T[0],T[1],1,1.6);
  if(A>.24)shot+=seg(T[0],T[2],2,1.6);
  T.forEach((p,i)=>{const st=[.06,.14,.24][i];if(A<st)return;const k=Math.min(1,(A-st)/.45);
   shot+=`<circle cx="${f(p[0])}" cy="${f(p[1])}" r="${f(3+11*k)}" fill="none" stroke="${i?OR:BL}" stroke-width="${f(2.6*(1-k))}" opacity="${f(1-k)}"/><circle cx="${f(p[0])}" cy="${f(p[1])}" r="${f(5*(1-k))}" fill="#f2fbff" opacity="${f(1-k)}"/>`;
   for(let q=0;q<5;q++){const an=q*1.257+rn(sd+q+i)*.8;shot+=`<path d="M${f(p[0]+Math.cos(an)*(4+9*k))} ${f(p[1]+Math.sin(an)*(4+9*k))} l${f(Math.cos(an)*5*(1-k))} ${f(Math.sin(an)*5*(1-k))}" stroke="#f2fbff" stroke-width="1.2" stroke-linecap="round" opacity="${f(1-k)}"/>`;}});}
 const nuts=[0,1].map(i=>{const a=t*(1.2+i*.2)+i*3.14, r=41+4*Math.sin(t*1.4+i*2);return nutTop(Math.cos(a)*r-3,Math.sin(a)*r,t*140*(i?1:-1),1);}).join('');
 // волосы: торчащие пряди назад и в стороны
 let hair='M2 -9.4';const HP=[[-3,-13.5],[-3.5,-9],[-9,-11.5],[-8,-6.5],[-13.5,-6],[-10.5,-2.5],[-15,0],[-10.5,2.5],[-13.5,6],[-8,6.5],[-9,11.5],[-3.5,9],[-3,13.5],[2,9.4]];
 HP.forEach((p,i)=>{const j=(i%2==0?1:0)*(1.2*Math.sin(t*4+i)+1.5*amp*Math.sin(ph*2+i));hair+=' L'+f(p[0]-j)+' '+f(p[1]);});
 return `
 <ellipse cx="-4" cy="5" rx="22" ry="21" fill="#000" opacity="${(typeof BARE!='undefined')?0:.32}" filter="url(#sh)"/>
 <g filter="url(#bloom)">
  ${boot(-8.5,1)}${boot(8.5,-1)}
  <g transform="translate(${f(1.3*amp*Math.cos(ph*2))},${f(-2*amp*s)}) scale(${f(bob*breathe)})">
   <g transform="rotate(${f(-tw*.4)})">${tails}<ellipse cx="-1" cy="0" rx="10" ry="13.5" fill="${DK}" stroke="${BL}" stroke-width="1.5"/><path d="M-1 -13.5 L-1 13.5" stroke="${OR}" stroke-width="1.6" opacity=".9"/><rect x="2" y="9" width="6" height="5" rx="1.2" fill="${DK}" stroke="${OR}" stroke-width="1.2"/></g>
   <g transform="rotate(${f(tw)})">
    <g><rect x="-17" y="-7.5" width="9" height="15" rx="2.6" fill="${DK2}" stroke="${BL}" stroke-width="1.5"/><path d="M-14.5 -4.5 L-10.5 -4.5 M-14.5 -1.5 L-10.5 -1.5 M-14.5 1.5 L-10.5 1.5" stroke="${OR}" stroke-width="1.2" stroke-linecap="round"/><circle cx="-12.5" cy="5" r="1.6" fill="${OR}" opacity="${f(.5+.5*Math.sin(t*6))}"/><path d="M-15 -7.5 L-20 -13" stroke="${BL}" stroke-width="1.1" stroke-linecap="round"/><circle cx="-20.4" cy="-13.4" r="1.5" fill="${OR}"/></g>
    ${armL}${armR}
    <ellipse cx="0" cy="-15.5" rx="6" ry="5" fill="url(#mskin)" stroke="${BL}" stroke-width="1.2"/><ellipse cx="0" cy="15.5" rx="6" ry="5" fill="url(#mskin)" stroke="${BL}" stroke-width="1.2"/>
    <ellipse cx="0" cy="0" rx="8.6" ry="13" fill="${DK}" stroke="${BL}" stroke-width="1.5"/>
    <path d="M-3 -9 L-9 0 L-3 9 Q0 0 -3 -9 Z" fill="${DK2}" stroke="${OR}" stroke-width="1.4" stroke-linejoin="round"/>
    ${wrench}${glove}
   </g>
   <g transform="translate(3,0) rotate(${f(-tw*.35+2*Math.sin(t*1.3)*still)})">
    <ellipse cx="5.5" cy="0" rx="8.8" ry="9" fill="url(#mface)" stroke="#e6f8ff" stroke-width=".9"/>
    <g fill="${DK}"><ellipse cx="11.2" cy="-4" rx="1.4" ry="2"/><ellipse cx="11.2" cy="4" rx="1.4" ry="${f(.6)}"/></g>
    <path d="M9.4 -6.4 L12.4 -6.9 M9.4 6.2 L12.6 5.6" stroke="#1f5f80" stroke-width="1.2" stroke-linecap="round"/>
    <circle cx="11.6" cy="-4.4" r=".55" fill="#fff"/>
    <path d="M13.8 -2.8 Q15.2 0 13.8 2.8" stroke="#1f5f80" stroke-width="1.1" fill="none" stroke-linecap="round"/>
    <path d="${hair} Q6 0 2 -9.4 Z" fill="#bfeaff" stroke="${BL}" stroke-width="1.4" stroke-linejoin="round"/>
    <path d="M-3 -13 L-3.4 -9.6 M-13 -6 L-10.6 -3 M-14.6 0 L-11 0 M-13 6 L-10.6 3 M-3 13 L-3.4 9.6 M-8.6 -11 L-8 -7 M-8.6 11 L-8 7" stroke="${OR}" stroke-width="1.5" stroke-linecap="round"/>
    <path d="M-2 -4 L-8 -2 M-2 0 L-9 0 M-2 4 L-8 2" stroke="#7cc4e6" stroke-width=".8" opacity=".8"/>
    <path d="M3.4 -9.2 Q6.4 0 3.4 9.2" stroke="${DK}" stroke-width="3.6" fill="none" stroke-linecap="round"/>
    <circle cx="6.2" cy="-4.2" r="3" fill="${DK2}" stroke="${OR}" stroke-width="1.5"/><circle cx="6.2" cy="4.2" r="3" fill="${DK2}" stroke="${OR}" stroke-width="1.5"/>
    <circle cx="6.8" cy="-4.8" r=".9" fill="#ffd9b0" opacity=".9"/><circle cx="6.8" cy="3.6" r=".9" fill="#ffd9b0" opacity=".9"/>
   </g>
  </g>
  ${(typeof BARE!='undefined')?'':shot+nuts}
 </g>`;
};
window.MECH_DEFS=`<radialGradient id="mface" cx=".7" cy=".5" r=".8"><stop offset="0" stop-color="#e9f9ff"/><stop offset="1" stop-color="#5fb4dc"/></radialGradient><linearGradient id="mskin" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#5fb4dc"/><stop offset="1" stop-color="#d6f3ff"/></linearGradient><radialGradient id="mglow" cx=".5" cy=".5" r=".5"><stop offset="0" stop-color="#bfeaff" stop-opacity=".9"/><stop offset=".4" stop-color="#6fd8ff" stop-opacity=".35"/><stop offset="1" stop-color="#6fd8ff" stop-opacity="0"/></radialGradient>`;
})();
