// Фонарщица, вид сверху, смотрит вправо (+x). Поле 128x128, центр (0,0).
// ph — фаза шага, amp — 0 стоит, 1 идёт, t — время (сек), atk — 0..1 бросок фонаря, rng — дальность.
(function(){
const LM='#b4ff5a',OR='#ffa030',DK='#06120a',DK2='#10240f';
const rn=i=>{const x=Math.sin(i*127.1+5.1)*43758.5453;return x-Math.floor(x)};
const lantern=(x,y,s,fl)=>`<g transform="translate(${f(x)},${f(y)}) scale(${f(s)})"><circle r="${f(13+3*fl)}" fill="url(#lglow)" opacity="${f(.6*fl+.2)}"/><circle r="5" fill="#3a1c02" stroke="${OR}" stroke-width="1.5"/><path d="M-5 0 L5 0 M0 -5 L0 5 M-3.6 -3.6 L3.6 3.6 M-3.6 3.6 L3.6 -3.6" stroke="${OR}" stroke-width=".6" opacity=".7"/><circle r="${f(2.2+.5*fl)}" fill="#fff3c8"/></g>`;
window.lampTop=function(ph,amp,t,atk,rng){
 const A=(atk==null?0:atk),pu=atk==null?0:(A<.14?Math.sin(A/.14*1.5708):Math.pow(Math.max(0,1-(A-.14)/.4),1.6));rng=rng||60;
 const s0=Math.sin(ph),s=Math.sign(s0)*Math.pow(Math.abs(s0),.7),c=Math.cos(ph);
 const stride=15*amp, tw=14*amp*s, still=1-Math.min(1,amp);
 const breathe=1+.025*Math.sin(t*2.1)*still, bob=1+.05*amp*Math.cos(ph*2)+.07*pu;
 const fl=.75+.15*Math.sin(t*9)+.1*Math.sin(t*23+1);
 // коса: длинная, тянется назад волной, на конце оранжевый бант
 const L=27+8*amp+6*pu+1.5*Math.sin(t*2)+3*amp*Math.cos(ph*2+.8), fw=.6+amp*.9;
 const P=i=>{const k=i/5;return [-7-L*k,(5*Math.sin(t*3-k*4)+4*amp*Math.sin(ph-k*3.4))*k*fw];};
 const pts=[0,1,2,3,4,5].map(P);
 let braid='';pts.forEach((p,i)=>{if(i<5){const r=4.2-i*.5;braid+=`<ellipse cx="${f((p[0]+pts[i+1][0])/2)}" cy="${f((p[1]+pts[i+1][1])/2)}" rx="${f(L/10+1.6)}" ry="${f(r)}" fill="#d9ffae" stroke="${LM}" stroke-width="1.3" transform="rotate(${f((i%2?18:-18))} ${f((p[0]+pts[i+1][0])/2)} ${f((p[1]+pts[i+1][1])/2)})"/>`;}});
 const e5=pts[5];braid+=`<path d="M${f(e5[0])} ${f(e5[1])} l-5 -5 l0 4 Z M${f(e5[0])} ${f(e5[1])} l-5 5 l0 -4 Z" fill="${OR}" stroke="${OR}" stroke-width="1" stroke-linejoin="round"/><path d="M${f(e5[0])} ${f(e5[1])} l-6 0" stroke="#d9ffae" stroke-width="2.4" stroke-linecap="round"/>`;
 // фалды фрака: два хвоста за спиной
 const T=13+7*amp+1.2*Math.sin(t*1.9)+5*pu, wv=k=>(2*Math.sin(t*2.6-k*2.2)*(.4+.6*still)+3.2*amp*Math.sin(ph-k*2.5));
 const tails=`<path d="M-3 -12 Q${f(-8-T*.5)} ${f(-16+wv(1))} ${f(-10-T)} ${f(-11+wv(2))} Q${f(-7-T*.5)} ${f(-5+wv(1.5))} -6 -2 Z M-3 12 Q${f(-8-T*.5)} ${f(16+wv(3))} ${f(-10-T)} ${f(11+wv(4))} Q${f(-7-T*.5)} ${f(5+wv(3.5))} -6 2 Z" fill="${DK}" stroke="${LM}" stroke-width="1.6" stroke-linejoin="round"/><path d="M-5 -9 L${f(-8-T*.75)} ${f(-10+wv(2))} M-5 9 L${f(-8-T*.75)} ${f(10+wv(4))}" stroke="${LM}" stroke-width=".8" opacity=".5"/>`;
 const boot=(y,k)=>{const x=3+stride*k*s;const lift=Math.max(0,k*c)*amp,sc=1+.24*lift;
  return `<g transform="translate(${f(x)},${y}) scale(${f(sc)})"><ellipse cx="0" cy="0" rx="8.4" ry="4.8" fill="${DK}" stroke="${LM}" stroke-width="1.5"/><path d="M-3 -2.6 L0 2.6 L3 -2.6 M-3 2.6 L0 -2.6 L3 2.6" stroke="${OR}" stroke-width=".9" fill="none"/></g>`;};
 // правая рука (y>0) свободна, машет на ходу
 const rsw=-11*amp*s, rx=7+rsw, ry=20.5;
 const armR=`<path d="M0 15.5 Q${f(-1+rsw*.3)} 22 ${f(rx)} ${ry}" stroke="${LM}" stroke-width="6.2" stroke-linecap="round" fill="none"/><path d="M0 15.5 Q${f(-1+rsw*.3)} 22 ${f(rx)} ${ry}" stroke="${DK}" stroke-width="4" stroke-linecap="round" fill="none"/><circle cx="${f(rx)}" cy="${ry}" r="2.4" fill="url(#lskin)"/><path d="M${f(rx-3.4)} ${ry-3} L${f(rx-3.4)} ${ry+3}" stroke="${OR}" stroke-width="1.4" stroke-linecap="round"/>`;
 // левая рука (y<0) держит шест с фонарём; при броске шест хлёстко идёт вперёд
 const sw=3*amp*s, hx=9+sw+3*pu, hy=-18.5;
 const pa=(-16+4*Math.sin(t*1.7)*still+5*amp*c)-(atk==null?0:(A<.14?-40*(A/.14):-40+70*Math.min(1,(A-.14)/.18))*(A<.6?1:Math.max(0,1-(A-.6)/.3)));
 const pr=pa*Math.PI/180, tipx=hx+Math.cos(pr)*26, tipy=hy+Math.sin(pr)*26;
 const armL=`<path d="M0 -15.5 Q2 -22 ${f(hx)} ${hy}" stroke="${LM}" stroke-width="6.2" stroke-linecap="round" fill="none"/><path d="M0 -15.5 Q2 -22 ${f(hx)} ${hy}" stroke="${DK}" stroke-width="4" stroke-linecap="round" fill="none"/><path d="M${f(hx-4)} ${hy-3} L${f(hx-4)} ${hy+3}" stroke="${OR}" stroke-width="1.4" stroke-linecap="round"/>`;
 const hasL=atk==null||A<.2||A>.78;
 const lq=3*Math.sin(t*2.6)+4*amp*c;
 const pole=`<path d="M${f(hx-Math.cos(pr)*9)} ${f(hy-Math.sin(pr)*9)} L${f(tipx)} ${f(tipy)}" stroke="${LM}" stroke-width="2.2" stroke-linecap="round"/><path d="M${f(tipx)} ${f(tipy)} q3 -1 3 2.4" stroke="${LM}" stroke-width="1.4" fill="none" stroke-linecap="round"/><circle cx="${f(hx)}" cy="${hy}" r="2.5" fill="url(#lskin)"/>${hasL?lantern(tipx+4+lq*.3,tipy+3+lq*.4,(A>.78&&atk!=null)?(A-.78)/.22:1,fl):''}`;
 // бросок: фонарь летит дугой, падает и разливается пятном жгучего света
 let shot='';
 if(atk!=null&&A>=.2){const tx=rng+12,ty=2, x0=tipx+4,y0=tipy+3;
  if(A<.5){const k=(A-.2)/.3, x=x0+(tx-x0)*k, y=y0+(ty-y0)*k, hgt=Math.sin(k*3.1416);
   for(let q=1;q<5;q++){const kk=Math.max(0,k-q*.06);shot+=`<circle cx="${f(x0+(tx-x0)*kk)}" cy="${f(y0+(ty-y0)*kk)}" r="${f(3.4-q*.6)}" fill="${OR}" opacity="${f(.5-q*.1)}"/>`;}
   shot+=`<ellipse cx="${f(x)}" cy="${f(y+3)}" rx="${f(5-2*hgt)}" ry="${f(3-1.2*hgt)}" fill="#000" opacity=".3"/>`+lantern(x,y-0*hgt,1+.45*hgt,1);}
  else{const k=(A-.5)/.5, R=24, grow=Math.min(1,k/.18), al=k<.7?1:1-(k-.7)/.3;
   shot+=`<circle cx="${tx}" cy="${ty}" r="${f(R*grow*1.5)}" fill="url(#lpool)" opacity="${f(.9*al)}"/><circle cx="${tx}" cy="${ty}" r="${f(R*grow)}" fill="none" stroke="${OR}" stroke-width="${f(1.6+2*(1-grow))}" opacity="${f(al)}"/><circle cx="${tx}" cy="${ty}" r="${f(R*grow*.62)}" fill="none" stroke="${LM}" stroke-width="1" opacity="${f(.7*al)}" stroke-dasharray="3 3"/>`;
   if(k<.2)shot+=`<circle cx="${tx}" cy="${ty}" r="${f(6+22*k/.2)}" fill="#fff3c8" opacity="${f(.8*(1-k/.2))}"/>`;
   for(let q=0;q<7;q++){const an=q*.898+.4,rr=R*grow*(.35+.6*rn(q*3)),fh=(4+4*rn(q+Math.floor(t*12)))*al,x=tx+Math.cos(an)*rr,y=ty+Math.sin(an)*rr;
    shot+=`<path d="M${f(x-2)} ${f(y)} Q${f(x-2.4)} ${f(y-fh*.5)} ${f(x)} ${f(y-fh)} Q${f(x+2.4)} ${f(y-fh*.5)} ${f(x+2)} ${f(y)} Z" fill="${q%2?OR:'#ffd98a'}" opacity="${f(al)}"/>`;}}}
 const flies=[0,1,2].map(i=>{const a=t*(1.5+i*.2)+i*2.09, r=38+6*Math.sin(t*2.1+i*2), x=Math.cos(a)*r-3, y=Math.sin(a)*r, b=.5+.5*Math.sin(t*5+i*2);return `<circle cx="${f(x)}" cy="${f(y)}" r="${f(3.5+2*b)}" fill="${LM}" opacity="${f(.18+.2*b)}"/><circle cx="${f(x)}" cy="${f(y)}" r="1.5" fill="#f1ffd0"/>`;}).join('');
 return `
 <ellipse cx="-4" cy="5" rx="21" ry="20" fill="#000" opacity="${(typeof BARE!='undefined')?0:.32}" filter="url(#sh)"/>
 <g filter="url(#bloom)">
  ${boot(-8,1)}${boot(8,-1)}
  <g transform="translate(${f(1.3*amp*Math.cos(ph*2))},${f(-2*amp*s)}) scale(${f(bob*breathe)})">
   <g transform="rotate(${f(-tw*.4)})">${tails}<ellipse cx="-1" cy="0" rx="9.5" ry="13" fill="${DK}" stroke="${LM}" stroke-width="1.4"/><path d="M-1 -13 Q-4 0 -1 13" stroke="${OR}" stroke-width="1.5" fill="none"/></g>
   <g transform="rotate(${f(tw)})">
    ${armL}${armR}
    <ellipse cx="0" cy="-14.8" rx="5.6" ry="4.6" fill="${DK}" stroke="${LM}" stroke-width="1.4"/><ellipse cx="0" cy="14.8" rx="5.6" ry="4.6" fill="${DK}" stroke="${LM}" stroke-width="1.4"/>
    <ellipse cx="0" cy="0" rx="8" ry="13" fill="${DK}" stroke="${LM}" stroke-width="1.4"/>
    <path d="M3 -7 Q8.6 0 3 7 Z" fill="${DK2}" stroke="${OR}" stroke-width="1"/>
    <path d="M5 -3 L5 3" stroke="${OR}" stroke-width="1.2" stroke-dasharray="1.2 1.4"/>
    ${pole}
   </g>
   <g transform="translate(3,0) rotate(${f(-tw*.35+2*Math.sin(t*1.3)*still)})">
    ${braid}
    <ellipse cx="5.5" cy="0" rx="8.8" ry="9.2" fill="url(#lface)" stroke="#f1ffd0" stroke-width=".9"/>
    <path d="M8 -9.6 Q-1 -12.5 -7.5 -6.5 Q-10.5 0 -7.5 6.5 Q-1 12.5 8 9.6 Q4.6 5 5 0 Q4.6 -5 8 -9.6 Z" fill="#d9ffae" stroke="${LM}" stroke-width="1.5" stroke-linejoin="round"/>
    <g fill="${DK}"><ellipse cx="11.2" cy="-4" rx="1.5" ry="2.1"/><ellipse cx="11.2" cy="4" rx="1.5" ry="2.1"/></g>
    <path d="M9.6 -6.2 L8.4 -8 M9.6 6.2 L8.4 8" stroke="${DK}" stroke-width="1.1" stroke-linecap="round"/>
    <circle cx="11.7" cy="-4.5" r=".6" fill="#fff"/><circle cx="11.7" cy="3.5" r=".6" fill="#fff"/>
    <ellipse cx="14" cy="0" rx="1" ry="1.8" fill="${OR}"/>
    <ellipse cx="0" cy="0" rx="9.6" ry="10" fill="${DK}" stroke="${LM}" stroke-width="1.7"/>
    <ellipse cx="0" cy="0" rx="6.2" ry="6.5" fill="${DK2}" stroke="${OR}" stroke-width="2"/>
    <ellipse cx="0" cy="0" rx="4" ry="4.2" fill="${DK}" stroke="${LM}" stroke-width=".9"/>
    <path d="M4.6 -4.6 q${f(2+fl)} -1.5 1.4 -${f(4.4+fl*1.5)} q3.4 2.4 1.4 5.4 Z" fill="${OR}" stroke="#ffd98a" stroke-width=".7"/>
   </g>
  </g>
  ${(typeof BARE!='undefined')?'':shot+flies}
 </g>`;
};
window.LAMP_DEFS=`<radialGradient id="lface" cx=".7" cy=".5" r=".8"><stop offset="0" stop-color="#f4ffe0"/><stop offset="1" stop-color="#8fd44a"/></radialGradient><radialGradient id="lskin" cx=".6" cy=".5" r=".7"><stop offset="0" stop-color="#f1ffd0"/><stop offset="1" stop-color="#8fd44a"/></radialGradient><radialGradient id="lglow" cx=".5" cy=".5" r=".5"><stop offset="0" stop-color="#ffd27a" stop-opacity=".9"/><stop offset=".4" stop-color="#ffa030" stop-opacity=".35"/><stop offset="1" stop-color="#ffa030" stop-opacity="0"/></radialGradient><radialGradient id="lpool" cx=".5" cy=".5" r=".5"><stop offset="0" stop-color="#ffe9a0" stop-opacity=".75"/><stop offset=".45" stop-color="#ffa030" stop-opacity=".4"/><stop offset=".75" stop-color="#b4ff5a" stop-opacity=".15"/><stop offset="1" stop-color="#b4ff5a" stop-opacity="0"/></radialGradient>`;
})();
