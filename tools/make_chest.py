#!/usr/bin/env python3
"""Сундуки за рекламу (art/chest/*.svg): плоский стиль значков меню — без тёмных контуров,
тёмная заливка и светящиеся неоновые линии (как герои). Три редкости, каждая из слоёв в общей системе координат 480x420:
  <tier>_body.svg — корпус с окантовкой;  <tier>_lid.svg — закрытая крышка (шов y=SEAM);
  <tier>_back.svg — откинутая крышка изнутри (рисуется за корпусом);  <tier>_lock.svg — замок;
  <tier>_icon.svg — всё вместе, для вкладки.  Плюс shell_fx.svg (ракушка) и spark.svg (искра-звезда).
Запуск из корня проекта: python3 tools/make_chest.py
"""
import os

OUT = os.path.join(os.path.dirname(__file__), "..", "art", "chest")
W, H, SEAM = 480, 420, 200
TIERS = {
    # металл: свет, неон, тёмная заливка; дерево: неон, верх, низ; изнанка: верх, низ
    "common": dict(m=("#eaffff", "#63e6ff", "#0d4a66"), w=("#4db8ff", "#143a78", "#0a1c44"), i=("#0c2350", "#050d26")),
    "rare": dict(m=("#f3e3ff", "#b98cff", "#3a1f7a"), w=("#8a94ff", "#2a2580", "#120f48"), i=("#191450", "#08062a")),
    "epic": dict(m=("#fff3b0", "#ffc940", "#6b4a0c"), w=("#4db8ff", "#16357a", "#0a1a44"), i=("#0c2350", "#050d26")),
}


def defs(t):
    m, w, i = t["m"], t["w"], t["i"]
    g = lambda id_, a, c: f'<linearGradient id="{id_}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{a}"/><stop offset="1" stop-color="{c}"/></linearGradient>'
    return ("<defs>" + g("b", w[1], w[2]) + g("i", i[0], i[1])
            + f'<linearGradient id="md" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{m[2]}"/><stop offset="1" stop-color="{m[2]}" stop-opacity=".82"/></linearGradient>'
            + '<linearGradient id="sh" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#000" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity=".4"/></linearGradient>'
            + "</defs>")


def svg(body, t, vb=f"0 0 {W} {H}", w=W, h=H):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="{vb}">{defs(t)}{body}</svg>'


def neon(d, col, fill="none", w=3.5, glow=1.0):
    """Неоновая линия: мягкое свечение (две широкие прозрачные обводки) и яркая сердцевина."""
    a = f'd="{d}" fill="none" stroke="{col}" stroke-linejoin="round" stroke-linecap="round"'
    return (f'<path d="{d}" fill="{fill}"/>' if fill != "none" else "") + (
        f'<path {a} stroke-width="{w + 11}" opacity="{.10 * glow}"/><path {a} stroke-width="{w + 5}" opacity="{.22 * glow}"/>'
        f'<path {a} stroke-width="{w}"/>')


def rrect(x, y, w, h, r):
    return f"M{x + r} {y}H{x + w - r}Q{x + w} {y} {x + w} {y + r}V{y + h - r}Q{x + w} {y + h} {x + w - r} {y + h}H{x + r}Q{x} {y + h} {x} {y + h - r}V{y + r}Q{x} {y} {x + r} {y}Z"


def rivet(t, x, y, r=5):
    return f'<circle cx="{x}" cy="{y}" r="{r + 4}" fill="{t["m"][1]}" opacity=".25"/><circle cx="{x}" cy="{y}" r="{r}" fill="{t["m"][0]}"/>'


def body(t):
    L, R, B = 56, 424, 392
    m, w = t["m"], t["w"]
    s = neon(rrect(L, SEAM, R - L, B - SEAM, 16), w[0], "url(#b)")
    s += f'<rect x="{L + 4}" y="{B - 80}" width="{R - L - 8}" height="76" rx="12" fill="url(#sh)"/>'
    for y in (SEAM + 70, SEAM + 126):  # доски
        s += f'<path d="M{L + 10} {y}H{R - 10}" stroke="{w[0]}" stroke-opacity=".38" stroke-width="2" stroke-linecap="round"/>'
    for x in (106, 330):
        s += neon(f"M{x} {SEAM}H{x + 44}V{B - 30}H{x}Z", m[1], "url(#md)", 3)
        s += rivet(t, x + 22, SEAM + 62) + rivet(t, x + 22, SEAM + 118)
    s += neon(rrect(L - 8, B - 32, R - L + 16, 38, 12), m[1], "url(#md)")
    for x in (L + 22, 240, R - 22):
        s += rivet(t, x, B - 13, 4)
    return s


def lid(t):
    L, R = 48, 432
    m, w = t["m"], t["w"]
    s = neon(f"M{L} {SEAM}V{SEAM - 76}Q{L} 56 {L + 88} 56H{R - 88}Q{R} 56 {R} {SEAM - 76}V{SEAM}Z", w[0], "url(#b)")
    s += f'<path d="M{L + 12} {SEAM - 66}Q240 {SEAM - 88} {R - 12} {SEAM - 66}" stroke="{w[0]}" stroke-opacity=".38" stroke-width="2" fill="none" stroke-linecap="round"/>'
    for x in (106, 330):
        s += neon(f"M{x} {SEAM}V60Q{x + 22} 55 {x + 44} 60V{SEAM}Z", m[1], "url(#md)", 3) + rivet(t, x + 22, 92) + rivet(t, x + 22, 140)
    # блик, как на шляпе смотрителя
    s += f'<path d="M{L + 24} {SEAM - 86}Q{L + 30} 80 {L + 50} 76" stroke="#fff" stroke-opacity=".85" stroke-width="5" fill="none" stroke-linecap="round"/>'
    s += neon(rrect(L - 10, SEAM - 20, R - L + 20, 40, 16), m[1], "url(#md)")
    return s


def lock(t):
    cx, m = 240, t["m"]
    d = f"M{cx - 42} {SEAM - 32}H{cx + 42}V{SEAM + 42}Q{cx + 42} {SEAM + 80} {cx} {SEAM + 98}Q{cx - 42} {SEAM + 80} {cx - 42} {SEAM + 42}Z"
    s = neon(d, m[1], m[2], 4, 1.3)
    # замочная скважина светится изнутри
    s += f'<circle cx="{cx}" cy="{SEAM + 22}" r="22" fill="{m[1]}" opacity=".22"/>'
    s += f'<circle cx="{cx}" cy="{SEAM + 22}" r="12" fill="{m[0]}"/><path d="M{cx - 6} {SEAM + 28}h12l5 30h-22z" fill="{m[0]}"/>'
    return s


def back(t):
    """Откинутая крышка: видна изнанка, стоит над корпусом."""
    m, w = t["m"], t["w"]
    s = neon(f"M66 {SEAM + 10}L86 50Q240 22 394 50L414 {SEAM + 10}Z", w[0], "url(#i)", 3, 0.8)
    for x in (116, 326):
        s += f'<path d="M{x} {SEAM + 10}L{x + 6} 44H{x + 34}L{x + 38} {SEAM + 10}Z" fill="{m[2]}" opacity=".7"/>'
    s += neon("M86 50Q240 22 394 50L396 66Q240 38 84 66Z", m[1], "url(#md)", 3)
    return s


def shell():
    return ('<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 96 96"><defs>'
            '<linearGradient id="s" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffe3f6"/><stop offset=".45" stop-color="#ff8fdc"/><stop offset="1" stop-color="#b44be0"/></linearGradient>'
            '<radialGradient id="h" cx=".35" cy=".28" r=".5"><stop offset="0" stop-color="#fff" stop-opacity=".9"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></radialGradient></defs>'
            '<path d="M48 88L10 38Q14 20 30 12Q48 4 66 12Q82 20 86 38Z" fill="url(#s)"/>'
            + "".join(f'<path d="M48 88L{x} {y}" stroke="#8a2fbf" stroke-opacity=".4" stroke-width="3" stroke-linecap="round"/>' for x, y in ((16, 36), (26, 18), (38, 10), (48, 8), (58, 10), (70, 18), (80, 36)))
            + '<path d="M38 84h20l-4 8H42z" fill="#ffd0f2"/><ellipse cx="34" cy="28" rx="16" ry="11" fill="url(#h)"/></svg>')


def spark():
    return ('<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64">'
            '<path d="M32 0Q34 26 64 32Q34 38 32 64Q30 38 0 32Q30 26 32 0Z" fill="#fff"/></svg>')


def main():
    os.makedirs(OUT, exist_ok=True)
    files = {"shell_fx.svg": shell(), "spark.svg": spark()}
    for name, t in TIERS.items():
        files[f"{name}_body.svg"] = svg(body(t), t)
        files[f"{name}_lid.svg"] = svg(lid(t), t)
        files[f"{name}_lock.svg"] = svg(lock(t), t)
        files[f"{name}_back.svg"] = svg(back(t), t)
        files[f"{name}_icon.svg"] = svg(body(t) + lid(t) + lock(t), t, "20 30 440 380", 440, 380)
        files[f"{name}_open.svg"] = svg(back(t) + body(t), t)
    for fn, data in files.items():
        with open(os.path.join(OUT, fn), "w", encoding="utf-8") as f:
            f.write(data)
    print("written", len(files))


if __name__ == "__main__":
    main()
