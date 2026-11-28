#!/usr/bin/env python3
"""Рисует картинки для сюжетных кат-сцен в art/story/:
фоны глав (небо и море в цветах главы, у каждой своя примета), особые фоны пролога и финала,
маяк сбоку (горящий и погасший) и маленький маяк для ряда «10 маяков побережья».
Всё рисуется вдвое крупнее и уменьшается, поэтому края гладкие. Запуск: python3 tools/make_story.py"""
import math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

W, H = 1080, 2400          # фон 9:20 — на экране обрезается по краям
SS = 2
HORIZON = 0.62
OUT = "art/story/"


def c255(rgb):
    return tuple(int(max(0, min(1, v)) * 255) for v in rgb)


def mix(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


def vgrad(w, h, stops, seed=1):
    ys = np.linspace(0, 1, h)
    out = np.zeros((h, 3))
    for c in range(3):
        out[:, c] = np.interp(ys, [s[0] for s in stops], [s[1][c] for s in stops])
    arr = np.repeat(out[:, None, :], w, axis=1) + np.random.default_rng(seed).uniform(-1.4, 1.4, (h, w, 1))
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB")


def glow(img, center, radius, color, strength=1.0, squash=1.0):
    """Мягкое свечение, прибавляется к картинке. squash < 1 — сплющено по вертикали."""
    w, h = img.size
    ry = radius * squash
    x0, y0 = int(max(0, center[0] - radius)), int(max(0, center[1] - ry))
    x1, y1 = int(min(w, center[0] + radius)), int(min(h, center[1] + ry))
    if x1 <= x0 or y1 <= y0:
        return
    ys, xs = np.mgrid[y0:y1, x0:x1]
    d = np.sqrt(((xs - center[0]) / radius) ** 2 + ((ys - center[1]) / ry) ** 2)
    a = np.clip(1 - d, 0, 1) ** 2.2 * strength
    region = np.asarray(img.crop((x0, y0, x1, y1))).astype(float)
    region[..., :3] += a[..., None] * np.array(color)
    img.paste(Image.fromarray(np.clip(region, 0, 255).astype(np.uint8), img.mode), (x0, y0))


def blur_layer(img, draw_fn, radius, opacity=1.0):
    """Нарисовать на отдельном слое, размыть и сложить с картинкой (неоновое свечение)."""
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    draw_fn(ImageDraw.Draw(layer, "RGBA"))
    layer = layer.filter(ImageFilter.GaussianBlur(radius))
    a = np.asarray(layer).astype(float)
    base = np.asarray(img).astype(float)
    k = a[..., 3:4] / 255.0 * opacity
    base[..., :3] = base[..., :3] + a[..., :3] * k
    return Image.fromarray(np.clip(base, 0, 255).astype(np.uint8), img.mode)


# --- Палитры: те же цвета, что у глав в scripts/nights.gd -------------------------------------
# sky: верх неба, середина, у горизонта; sea: у горизонта, низ; foam — блики волн; land — силуэты.
P = {
    "ch0": dict(sky=[(3, 6, 20), (10, 22, 52), (40, 70, 110)], sea=[(16, 44, 80), (0, 4, 14)], foam=(80, 220, 255), land=(9, 12, 24)),
    "ch1": dict(sky=[(30, 20, 52), (120, 70, 110), (255, 170, 160)], sea=[(90, 60, 96), (14, 8, 26)], foam=(255, 190, 210), land=(40, 28, 52)),
    "ch2": dict(sky=[(4, 10, 12), (16, 34, 38), (50, 90, 84)], sea=[(16, 46, 46), (2, 8, 10)], foam=(150, 255, 215), land=(6, 14, 16)),
    "ch3": dict(sky=[(40, 90, 140), (120, 175, 210), (225, 240, 250)], sea=[(60, 120, 150), (10, 36, 60)], foam=(240, 250, 255), land=(150, 180, 205)),
    "ch4": dict(sky=[(0, 0, 3), (8, 3, 22), (40, 14, 70)], sea=[(20, 6, 40), (0, 0, 4)], foam=(190, 110, 255), land=(10, 6, 20)),
    "ch5": dict(sky=[(40, 14, 40), (160, 60, 70), (255, 170, 90)], sea=[(120, 50, 60), (18, 6, 18)], foam=(255, 190, 110), land=(60, 26, 34)),
    "ch6": dict(sky=[(0, 6, 8), (8, 30, 30), (30, 80, 70)], sea=[(10, 44, 40), (0, 6, 6)], foam=(120, 255, 200), land=(4, 16, 16)),
    "ch7": dict(sky=[(14, 3, 2), (70, 20, 8), (230, 100, 30)], sea=[(70, 22, 8), (12, 2, 0)], foam=(255, 150, 60), land=(20, 8, 6)),
    "ch8": dict(sky=[(5, 10, 3), (28, 44, 14), (110, 130, 50)], sea=[(30, 46, 14), (4, 8, 2)], foam=(215, 255, 120), land=(10, 16, 6)),
    "ch9": dict(sky=[(3, 5, 25), (20, 34, 90), (120, 120, 150)], sea=[(20, 36, 90), (2, 4, 20)], foam=(255, 240, 160), land=(12, 16, 40)),
    "storm": dict(sky=[(2, 3, 12), (12, 16, 44), (44, 40, 80)], sea=[(14, 24, 54), (0, 2, 10)], foam=(110, 200, 255), land=(6, 8, 20)),
    "dawn": dict(sky=[(30, 40, 100), (200, 120, 150), (255, 210, 150)], sea=[(200, 130, 120), (30, 30, 70)], foam=(255, 230, 170), land=(50, 40, 80)),
}


def base_scene(key, seed):
    p = P[key]
    w, h = W * SS, H * SS
    hz = int(h * HORIZON)
    sky = vgrad(w, hz, [(0, p["sky"][0]), (0.55, p["sky"][1]), (1, p["sky"][2])], seed)
    sea = vgrad(w, h - hz, [(0, p["sea"][0]), (0.3, mix(p["sea"][0], p["sea"][1], 0.55)), (1, p["sea"][1])], seed + 1)
    img = Image.new("RGB", (w, h))
    img.paste(sky, (0, 0))
    img.paste(sea, (0, hz))
    return img, w, h, hz, w / 720.0


def stars(img, w, hz, u, rnd, n=300, alpha=255):
    d = ImageDraw.Draw(img, "RGBA")
    for _ in range(n):
        x, y = rnd.random() * w, rnd.random() ** 1.4 * hz * 0.9
        r = rnd.choice([0.9, 1.1, 1.4, 2.0, 2.8]) * u * 0.55
        d.ellipse((x - r, y - r, x + r, y + r), fill=(255, 250, 235, int(rnd.randint(90, 255) * alpha / 255)))


def waves(img, w, h, hz, u, rnd, foam, count=12, strength=1.0):
    d = ImageDraw.Draw(img, "RGBA")
    for i in range(count):
        k = i / (count - 1)
        y = hz + (h - hz) * (0.02 + 0.93 * k * k)
        amp = (2.5 + 12 * k) * u
        pts = [(j, y + math.sin(j * 0.012 / u * (1.7 - k) + i * 1.7) * amp) for j in range(0, w + 1, 16)]
        d.line(pts, fill=foam + (int((30 + 60 * k) * strength),), width=int((1.6 + 3.6 * k) * u), joint="curve")


def islands(img, w, hz, u, rnd, color, n=3, height=40):
    d = ImageDraw.Draw(img, "RGBA")
    for _ in range(n):
        cx = rnd.random() * w
        hw = (80 + rnd.random() * 160) * u
        hh = (height * 0.5 + rnd.random() * height) * u
        pts = [(cx - hw, hz + 2)]
        steps = 9
        for s in range(1, steps):
            t = s / steps
            pts.append((cx - hw + 2 * hw * t, hz - hh * math.sin(t * math.pi) ** 0.7 * (0.75 + 0.25 * rnd.random())))
        pts.append((cx + hw, hz + 2))
        d.polygon(pts, fill=color + (255,))


def reflection(img, x, hz, h, u, color, width=60, strength=1.0, rnd=None):
    """Дорожка света на воде под источником."""
    d = ImageDraw.Draw(img, "RGBA")
    rnd = rnd or random.Random(3)
    for i in range(40):
        k = i / 39
        y = hz + 6 * u + (h - hz) * 0.75 * k ** 1.3
        ln = (width * (0.3 + 1.6 * k)) * u * (0.4 + 0.6 * rnd.random())
        off = (rnd.random() - 0.5) * width * 0.6 * u * (1 + k)
        d.line((x + off - ln, y, x + off + ln, y), fill=color + (int(170 * (1 - k * 0.8) * strength),), width=int((2 + 4 * k) * u))


def sun_or_moon(img, center, r, color, halo, u, strength=1.0):
    glow(img, center, r * 6, halo, 0.9 * strength)
    d = ImageDraw.Draw(img, "RGBA")
    d.ellipse((center[0] - r, center[1] - r, center[0] + r, center[1] + r), fill=color + (255,))


def spiral(img, center, u, color, turns=3.2, arms=5, width=22, alpha=60, squash=0.45):
    """Закрученные облака бури вокруг «ока»."""
    def draw(d):
        for a in range(arms):
            pts = []
            for s in range(160):
                t = s / 159
                ang = a * 2 * math.pi / arms + t * turns * 2 * math.pi
                rad = (40 + t * 900) * u
                pts.append((center[0] + math.cos(ang) * rad, center[1] + math.sin(ang) * rad * squash))
            d.line(pts, fill=color + (alpha,), width=int(width * u), joint="curve")
    return blur_layer(img, draw, 10 * u)


def make_bg(key, seed=5):
    p = P[key]
    rnd = random.Random(seed)
    img, w, h, hz, u = base_scene(key, seed)
    foam = p["foam"]
    if key in ("ch0", "storm", "ch6", "ch9"):
        stars(img, w, hz, u, rnd, 320 if key == "ch0" else 160, 255 if key == "ch0" else 150)
    if key == "ch0":  # Старый причал: луна, сваи причала справа
        sun_or_moon(img, (w * 0.78, h * 0.17), 44 * u, (244, 247, 255), (60, 80, 130), u)
        reflection(img, w * 0.78, hz, h, u, (200, 225, 255), 40, 0.6, rnd)
        islands(img, w, hz, u, rnd, p["land"], 2, 30)
        d = ImageDraw.Draw(img, "RGBA")
        deck_y = hz - 26 * u
        d.rectangle((w * 0.72, deck_y, w * 1.02, deck_y + 10 * u), fill=(14, 18, 34, 255))
        for i in range(7):
            x = w * 0.74 + i * 34 * u
            d.rectangle((x, deck_y, x + 9 * u, hz + 30 * u + i * 6 * u), fill=(14, 18, 34, 255))
        d.line([(w * 0.72, deck_y), (w * 1.02, deck_y)], fill=foam + (140,), width=int(3 * u))
    elif key == "ch1":  # Туманная бухта: рассвет, полосы тумана, скалы бухты
        glow(img, (w * 0.3, hz), 700 * u, (255, 160, 140), 0.8, 0.35)
        islands(img, w, hz, u, rnd, p["land"], 4, 60)
        def fog(d):
            for i in range(9):
                y = hz - 120 * u + i * 70 * u
                d.rounded_rectangle((-100, y, w + 100, y + 34 * u), radius=17 * u, fill=(255, 220, 230, 46))
        img = blur_layer(img, fog, 22 * u)
    elif key == "ch2":  # Шторм: тучи, дождь, молния
        def clouds(d):
            for _ in range(26):
                x, y = rnd.random() * w, rnd.random() * hz * 0.6
                r = (90 + rnd.random() * 160) * u
                d.ellipse((x - r, y - r * 0.5, x + r, y + r * 0.5), fill=(70, 110, 105, 70))
        img = blur_layer(img, clouds, 30 * u)
        bolt = [(w * 0.66, 0)]
        x, y = w * 0.66, 0
        while y < hz - 40 * u:
            x += (rnd.random() - 0.45) * 70 * u
            y += (40 + rnd.random() * 50) * u
            bolt.append((x, y))
        img = blur_layer(img, lambda d: d.line(bolt, fill=(160, 255, 220, 255), width=int(14 * u)), 14 * u)
        ImageDraw.Draw(img, "RGBA").line(bolt, fill=(235, 255, 250, 255), width=int(4 * u), joint="curve")
        glow(img, (bolt[-1][0], hz), 300 * u, (60, 120, 110), 0.7, 0.4)
        d = ImageDraw.Draw(img, "RGBA")
        for _ in range(900):
            x, y = rnd.random() * w, rnd.random() * h
            ln = (20 + rnd.random() * 40) * u
            d.line((x, y, x - ln * 0.35, y + ln), fill=(170, 230, 220, rnd.randint(25, 70)), width=int(1.5 * u))
    elif key == "ch3":  # Ледяной север: бледное солнце, айсберги
        sun_or_moon(img, (w * 0.25, h * 0.2), 50 * u, (255, 255, 250), (120, 120, 90), u, 0.7)
        def aurora(d):
            for i in range(5):
                pts = [(x, h * 0.12 + i * 26 * u + math.sin(x / w * 6 + i) * 50 * u) for x in range(0, w + 1, 20)]
                d.line(pts, fill=(120, 255, 200, 50), width=int(26 * u), joint="curve")
        img = blur_layer(img, aurora, 18 * u)
        d = ImageDraw.Draw(img, "RGBA")
        for cx, hw, hh in [(0.12, 120, 110), (0.82, 160, 150), (0.55, 70, 60), (0.36, 50, 40)]:
            x0 = w * cx
            pts = [(x0 - hw * u, hz + 4), (x0 - hw * 0.5 * u, hz - hh * 0.7 * u), (x0 - hw * 0.1 * u, hz - hh * u),
                   (x0 + hw * 0.3 * u, hz - hh * 0.8 * u), (x0 + hw * u, hz + 4)]
            d.polygon(pts, fill=(225, 240, 250, 255))
            d.polygon([pts[2], pts[3], pts[4], (x0, hz + 4)], fill=(170, 205, 230, 255))
            d.line(pts, fill=(255, 255, 255, 255), width=int(3 * u))
    elif key == "ch4":  # Бездна: темнота, светящиеся частицы, свет со дна
        glow(img, (w * 0.5, h * 0.95), 900 * u, (60, 20, 110), 0.8, 0.5)
        def motes(d):
            for _ in range(140):
                x, y = rnd.random() * w, rnd.random() * h
                r = (2 + rnd.random() * 5) * u
                d.ellipse((x - r, y - r, x + r, y + r), fill=(200, 140, 255, rnd.randint(80, 220)))
        img = blur_layer(img, motes, 3 * u)
        img = blur_layer(img, motes, 0.5 * u, 0.8)
    elif key == "ch5":  # Коралловый риф: солнце на закате, кораллы
        sun_or_moon(img, (w * 0.5, hz - 30 * u), 120 * u, (255, 220, 150), (200, 90, 50), u)
        d = ImageDraw.Draw(img, "RGBA")
        d.rectangle((0, hz, w, h), fill=None)
        reflection(img, w * 0.5, hz, h, u, (255, 200, 120), 90, 0.9, rnd)
        sea_img = img.crop((0, hz, w, h))
        img.paste(sea_img, (0, hz))
        d = ImageDraw.Draw(img, "RGBA")
        for _ in range(16):
            x = rnd.random() * w
            y = h - rnd.random() * 120 * u
            hh = (60 + rnd.random() * 140) * u
            col = rnd.choice([(255, 110, 130), (255, 160, 90), (230, 90, 170)])
            for b in range(4):
                ang = -math.pi / 2 + (b - 1.5) * 0.35
                d.line([(x, y), (x + math.cos(ang) * hh * 0.5, y + math.sin(ang) * hh * 0.6), (x + math.cos(ang) * hh, y + math.sin(ang) * hh)],
                       fill=col + (170,), width=int(10 * u), joint="curve")
    elif key == "ch6":  # Кладбище кораблей: луна, мачты, зелёный туман
        sun_or_moon(img, (w * 0.25, h * 0.15), 36 * u, (210, 255, 230), (40, 100, 80), u)
        d = ImageDraw.Draw(img, "RGBA")
        for cx, tall, tilt in [(0.12, 240, -0.2), (0.3, 170, 0.15), (0.8, 280, 0.1), (0.95, 150, -0.3), (0.62, 120, 0.25)]:
            x = w * cx
            top = (x + tilt * tall * u, hz - tall * u)
            d.line([(x, hz + 10), top], fill=(4, 14, 14, 255), width=int(9 * u))
            for k in (0.35, 0.65):
                mx, my = x + (top[0] - x) * k, hz + (top[1] - hz) * k
                d.line([(mx - 50 * u, my + 6 * u), (mx + 50 * u, my - 6 * u)], fill=(4, 14, 14, 255), width=int(6 * u))
            d.polygon([(x - 90 * u, hz + 2), (x + 90 * u, hz + 2), (x + 60 * u, hz - 30 * u), (x - 70 * u, hz - 20 * u)], fill=(4, 14, 14, 255))
        def fog(d):
            for i in range(6):
                y = hz - 60 * u + i * 60 * u
                d.rounded_rectangle((-100, y, w + 100, y + 40 * u), radius=20 * u, fill=(100, 255, 190, 34))
        img = blur_layer(img, fog, 26 * u)
    elif key == "ch7":  # Огненные острова: вулкан, лава, пепел
        d = ImageDraw.Draw(img, "RGBA")
        vx = w * 0.62
        vol = [(vx - 420 * u, hz + 2), (vx - 70 * u, hz - 300 * u), (vx + 60 * u, hz - 300 * u), (vx + 460 * u, hz + 2)]
        glow(img, (vx, hz - 320 * u), 500 * u, (255, 110, 30), 0.9)
        d = ImageDraw.Draw(img, "RGBA")
        d.polygon(vol, fill=(22, 9, 6, 255))
        lava = [(vx - 10 * u, hz - 300 * u), (vx - 40 * u, hz - 200 * u), (vx + 10 * u, hz - 120 * u), (vx - 30 * u, hz - 20 * u)]
        img = blur_layer(img, lambda dd: dd.line(lava, fill=(255, 120, 30, 255), width=int(18 * u), joint="curve"), 10 * u)
        ImageDraw.Draw(img, "RGBA").line(lava, fill=(255, 210, 120, 255), width=int(6 * u), joint="curve")
        islands(img, w, hz, u, rnd, p["land"], 2, 40)
        def ash(d):
            for _ in range(160):
                x, y = rnd.random() * w, rnd.random() * h * 0.9
                r = (2 + rnd.random() * 4) * u
                d.ellipse((x - r, y - r, x + r, y + r), fill=(255, 170, 80, rnd.randint(80, 200)))
        img = blur_layer(img, ash, 2 * u)
        reflection(img, vx, hz, h, u, (255, 130, 50), 70, 0.7, rnd)
    elif key == "ch8":  # Саргассово море: сумерки, водоросли на воде
        glow(img, (w * 0.5, hz), 700 * u, (160, 170, 60), 0.6, 0.35)
        islands(img, w, hz, u, rnd, p["land"], 3, 30)
        d = ImageDraw.Draw(img, "RGBA")
        for _ in range(70):
            k = rnd.random()
            y = hz + (h - hz) * k ** 1.2
            x = rnd.random() * w
            ln = (30 + 140 * k) * u
            pts = [(x + t * ln, y + math.sin(t * 9 + x) * 8 * u * (0.3 + k)) for t in np.linspace(0, 1, 12)]
            d.line(pts, fill=(120, 170, 40, int(90 + 120 * k)), width=int((2 + 7 * k) * u), joint="curve")
    elif key == "ch9":  # Око бури: спираль туч, золотое око
        img = spiral(img, (w * 0.5, h * 0.24), u, (150, 160, 230), alpha=70)
        glow(img, (w * 0.5, h * 0.24), 260 * u, (255, 230, 140), 0.9, 0.6)
        islands(img, w, hz, u, rnd, p["land"], 2, 26)
    elif key == "storm":  # Пролог: тёмная вечная буря
        img = spiral(img, (w * 0.5, h * 0.22), u, (90, 110, 200), alpha=60)
        glow(img, (w * 0.5, h * 0.22), 200 * u, (90, 60, 140), 0.7, 0.6)
        islands(img, w, hz, u, rnd, p["land"], 3, 34)
    elif key == "dawn":  # Финал: восход
        sun_or_moon(img, (w * 0.5, hz - 10 * u), 110 * u, (255, 245, 210), (255, 170, 110), u)
        reflection(img, w * 0.5, hz, h, u, (255, 230, 170), 100, 1.0, rnd)
        islands(img, w, hz, u, rnd, p["land"], 4, 40)
        d = ImageDraw.Draw(img, "RGBA")
        for _ in range(9):  # чайки
            x, y = rnd.random() * w, h * (0.1 + rnd.random() * 0.3)
            s = (8 + rnd.random() * 10) * u
            d.line([(x - s, y - s * 0.4), (x, y), (x + s, y - s * 0.4)], fill=(60, 40, 80, 200), width=int(2.5 * u), joint="curve")
    waves(img, w, h, hz, u, rnd, foam, 12, 1.0 if key not in ("ch3", "dawn") else 1.3)
    # Затемнение внизу: на нём будет текст.
    shade = Image.new("L", (1, h))
    for y in range(h):
        t = max(0.0, (y / h - 0.66) / 0.34)
        shade.putpixel((0, y), int(255 * min(1.0, t) ** 1.4 * 0.75))
    black = Image.new("RGB", (w, h), (0, 0, 0))
    img = Image.composite(black, img, shade.resize((w, h)))
    img = img.resize((W, H), Image.LANCZOS)
    img.save(OUT + "bg_%s.jpg" % key, quality=88, optimize=True)


# --- Маяк сбоку: та же башня, что на заставке ----------------------------------------------------

def make_tower(lit, name, scale=1.0):
    u = 2.0 * SS * scale          # 720-пиксельные единицы заставки → картинка
    w, h = int(480 * u), int(620 * u)
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    base = (w / 2, h - 60 * u)
    top = -340
    lamp = (base[0], base[1] + (top - 34) * u)
    d = ImageDraw.Draw(img, "RGBA")
    rim = (100, 220, 255, 170) if lit else (90, 110, 150, 120)
    rock = [(-200, 30), (-200, 16), (-160, -14), (-104, -28), (-64, -52), (64, -52), (108, -28), (166, -14), (210, 16), (210, 30)]
    rp = [(base[0] + x * u, base[1] + y * u) for x, y in rock]
    d.polygon(rp, fill=(9, 12, 26, 255))
    d.line(rp[1:-1], fill=rim, width=int(3 * u), joint="curve")
    bottom, bands = -50, 5
    white, red = ((242, 245, 255), (242, 76, 92)) if lit else ((120, 126, 150), (110, 50, 66))
    for i in range(bands):
        y0 = bottom + (top - bottom) * i / bands
        y1 = bottom + (top - bottom) * (i + 1) / bands
        w0 = 58 + (36 - 58) * i / bands
        w1 = 58 + (36 - 58) * (i + 1) / bands
        col = white if i % 2 == 0 else red
        d.polygon([(base[0] - w0 * u, base[1] + y0 * u), (base[0] + w0 * u, base[1] + y0 * u),
                   (base[0] + w1 * u, base[1] + y1 * u), (base[0] - w1 * u, base[1] + y1 * u)], fill=col + (255,))
        d.polygon([(base[0] + w0 * 0.3 * u, base[1] + y0 * u), (base[0] + w0 * u, base[1] + y0 * u),
                   (base[0] + w1 * u, base[1] + y1 * u), (base[0] + w1 * 0.3 * u, base[1] + y1 * u)],
                  fill=tuple(int(v * 0.74 + 14 * 0.26) for v in col) + (255,))  # тень справа (без смешивания в RGBA)
    d.line([(base[0] - 58 * u, base[1] + bottom * u), (base[0] - 36 * u, base[1] + top * u),
            (base[0] + 36 * u, base[1] + top * u), (base[0] + 58 * u, base[1] + bottom * u)], fill=rim[:3] + (255,), width=int(3.5 * u), joint="curve")
    d.rounded_rectangle((base[0] - 13 * u, base[1] + (bottom - 46) * u, base[0] + 13 * u, base[1] + bottom * u), radius=12 * u, fill=(30, 36, 66, 255))
    win = (255, 217, 115, 255) if lit else (40, 46, 70, 255)
    d.ellipse((base[0] - 10 * u, base[1] - 210 * u, base[0] + 10 * u, base[1] - 190 * u), fill=win, outline=(30, 36, 66, 255), width=int(3 * u))
    d.rounded_rectangle((base[0] - 52 * u, base[1] + (top - 12) * u, base[0] + 52 * u, base[1] + top * u), radius=4 * u, fill=(26, 31, 61, 255))
    d.rectangle((base[0] - 28 * u, base[1] + (top - 62) * u, base[0] + 28 * u, base[1] + (top - 10) * u), fill=(26, 31, 61, 255))
    glass = (255, 246, 190, 255) if lit else (34, 40, 66, 255)
    d.rectangle((base[0] - 20 * u, base[1] + (top - 56) * u, base[0] + 20 * u, base[1] + (top - 14) * u), fill=glass)
    frame = (255, 219, 115, 255) if lit else (80, 90, 120, 255)
    d.rectangle((base[0] - 28 * u, base[1] + (top - 62) * u, base[0] + 28 * u, base[1] + (top - 10) * u), outline=frame, width=int(3 * u))
    d.polygon([(base[0] - 40 * u, base[1] + (top - 62) * u), (base[0] + 40 * u, base[1] + (top - 62) * u), (base[0], base[1] + (top - 106) * u)], fill=red + (255,))
    d.ellipse((base[0] - 5 * u, base[1] + (top - 114) * u, base[0] + 5 * u, base[1] + (top - 104) * u), fill=frame)
    if lit:
        g = Image.new("RGBA", img.size, (0, 0, 0, 0))
        gd = ImageDraw.Draw(g)
        r = 70 * u
        gd.ellipse((lamp[0] - r, lamp[1] - r, lamp[0] + r, lamp[1] + r), fill=(255, 230, 140, 200))
        g = g.filter(ImageFilter.GaussianBlur(30 * u))
        img = Image.alpha_composite(img, g)
    out = img.resize((w // SS, h // SS), Image.LANCZOS)
    out.save(OUT + name, optimize=True)
    return lamp[0] / w, lamp[1] / h


if __name__ == "__main__":
    import os, sys
    os.makedirs(OUT, exist_ok=True)
    keys = sys.argv[1:] or list(P.keys())
    for i, k in enumerate(keys):
        if k in P:
            make_bg(k, 5 + i)
            print("bg", k)
    if not sys.argv[1:] or "towers" in sys.argv:
        lx, ly = make_tower(True, "tower_lit.png")
        make_tower(False, "tower_dark.png")
        print("lamp at", round(lx, 4), round(ly, 4))
