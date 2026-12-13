// Печёт объёмные спрайты предметов острова (камни, ящики с бочками, лодки, домик, причал, плиты тропы)
// в art/props/<id>_b.png (тело, серое: в игре окрашивается под главу) и <id>_n.png (неон, белый: окрашивается
// в цвет кромки главы или в золото). Вид сверху, свет падает слева (−x): в игре камни поворачиваются к маяку.
// Запуск: node tools/prop_art/make.js (нужен playwright с chromium). Размеры клеток — PROPS в scripts/arena.gd.
const {chromium}=require('playwright');const path=require('path');const fs=require('fs');
const PX=3; // пикселей на игровую единицу: телефон 1080 px при камере x2
const f=n=>Math.round(n*100)/100;
function rng(seed){let s=seed;return()=>{s=(s*16807)%2147483647;return(s-1)/2147483646;};}
const L=[-0.92,-0.38]; // откуда свет (к источнику)
const lit=(nx,ny)=>Math.max(0,nx*L[0]+ny*L[1]);
const grey=v=>{const c=Math.round(Math.max(0,Math.min(1,v))*255);return `rgb(${c},${c},${c})`;};
const pts=a=>a.map(p=>f(p[0])+','+f(p[1])).join(' ');
const DEFS=`<defs>
<filter id="bl" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="2.2" result="b"/><feMerge><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge></filter>
<filter id="soft"><feGaussianBlur stdDeviation="1.2"/></filter>
<radialGradient id="cyl" cx=".3" cy=".4" r=".8"><stop offset="0" stop-color="#d8d8d8"/><stop offset=".55" stop-color="#7a7a7a"/><stop offset="1" stop-color="#262626"/></radialGradient>
<radialGradient id="hole" cx=".5" cy=".5" r=".6"><stop offset="0" stop-color="#000"/><stop offset="1" stop-color="#2a2a2a"/></radialGradient>
<linearGradient id="slopeL" x1="0" x2="1"><stop offset="0" stop-color="#e0e0e0"/><stop offset="1" stop-color="#9a9a9a"/></linearGradient>
<linearGradient id="slopeR" x1="0" x2="1"><stop offset="0" stop-color="#4a4a4a"/><stop offset="1" stop-color="#262626"/></linearGradient>
</defs>`;
// Камень: контур, плато сдвинуто к свету, грани светлее или темнее по своей нормали.
function rock(seed){const r=rng(seed),R=40,N=9,o=[],t=[];
 for(let i=0;i<N;i++){const a=Math.PI*2*i/N+r()*0.35,k=R*(0.82+r()*0.3);o.push([Math.cos(a)*k,Math.sin(a)*k]);}
 const cx=-R*0.24,cy=-R*0.1,s=0.46+r()*0.08;
 for(const p of o)t.push([cx+p[0]*s+(r()-.5)*4,cy+p[1]*s+(r()-.5)*4]);
 let b=`<polygon points="${pts(o)}" fill="#141414" transform="translate(2,3)" filter="url(#soft)" opacity=".8"/>`,n='';
 for(let i=0;i<N;i++){const j=(i+1)%N,mx=(o[i][0]+o[j][0])/2,my=(o[i][1]+o[j][1])/2,l=Math.hypot(mx,my);
  const v=0.16+0.84*Math.pow(lit(mx/l,my/l),0.8);
  b+=`<polygon points="${pts([o[i],o[j],t[j],t[i]])}" fill="${grey(v)}" stroke="${grey(v*0.8)}" stroke-width=".4"/>`;}
 b+=`<polygon points="${pts(t)}" fill="${grey(0.78)}"/>`;
 // трещины и блики на плато, светлые рёбра со стороны света
 b+=`<polyline points="${pts([t[1],[cx+(r()-.5)*8,cy+(r()-.5)*8],t[5]])}" fill="none" stroke="${grey(.42)}" stroke-width="1"/>`;
 for(let i=0;i<N;i++){const lx=lit(o[i][0]/R,o[i][1]/R);if(lx>0.35)b+=`<line x1="${f(o[i][0])}" y1="${f(o[i][1])}" x2="${f(t[i][0])}" y2="${f(t[i][1])}" stroke="${grey(.95)}" stroke-width="1" opacity=".7"/>`;}
 n+=`<polygon points="${pts(o)}" fill="none" stroke="#fff" stroke-width="1.4" stroke-linejoin="round"/>`;
 n+=`<polygon points="${pts(t)}" fill="none" stroke="#fff" stroke-width="1" opacity=".6"/>`;
 for(const i of [0,3,6])n+=`<line x1="${f(o[i][0])}" y1="${f(o[i][1])}" x2="${f(t[i][0])}" y2="${f(t[i][1])}" stroke="#fff" stroke-width=".9" opacity=".55"/>`;
 return {w:110,h:110,b,n};}
// Ящик сверху: крышка и четыре скоса (фаска), доски, железные уголки.
function crate(x,y,s,rot){const h=s/2,e=s*0.16;
 const q=[[-h,-h],[h,-h],[h,h],[-h,h]],i=[[-h+e,-h+e],[h-e,-h+e],[h-e,h-e],[-h+e,h-e]];
 let b=`<g transform="translate(${x},${y}) rotate(${rot})"><rect x="${-h+2}" y="${-h+3}" width="${s}" height="${s}" fill="#111" filter="url(#soft)"/>`;
 const nn=[[0,-1],[1,0],[0,1],[-1,0]];
 for(let k=0;k<4;k++){const j=(k+1)%4;b+=`<polygon points="${pts([q[k],q[j],i[j],i[k]])}" fill="${grey(0.25+0.6*lit(...nn[k]))}"/>`;}
 b+=`<polygon points="${pts(i)}" fill="${grey(.62)}"/>`;
 for(let k=1;k<4;k++){const yy=-h+e+(s-2*e)*k/4;b+=`<line x1="${f(-h+e)}" y1="${f(yy)}" x2="${f(h-e)}" y2="${f(yy)}" stroke="${grey(.4)}" stroke-width=".8"/>`;}
 b+=`<line x1="${f(-h+e)}" y1="${f(-h+e)}" x2="${f(h-e)}" y2="${f(h-e)}" stroke="${grey(.82)}" stroke-width="2"/>`;
 for(const c of q)b+=`<rect x="${f(c[0]*0.86-2.5)}" y="${f(c[1]*0.86-2.5)}" width="5" height="5" fill="${grey(.85)}"/>`;
 b+='</g>';
 const n=`<g transform="translate(${x},${y}) rotate(${rot})"><polygon points="${pts(q)}" fill="none" stroke="#fff" stroke-width="1.6"/><polygon points="${pts(i)}" fill="none" stroke="#fff" stroke-width=".8" opacity=".5"/></g>`;
 return {b,n};}
// Бочка сверху: круглая крышка с выпуклостью, обручи, доски.
function barrel(x,y,r){let b=`<circle cx="${x+2}" cy="${y+3}" r="${r}" fill="#111" filter="url(#soft)"/><circle cx="${x}" cy="${y}" r="${r}" fill="url(#cyl)"/>`;
 b+=`<circle cx="${x}" cy="${y}" r="${f(r*0.72)}" fill="${grey(.55)}" stroke="${grey(.25)}" stroke-width="1"/>`;
 for(let k=-1;k<=1;k++)b+=`<line x1="${f(x+k*r*0.3)}" y1="${f(y-r*0.68)}" x2="${f(x+k*r*0.3)}" y2="${f(y+r*0.68)}" stroke="${grey(.35)}" stroke-width=".7"/>`;
 b+=`<path d="M${f(x-r*0.62)},${f(y-r*0.3)} A${f(r*0.72)},${f(r*0.72)} 0 0 1 ${f(x-r*0.1)},${f(y-r*0.7)}" stroke="${grey(.95)}" stroke-width="1.4" fill="none"/>`;
 const n=`<circle cx="${x}" cy="${y}" r="${r}" fill="none" stroke="#fff" stroke-width="1.7"/><circle cx="${x}" cy="${y}" r="${f(r*0.72)}" fill="none" stroke="#fff" stroke-width=".8" opacity=".55"/>`;
 return {b,n};}
function crates(){const parts=[crate(-14,-8,26,8),crate(12,-2,22,-14),barrel(-12,20,11),barrel(13,19,10),barrel(30,-18,8)];
 return {w:100,h:100,b:parts.map(p=>p.b).join(''),n:parts.map(p=>p.n).join('')};}
// Лодка: борт — светлый со стороны света, внутри глубже и темнее, банки, у разбитой — пролом и торчат рёбра.
function boat(broken){const hull=[[-44,0],[-36,-14],[-14,-19],[18,-18],[46,0],[18,18],[-14,19],[-36,14]];
 const inn=hull.map(p=>[p[0]*0.8+1,p[1]*0.68]);
 let b=`<polygon points="${pts(hull)}" fill="#111" transform="translate(3,4)" filter="url(#soft)"/>`;
 for(let i=0;i<hull.length;i++){const j=(i+1)%hull.length,mx=(hull[i][0]+hull[j][0])/2,my=(hull[i][1]+hull[j][1])/2,l=Math.hypot(mx,my*2);
  b+=`<polygon points="${pts([hull[i],hull[j],inn[j],inn[i]])}" fill="${grey(0.3+0.55*lit(mx/l,my*2/l))}"/>`;}
 // внутренность вогнутая: освещена дальняя от света сторона
 b+=`<polygon points="${pts(inn)}" fill="${grey(.2)}"/><polygon points="${pts(inn.map(p=>[p[0]*0.85+3,p[1]*0.7+2]))}" fill="${grey(.3)}"/>`;
 for(const x of [-22,-6,10,26])b+=`<line x1="${x}" y1="-13" x2="${x+(broken?2:0)}" y2="13" stroke="${grey(.5)}" stroke-width="${broken?1.4:1}"/>`;
 if(!broken){for(const x of [-12,12])b+=`<rect x="${x-3}" y="-14" width="6" height="28" fill="${grey(.6)}" stroke="${grey(.85)}" stroke-width=".6"/>`;}
 else{b+=`<polygon points="-4,-14 16,-15 10,6 -8,3" fill="url(#hole)"/>`;for(const [x,y,a] of [[-2,-13,-30],[8,-14,20],[14,-12,50]])b+=`<line x1="${x}" y1="${y}" x2="${x+Math.sin(a/57)*9}" y2="${y+10}" stroke="${grey(.75)}" stroke-width="1.6" stroke-linecap="round"/>`;}
 b+=`<polyline points="${pts(hull.slice(0,5))}" fill="none" stroke="${grey(.95)}" stroke-width="1" opacity=".7"/>`;
 let n=`<polygon points="${pts(hull)}" fill="none" stroke="#fff" stroke-width="1.4" stroke-linejoin="round"/><polygon points="${pts(inn)}" fill="none" stroke="#fff" stroke-width=".8" opacity=".5"/>`;
 return {w:110,h:60,b,n};}
// Домик сверху: двускатная крыша (скат к свету светлый), конёк, черепица рядами, труба.
function hut(){let b=`<rect x="-36" y="-26" width="72" height="52" fill="#111" transform="translate(4,5)" filter="url(#soft)"/>`;
 b+=`<rect x="-36" y="-26" width="72" height="26" fill="url(#slopeL)"/><rect x="-36" y="0" width="72" height="26" fill="url(#slopeR)"/>`;
 b+=`<rect x="-36" y="-26" width="72" height="26" fill="${grey(.86)}" opacity=".35"/>`;
 for(let k=1;k<4;k++){b+=`<line x1="-36" y1="${-26+k*6.5}" x2="36" y2="${-26+k*6.5}" stroke="${grey(.55)}" stroke-width=".8"/><line x1="-36" y1="${k*6.5}" x2="36" y2="${k*6.5}" stroke="${grey(.15)}" stroke-width=".8"/>`;}
 for(let x=-30;x<36;x+=9){b+=`<line x1="${x}" y1="-26" x2="${x}" y2="0" stroke="${grey(.6)}" stroke-width=".5" opacity=".6"/>`;}
 b+=`<rect x="-37" y="-1.5" width="74" height="3" fill="${grey(.92)}"/>`;
 b+=`<rect x="14" y="-20" width="11" height="11" fill="${grey(.72)}"/><rect x="20" y="-20" width="5" height="11" fill="${grey(.32)}"/><rect x="16" y="-18" width="7" height="7" fill="#000"/>`;
 const n=`<rect x="-36" y="-26" width="72" height="52" fill="none" stroke="#fff" stroke-width="1.4"/><line x1="-36" y1="0" x2="36" y2="0" stroke="#fff" stroke-width="1.4"/><rect x="14" y="-20" width="11" height="11" fill="none" stroke="#fff" stroke-width="1"/>`;
 return {w:100,h:80,b,n};}
// Причал: доски с щелями и разным тоном, толщина видна с теневой стороны, сваи — цилиндры.
function pier(){const W=190,H=64,r=rng(9);let b=`<rect x="0" y="${-H/2}" width="${W}" height="${H}" fill="#0d0d0d" transform="translate(5,6)" filter="url(#soft)"/>`;
 b+=`<rect x="0" y="${H/2-1}" width="${W}" height="5" fill="${grey(.14)}"/>`;
 for(let x=0;x<W;x+=13){const v=0.5+r()*0.22;b+=`<rect x="${x+0.6}" y="${-H/2}" width="11.8" height="${H}" fill="${grey(v)}"/><line x1="${x+1}" y1="${-H/2}" x2="${x+1}" y2="${H/2}" stroke="${grey(v+0.25)}" stroke-width=".7"/>`;
  for(const y of [-H/2+5,H/2-5])b+=`<circle cx="${x+6.5}" cy="${y}" r=".9" fill="${grey(.2)}"/>`;}
 b+=`<rect x="0" y="${-H/2}" width="${W}" height="3" fill="${grey(.85)}"/><rect x="0" y="${H/2-3}" width="${W}" height="3" fill="${grey(.28)}"/>`;
 let n=`<rect x="0" y="${-H/2}" width="${W}" height="${H}" fill="none" stroke="#fff" stroke-width="1.4"/>`;
 for(const s of [-1,1])for(const x of [12,W/2,W-8]){b+=`<circle cx="${x+1}" cy="${s*H/2+2}" r="6.5" fill="#111" filter="url(#soft)"/><circle cx="${x}" cy="${s*H/2}" r="6" fill="url(#cyl)"/><circle cx="${x}" cy="${s*H/2}" r="3" fill="none" stroke="${grey(.35)}" stroke-width=".6"/>`;
  n+=`<circle cx="${x}" cy="${s*H/2}" r="6" fill="none" stroke="#fff" stroke-width="1"/>`;}
 return {w:W+12,h:H+20,ox:6,b,n};}
// Плита тропы: фаска, скол.
function tile(){const q=[[-9,-12],[9,-12],[9,12],[-9,12]],i=[[-6,-9],[6,-9],[6,9],[-6,9]],nn=[[0,-1],[1,0],[0,1],[-1,0]];
 let b=`<rect x="-8" y="-10" width="18" height="24" fill="#111" filter="url(#soft)"/>`;
 for(let k=0;k<4;k++){const j=(k+1)%4;b+=`<polygon points="${pts([q[k],q[j],i[j],i[k]])}" fill="${grey(0.25+0.6*lit(...nn[k]))}"/>`;}
 b+=`<polygon points="${pts(i)}" fill="${grey(.6)}"/><polyline points="-6,2 -1,4 2,9" fill="none" stroke="${grey(.35)}" stroke-width=".7"/>`;
 return {w:26,h:32,b,n:`<polygon points="${pts(q)}" fill="none" stroke="#fff" stroke-width="1.1"/>`};}
const PROPS={rock0:rock(11),rock1:rock(23),rock2:rock(37),rock3:rock(58),rock4:rock(71),rock5:rock(94),crates:crates(),boat:boat(false),wreck:boat(true),hut:hut(),pier:pier(),tile:tile()};
(async()=>{const br=await chromium.launch();const out=path.join(__dirname,'..','..','art','props');fs.mkdirSync(out,{recursive:true});
 const p=await br.newPage({deviceScaleFactor:PX});
 for(const [id,o] of Object.entries(PROPS)){const ox=o.ox!=null?o.ox:o.w/2;
  for(const [k,body] of [['b',o.b],['n',`<g filter="url(#bl)">${o.n}</g>`]]){
   await p.setViewportSize({width:o.w,height:o.h});
   await p.setContent(`<html><body style="margin:0;background:transparent"><svg xmlns="http://www.w3.org/2000/svg" width="${o.w}" height="${o.h}" viewBox="${-ox} ${-o.h/2} ${o.w} ${o.h}">${DEFS}${body}</svg></body></html>`);
   await (await p.$('svg')).screenshot({path:path.join(out,`${id}_${k}.png`),omitBackground:true});}
  console.log(id,o.w*PX,o.h*PX);}
 await br.close();})();
