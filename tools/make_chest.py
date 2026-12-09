#!/usr/bin/env python3
"""Рисует сундуки за рекламу (art/chest/*.svg): три редкости, каждая из слоёв.

Слои в одной системе координат 512x512, чтобы в игре класть их друг на друга:
  <tier>_base.svg   — корпус: доски, железные полосы, заклёпки, уголки, замок;
  <tier>_lid.svg    — крышка спереди (поворачивается вокруг шва y=SEAM);
  <tier>_inner.svg  — изнанка крышки (видна, когда крышка откинута);
  runes_base.svg, runes_lid.svg — светящиеся руны, белые: цвет задаёт игра (аддитивно);
  crack.svg         — трещины на замке (проявляются от касаний);
  shell_fx.svg      — перламутровая ракушка для фонтана наград.
Запуск: python3 tools/make_chest.py (из корня проекта).
"""
import math
import os
import random

OUT = os.path.join(os.path.dirname(__file__), "..", "art", "chest")
SEAM = 262  # шов между крышкой и корпусом

TIERS = {
    # металл: блик, светлый, средний, тень; дерево: верх, низ, щели; камень
    "common": dict(m=["#ffffff", "#c9d6e6", "#6f8099", "#222b3a"], w=["#6b4327", "#3a2214", "#140a04"], gem=["#e9fdff", "#5ce1ff", "#0b6f9c"]),
    "rare": dict(m=["#ffffff", "#d7c4ff", "#7a58bf", "#25143f"], w=["#4b2c3e", "#25131f", "#0c050a"], gem=["#fbefff", "#c77dff", "#5a1a9c"]),
    "epic": dict(m=["#fffbe8", "#ffd76a", "#c08419", "#4a2a04"], w=["#7a2f1d", "#3e140b", "#160503"], gem=["#fff6e0", "#ff9d2e", "#a33b00"]),
}


def head(defs):
    return ('<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="0 0 512 512">'
            f"<defs>{defs}</defs>")


def lin(id_, stops, x1=0, y1=0, x2=0, y2=1):
    s = "".join(f'<stop offset="{o}" stop-color="{c}"{"" if a is None else f" stop-opacity=\"{a}\""}/>' for o, c, a in stops)
    return f'<linearGradient id="{id_}" x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}">{s}</linearGradient>'


def rad(id_, stops, cx=0.5, cy=0.5, r=0.5, fx=None, fy=None):
    s = "".join(f'<stop offset="{o}" stop-color="{c}"{"" if a is None else f" stop-opacity=\"{a}\""}/>' for o, c, a in stops)
    f = "" if fx is None else f' fx="{fx}" fy="{fy}"'
    return f'<radialGradient id="{id_}" cx="{cx}" cy="{cy}" r="{r}"{f}>{s}</radialGradient>'


def metal_defs(m):
    return (lin("mv", [(0, m[0], None), (0.18, m[1], None), (0.55, m[2], None), (0.85, m[3], None), (1, m[2], None)]) +
            lin("mh", [(0, m[3], None), (0.12, m[2], None), (0.4, m[1], None), (0.5, m[0], None), (0.62, m[1], None), (0.9, m[2], None), (1, m[3], None)], 0, 0, 1, 0) +
            rad("rv", [(0, m[0], None), (0.35, m[1], None), (0.8, m[2], None), (1, m[3], None)], 0.5, 0.5, 0.5, 0.35, 0.3))


def rivet(x, y, r=7.0):
    return (f'<circle cx="{x}" cy="{y + 1.5}" r="{r + 1.2}" fill="#000" opacity=".45"/>'
            f'<circle cx="{x}" cy="{y}" r="{r}" fill="url(#rv)"/>'
            f'<circle cx="{x - r * .35:.1f}" cy="{y - r * .38:.1f}" r="{r * .3:.1f}" fill="#fff" opacity=".8"/>')


def grain(rng, x0, x1, y0, y1, n, dark):
    out = []
    for _ in range(n):
        y = rng.uniform(y0 + 3, y1 - 3)
        xs = rng.uniform(x0, x1 - 60)
        xe = min(x1, xs + rng.uniform(60, 220))
        amp = rng.uniform(-3, 3)
        op = rng.uniform(0.12, 0.35)
        out.append(f'<path d="M{xs:.0f} {y:.1f} C{xs + (xe - xs) / 3:.0f} {y + amp:.1f} {xs + 2 * (xe - xs) / 3:.0f} {y - amp:.1f} {xe:.0f} {y + amp / 2:.1f}" '
                   f'stroke="{dark}" stroke-width="{rng.uniform(0.8, 2.2):.1f}" fill="none" opacity="{op:.2f}" stroke-linecap="round"/>')
    # сучки
    for _ in range(2):
        cx, cy = rng.uniform(x0 + 30, x1 - 30), rng.uniform(y0 + 6, y1 - 6)
        out.append(f'<ellipse cx="{cx:.0f}" cy="{cy:.0f}" rx="{rng.uniform(7, 12):.0f}" ry="{rng.uniform(2.5, 4):.1f}" fill="none" stroke="{dark}" stroke-width="1.6" opacity=".4"/>'
                   f'<ellipse cx="{cx:.0f}" cy="{cy:.0f}" rx="3" ry="1.4" fill="{dark}" opacity=".5"/>')
    return "".join(out)


def base(tier, t):
    m, w, g = t["m"], t["w"], t["gem"]
    rng = random.Random(7)
    defs = metal_defs(m) + lin("wd", [(0, w[0], None), (1, w[1], None)]) + \
        rad("gm", [(0, g[0], None), (0.3, g[1], None), (1, g[2], None)], 0.5, 0.5, 0.5, 0.38, 0.32) + \
        lin("ao", [(0, "#000", 0.55), (1, "#000", 0)]) + lin("sh", [(0, "#000", 0), (1, "#000", 0.55)])
    s = [head(defs)]
    L, R, B = 52, 460, 470  # корпус чуть сужается книзу
    body = f"M{L} {SEAM} H{R} L{R - 10} {B} H{L + 10} Z"
    s.append(f'<path d="{body}" fill="url(#wd)"/>')
    rows = [SEAM + 14, SEAM + 66, SEAM + 118, SEAM + 168, B - 8]
    for i in range(len(rows) - 1):
        y0, y1 = rows[i], rows[i + 1]
        tone = ["#ffffff", "#000000"][i % 2]
        s.append(f'<rect x="{L}" y="{y0}" width="{R - L}" height="{y1 - y0}" fill="{tone}" opacity="{0.035 if i % 2 == 0 else 0.08}"/>')
        s.append(grain(rng, L + 6, R - 6, y0, y1, 9, w[2]))
        s.append(f'<path d="M{L} {y1} H{R}" stroke="{w[2]}" stroke-width="3.5" opacity=".85"/>')
        s.append(f'<path d="M{L} {y1 + 2.5} H{R}" stroke="#fff" stroke-width="1" opacity=".08"/>')
    # тень под крышкой и затемнение книзу
    s.append(f'<rect x="{L}" y="{SEAM}" width="{R - L}" height="46" fill="url(#ao)"/>')
    s.append(f'<path d="M{L + 4} {B - 70} H{R - 4} L{R - 10} {B} H{L + 10} Z" fill="url(#sh)"/>')
    # вертикальные полосы
    for x in (118, 360):
        s.append(f'<rect x="{x - 2}" y="{SEAM}" width="38" height="{B - SEAM}" fill="#000" opacity=".4"/>')
        s.append(f'<rect x="{x}" y="{SEAM}" width="34" height="{B - SEAM}" fill="url(#mh)"/>')
        s.append(f'<rect x="{x + 4}" y="{SEAM}" width="2" height="{B - SEAM}" fill="#fff" opacity=".35"/>')
        s.append(f'<rect x="{x}" y="{SEAM}" width="34" height="{B - SEAM}" fill="none" stroke="{m[3]}" stroke-width="2"/>')
        for y in range(SEAM + 40, B - 20, 44):
            s.append(rivet(x + 17, y, 6.5))
    # нижняя окантовка и ножки
    s.append(f'<path d="M{L + 6} {B - 26} H{R - 6} L{R - 10} {B} H{L + 10} Z" fill="url(#mv)" stroke="{m[3]}" stroke-width="2"/>')
    s.append(f'<path d="M{L + 10} {B - 23} H{R - 10}" stroke="#fff" stroke-width="1.5" opacity=".5"/>')
    for x in (L + 22, R - 22):
        s.append(f'<path d="M{x - 26} {B} h52 l-8 16 h-36 z" fill="url(#mv)" stroke="{m[3]}" stroke-width="2"/>')
    # уголки с завитками
    for sx, ox in ((1, L), (-1, R)):
        for top in (True, False):
            y = SEAM if top else B
            d = 1 if top else -1
            p = (f"M{ox} {y} h{sx * 58} q{sx * -8} {d * 10} {sx * -22} {d * 12} q{sx * -14} {d * 4} {sx * -18} {d * 22} "
                 f"q{sx * -2} {d * 14} {sx * -12} {d * 30} h{sx * -6} z")
            s.append(f'<path d="{p}" fill="url(#mv)" stroke="{m[3]}" stroke-width="2"/>')
            s.append(rivet(ox + sx * 14, y + d * 16, 5.5))
    # верхняя окантовка (кромка у шва)
    s.append(f'<rect x="{L - 6}" y="{SEAM}" width="{R - L + 12}" height="22" rx="4" fill="url(#mv)" stroke="{m[3]}" stroke-width="2"/>')
    s.append(f'<path d="M{L} {SEAM + 4} H{R}" stroke="#fff" stroke-width="2" opacity=".55"/>')
    for x in range(L + 30, R - 10, 52):
        s.append(rivet(x, SEAM + 11, 4.5))
    # замок
    cx = 256
    plate = f"M{cx - 50} {SEAM - 8} H{cx + 50} V{SEAM + 70} Q{cx + 50} {SEAM + 112} {cx} {SEAM + 132} Q{cx - 50} {SEAM + 112} {cx - 50} {SEAM + 70} Z"
    s.append(f'<path d="{plate}" fill="#000" opacity=".5" transform="translate(0 5)"/>')
    s.append(f'<path d="{plate}" fill="url(#mv)" stroke="{m[3]}" stroke-width="2.5"/>')
    inner = f"M{cx - 40} {SEAM + 2} H{cx + 40} V{SEAM + 68} Q{cx + 40} {SEAM + 102} {cx} {SEAM + 119} Q{cx - 40} {SEAM + 102} {cx - 40} {SEAM + 68} Z"
    s.append(f'<path d="{inner}" fill="none" stroke="{m[3]}" stroke-width="2" opacity=".7"/>')
    s.append(f'<path d="{inner}" fill="none" stroke="#fff" stroke-width="1" opacity=".35" transform="translate(1 1.5)"/>')
    for (x, y) in ((cx - 32, SEAM + 10), (cx + 32, SEAM + 10)):
        s.append(rivet(x, y, 4.5))
    # камень в оправе
    s.append(f'<circle cx="{cx}" cy="{SEAM + 34}" r="21" fill="{m[3]}"/>')
    s.append(f'<circle cx="{cx}" cy="{SEAM + 34}" r="18" fill="url(#gm)"/>')
    s.append(f'<path d="M{cx - 18} {SEAM + 34} L{cx} {SEAM + 16} L{cx + 18} {SEAM + 34} L{cx} {SEAM + 52} Z" fill="#fff" opacity=".12"/>')
    s.append(f'<ellipse cx="{cx - 6}" cy="{SEAM + 26}" rx="6" ry="4" fill="#fff" opacity=".85"/>')
    # скважина
    s.append(f'<path d="M{cx} {SEAM + 66} a11 11 0 0 1 6 20 l5 22 h-22 l5 -22 a11 11 0 0 1 6 -20 z" fill="#050302"/>')
    s.append(f'<path d="M{cx - 9} {SEAM + 72} a11 11 0 0 1 4 -5" stroke="#fff" stroke-width="1.5" fill="none" opacity=".35"/>')
    s.append("</svg>")
    return "".join(s)


def lid(tier, t):
    m, w = t["m"], t["w"]
    rng = random.Random(11)
    defs = metal_defs(m) + lin("wl", [(0, w[0], None), (0.6, w[1], None), (1, w[1], None)]) + \
        lin("hl", [(0, "#fff", 0.32), (1, "#fff", 0)]) + lin("ao2", [(0, "#000", 0), (1, "#000", 0.5)]) + \
        rad("med", [(0, m[1], None), (0.7, m[2], None), (1, m[3], None)], 0.5, 0.5, 0.5, 0.4, 0.35)
    s = [head(defs)]
    L, R, T = 44, 468, 120
    dome = f"M{L} {SEAM} V{SEAM - 70} C{L} {T - 6} {R} {T - 6} {R} {SEAM - 70} V{SEAM} Z"
    s.append(f'<path d="{dome}" fill="url(#wl)"/>')
    s.append(f'<clipPath id="dc"><path d="{dome}"/></clipPath><g clip-path="url(#dc)">')
    # изогнутые доски
    for k, y in enumerate((SEAM - 34, SEAM - 74, SEAM - 108)):
        s.append(f'<path d="M{L} {y} C{L + 60} {y - 22 - k * 8} {R - 60} {y - 22 - k * 8} {R} {y}" stroke="{w[2]}" stroke-width="3.5" fill="none" opacity=".85"/>')
    s.append(grain(rng, L + 10, R - 10, SEAM - 105, SEAM - 8, 14, w[2]))
    s.append(f'<path d="{dome}" fill="url(#ao2)" opacity=".8"/>')
    s.append(f'<path d="M{L + 20} {SEAM - 80} C{L + 40} {T + 18} {R - 40} {T + 18} {R - 20} {SEAM - 80}" stroke="url(#hl)" stroke-width="18" fill="none" opacity=".7"/>')
    s.append("</g>")
    # кант по куполу
    s.append(f'<path d="M{L - 4} {SEAM - 70} C{L - 4} {T - 12} {R + 4} {T - 12} {R + 4} {SEAM - 70}" stroke="{m[3]}" stroke-width="20" fill="none"/>')
    s.append(f'<path d="M{L - 4} {SEAM - 70} C{L - 4} {T - 12} {R + 4} {T - 12} {R + 4} {SEAM - 70}" stroke="url(#mv)" stroke-width="15" fill="none"/>')
    s.append(f'<path d="M{L + 2} {SEAM - 78} C{L + 8} {T - 2} {R - 8} {T - 2} {R - 2} {SEAM - 78}" stroke="#fff" stroke-width="2" fill="none" opacity=".45"/>')
    for x in (L - 4, R - 11):
        s.append(f'<rect x="{x}" y="{SEAM - 72}" width="15" height="72" fill="url(#mh)" stroke="{m[3]}" stroke-width="2"/>')
    # полосы на крышке
    for x in (118, 360):
        p = f"M{x} {SEAM} V{T + 14} Q{x + 17} {T + 6} {x + 34} {T + 14} V{SEAM} Z"
        s.append(f'<path d="{p}" fill="url(#mh)" stroke="{m[3]}" stroke-width="2"/>')
        s.append(f'<path d="M{x + 4} {SEAM} V{T + 16}" stroke="#fff" stroke-width="2" opacity=".35"/>')
        for y in (T + 40, SEAM - 64, SEAM - 24):
            s.append(rivet(x + 17, y, 6.5))
    # медальон с маяком
    cx, cy = 256, SEAM - 82
    s.append(f'<circle cx="{cx}" cy="{cy + 4}" r="44" fill="#000" opacity=".45"/>')
    s.append(f'<circle cx="{cx}" cy="{cy}" r="42" fill="url(#mv)" stroke="{m[3]}" stroke-width="2.5"/>')
    s.append(f'<circle cx="{cx}" cy="{cy}" r="33" fill="url(#med)" stroke="{m[3]}" stroke-width="1.5"/>')
    s.append(f'<path d="M{cx - 9} {cy + 24} L{cx - 5} {cy - 10} H{cx + 5} L{cx + 9} {cy + 24} Z M{cx - 7} {cy - 12} h14 v-8 h-14 z M{cx - 9} {cy - 20} L{cx} {cy - 28} L{cx + 9} {cy - 20} Z" fill="{m[3]}" opacity=".85"/>')
    s.append(f'<path d="M{cx - 30} {cy + 22} q15 -6 30 0 t30 0" stroke="{m[3]}" stroke-width="2.5" fill="none" opacity=".8"/>')
    for a in range(0, 360, 45):
        x, y = cx + 37.5 * math.cos(math.radians(a)), cy + 37.5 * math.sin(math.radians(a))
        s.append(rivet(round(x, 1), round(y, 1), 2.6))
    # нижний кант крышки
    s.append(f'<rect x="{L - 8}" y="{SEAM - 22}" width="{R - L + 16}" height="24" rx="4" fill="url(#mv)" stroke="{m[3]}" stroke-width="2"/>')
    s.append(f'<path d="M{L - 4} {SEAM - 18} H{R + 4}" stroke="#fff" stroke-width="2" opacity=".55"/>')
    for x in range(L + 30, R - 10, 52):
        s.append(rivet(x, SEAM - 10, 4.5))
    s.append("</svg>")
    return "".join(s)


def inner(tier, t):
    m, w = t["m"], t["w"]
    defs = metal_defs(m) + lin("wi", [(0, w[1], None), (1, w[2], None)])
    L, R, T = 44, 468, 160
    p = f"M{L} {SEAM} V{SEAM - 60} C{L} {T} {R} {T} {R} {SEAM - 60} V{SEAM} Z"
    s = [head(defs), f'<path d="{p}" fill="url(#wi)" stroke="{m[3]}" stroke-width="3"/>']
    for k in range(1, 6):
        x = L + (R - L) * k / 6
        s.append(f'<path d="M{x:.0f} {SEAM} V{T + 30}" stroke="#000" stroke-width="3" opacity=".5"/>')
    s.append(f'<rect x="{L - 8}" y="{SEAM - 18}" width="{R - L + 16}" height="20" rx="4" fill="url(#mv)" stroke="{m[3]}" stroke-width="2"/>')
    s.append("</svg>")
    return "".join(s)


def runes_base():
    s = [head("")]
    st = 'stroke="#fff" stroke-linecap="round" stroke-linejoin="round" fill="none"'
    for x0 in (66, 400):
        for row, y in enumerate((SEAM + 92, SEAM + 144)):
            d = f"M{x0} {y} h10 l6 -9 l6 9 h8 m6 0 l5 -12 m6 12 h6"
            s.append(f'<path d="{d}" {st} stroke-width="3"/>')
    s.append(f'<path d="M180 {SEAM + 182} h28 l8 -10 l8 10 h64 l8 -10 l8 10 h28" {st} stroke-width="3"/>')
    s.append(f'<path d="M256 {SEAM + 34} m-27 0 a27 27 0 1 0 54 0 a27 27 0 1 0 -54 0" {st} stroke-width="3" opacity=".9"/>')
    s.append("</svg>")
    return "".join(s)


def runes_lid():
    s = [head("")]
    st = 'stroke="#fff" stroke-linecap="round" stroke-linejoin="round" fill="none"'
    cx, cy = 256, SEAM - 82
    s.append(f'<circle cx="{cx}" cy="{cy}" r="46" {st} stroke-width="3"/>')
    for x0, dirn in ((172, -1), (340, 1)):
        s.append(f'<path d="M{x0} {SEAM - 54} h{dirn * 10} l{dirn * 6} -10 l{dirn * 6} 10 h{dirn * 12} M{x0} {SEAM - 96} h{dirn * 18} l{dirn * 5} -8 l{dirn * 5} 8" {st} stroke-width="3"/>')
    s.append("</svg>")
    return "".join(s)


def crack():
    s = [head("")]
    st = 'stroke="#fff" stroke-linecap="round" stroke-linejoin="round" fill="none"'
    s.append(f'<path d="M222 {SEAM + 4} l14 20 l-8 14 l16 18 l-6 18 M290 {SEAM + 8} l-12 22 l10 14 l-14 20 M244 {SEAM + 110} l12 -16 l14 10" {st} stroke-width="3.2"/>')
    s.append("</svg>")
    return "".join(s)


def shell_fx():
    defs = lin("sg", [(0, "#fff0fb", None), (0.4, "#ff9be3", None), (1, "#9d3cf0", None)]) + \
        rad("sp", [(0, "#ffffff", 0.9), (1, "#ffffff", 0)], 0.35, 0.3, 0.45)
    s = ['<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64">', f"<defs>{defs}</defs>"]
    s.append('<path d="M32 58 L7 24 C12 10 22 5 32 5 C42 5 52 10 57 24 Z" fill="url(#sg)" stroke="#ffe3f7" stroke-width="1.5"/>')
    for a in (-38, -24, -11, 0, 11, 24, 38):
        x = 32 + 27 * math.sin(math.radians(a))
        y = 58 - 52 * math.cos(math.radians(a * 0.9))
        s.append(f'<path d="M32 58 L{x:.1f} {y:.1f}" stroke="#6b1d9c" stroke-width="1.6" opacity=".45"/>')
    s.append('<path d="M24 57 h16 l-3 5 h-10 z" fill="#ffd3f3"/>')
    s.append('<ellipse cx="24" cy="18" rx="10" ry="6" fill="url(#sp)"/>')
    s.append("</svg>")
    return "".join(s)


def main():
    os.makedirs(OUT, exist_ok=True)
    files = {"runes_base.svg": runes_base(), "runes_lid.svg": runes_lid(), "crack.svg": crack(), "shell_fx.svg": shell_fx()}
    for name, t in TIERS.items():
        files[f"{name}_base.svg"] = base(name, t)
        files[f"{name}_lid.svg"] = lid(name, t)
        files[f"{name}_inner.svg"] = inner(name, t)
        # значок для вкладки: корпус + крышка одним файлом, обрезан по сундуку
        b, l = files[f"{name}_base.svg"], files[f"{name}_lid.svg"]
        body = b[b.index("<defs>"):-6] + "<g>" + l[l.index("<defs>"):-6].replace('id="', 'id="L').replace("url(#", "url(#L") + "</g>"
        files[f"{name}_icon.svg"] = '<svg xmlns="http://www.w3.org/2000/svg" width="420" height="400" viewBox="46 92 420 400">' + body + "</svg>"
    for fn, data in files.items():
        with open(os.path.join(OUT, fn), "w", encoding="utf-8") as f:
            f.write(data)
    print("written", len(files))


if __name__ == "__main__":
    main()
