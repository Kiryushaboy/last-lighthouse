#!/usr/bin/env python3
"""Синтез звуков сундука (audio/sfx/chest_*.ogg). Всё своё, без чужих сэмплов: лицензия не нужна.

Запуск из корня проекта: python3 tools/make_chest_sfx.py  (нужны numpy и ffmpeg).
"""
import os
import subprocess
import tempfile
import wave

import numpy as np

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "audio", "sfx")
rng = np.random.default_rng(5)


def t_(d):
    return np.arange(int(SR * d)) / SR


def env(n, a, d, curve=4.0):
    """Атака a с, затем экспоненциальный спад длиной ~d с."""
    t = np.arange(n) / SR
    e = np.where(t < a, t / max(a, 1e-4), np.exp(-(t - a) * curve / max(d, 1e-4)))
    return e


def biquad(x, kind, f, q=0.707):
    """Простой фильтр RBJ. f может быть массивом (развёртка частоты)."""
    f = np.broadcast_to(np.asarray(f, dtype=float), x.shape)
    y = np.zeros_like(x)
    x1 = x2 = y1 = y2 = 0.0
    for i in range(len(x)):
        w = 2 * np.pi * min(f[i], SR * 0.45) / SR
        cw, sw = np.cos(w), np.sin(w)
        al = sw / (2 * q)
        if kind == "lp":
            b0, b1, b2 = (1 - cw) / 2, 1 - cw, (1 - cw) / 2
        elif kind == "hp":
            b0, b1, b2 = (1 + cw) / 2, -(1 + cw), (1 + cw) / 2
        else:  # bp
            b0, b1, b2 = al, 0.0, -al
        a0, a1, a2 = 1 + al, -2 * cw, 1 - al
        yi = (b0 * x[i] + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2) / a0
        x2, x1, y2, y1 = x1, x[i], y1, yi
        y[i] = yi
    return y


def onepole_lp(x, f):
    a = np.exp(-2 * np.pi * f / SR)
    y = np.zeros_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc = (1 - a) * x[i] + a * acc
        y[i] = acc
    return y


def noise(d):
    return rng.standard_normal(int(SR * d))


def reverb(x, tail=1.6, wet=0.3, bright=6000):
    """Стерео-реверберация свёрткой с затухающим шумом."""
    n = int(SR * tail)
    t = np.arange(n) / SR
    irs = []
    for _ in range(2):
        ir = rng.standard_normal(n) * np.exp(-t * 6.9 / tail)
        ir = onepole_lp(ir, bright)
        ir[: int(SR * 0.012)] = 0
        irs.append(ir / np.sqrt(np.sum(ir ** 2)))
    out = []
    m = len(x) + n
    nfft = 1 << (m - 1).bit_length()
    X = np.fft.rfft(x, nfft)
    for ir in irs:
        y = np.fft.irfft(X * np.fft.rfft(ir, nfft), nfft)[:m]
        dry = np.zeros(m)
        dry[: len(x)] = x
        out.append(dry * (1 - wet) + y * wet * 1.4)
    return np.stack(out, 1)


def stereo(x):
    return np.stack([x, x], 1) if x.ndim == 1 else x


def mix(*parts):
    n = max(len(p) for p in parts)
    out = np.zeros((n, 2))
    for p in parts:
        p = stereo(p)
        out[: len(p)] += p
    return out


def at(x, sec):
    pad = np.zeros((int(SR * sec),) + x.shape[1:])
    return np.concatenate([pad, x])


def save(name, x, peak=0.89):
    x = stereo(x)
    x = x / (np.max(np.abs(x)) + 1e-9) * peak
    fade = int(SR * 0.01)
    x[-fade:] *= np.linspace(1, 0, fade)[:, None]
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tmp:
        path = tmp.name
    with wave.open(path, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype(np.int16).tobytes())
    dst = os.path.join(OUT, name + ".ogg")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", path, "-c:a", "libvorbis", "-q:a", "5", dst], check=True)
    os.unlink(path)
    print(name, f"{len(x) / SR:.2f}s")


# --- Кирпичики ---------------------------------------------------------------

def boom(d=1.4, f0=110, f1=32, amp=1.0):
    t = t_(d)
    f = f1 + (f0 - f1) * np.exp(-t * 9)
    ph = 2 * np.pi * np.cumsum(f) / SR
    return np.sin(ph) * env(len(t), 0.003, d * 0.8, 5) * amp


def bell(f, d=1.2, partials=((1, 1), (2.76, .5), (5.4, .25), (8.93, .12)), amp=1.0, decay=4.0):
    t = t_(d)
    y = np.zeros_like(t)
    for k, (r, a) in enumerate(partials):
        y += a * np.sin(2 * np.pi * f * r * t + rng.uniform(0, 6)) * np.exp(-t * decay * (1 + k * 0.7) / d)
    return y * np.minimum(t / 0.002, 1) * amp


def saw(f, t, detune=0.0):
    ph = (f * (1 + detune)) * t
    return 2 * (ph - np.floor(ph + 0.5))


def brass(freqs, d, a=0.06, rel=0.6, cutoff=(400, 3200)):
    t = t_(d)
    y = np.zeros_like(t)
    for f in freqs:
        for dt in (-0.004, 0, 0.005):
            y += saw(f, t, dt) / 3
    e = np.where(t < a, t / a, 1.0) * np.where(t > d - rel, np.maximum((d - t) / rel, 0), 1.0)
    sweep = cutoff[0] + (cutoff[1] - cutoff[0]) * np.minimum(t / (a * 3), 1) * (0.75 + 0.25 * np.exp(-t * 2))
    return biquad(y * e / len(freqs), "lp", sweep, 0.9)


def choir(freqs, d, a=0.4):
    t = t_(d)
    src = np.zeros_like(t)
    vib = 1 + 0.006 * np.sin(2 * np.pi * 5.2 * t)
    for f in freqs:
        for dt in (-0.006, 0.0, 0.007):
            src += saw(f * vib, t, dt)
    src /= len(freqs) * 3
    y = biquad(src, "bp", 700, 3) * 1.0 + biquad(src, "bp", 1150, 4) * 0.6 + biquad(src, "bp", 2600, 6) * 0.25
    e = np.minimum(t / a, 1) * np.exp(-np.maximum(t - d * 0.4, 0) * 3 / d)
    return y * e * 3


def timpani(f=65, d=1.2, amp=1.0):
    t = t_(d)
    ff = f * (1 + 0.12 * np.exp(-t * 25))
    y = np.sin(2 * np.pi * np.cumsum(ff) / SR) + 0.4 * np.sin(2 * np.pi * np.cumsum(ff * 1.5) / SR)
    hit = biquad(noise(d), "lp", 900) * np.exp(-t * 60) * 0.6
    return (y * np.exp(-t * 3.2) + hit) * amp


def sparkle(d=1.2, n=26, lo=2200, hi=6000, amp=0.25):
    y = np.zeros(int(SR * d))
    for _ in range(n):
        s = int(rng.uniform(0, d * 0.75) * SR)
        b = bell(rng.uniform(lo, hi), 0.35, ((1, 1), (2.0, .3)), decay=5)
        e = min(len(y) - s, len(b))
        y[s:s + e] += b[:e] * rng.uniform(0.4, 1)
    return y * amp


def whoosh(d, f0, f1, q=1.4, amp=1.0):
    n = int(SR * d)
    f = np.geomspace(f0, f1, n)
    e = np.sin(np.linspace(0, np.pi, n)) ** 1.5
    return biquad(noise(d), "bp", f, q) * e * amp


# --- Звуки -------------------------------------------------------------------

def make_all():
    # Сундук летит сверху
    save("chest_whoosh_1", reverb(whoosh(0.55, 300, 2400, 1.2) + whoosh(0.55, 150, 900, 2, 0.6), 0.8, 0.2))

    # Удар о землю: саб-бас, глухой удар дерева, треск, пыль и щепки
    wood = biquad(noise(0.5), "bp", 190, 6) * env(int(SR * .5), .001, .25, 6) * 2.5
    crack = biquad(noise(0.25), "hp", 1800) * env(int(SR * .25), .0005, .06, 7) * 0.8
    debris = sparkle(0.7, 18, 900, 2600, 0.18)
    save("chest_impact_1", reverb(mix(boom(1.6, 120, 30, 1.6), wood, crack, at(stereo(debris), 0.04)).mean(1), 2.0, 0.28, 4000))

    # Гул ожидания (петля 4 с): низкий дрон, мерцание сверху
    d = 4.0
    t = t_(d)
    drone = sum(np.sin(2 * np.pi * f * t) * a for f, a in ((55, .5), (110, .35), (165, .18), (220.5, .12), (330, .08)))
    drone *= 0.75 + 0.25 * np.sin(2 * np.pi * 0.5 * t)
    shimmer = sum(np.sin(2 * np.pi * f * t) * (0.5 + 0.5 * np.sin(2 * np.pi * r * t + p)) * 0.05
                  for f, r, p in ((880, .75, 0), (1320, 1.0, 1), (1760, .5, 2), (2640, 1.25, 3)))
    hum = drone + shimmer
    save("chest_hum_1", np.stack([hum, np.roll(hum, 900)], 1), 0.6)

    # Три касания: металлический звон + треск, каждое выше и сильнее
    for i, f in enumerate((392, 466, 587)):
        clang = bell(f, 1.0, ((1, 1), (2.41, .6), (3.9, .4), (5.8, .25), (8.2, .12)), 1.0, 5)
        snap = biquad(noise(0.2), "hp", 2500) * env(int(SR * .2), .0003, .05, 8) * (0.5 + 0.3 * i)
        thump = boom(0.35, 160, 60, 0.9)
        magic = sparkle(0.6, 6 + i * 6, 3000, 7000, 0.15 + i * 0.05)
        save(f"chest_tap_{i + 1}", reverb(mix(clang, snap, thump, magic).mean(1), 1.2, 0.3))

    # Нарастание перед взрывом
    d = 0.75
    t = t_(d)
    sweep = np.sin(2 * np.pi * np.cumsum(np.geomspace(200, 1600, len(t))) / SR) * 0.25 * (t / d) ** 2
    rise = whoosh(d, 400, 7000, 0.9, 1.0) * (t / d) ** 2
    save("chest_riser_1", reverb(sweep + rise + sparkle(d, 20, 2500, 8000, 0.2) * (t / d), 0.6, 0.25))

    # Взрыв при открытии: удар, вспышка, хор и колокола
    blast = biquad(noise(1.2), "lp", np.geomspace(9000, 300, int(SR * 1.2))) * env(int(SR * 1.2), .002, .45, 5)
    chord = choir([261.6, 329.6, 392.0, 523.3], 2.6, 0.08)
    bells = mix(*[at(stereo(bell(f, 2.2, amp=0.35)), dl) for f, dl in ((1046.5, .0), (1318.5, .06), (1568, .12), (2093, .18))])
    open_ = mix(boom(1.8, 140, 28, 1.8), blast * 0.9, stereo(chord) * 0.55, bells, at(stereo(sparkle(2.0, 40, 2500, 8000, 0.3)), 0.05))
    save("chest_open_1", reverb(open_.mean(1), 2.8, 0.35, 7000))

    # Ракушка в счётчик: три тональности, чтобы не надоедало
    for i, f in enumerate((1568, 1760, 2093)):
        b = mix(bell(f, 0.45, ((1, 1), (2.0, .4), (3.01, .2)), 1.0, 6), bell(f * 1.5, 0.3, ((1, .4),), 1.0, 7)).mean(1)
        save(f"chest_coin_{i + 1}", reverb(b, 0.5, 0.18), 0.7)

    # Фанфара награды: медь + литавры + хор, ~3 с
    notes = [(0.0, [392.0], 0.16), (0.16, [523.3], 0.16), (0.32, [659.3], 0.16), (0.48, [523.3, 659.3, 784.0, 1046.5], 2.3)]
    parts = [at(stereo(brass(f, d, 0.03 if len(f) == 1 else 0.05, 0.12 if len(f) == 1 else 1.0)), s) for s, f, d in notes]
    parts += [at(stereo(timpani(65.4, 1.4, 0.9)), 0.48), at(stereo(timpani(98, 0.8, 0.5)), 0.0), at(stereo(timpani(98, 0.8, 0.5)), 0.32)]
    parts.append(at(stereo(choir([261.6, 392.0, 523.3], 2.4, 0.3)) * 0.35, 0.48))
    parts.append(at(stereo(sparkle(1.8, 24, 3000, 8000, 0.15)), 0.5))
    save("chest_fanfare_1", reverb(mix(*parts).mean(1), 2.4, 0.3, 6500))

    # Повышение редкости: быстрый подъём колоколов и вспышка
    arp = mix(*[at(stereo(bell(f, 0.8, amp=0.5)), i * 0.055) for i, f in enumerate((784, 988, 1175, 1568, 1976, 2349))])
    up = mix(arp, at(stereo(whoosh(0.5, 600, 6000, 1.0, 0.6)), 0.0), at(stereo(boom(0.8, 200, 60, 0.8)), 0.33),
             at(stereo(choir([523.3, 659.3, 784.0], 1.2, 0.05)) * 0.4, 0.33))
    save("chest_upgrade_1", reverb(up.mean(1), 1.8, 0.32))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    make_all()
