#!/usr/bin/env python3
"""Рисует значки улучшений и бонусов в art/icons/*.svg в подаче набора art/menu: только сам рисунок,
гладкие градиенты и блик сверху, без жетона и без тёмных контуров. Кольцо и свечение добавляет игра.
Фильтры SVG не используются: движок их не рисует. Запуск: python3 tools/make_icons.py"""
import math
import os

OUT = os.path.join(os.path.dirname(__file__), "..", "art", "icons")


def icon(col, dark, light, glyph):
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128">
  <defs>
    <linearGradient id="m" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="{light}"/><stop offset="0.55" stop-color="{col}"/><stop offset="1" stop-color="{dark}"/>
    </linearGradient>
    <linearGradient id="gold" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#fff3a8"/><stop offset="0.5" stop-color="#ffc93c"/><stop offset="1" stop-color="#f08a12"/>
    </linearGradient>
    <linearGradient id="shaft" gradientUnits="userSpaceOnUse" x1="0" y1="20" x2="0" y2="112">
      <stop offset="0" stop-color="#fff3a8"/><stop offset="0.5" stop-color="#ffc93c"/><stop offset="1" stop-color="#f08a12"/>
    </linearGradient>
    <linearGradient id="rayl" gradientUnits="userSpaceOnUse" x1="64" y1="0" x2="4" y2="0">
      <stop offset="0" stop-color="#fff3b0" stop-opacity="0.95"/><stop offset="1" stop-color="#ffd14a" stop-opacity="0.05"/>
    </linearGradient>
    <linearGradient id="rayr" gradientUnits="userSpaceOnUse" x1="64" y1="0" x2="124" y2="0">
      <stop offset="0" stop-color="#fff3b0" stop-opacity="0.95"/><stop offset="1" stop-color="#ffd14a" stop-opacity="0.05"/>
    </linearGradient>
    <linearGradient id="steel" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#ffffff"/><stop offset="1" stop-color="#8fb4e8"/>
    </linearGradient>
    <linearGradient id="red" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#ff9a8a"/><stop offset="0.5" stop-color="#ff4b5a"/><stop offset="1" stop-color="#b8143f"/>
    </linearGradient>
    <linearGradient id="mint" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#d6ffef"/><stop offset="1" stop-color="#3fd9a4"/>
    </linearGradient>
  </defs>
  <g stroke-linecap="round" stroke-linejoin="round">
{glyph}
  </g>
</svg>
'''


def harpoon(x1, y1, x2, y2, w=8, head=17):
    """Гарпун: золотое древко и стальной наконечник с зазубринами."""
    a = math.atan2(y2 - y1, x2 - x1)

    def p(d, off):
        return "%.1f %.1f" % (x2 + math.cos(a) * d - math.sin(a) * off, y2 + math.sin(a) * d + math.cos(a) * off)
    return (f'<path d="M{x1} {y1} L{p(-head * 0.6, 0)}" stroke="url(#shaft)" stroke-width="{w}" fill="none"/>'
            f'<path d="M{p(head * 0.75, 0)} L{p(-head, head * 0.8)} L{p(-head * 0.55, 0)} L{p(-head, -head * 0.8)} Z" fill="url(#steel)"/>')


HEART = 'M64 104 C22 74 18 34 44 32 C56 31 64 44 64 44 C64 44 72 31 84 32 C110 34 106 74 64 104 Z'


def heart(scale=1.0, dx=0, dy=0, fill='url(#red)'):
    return (f'<g transform="translate({dx} {dy}) translate(64 66) scale({scale}) translate(-64 -66)">'
            f'<path d="{HEART}" fill="{fill}"/>'
            f'<path d="M34 54 Q34 40 47 39" stroke="#fff" stroke-width="6" fill="none" opacity="0.6"/></g>')


def plus(cx, cy, r=17):
    """Золотой кружок с плюсом: «больше»."""
    return (f'<circle cx="{cx}" cy="{cy}" r="{r + 4}" fill="#0a1428"/><circle cx="{cx}" cy="{cy}" r="{r}" fill="url(#gold)"/>'
            f'<path d="M{cx} {cy - 8} V{cy + 8} M{cx - 8} {cy} H{cx + 8}" stroke="#5a2a00" stroke-width="5.5" fill="none"/>')


def spark(cx, cy, r, fill='url(#gold)'):
    """Четырёхлучевая искра."""
    k = r * 0.24
    return (f'<path d="M{cx} {cy - r} L{cx + k} {cy - k} L{cx + r} {cy} L{cx + k} {cy + k} L{cx} {cy + r} '
            f'L{cx - k} {cy + k} L{cx - r} {cy} L{cx - k} {cy - k} Z" fill="{fill}"/>')


def lines(*rows):
    """Белые штрихи скорости: (x1, x2, y)."""
    return ''.join(f'<path d="M{a} {y} H{b}" stroke="#fff" stroke-width="6" opacity="{0.9 - i * 0.2:.1f}" fill="none"/>'
                   for i, (a, b, y) in enumerate(rows))


def magnet(y=0, s=1.0):
    return (f'<g transform="translate(64 {64 + y}) scale({s}) translate(-64 -64)">'
            '<path d="M30 30 V66 A34 34 0 0 0 98 66 V30 H76 V66 A12 12 0 0 1 52 66 V30 Z" fill="url(#red)"/>'
            '<path d="M30 30 H52 V48 H30 Z M76 30 H98 V48 H76 Z" fill="url(#steel)"/>'
            '<path d="M36 54 V66 A28 28 0 0 0 44 86" stroke="#fff" stroke-width="5" fill="none" opacity="0.4"/></g>')


SHIELD = 'M64 16 L104 30 Q107 82 64 112 Q21 82 24 30 Z'

ICONS = {
    # улучшения в бою
    "damage": ("#ff6a4a", "#a8281c", "#ffb08a", harpoon(24, 106, 84, 46, 10, 22) + spark(92, 34, 24) + spark(40, 44, 11, '#fff3a8')),
    "fire_rate": ("#ffb43c", "#b06a0c", "#ffe08a", harpoon(40, 78, 96, 30, 8, 18) + harpoon(52, 106, 108, 58, 8, 18)
                  + lines((12, 40, 48), (8, 30, 66), (16, 40, 84))),
    "multishot": ("#ffd24a", "#b0820c", "#fff0a0", harpoon(64, 112, 64, 28, 8, 18) + harpoon(56, 112, 24, 44, 8, 18)
                  + harpoon(72, 112, 104, 44, 8, 18)),
    "pierce": ("#5a9cf0", "#1c4a9a", "#b0d4ff",
               '<circle cx="50" cy="64" r="34" fill="url(#m)"/><circle cx="50" cy="64" r="21" fill="#0a1428"/>'
               '<circle cx="50" cy="64" r="11" fill="url(#m)"/>' + harpoon(8, 64, 108, 64, 9, 20)),
    "shield": ("#3cc8ec", "#127a9a", "#b8f2ff",
               f'<path d="{SHIELD}" fill="url(#steel)"/>'
               '<path d="M64 28 L94 38 Q96 78 64 100 Q32 78 34 38 Z" fill="url(#m)"/>'
               '<path d="M64 28 L94 38 Q96 78 64 100 Z" fill="#06384a" opacity="0.28"/>'
               '<path d="M42 46 Q42 62 50 74" stroke="#fff" stroke-width="5" fill="none" opacity="0.6"/>'),
    "speed": ("#4ae0a0", "#128a5a", "#c0ffe0",
              '<path d="M40 82 Q34 52 56 48 L66 26 Q76 20 86 28 L82 50 Q112 54 116 82 Z" fill="url(#m)"/>'
              '<path d="M38 82 H116 Q118 96 106 98 H46 Q36 96 38 82 Z" fill="url(#steel)"/>'
              '<path d="M68 34 L64 52" stroke="#fff" stroke-width="5" fill="none" opacity="0.55"/>'
              + lines((10, 30, 50), (6, 26, 68), (12, 28, 86))),
    "max_hp": ("#ff5a78", "#b8143f", "#ffa8b8", heart(1.1)),
    "magnet": ("#9a74f0", "#4a2aa8", "#d4c0ff", magnet(8) + spark(40, 14, 9, '#fff3a8') + spark(88, 14, 9, '#fff3a8')
               + spark(64, 8, 7, '#fff3a8')),
    "beam": ("#ffc83c", "#b0780c", "#fff0a0",
             '<path d="M64 46 L4 16 V50 Z" fill="url(#rayl)"/><path d="M64 46 L124 16 V50 Z" fill="url(#rayr)"/>'
             '<path d="M52 62 H76 L84 114 H44 Z" fill="url(#steel)"/>'
             '<path d="M50 76 H78 L80 90 H48 Z" fill="url(#red)"/><path d="M46 102 H82 L84 114 H44 Z" fill="url(#red)"/>'
             '<rect x="46" y="58" width="36" height="7" rx="3" fill="#2a3d6e"/>'
             '<rect x="52" y="36" width="24" height="22" rx="4" fill="url(#gold)"/>'
             '<path d="M46 38 Q64 10 82 38 Z" fill="url(#red)"/>'),
    # бонусы мастерской
    "hp": ("#ff5a78", "#b8143f", "#ffa8b8", heart(0.98, -6, 6) + plus(98, 30)),
    "power": ("#ff6a4a", "#a8281c", "#ffb08a", harpoon(22, 108, 78, 52, 11, 24)
              + '<path d="M84 34 L98 18 L112 34 M84 52 L98 36 L112 52" stroke="url(#gold)" stroke-width="8" fill="none"/>'),
    "crit": ("#ff8c3c", "#b0480c", "#ffd0a0",
             '<path d="M64 8 L77 40 L110 30 L90 58 L114 84 L80 82 L64 116 L48 82 L14 84 L38 58 L18 30 L51 40 Z" fill="url(#gold)"/>'
             '<path d="M40 50 L56 70 M56 50 L40 70" stroke="#6a2a00" stroke-width="7" fill="none"/>'
             '<path d="M64 56 Q64 48 73 48 Q82 48 82 56 Q82 62 64 72 H84" stroke="#6a2a00" stroke-width="7" fill="none"/>'),
    "start": ("#c080f0", "#6a2aa8", "#e8c8ff",
              '<rect x="26" y="56" width="76" height="54" rx="8" fill="url(#m)"/>'
              '<rect x="18" y="40" width="92" height="24" rx="8" fill="url(#m)"/>'
              '<rect x="18" y="58" width="92" height="6" fill="#3a1460" opacity="0.3"/>'
              '<rect x="55" y="40" width="18" height="70" fill="url(#gold)"/>'
              '<path d="M64 40 Q38 8 30 24 Q26 38 64 40 Q90 8 98 24 Q102 38 64 40 Z" fill="url(#gold)"/>'),
    "bubble": ("#3cc8ec", "#127a9a", "#b8f2ff",
               '<circle cx="64" cy="64" r="50" fill="#3cc8ec" opacity="0.22"/>'
               '<circle cx="64" cy="64" r="50" fill="none" stroke="url(#m)" stroke-width="6"/>'
               '<path d="M30 52 A38 38 0 0 1 54 28" stroke="#fff" stroke-width="7" fill="none" opacity="0.85"/>'
               '<path d="M64 38 L90 47 Q92 78 64 96 Q36 78 38 47 Z" fill="url(#steel)"/>'
               '<path d="M64 38 L90 47 Q92 78 64 96 Z" fill="#127a9a" opacity="0.3"/>'),
    "regen": ("#4ae07a", "#128a3a", "#c0ffd0", heart(0.62, 0, 0)
              + '<path d="M16 62 A48 48 0 0 1 98 30" stroke="url(#mint)" stroke-width="9" fill="none"/>'
              '<path d="M110 14 L108 44 L82 32 Z" fill="#d6ffef"/>'
              '<path d="M112 66 A48 48 0 0 1 30 98" stroke="url(#mint)" stroke-width="9" fill="none"/>'
              '<path d="M18 114 L20 84 L46 96 Z" fill="#3fd9a4"/>'),
    "pull": ("#9a74f0", "#4a2aa8", "#d4c0ff", magnet(-14, 0.82)
             + '<path d="M64 84 L76 100 L64 116 L52 100 Z" fill="url(#mint)"/>'
             '<path d="M28 86 L37 98 L28 110 L19 98 Z M100 86 L109 98 L100 110 L91 98 Z" fill="url(#mint)" opacity="0.85"/>'),
    "luck": ("#ff7fd0", "#c2339a", "#ffd3f1",
             '<path d="M58 106 C48 106 14 72 14 50 C14 40 22 35 30 38 C32 28 44 23 52 29 C56 20 72 20 76 29 '
             'C84 23 96 28 98 38 C106 35 114 40 114 50 C114 72 80 106 70 106 Z" fill="url(#m)" transform="translate(-6 6)"/>'
             '<path d="M58 108 L26 56 M58 108 L42 46 M58 108 L58 42 M58 108 L74 46 M58 108 L90 56" stroke="#a21c6b" '
             'stroke-width="4" fill="none" opacity="0.45"/>'
             '<path d="M46 106 H70 L66 116 H50 Z" fill="#b02a8c"/>' + plus(100, 28)),
}

os.makedirs(OUT, exist_ok=True)
for name, (col, dark, light, glyph) in ICONS.items():
    with open(os.path.join(OUT, name + ".svg"), "w") as f:
        f.write(icon(col, dark, light, glyph))
print(len(ICONS), "icons")
