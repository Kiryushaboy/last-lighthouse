// Близняшка, вид сверху, смотрит вправо (+x). o: {c основной цвет, c2 цвет сестры, sg: -1|1 — сторона хвостика и пистолета, id}
(function(){
const GD='#ffd45a';
function heart(x,y,sc,al){return `<g transform="translate(${f(x)},${f(y)}) scale(${f(sc)})" opacity="${f(al)}"><path d="M0 3.6 C-7 -1.5 -3.4 -6.6 0 -3 C3.4 -6.6 7 -1.5 0 3.6 Z" fill="#2a1c05" stroke="${GD}" stroke-width="1.3" stroke-linejoin="round"/></g>`;}
window.heartTop=heart;
window.twinTop=function(ph,amp,t,o,atk,rng){
 const A=(atk==null?0:atk),pu=atk==null?0:(A<.16?Math.sin(A/.16*1.5708):Math.pow(Math.max(0,1-(A-.16)/.55),1.6));rng=rng||60;
 const C=o.c,C2=o.c2,sg=o.sg,DK=o.dk,DK2=o.dk2,id=o.id;
 const s0=Math.sin(ph),s=Math.sign(s0)*Math.pow(Math.abs(s0),.7),c=Math.cos(ph);
 const stride=15.5*amp, tw=15*amp*s-sg*7*pu;
 const breathe=1+.025*Math.sin(t*2.1+(sg>0?1:0))*(1-Math.min(1,amp)), bob=1+.055*amp*Math.cos(ph*2);
 const boot=(y,k)=>{const x=3+stride*k*s;const lift=Math.max(0,k*c)*amp,sc=1+.24*lift;
  return `<g transform="translate(${f(x)},${y}) scale(${f(sc)})"><ellipse cx="0" cy="0" rx="8.6" ry="5.3" fill="${DK}" stroke="${C}" stroke-width="1.7"/><path d="M-2.5 -4.6 L-2.5 4.6" stroke="${C}" stroke-width="1" opacity=".7"/><path d="M4.5 -3.8 Q8.8 0 4.5 3.8" stroke="${C2}" stroke-width="1.5" fill="none"/></g>`;};
 // свободная рука машет, вторая держит сигнальный пистолет впереди
 const free=-sg, k=free<0?1:-1;
 const hx=7-13.5*amp*k*s, hy=free*20.5, ex=-2-3*amp*k*s;
 const dF=`M0 ${free*16.5} Q${f(ex)} ${free*22.5} ${f(hx)} ${hy}`;
 const armF=`<path d="${dF}" stroke="${C}" stroke-width="6.4" stroke-linecap="round" fill="none"/><path d="${dF}" stroke="${DK2}" stroke-width="4" stroke-linecap="round" fill="none"/><circle cx="${f(hx)}" cy="${hy}" r="2.5" fill="url(#${id}skin)"/>`;
 const gw=2.2*amp*s*(sg>0?-1:1), gx=13+gw-6*pu, gy=sg*15.5;
 const dG=`M0 ${sg*16.5} Q3 ${sg*22} ${f(gx)} ${gy}`;
 const armG=`<path d="${dG}" stroke="${C}" stroke-width="6.4" stroke-linecap="round" fill="none"/><path d="${dG}" stroke="${DK2}" stroke-width="4" stroke-linecap="round" fill="none"/>
  <g transform="translate(${f(gx)},${gy})"><rect x="-1" y="-3.4" width="15" height="6.8" rx="2.4" fill="${DK}" stroke="${C}" stroke-width="1.5"/><rect x="12.5" y="-4.3" width="4.2" height="8.6" rx="1.6" fill="${DK}" stroke="${C2}" stroke-width="1.3"/><path d="M3 -3.4 L3 3.4 M7.5 -3.4 L7.5 3.4" stroke="${C}" stroke-width=".8" opacity=".7"/><circle cx="18.6" cy="0" r="${f(1.6+.7*Math.sin(t*6))}" fill="#fff" opacity=".85"/><circle cx="0" cy="0" r="2.5" fill="url(#${id}skin)"/></g>`;
 // хвостик сбоку с бантом
 const L=17+4*amp+2.4*amp*Math.cos(ph*2+.8), fl=.6+amp;
 const q=i=>{const kk=i/3;return [-3-L*kk, sg*(11.5+7*kk)+ (3*Math.sin(t*3.4-kk*3.4)+3*amp*Math.sin(ph-kk*3))*kk*fl];};
 const Q=[0,1,2,3].map(q),wd=[3.4,4.6,3.8,.5];let up='',dn='';Q.forEach((p,i)=>{up+=(i?'L':'M')+f(p[0])+' '+f(p[1]-wd[i]);});for(let i=3;i>=0;i--)dn+='L'+f(Q[i][0])+' '+f(Q[i][1]+wd[i]);
 const pony=`<path d="${up}${dn}Z" fill="${DK2}" stroke="${C}" stroke-width="1.6" stroke-linejoin="round"/><path d="M${f(Q[0][0])} ${f(Q[0][1])} L${f(Q[1][0])} ${f(Q[1][1])} L${f(Q[2][0])} ${f(Q[2][1])}" stroke="${C}" stroke-width=".8" opacity=".6" fill="none"/>
  <g transform="translate(${f(Q[0][0]+.5)},${f(Q[0][1])}) rotate(${sg*35})"><path d="M0 0 L-4.4 -3.4 L-4.4 3.4 Z M0 0 L4.4 -3.4 L4.4 3.4 Z" fill="#2a1c05" stroke="${GD}" stroke-width="1.2" stroke-linejoin="round"/></g>`;
 // рваное каре
 let hair='';const N=18;for(let i=0;i<N;i++){const a=i/N*6.2832+.17,r=(i%2?12.9:11.5);hair+=(i?'L':'M')+f(Math.cos(a)*r*.98)+' '+f(Math.sin(a)*r);}
 const ha=t*.9+(sg>0?3.14:0),hb=1+.18*Math.exp(-Math.pow(((t*1.0)%1-.1)/.07,2));
let shot='';if(atk!=null){const x0=34,y0=sg*15.5,e=1-Math.pow(1-Math.min(1,A/.7),1.7),x=x0+(rng-x0)*e;
  if(A<.25){const u=A/.25,r=9*(1-u*.5);shot+=`<g transform="translate(${x0-2},${y0})" opacity="${f(1-u)}"><path d="M0 0 L${f(r*1.6)} 0 M0 0 L${f(r)} ${f(-r*.8)} M0 0 L${f(r)} ${f(r*.8)}" stroke="#fff" stroke-width="2.4" stroke-linecap="round"/><circle r="${f(r*.6)}" fill="${C}" opacity=".7"/></g>`;}
  if(A<.7){shot+=`<path d="M${f(x0+(x-x0)*.35)} ${y0} L${f(x)} ${y0}" stroke="${C}" stroke-width="2.6" stroke-linecap="round" opacity=".55"/><circle cx="${f(x)}" cy="${y0}" r="3.6" fill="#fff"/><circle cx="${f(x)}" cy="${y0}" r="6.5" fill="none" stroke="${C}" stroke-width="1.6"/>`;}
  else{const u=(A-.7)/.3;shot+=`<circle cx="${rng}" cy="${y0}" r="${f(5+16*u)}" fill="none" stroke="#fff" stroke-width="${f(2.8*(1-u))}" opacity="${f(1-u)}"/>`;for(let q=0;q<8;q++){const an=q*.785+.2;shot+=`<path d="M${f(rng+Math.cos(an)*(6+10*u))} ${f(y0+Math.sin(an)*(6+10*u))} l${f(Math.cos(an)*7*(1-u))} ${f(Math.sin(an)*7*(1-u))}" stroke="${C}" stroke-width="1.7" stroke-linecap="round" opacity="${f(1-u)}"/>`;}}}
 return `
 <ellipse cx="-3" cy="5" rx="21" ry="21" fill="#000" opacity="${(typeof BARE!='undefined')?0:.32}" filter="url(#sh)"/>
 <g filter="url(#bloom)">
  ${boot(-8.5,1)}${boot(8.5,-1)}
  <g transform="translate(${f(1.3*amp*Math.cos(ph*2))},${f(-2*amp*s)}) scale(${f(bob*breathe)})">
   <g transform="rotate(${f(-tw*.45)})"><ellipse cx="-1" cy="0" rx="11.6" ry="16" fill="${DK}" stroke="${C}" stroke-width="1.6"/><path d="M-6.5 -14 Q-9.5 0 -6.5 14 M-3 -15.3 Q-6 0 -3 15.3" stroke="${C2}" stroke-width="1.2" fill="none" opacity=".9"/><rect x="-7.6" y="-2.3" width="4.6" height="4.6" rx="1" fill="#2a1c05" stroke="${GD}" stroke-width="1"/></g>
   <g transform="rotate(${f(tw)})">
    ${armF}${armG}
    <ellipse cx="0" cy="0" rx="8.6" ry="15.5" fill="${DK}" stroke="${C}" stroke-width="1.4"/>
    <path d="M-1 -13.5 L-13 -12 Q-15 0 -13 12 L-1 13.5 Z" fill="${DK2}" stroke="${C}" stroke-width="1.6" stroke-linejoin="round"/>
    <path d="M-3 -11 L-10.6 -10 Q-12.2 0 -10.6 10 L-3 11" stroke="${C2}" stroke-width="1" fill="none" opacity=".9"/>
    <path d="M4 -8 L10.5 0 L4 8" stroke="${C}" stroke-width="1.5" fill="none" stroke-linejoin="round"/>
    <path d="M7.5 -2.6 L14 0 L7.5 2.6 Z" fill="${DK2}" stroke="${C2}" stroke-width="1.4" stroke-linejoin="round"/>
   </g>
   <g transform="translate(3,0) rotate(${f(-tw*.35+2*Math.sin(t*1.3+(sg>0?2:0))*(1-Math.min(1,amp)))})">
    ${pony}
    <ellipse cx="6" cy="0" rx="9.6" ry="10.4" fill="url(#${id}face)" stroke="#fff" stroke-width=".9"/>
    <path d="${hair}Z" fill="${DK2}" stroke="${C}" stroke-width="1.7" stroke-linejoin="round" transform="translate(-4.5,0)"/>
    <path d="M4 -8 Q-3 -9 -10 -4 M5 -3 Q-3 -4 -12 0 M5 3 Q-3 4 -12 0 M4 8 Q-3 9 -10 4" stroke="${C}" stroke-width=".8" opacity=".6" fill="none"/>
    <g fill="${DK}"><ellipse cx="11.6" cy="-4.2" rx="1.6" ry="2.2"/>${o.wink?`<path d="M11 3 Q12.6 4.4 11 5.8" stroke="${DK}" stroke-width="1.2" fill="none" stroke-linecap="round"/>`:`<ellipse cx="11.6" cy="4.2" rx="1.6" ry="2.2"/>`}</g>
    <circle cx="12.1" cy="-4.7" r=".6" fill="#fff"/>${o.wink?'':'<circle cx="12.1" cy="3.7" r=".6" fill="#fff"/>'}
    <ellipse cx="14.6" cy="0" rx="1" ry="1.8" fill="${C}"/>
   </g>
  </g>
  ${(typeof BARE!='undefined')?'':heart(Math.cos(ha)*34-4,Math.sin(ha)*34,hb,.95)+shot}
 </g>`;
};
window.twinDefs=o=>`<radialGradient id="${o.id}face" cx=".65" cy=".5" r=".8"><stop offset="0" stop-color="#fff"/><stop offset="1" stop-color="${o.skin}"/></radialGradient><radialGradient id="${o.id}skin" cx=".6" cy=".5" r=".7"><stop offset="0" stop-color="#fff"/><stop offset="1" stop-color="${o.skin}"/></radialGradient>`;
window.TW_A={id:'ta',c:'#ff5ac8',c2:'#9fd0ff',sg:-1,dk:'#1c0616',dk2:'#2b0a22',skin:'#e88fcb',wink:true};
window.TW_B={id:'tb',c:'#9fd0ff',c2:'#ff5ac8',sg:1,dk:'#06121c',dk2:'#0c2030',skin:'#8fb6dc',wink:false};
})();
