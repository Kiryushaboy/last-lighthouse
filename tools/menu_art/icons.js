// Единый набор значков: гладкие градиенты, блик сверху, мягкое свечение, без толстых контуров.
let _u=0;const U=()=>'u'+(++_u);
const SV=(body,vb=48)=>`<svg viewBox="0 0 ${vb} ${vb}" width="100%" height="100%" style="overflow:visible">${body}</svg>`;
const N={
flame(){const a=U(),b=U(),c=U();return SV(`<defs>
<linearGradient id="${a}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ff9a3d"/><stop offset=".55" stop-color="#ff4b3a"/><stop offset="1" stop-color="#c2185b"/></linearGradient>
<linearGradient id="${b}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffe27a"/><stop offset="1" stop-color="#ff8a1f"/></linearGradient>
<radialGradient id="${c}" cx=".5" cy=".75" r=".6"><stop offset="0" stop-color="#fff"/><stop offset=".6" stop-color="#fff3b0"/><stop offset="1" stop-color="#ffd14a"/></radialGradient></defs>
<g style="filter:drop-shadow(0 0 5px #ff6a2a)">
<path d="M25.500 3C27 10.500 34 13.500 37 21.500 40.800 31.500 35 44 24 44 13 44 7.200 33.500 11.500 24 13 20.600 15.300 18.800 16.200 15.200 18.600 17.400 19.600 19.800 19.800 22.400 23.400 17.800 26.600 11.400 25.500 3Z" fill="url(#${a})"/>
<path d="M24.800 16.500C25.600 22 31.500 24.500 32.600 30.800 33.700 37.400 29.800 42.600 24 42.600 18.200 42.600 14.300 37.800 15.600 31.600 16.300 28.400 18.200 27 18.900 24.400 20.400 25.800 21 27.200 21.200 28.800 23 25.800 25 21.800 24.800 16.500Z" fill="url(#${b})"/>
<path d="M24.300 28.500C25 31.500 28.200 33 28.200 36.800 28.200 39.900 26.400 42 24 42 21.600 42 19.800 39.900 19.800 37 19.800 34.800 21 33.800 21.600 32.200 22.400 33 22.800 33.800 22.900 34.700 23.800 33 24.500 30.900 24.300 28.500Z" fill="url(#${c})"/></g>`)},
star(f=1){const a=U();const d="M24 4.500c1 0 1.900.6 2.300 1.500l4.300 9.300 10.200 1.300c2.100.3 2.900 2.800 1.400 4.300l-7.500 7 1.900 10.100c.4 2.100-1.800 3.600-3.600 2.600L24 35.700l-9 4.900c-1.800 1-4-.5-3.600-2.600l1.900-10.100-7.500-7c-1.500-1.500-.7-4 1.400-4.300l10.200-1.300 4.300-9.300c.4-.9 1.300-1.500 2.300-1.500z";
 return f?SV(`<defs><linearGradient id="${a}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff3a8"/><stop offset=".5" stop-color="#ffc93c"/><stop offset="1" stop-color="#f08a12"/></linearGradient></defs>
<g style="filter:drop-shadow(0 0 4px #ffb52ecc)"><path d="${d}" fill="url(#${a})"/><path d="M24 7.500l3.900 8.700 4.600.6c-6 .4-11.500 2.600-16.500 6.600l-6-5.800 9.800-1.400z" fill="#fff" opacity=".45"/></g>`)
 :SV(`<path d="${d}" fill="#0a1530" fill-opacity=".55" stroke="#ffd56b" stroke-opacity=".75" stroke-width="2.200" stroke-linejoin="round"/>`)},
gear(){const a=U();let t='';for(let i=0;i<8;i++)t+=`<rect x="20.500" y="3.500" width="7" height="9" rx="2.200" transform="rotate(${i*45} 24 24)"/>`;
 return SV(`<defs><linearGradient id="${a}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffffff"/><stop offset="1" stop-color="#8fb4e8"/></linearGradient></defs>
<g fill="url(#${a})">${t}</g><circle cx="24" cy="24" r="12" fill="none" stroke="url(#${a})" stroke-width="7"/><circle cx="24" cy="24" r="3.200" fill="url(#${a})"/>`)},
eye(){const a=U();return SV(`<defs><radialGradient id="${a}"><stop offset="0" stop-color="#fff"/><stop offset=".35" stop-color="#ff7a9c"/><stop offset="1" stop-color="#d81b4f"/></radialGradient></defs>
<g style="filter:drop-shadow(0 0 4px #ff3b6b)"><path d="M3 24Q13 8.500 24 8.500T45 24Q35 39.500 24 39.500T3 24Z" fill="#2a0715" stroke="#ff5a7a" stroke-width="2.400" stroke-linejoin="round"/><circle cx="24" cy="24" r="10.500" fill="url(#${a})"/><path d="M24 12.500Q28.500 24 24 35.500Q19.500 24 24 12.500Z" fill="#1a0209"/><circle cx="19.500" cy="19" r="2.200" fill="#fff" opacity=".9"/></g>`)},
shell(){const a=U(),b=U();let ribs='';[-28,-14,0,14,28].forEach(g=>ribs+=`<path d="M24 41L${24+Math.sin(g*Math.PI/180)*30} ${41-Math.cos(g*Math.PI/180)*30}" stroke="#a21c6b" stroke-opacity=".45" stroke-width="1.600" stroke-linecap="round"/>`);
 return SV(`<defs><linearGradient id="${a}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffd3f1"/><stop offset=".5" stop-color="#ff7fd0"/><stop offset="1" stop-color="#c2339a"/></linearGradient><clipPath id="${b}"><path d="M24 42C19 42 4 27 4 18.500 4 14 7.500 12 10.500 13.500 11.500 9 16 7 19 9.500 20.500 6 27.500 6 29 9.500 32 7 36.500 9 37.500 13.500 40.500 12 44 14 44 18.500 44 27 29 42 24 42Z"/></clipPath></defs>
<g style="filter:drop-shadow(0 0 5px #ff7ad9aa)"><path d="M24 42C19 42 4 27 4 18.500 4 14 7.500 12 10.500 13.500 11.500 9 16 7 19 9.500 20.500 6 27.500 6 29 9.500 32 7 36.500 9 37.500 13.500 40.500 12 44 14 44 18.500 44 27 29 42 24 42Z" fill="url(#${a})"/><g clip-path="url(#${b})">${ribs}<ellipse cx="18" cy="13" rx="14" ry="6" fill="#fff" opacity=".35"/></g><path d="M18.500 40.500h11l-1.500 4h-8z" fill="#b02a8c"/></g>`)},
// Маяк для нижнего меню: вид сбоку, как в сцене
lighthouse(on=1){const a=U(),b=U(),c=U();return SV(`<defs><linearGradient id="${a}" x1="0" x2="1"><stop offset="0" stop-color="#ffffff"/><stop offset="1" stop-color="#7f97c9"/></linearGradient><linearGradient id="${b}" x1="0" x2="1"><stop offset="0" stop-color="#ff7a92"/><stop offset="1" stop-color="#b21f47"/></linearGradient><linearGradient id="${c}" x1="0" x2="1"><stop offset="0" stop-color="#ffe7a0" stop-opacity="0"/><stop offset=".5" stop-color="#ffe7a0" stop-opacity=".9"/><stop offset="1" stop-color="#ffe7a0" stop-opacity="0"/></linearGradient></defs>
${on?`<path d="M-4 9L24 14.500 52 9V20L24 15.500-4 20Z" fill="url(#${c})" opacity=".55"/>`:''}
<path d="M19.500 21h9l3.500 21h-16z" fill="url(#${a})"/><path d="M18.300 28h11.400l.8 5h-13zM16.900 37.500h14.200l.7 4.500H16.200z" fill="url(#${b})"/>
<rect x="17" y="18.500" width="14" height="3" rx="1.200" fill="#2a3d6e"/><rect x="20" y="10.500" width="8" height="8.500" rx="1.500" fill="${on?'#fff3c4':'#42537e'}" ${on?'style="filter:drop-shadow(0 0 5px #ffd14a)"':''}/>
<path d="M18.500 11Q24 2.500 29.500 11Z" fill="url(#${b})"/><path d="M11 44.500Q24 39.500 37 44.500Z" fill="#16264d"/>`,48)},
// Сундук: тёмное дерево, золотые накладки, свет из-под крышки. tone: gold | violet
chest(tone='gold'){const a=U(),b=U(),c=U();const T=tone=='gold'?['#fff0a8','#ffc23a','#c2780c','#ffd14a']:['#f1dcff','#b98cff','#6a3fc0','#c07bff'];
 return SV(`<defs><linearGradient id="${a}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${T[0]}"/><stop offset=".5" stop-color="${T[1]}"/><stop offset="1" stop-color="${T[2]}"/></linearGradient>
<linearGradient id="${b}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#5b78cf"/><stop offset="1" stop-color="#2a3f8f"/></linearGradient>
<linearGradient id="${c}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#7c98ea"/><stop offset="1" stop-color="#3f58b0"/></linearGradient></defs>
<g style="filter:drop-shadow(0 0 5px ${T[3]}88)">
<path d="M6 23V17Q6 7 16 7H32Q42 7 42 17V23Z" fill="url(#${c})"/>
<rect x="6" y="24.500" width="36" height="17.500" rx="3" fill="url(#${b})"/>
<rect x="4.500" y="21" width="39" height="4.600" rx="2.300" fill="url(#${a})"/>
<path d="M11 21.500V10Q11 8 13 7.600H16V21.500ZM32 21.500V7.600H35Q37 8 37 10V21.500ZM11 25.500h5V42h-3.500A1.500 1.500 0 0 1 11 40.500ZM32 25.500h5V40.500A1.500 1.500 0 0 1 35.500 42H32Z" fill="url(#${a})"/>
<path d="M19.500 19h9v8.500Q28.500 32 24 33.500 19.500 32 19.500 27.500Z" fill="url(#${a})"/><circle cx="24" cy="25.200" r="2.600" fill="#1a2450"/><path d="M23 26.500h2l.6 3.600h-3.200z" fill="#1a2450"/>
<path d="M9 14Q10 9.500 16 9.500H31Q24 10.500 18 12.500T9 16Z" fill="#fff" opacity=".22"/></g>`)},
};
const ni=(name,size,style='',...a)=>`<span style="display:inline-block;width:${size}px;height:${size}px;vertical-align:middle;${style}">${N[name](...a)}</span>`;

