import math
def f(x): return f"{x:.1f}"
PINK='#ff6fae'; MINT='#6ff5cf'; VIO='#b48cff'; GOLD='#ffd95a'; TEAL='#3fe0d0'; WARM='#ffcf5a'
def eye(x,y,rx,ry,iris,ir):
    return f'''<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry}" fill="#060812" stroke="{iris}" stroke-width="2.5" filter="url(#bl)"/>
<circle cx="{x+2}" cy="{y+3}" r="{ir}" fill="{iris}" opacity=".95" filter="url(#bl)"/>
<circle cx="{x+3}" cy="{y+4}" r="{ir*.58}" fill="#05060c"/>
<circle cx="{x-ir*.35}" cy="{y-ir*.35}" r="{ir*.36}" fill="#fff"/>
<circle cx="{x+ir*.45}" cy="{y+ir*.5}" r="{ir*.15}" fill="#fff" opacity=".9"/>'''
def tube(d,c,w,inner='#0d1020'):
    return f'<path d="{d}" stroke="{c}" stroke-width="{w}" fill="none" stroke-linecap="round" filter="url(#bl)"/><path d="{d}" stroke="{inner}" stroke-width="{w-6}" fill="none" stroke-linecap="round"/>'
def shadow(x,y,rx,ry): return f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry}" fill="#000" opacity=".55" filter="url(#sh)"/>'

# ---------- A: Анемоня front ----------
def A_front():
    s=shadow(14,102,92,15)
    s+=f'<ellipse cx="-36" cy="94" rx="20" ry="11" fill="#0b0d18" stroke="{PINK}" stroke-width="2.5" filter="url(#bl)"/><ellipse cx="36" cy="94" rx="20" ry="11" fill="#0b0d18" stroke="{PINK}" stroke-width="2.5" filter="url(#bl)"/>'
    # tentacle crown behind
    tips=''
    for i,a in enumerate([-160,-138,-115,-90,-65,-42,-20]):
        r=math.radians(a); bx,by=math.cos(r)*55,-40+math.sin(r)*45
        L=48+ (10 if i%2 else 0)
        ex,ey=bx+math.cos(r)*L,by+math.sin(r)*L
        cx,cy=bx+math.cos(r+0.6)*L*.6,by+math.sin(r+0.6)*L*.6
        d=f'M{f(bx)} {f(by)} Q{f(cx)} {f(cy)} {f(ex)} {f(ey)}'
        s+=tube(d,PINK,17)
        col=MINT if i%2 else PINK
        tips+=f'<circle cx="{f(ex)}" cy="{f(ey)}" r="8" fill="{col}" filter="url(#bl2)"/><circle cx="{f(ex-2)}" cy="{f(ey-2)}" r="3" fill="#fff" opacity=".8"/>'
    s+=tips
    body='M -88 20 C -92 -50 -50 -85 0 -85 C 50 -85 92 -50 88 20 C 86 75 50 98 0 98 C -50 98 -86 75 -88 20 Z'
    s+=f'<path d="{body}" fill="url(#bodyA)" stroke="{PINK}" stroke-width="3.5" filter="url(#bl)"/><path d="{body}" fill="url(#bodyA)"/>'
    s+=f'<path d="{body}" fill="none" stroke="{PINK}" stroke-width="2.5"/>'
    s+=f'<path d="M -60 -55 Q -75 -20 -70 15" stroke="#fff" stroke-width="5" opacity=".18" fill="none" stroke-linecap="round"/>'
    s+=f'<path d="M -55 60 Q 0 88 55 60" stroke="{PINK}" stroke-width="2" opacity=".55" fill="none" filter="url(#bl)"/>'
    for (x,y,r) in [(-62,-30,3),(66,-22,2.5),(70,40,3),(-40,70,2.5),(20,78,2)]:
        s+=f'<circle cx="{x}" cy="{y}" r="{r}" fill="{MINT}" filter="url(#bl)"/>'
    s+=eye(-32,-6,23,27,MINT,15)+eye(32,-6,23,27,MINT,15)
    s+=f'<ellipse cx="-58" cy="26" rx="12" ry="6" fill="{PINK}" opacity=".45" filter="url(#bl2)"/><ellipse cx="58" cy="26" rx="12" ry="6" fill="{PINK}" opacity=".45" filter="url(#bl2)"/>'
    s+=f'<path d="M -15 30 Q 0 44 15 30" stroke="{PINK}" stroke-width="3.5" fill="none" stroke-linecap="round" filter="url(#bl)"/><path d="M 4 36 L 8 44 L 11 35 Z" fill="#fff"/>'
    return s
def A_top():
    s=shadow(8,8,46,40)
    for i in range(9):
        a=i/9*6.283+.3; ex,ey=math.cos(a)*44,math.sin(a)*44
        cx,cy=math.cos(a+.5)*30,math.sin(a+.5)*30
        s+=tube(f'M0 0 Q{f(cx)} {f(cy)} {f(ex)} {f(ey)}',PINK,11)
    s+=f'<circle r="30" fill="url(#bodyA)" stroke="{PINK}" stroke-width="2.5" filter="url(#bl)"/><circle r="30" fill="url(#bodyA)"/><circle r="30" fill="none" stroke="{PINK}" stroke-width="2"/>'
    for i in range(9):
        a=i/9*6.283+.3; s+=f'<circle cx="{f(math.cos(a)*44)}" cy="{f(math.sin(a)*44)}" r="5" fill="{MINT if i%2 else PINK}" filter="url(#bl2)"/>'
    s+=f'<circle r="12" fill="none" stroke="{PINK}" stroke-width="1.5" opacity=".6"/>'
    s+=f'<circle cx="24" cy="-9" r="5" fill="{MINT}" filter="url(#bl)"/><circle cx="24" cy="9" r="5" fill="{MINT}" filter="url(#bl)"/>'
    return s

# ---------- B: Кракенька ----------
def B_front():
    s=shadow(14,108,100,15)
    tent=[(-30,30,-70,70,-95,95,-80,105),(-12,38,-30,90,-50,110,-30,112),(12,38,30,90,50,110,30,112),(30,30,70,70,95,95,80,105),(58,15,100,30,120,60,104,70)]
    for (x1,y1,cx,cy,x2,y2,x3,y3) in tent:
        d=f'M{x1} {y1} Q{cx} {cy} {x2} {y2} Q{(x2+x3)/2-6} {y3+4} {x3} {y3-8}'
        s+=tube(d,VIO,22)
        s+=f'<circle cx="{f((x1+x2)/2)}" cy="{f((y1+y2)/2+8)}" r="3" fill="{GOLD}" filter="url(#bl)"/>'
    # waving arm with shell
    d='M -62 12 Q -112 0 -118 -50 Q -120 -70 -104 -78'
    s+=tube(d,VIO,22)
    s+=f'<circle cx="-118" cy="-30" r="3" fill="{GOLD}" filter="url(#bl)"/><circle cx="-100" cy="6" r="3" fill="{GOLD}" filter="url(#bl)"/>'
    # shell
    sh='M -100 -84 Q -130 -96 -118 -120 Q -100 -140 -80 -122 Q -70 -100 -100 -84 Z'
    s+=f'<g transform="translate(-102,-108) scale(1.25) translate(102,108)"><path d="{sh}" fill="#2a1e08" stroke="{GOLD}" stroke-width="2.5" filter="url(#bl)"/>'
    for k in range(4):
        s+=f'<path d="M -100 -86 L {-122+k*12} {-118+abs(k-1.5)*-3}" stroke="{GOLD}" stroke-width="1.4" opacity=".8"/>'
    s+='</g>'
    head='M -80 10 C -86 -70 -42 -102 0 -102 C 42 -102 86 -70 80 10 C 78 38 48 48 0 48 C -48 48 -78 38 -80 10 Z'
    s+=f'<path d="{head}" fill="url(#bodyB)" stroke="{VIO}" stroke-width="3.5" filter="url(#bl)"/><path d="{head}" fill="url(#bodyB)"/><path d="{head}" fill="none" stroke="{VIO}" stroke-width="2.5"/>'
    s+=f'<path d="M -50 -78 Q -72 -45 -70 -5" stroke="#fff" stroke-width="5" opacity=".17" fill="none" stroke-linecap="round"/>'
    s+=f'<path d="M -40 -86 Q 0 -70 40 -86" stroke="{VIO}" stroke-width="2" opacity=".6" fill="none" filter="url(#bl)"/>'
    # tiara
    s+=f'<path d="M -30 -96 L -22 -124 L -8 -104 L 0 -132 L 8 -104 L 22 -124 L 30 -96 Q 0 -86 -30 -96 Z" fill="#241a06" stroke="{GOLD}" stroke-width="2.5" filter="url(#bl)"/>'
    for (x,y) in [(-22,-124),(0,-132),(22,-124)]: s+=f'<circle cx="{x}" cy="{y}" r="4.5" fill="{GOLD}" filter="url(#bl2)"/>'
    s+=f'<circle cx="0" cy="-104" r="4" fill="{PINK}" filter="url(#bl)"/>'
    s+=eye(-30,-18,24,28,GOLD,16)+eye(30,-18,24,28,GOLD,16)
    s+=f'<ellipse cx="-56" cy="14" rx="11" ry="6" fill="{PINK}" opacity=".45" filter="url(#bl2)"/><ellipse cx="56" cy="14" rx="11" ry="6" fill="{PINK}" opacity=".45" filter="url(#bl2)"/>'
    s+=f'<path d="M -10 20 Q 0 30 10 20" stroke="{VIO}" stroke-width="3.5" fill="none" stroke-linecap="round" filter="url(#bl)"/>'
    return s
def B_top():
    s=shadow(8,8,50,44)
    for i in range(6):
        a=i/6*6.283+.5; ex,ey=math.cos(a)*50,math.sin(a)*50
        cx,cy=math.cos(a+.7)*36,math.sin(a+.7)*36
        tx,ty=math.cos(a+.25)*58,math.sin(a+.25)*58
        s+=tube(f'M0 0 Q{f(cx)} {f(cy)} {f(ex)} {f(ey)} T{f(tx)} {f(ty)}',VIO,13)
    s+=f'<circle r="31" fill="url(#bodyB)" stroke="{VIO}" stroke-width="2.5" filter="url(#bl)"/><circle r="31" fill="url(#bodyB)"/><circle r="31" fill="none" stroke="{VIO}" stroke-width="2"/>'
    s+=f'<path d="M -12 -14 L -4 -6 L 0 -18 L 4 -6 L 12 -14 L 10 2 L -10 2 Z" fill="#241a06" stroke="{GOLD}" stroke-width="1.6" filter="url(#bl)" transform="rotate(90)"/>'
    s+=f'<circle cx="25" cy="-10" r="5" fill="{GOLD}" filter="url(#bl)"/><circle cx="25" cy="10" r="5" fill="{GOLD}" filter="url(#bl)"/>'
    return s

# ---------- C: Фонарушка ----------
def C_front():
    s=shadow(14,100,96,15)
    # light pool
    s+=f'<ellipse cx="0" cy="96" rx="120" ry="22" fill="{WARM}" opacity=".08" filter="url(#bl2)"/>'
    s+=f'<ellipse cx="-34" cy="92" rx="22" ry="11" fill="#0b0d18" stroke="{TEAL}" stroke-width="2.5" filter="url(#bl)"/><ellipse cx="34" cy="92" rx="22" ry="11" fill="#0b0d18" stroke="{TEAL}" stroke-width="2.5" filter="url(#bl)"/>'
    for sx in (-1,1):
        fin=f'M {sx*86} 0 Q {sx*130} -20 {sx*128} 20 Q {sx*120} 40 {sx*84} 34 Z'
        s+=f'<path d="{fin}" fill="#0c1a1c" stroke="{TEAL}" stroke-width="2.5" filter="url(#bl)"/>'
        s+=f'<path d="M {sx*90} 8 L {sx*120} 6 M {sx*90} 20 L {sx*118} 24" stroke="{TEAL}" stroke-width="1.4" opacity=".7"/>'
    # antenna
    d='M 6 -88 C 10 -130 60 -150 52 -184'
    s+=f'<path d="{d}" stroke="{TEAL}" stroke-width="7" fill="none" stroke-linecap="round" filter="url(#bl)"/><path d="{d}" stroke="#0c1a1c" stroke-width="3" fill="none" stroke-linecap="round"/>'
    s+=f'<circle cx="52" cy="-196" r="46" fill="{WARM}" opacity=".18" filter="url(#bl3)"/>'
    s+=f'<circle cx="52" cy="-196" r="17" fill="{WARM}" filter="url(#bl2)"/><circle cx="52" cy="-196" r="11" fill="#fff6d0"/><circle cx="47" cy="-201" r="4" fill="#fff"/>'
    body='M -90 6 C -90 -56 -50 -92 0 -92 C 50 -92 90 -56 90 6 C 90 64 52 96 0 96 C -52 96 -90 64 -90 6 Z'
    s+=f'<path d="{body}" fill="url(#bodyC)" stroke="{TEAL}" stroke-width="3.5" filter="url(#bl)"/><path d="{body}" fill="url(#bodyC)"/><path d="{body}" fill="url(#warmTop)"/><path d="{body}" fill="none" stroke="{TEAL}" stroke-width="2.5"/>'
    s+=f'<path d="M -62 -58 Q -80 -20 -74 20" stroke="#fff" stroke-width="5" opacity=".17" fill="none" stroke-linecap="round"/>'
    for (x,y,r) in [(-70,30,3),(-58,52,2.5),(-74,8,2),(70,30,3),(60,52,2.5),(74,8,2),(-20,-70,2),(24,-74,2.5)]:
        s+=f'<circle cx="{x}" cy="{y}" r="{r}" fill="{TEAL}" filter="url(#bl)"/>'
    s+=eye(-30,-34,20,23,TEAL,13)+eye(30,-38,26,30,TEAL,17)
    m='M -46 14 Q 0 74 46 14 Q 0 30 -46 14 Z'
    s+=f'<path d="{m}" fill="#05060c" stroke="{TEAL}" stroke-width="3" filter="url(#bl)"/>'
    s+=f'<path d="M -18 22 L -12 34 L -6 23 Z M 8 23 L 14 35 L 20 22 Z" fill="#fff"/>'
    s+=f'<path d="M -16 50 Q 0 40 16 50 Q 0 58 -16 50 Z" fill="{PINK}" opacity=".8"/>'
    return s
def C_top():
    s=f'<ellipse cx="78" cy="0" rx="58" ry="46" fill="{WARM}" opacity=".16" filter="url(#bl3)"/>'
    s+=shadow(8,8,44,40)
    for sy in (-1,1):
        s+=f'<path d="M -6 {sy*30} Q -4 {sy*56} -30 {sy*52} Q -22 {sy*38} -18 {sy*28} Z" fill="#0c1a1c" stroke="{TEAL}" stroke-width="2" filter="url(#bl)"/>'
    s+=f'<path d="M -34 0 L -58 -16 L -52 0 L -58 16 Z" fill="#0c1a1c" stroke="{TEAL}" stroke-width="2" filter="url(#bl)"/>'
    s+=f'<circle r="34" fill="url(#bodyC)" stroke="{TEAL}" stroke-width="2.5" filter="url(#bl)"/><circle r="34" fill="url(#bodyC)"/><circle r="34" fill="none" stroke="{TEAL}" stroke-width="2"/>'
    s+=f'<path d="M 4 -6 Q 40 -30 64 -4" stroke="{TEAL}" stroke-width="4" fill="none" filter="url(#bl)"/>'
    s+=f'<circle cx="66" cy="-2" r="10" fill="{WARM}" filter="url(#bl2)"/><circle cx="66" cy="-2" r="6" fill="#fff6d0"/>'
    s+=f'<circle cx="24" cy="-13" r="5" fill="{TEAL}" filter="url(#bl)"/><circle cx="24" cy="13" r="6.5" fill="{TEAL}" filter="url(#bl)"/>'
    return s

V=[('А','Анемоня','Anemonya',PINK,A_front,A_top,['Тьма щекотная,','но света боится!']),
   ('Б','Кракенька','Krakenya',VIO,B_front,B_top,['Мама — Кракен. Я — нет.','Держи ракушку!']),
   ('В','Фонарушка','Lanternie',TEAL,C_front,C_top,['Свети на них!','Я подсвечу опасное.'])]
W,H=1800,1120
out=f'''<!DOCTYPE html><html><head><meta charset="utf-8"><style>
@font-face{{font-family:Russo;src:url(RussoOne-Regular.ttf)}}@font-face{{font-family:Rubik;src:url(Rubik-VariableFont_wght.ttf)}}
body{{margin:0;background:#070b16}}</style></head><body>
<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">
<defs>
<filter id="bl" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="3" result="b"/><feMerge><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge></filter>
<filter id="bl2" x="-100%" y="-100%" width="300%" height="300%"><feGaussianBlur stdDeviation="6" result="b"/><feMerge><feMergeNode in="b"/><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge></filter>
<filter id="bl3" x="-100%" y="-100%" width="300%" height="300%"><feGaussianBlur stdDeviation="18"/></filter>
<filter id="sh" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="7"/></filter>
<radialGradient id="bodyA" cx=".32" cy=".3" r=".8"><stop offset="0" stop-color="#3a2340"/><stop offset=".55" stop-color="#170d1c"/><stop offset="1" stop-color="#07050a"/></radialGradient>
<radialGradient id="bodyB" cx=".32" cy=".3" r=".8"><stop offset="0" stop-color="#2e2550"/><stop offset=".55" stop-color="#130e26"/><stop offset="1" stop-color="#06050d"/></radialGradient>
<radialGradient id="bodyC" cx=".32" cy=".3" r=".8"><stop offset="0" stop-color="#1d3a40"/><stop offset=".55" stop-color="#0b1a1e"/><stop offset="1" stop-color="#04090b"/></radialGradient>
<radialGradient id="warmTop" cx=".6" cy="0" r=".7"><stop offset="0" stop-color="{WARM}" stop-opacity=".22"/><stop offset="1" stop-color="{WARM}" stop-opacity="0"/></radialGradient>
<radialGradient id="sea" cx=".5" cy=".35" r=".8"><stop offset="0" stop-color="#0f1a30"/><stop offset="1" stop-color="#05070f"/></radialGradient>
<radialGradient id="sand" cx=".4" cy=".4" r=".7"><stop offset="0" stop-color="#2a2a30"/><stop offset="1" stop-color="#121318"/></radialGradient>
</defs>
<rect width="{W}" height="{H}" fill="url(#sea)"/>
<text x="900" y="70" fill="#fff" font-family="Russo" font-size="40" text-anchor="middle">Маскот: 3 облика на выбор</text>
<text x="900" y="108" fill="#9fb3cc" font-family="Rubik" font-size="21" text-anchor="middle">Сверху — портрет для меню и подсказок, снизу — как маскот выглядит в бою (вид сверху)</text>
'''
for i,(L,ru,en,c,fr,tp,lines) in enumerate(V):
    cx=300+i*600
    out+=f'<line x1="{cx+300}" y1="150" x2="{cx+300}" y2="1060" stroke="#1d2a44" stroke-width="2"/>' if i<2 else ''
    out+=f'<text x="{cx}" y="170" fill="{c}" font-family="Russo" font-size="34" text-anchor="middle" filter="url(#bl)">{L} · {ru}</text>'
    out+=f'<text x="{cx}" y="202" fill="#7fe8c8" font-family="Rubik" font-size="20" text-anchor="middle">en: {en}</text>'
    out+=f'<g transform="translate({cx},{545}) scale(1.25)">{fr()}</g>'
    # bubble
    bx,by=cx-200,735
    out+=f'<rect x="{bx}" y="{by}" width="400" height="92" rx="22" fill="#0d1428" stroke="#3a5a9a" stroke-width="2.5"/>'
    out+=f'<path d="M {cx-20} {by} L {cx} {by-18} L {cx+20} {by}" fill="#0d1428" stroke="#3a5a9a" stroke-width="2.5"/><rect x="{cx-22}" y="{by+1}" width="44" height="5" fill="#0d1428"/>'
    for k,t in enumerate(lines):
        out+=f'<text x="{cx}" y="{by+38+k*30}" fill="#dfe8f5" font-family="Rubik" font-size="23" text-anchor="middle">{t}</text>'
    # ground
    gy=950
    out+=f'<ellipse cx="{cx}" cy="{gy}" rx="200" ry="92" fill="url(#sand)" stroke="#26314a" stroke-width="2"/>'
    for (dx,dy,r) in [(-150,-20,6),(-120,40,4),(140,30,7),(160,-30,4),(-60,60,3),(90,62,3)]:
        out+=f'<ellipse cx="{cx+dx}" cy="{gy+dy}" rx="{r*1.4}" ry="{r}" fill="#22232b" stroke="#3b3f50" stroke-width="1"/>'
    out+=f'<g transform="translate({cx-20},{gy}) scale(1.35)">{tp()}</g>'
    out+=f'<text x="{cx}" y="{gy+118}" fill="#9fb3cc" font-family="Rubik" font-size="18" text-anchor="middle">в бою, вид сверху</text>'
out+='</svg></body></html>'
open('index.html','w').write(out)
