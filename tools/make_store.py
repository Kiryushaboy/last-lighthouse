#!/usr/bin/env python3
"""Графика для страницы в Google Play: значок 512×512, баннер 1024×500 и скриншоты с подписями.
Скриншоты снимает tests/store_capture.tscn (см. заголовок файла), сюда передаётся папка store/ с ru/ и en/.
Запуск: python3 tools/make_store.py <папка store из user://> <куда сложить>"""
import sys, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

FONT = "ui/fonts/RussoOne-Regular.ttf"
FONT_BODY = "ui/fonts/Rubik-VariableFont_wght.ttf"

# Какие снимки идут в Play и в каком порядке, с подписью сверху.
SHOTS = [
    ("01_battle", "Hold the light until dawn", "Продержитесь до рассвета"),
    ("02_boss", "A boss in every chapter", "Босс в каждой главе"),
    ("04_upgrade", "Pick upgrades, grow stronger", "Выбирайте улучшения"),
    ("03_ice", "4 heroes, 4 weapons", "4 героя — 4 оружия"),
    ("06_map", "60 nights, 10 chapters", "60 ночей, 10 глав"),
    ("08_heroes", "Unlock new heroes", "Открывайте новых героев"),
    ("09_daily", "Daily rewards and quests", "Награды и задания каждый день"),
    ("07_menu", "No in-app purchases", "Без покупок"),
]


def vgrad(w, h, top, bottom):
    t = np.linspace(0, 1, h)[:, None, None]
    arr = np.array(top)[None, None, :] * (1 - t) + np.array(bottom)[None, None, :] * t
    arr = np.repeat(arr, w, axis=1)
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB")


def rounded(img, r):
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, img.size[0] - 1, img.size[1] - 1), r, fill=255)
    out = img.convert("RGBA")
    out.putalpha(mask)
    return out


def fit_font(text, path, size, max_w):
    while size > 20:
        f = ImageFont.truetype(path, size)
        if f.getlength(text) <= max_w:
            return f
        size -= 2
    return ImageFont.truetype(path, size)


def glow_text(canvas, xy, text, font, fill, glow_color):
    layer = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    ImageDraw.Draw(layer).text(xy, text, font=font, fill=glow_color, anchor="mm")
    canvas.alpha_composite(layer.filter(ImageFilter.GaussianBlur(14)))
    canvas.alpha_composite(layer.filter(ImageFilter.GaussianBlur(5)))
    ImageDraw.Draw(canvas).text(xy, text, font=font, fill=fill, anchor="mm")


def captioned(shot, caption):
    W, H = 1080, 1920
    bg = vgrad(W, H, (8, 14, 40), (3, 6, 18)).convert("RGBA")
    # Голубое свечение за снимком.
    halo = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sw, sh = 880, int(880 * 1920 / 1080)
    x, y = (W - sw) // 2, H - sh - 60
    ImageDraw.Draw(halo).rounded_rectangle((x - 6, y - 6, x + sw + 6, y + sh + 6), 52, fill=(80, 220, 255, 200))
    bg.alpha_composite(halo.filter(ImageFilter.GaussianBlur(28)))
    frame = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(frame).rounded_rectangle((x - 5, y - 5, x + sw + 5, y + sh + 5), 50, fill=(120, 235, 255, 255))
    bg.alpha_composite(frame)
    bg.alpha_composite(rounded(shot.resize((sw, sh), Image.LANCZOS), 46), (x, y))
    font = fit_font(caption, FONT, 84, W - 100)
    glow_text(bg, (W // 2, y // 2 + 6), caption, font, (255, 240, 200), (255, 190, 60, 255))
    return bg.convert("RGB")


def icon(out):
    bg = Image.open("art/icon/icon_bg_432.png").convert("RGBA").resize((512, 512), Image.LANCZOS)
    bg.alpha_composite(Image.open("art/icon/icon_512.png").convert("RGBA"))
    bg.save(out, optimize=True)  # 32-битный PNG, углы скругляет сам Google Play


def banner(out, en):
    W, H = 1024, 500
    sky = Image.open("art/story/bg_ch4.jpg").convert("RGB")  # 1080×2400, звёзды без построек, горизонт около 0.6
    s = W / sky.width
    sky = sky.resize((W, int(sky.height * s)), Image.LANCZOS)
    top = int(sky.height * 0.62) - int(H * 0.72)
    img = sky.crop((0, top, W, top + H)).convert("RGBA")
    horizon = int(sky.height * 0.62) - top
    # Маяк справа, с лучом.
    tower = Image.open("art/story/tower_lit.png").convert("RGBA")
    th = 400
    tower = tower.resize((int(tower.width * th / tower.height), th), Image.LANCZOS)
    tx = 790 - tower.width // 2
    ty = horizon - th + 34
    lamp = (790, ty + int(th * 0.17))
    beam = Image.open("art/splash/beam.png").convert("RGBA")
    bw = 900
    beam = beam.resize((bw, int(beam.height * bw / beam.width)), Image.LANCZOS)
    for ang, a in ((168, 0.85), (12, 0.5)):
        b = beam.rotate(ang, expand=True, resample=Image.BICUBIC)
        lay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        lay.alpha_composite(b, (lamp[0] - b.width // 2, lamp[1] - b.height // 2))
        lay.putalpha(lay.getchannel("A").point(lambda v: int(v * a)))
        img.alpha_composite(lay)
    halo = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(halo).ellipse((lamp[0] - 60, lamp[1] - 60, lamp[0] + 60, lamp[1] + 60), fill=(255, 220, 140, 160))
    img.alpha_composite(halo.filter(ImageFilter.GaussianBlur(30)))
    img.alpha_composite(tower, (tx, ty))
    # Название слева.
    title = Image.open("art/splash/title_en.png" if en else "art/splash/title.png").convert("RGBA")
    title = title.crop(title.getbbox())
    tw = 560
    title = title.resize((tw, int(title.height * tw / title.width)), Image.LANCZOS)
    img.alpha_composite(title, (40, (H - title.height) // 2 - 10))
    img.convert("RGB").save(out, quality=95)


def main():
    src, dst = sys.argv[1], sys.argv[2]
    os.makedirs(dst, exist_ok=True)
    icon(os.path.join(dst, "icon-512.png"))
    for lang, en in (("en-US", True), ("ru-RU", False)):
        d = os.path.join(dst, lang)
        os.makedirs(os.path.join(d, "screenshots"), exist_ok=True)
        os.makedirs(os.path.join(d, "screenshots-plain"), exist_ok=True)
        banner(os.path.join(d, "feature-graphic-1024x500.jpg"), en)
        for i, (name, cap_en, cap_ru) in enumerate(SHOTS, 1):
            shot = Image.open(os.path.join(src, "en" if en else "ru", name + ".png")).convert("RGB")
            shot.save(os.path.join(d, "screenshots-plain", "%d.png" % i))
            captioned(shot, cap_en if en else cap_ru).save(os.path.join(d, "screenshots", "%d.png" % i))


if __name__ == "__main__":
    main()
