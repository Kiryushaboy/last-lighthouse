#!/usr/bin/env python3
"""Звук заставки «Трейлер» (audio/sfx/splash_1.ogg): сердце и скрежет в темноте, на вспышке (1.0 с) брам,
туманный горн маяка и хор с ударом, на уходе в свет нарастание и финальный удар на 2.95 с — под него
открывается меню. Всё синтезировано, без чужих сэмплов. Запуск из корня проекта: python3 tools/make_splash_sfx.py
(нужны numpy и ffmpeg). Тайминг совпадает с scripts/splash.gd: вспышка 1.0, MIN_SHOW 2.55, FADE_OUT 0.4.
"""
import numpy as np, wave

SR = 44100
DUR = 3.2
N = int(SR * DUR)
T = np.arange(N) / SR
rng = np.random.default_rng(11)
EYES = sorted([0.05, 0.2, 0.42, 0.12, 0.3, 0.5, 0.38, 0.6, 0.68, 0.55, 0.72])
FLASH = 1.0
def hz(n): return 440.0 * 2 ** ((n - 69) / 12)
def tt(d): return np.arange(int(d * SR)) / SR
def put(buf, at, x, pan=0.0, width=0.0):
    i = int(at * SR); n = min(x.shape[-1], N - i)
    if n <= 0: return
    if x.ndim == 2:
        buf[:, i:i+n] += x[:, :n]; return
    l = np.cos((pan + 1) * np.pi / 4) * 1.414; r = np.sin((pan + 1) * np.pi / 4) * 1.414
    buf[0, i:i+n] += x[:n] * l; buf[1, i:i+n] += x[:n] * r

# STFT для фильтров, которые меняются во времени
W, H = 2048, 512
WIN = np.hanning(W)
FR = np.fft.rfftfreq(W, 1 / SR)
def stft_filter(x, gain_fn):
    """gain_fn(t_sec, freqs) -> множитель спектра."""
    pad = np.concatenate([np.zeros(W), x, np.zeros(W)])
    out = np.zeros_like(pad); norm = np.zeros_like(pad)
    for s in range(0, len(pad) - W, H):
        fr = np.fft.rfft(pad[s:s+W] * WIN)
        g = gain_fn((s - W + W / 2) / SR, FR)
        out[s:s+W] += np.fft.irfft(fr * g, W) * WIN
        norm[s:s+W] += WIN ** 2
    return (out / np.maximum(norm, 1e-3))[W:W + len(x)]
def lp(fc, q=0.0):
    def g(t, f):
        c = fc(t) if callable(fc) else fc
        r = 1 / np.sqrt(1 + (f / c) ** 4)
        if q: r = r + q * np.exp(-((f - c) / (c * 0.15)) ** 2)
        return r
    return g
def env(t, a, d, c=4.0):
    return np.where(t < a, (t / max(a, 1e-4)) ** 2, np.exp(-(t - a) * c / d))
def saw(f, t, voices=7, spread=0.012):
    """Сверхпила: несколько расстроенных пил, ограниченных по гармоникам."""
    x = np.zeros_like(t)
    for v in range(voices):
        det = 1 + spread * (v - (voices - 1) / 2) / ((voices - 1) / 2 or 1)
        ff = f * det; ph = rng.uniform(0, 1)
        fmax = float(np.max(ff))
        ph_t = np.cumsum(np.broadcast_to(ff, t.shape)) / SR + ph
        kmax = int(min(60, SR * 0.45 / fmax))
        for k in range(1, kmax + 1):
            x += np.sin(2 * np.pi * k * ph_t) / k
    return x / voices
def norm(x): return x / (np.max(np.abs(x)) + 1e-9)
def sat(x, drive=2.0): return np.tanh(x * drive) / np.tanh(drive)
def stereo(x, ms=12):
    """Ширина: правый канал — с маленькой задержкой и другой фазой шума."""
    d = int(ms / 1000 * SR)
    r = np.concatenate([np.zeros(d), x[:-d]])
    return np.stack([x, r])
def reverb(buf, size=3.5, mix=0.35, bright=5000, pre=0.02):
    n = int(size * SR); t = np.arange(n) / SR
    out = buf.copy()
    for ch in range(2):
        ir = rng.standard_normal(n) * np.exp(-t * 6.9 / size)
        ir = stft_filter(ir, lp(lambda tt_: bright * np.exp(-tt_ * 0.8)))
        ir = np.concatenate([np.zeros(int(pre * SR)), ir])
        ir /= np.sqrt(np.sum(ir ** 2))
        L = buf.shape[1] + len(ir)
        y = np.fft.irfft(np.fft.rfft(buf[ch], L) * np.fft.rfft(ir, L), L)[:buf.shape[1]]
        out[ch] = buf[ch] + y * mix
    return out
def sub_drop(d=2.2, f0=90, f1=28, a=0.003):
    t = tt(d)
    f = f1 + (f0 - f1) * np.exp(-t * 5)
    x = np.sin(2 * np.pi * np.cumsum(f) / SR)
    return sat(x * env(t, a, d, 3.0), 1.5)
def impact(d=2.5):
    """Удар: саб, низкий «бум» шума и короткий хлопок сверху."""
    t = tt(d)
    body = stft_filter(rng.standard_normal(len(t)), lp(lambda s: 120 + 2500 * np.exp(-s * 18)))
    crack = stft_filter(rng.standard_normal(len(t)), lambda s, f: (f > 1500) * np.exp(-s * 40))
    return norm(sub_drop(d) * 1.0 + norm(body) * env(t, 0.002, 0.8, 4) * 0.7 + norm(crack) * 0.25)
def swell(d, lo=150, hi=6000, shape=3.0):
    """Нарастающий шумовой «засос» перед ударом (как обратная тарелка)."""
    t = tt(d)
    x = stft_filter(rng.standard_normal(len(t)), lp(lambda s: lo * (hi / lo) ** min(max(s / d, 0), 1), 0.6))
    return norm(x) * (t / d) ** shape
def drone(f, d, cut=300, a=0.6):
    t = tt(d)
    x = saw(f, t, 5, 0.006) + 0.6 * np.sin(2 * np.pi * f / 2 * t)
    x = stft_filter(x, lp(lambda s: cut * (1 + 0.6 * s / d)))
    return norm(x) * np.clip(t / a, 0, 1) ** 2
def scrape(d):
    """Металлический скрежет: шум через гребёнку резонансов (как трос по железу)."""
    t = tt(d)
    x = rng.standard_normal(len(t)) * (0.4 + 0.6 * np.abs(np.sin(2 * np.pi * 3.1 * t)) ** 3)
    peaks = [310, 777, 1290, 2140, 3330]
    def g(s, f):
        drift = 1 + 0.06 * np.sin(s * 2.0)
        return sum(np.exp(-((f - p * drift) / 18) ** 2) for p in peaks)
    return norm(stft_filter(x, g)) * env(t, d * 0.6, d * 0.4, 3)
def formant(x, vowel, shift_fn=None):
    F = {"a": [(730, 90), (1090, 110), (2440, 160)], "o": [(570, 80), (840, 100), (2410, 160)], "u": [(300, 60), (870, 90), (2240, 150)]}[vowel]
    def g(s, f):
        k = shift_fn(s) if shift_fn else 1.0
        return 0.05 + sum(np.exp(-((f - c * k) / w) ** 2) * amp for (c, w), amp in zip(F, [1.0, 0.6, 0.25]))
    return stft_filter(x, g)
def choir(notes, d, vowel="a", a=0.4, voices=6):
    t = tt(d)
    x = np.zeros((2, len(t)))
    for n in notes:
        for v in range(voices):
            vib = 1 + 0.004 * np.sin(2 * np.pi * rng.uniform(4.5, 5.8) * t + rng.uniform(0, 6))
            f = hz(n) * (1 + rng.uniform(-0.006, 0.006))
            ph = np.cumsum(f * vib) / SR
            src = sum(np.sin(2 * np.pi * k * ph) / k ** 1.1 for k in range(1, 30) if f * k < 9000)
            src += 0.15 * rng.standard_normal(len(t)) * (0.5 + 0.5 * np.sin(2 * np.pi * f * t))  # дыхание
            pan = rng.uniform(-0.8, 0.8)
            put_x = formant(src, vowel)
            x[0] += put_x * np.cos((pan + 1) * np.pi / 4); x[1] += put_x * np.sin((pan + 1) * np.pi / 4)
    e = np.clip(t / a, 0, 1) ** 2 * np.clip((d - t) / 0.6, 0, 1)
    return x / np.max(np.abs(x)) * e
def braam(notes, d, open_t=0.05):
    """Трейлерный «брааам»: сверхпилы в октавах, фильтр распахивается, перегруз."""
    t = tt(d)
    x = sum(saw(hz(n), t, 7, 0.01) for n in notes)
    x = stft_filter(x, lp(lambda s: 180 + 3200 * (1 - np.exp(-max(s, 0) / open_t)) * np.exp(-max(s - 0.3, 0) * 1.2), 1.2))
    x = sat(norm(x) * env(t, 0.02, d, 2.2), 3.0)
    return stereo(x, 9)
def growl(d, f=48):
    """Рык твари из глубины: низкий тон с хрипом и дрожью."""
    t = tt(d)
    am = 0.6 + 0.4 * np.sin(2 * np.pi * rng.uniform(17, 26) * t)
    x = saw(f * (1 + 0.04 * np.sin(2 * np.pi * 2.3 * t)), t, 3, 0.02) * am
    x += 0.5 * stft_filter(rng.standard_normal(len(t)), lambda s, fr: np.exp(-((fr - 260) / 120) ** 2))
    x = stft_filter(x, lp(700))
    return norm(sat(x, 2.5)) * env(t, d * 0.35, d * 0.65, 3)
def foghorn(d, f=hz(31)):
    """Туманный горн маяка (диафон): громкий низкий гудок, в конце тон падает — «ву-оо»."""
    t = tt(d)
    fall = np.where(t > d * 0.7, 1 - 0.18 * np.clip((t - d * 0.7) / (d * 0.3), 0, 1) ** 1.5, 1.0)
    rise = 1 - 0.08 * np.exp(-t * 12)
    ph = np.cumsum(f * fall * rise) / SR
    x = sum(np.sin(2 * np.pi * k * ph + 0.3 * k) * (0.9 ** k) for k in range(1, 40) if f * k < 7000)
    x = sat(x * 0.7, 2.0)
    x = stft_filter(x, lp(lambda s: 300 + 1500 * min(s / 0.15, 1) * (1 - 0.5 * s / d), 0.8))
    return norm(x) * env(t, 0.08, d, 1.2) * np.clip((d - t) / 0.35, 0, 1)

def master(buf, name, size=3.5, mix=0.35):
    buf = reverb(buf, size, mix)
    buf = sat(buf / np.max(np.abs(buf)) * 1.3, 1.2)  # мягкий лимитер
    buf *= np.clip((DUR - T) / 0.4, 0, 1)
    buf /= np.max(np.abs(buf)) * 1.1
    pcm = (buf.T * 32000).astype(np.int16)
    with wave.open(f"/tmp/snd/{name}.wav", "wb") as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes(pcm.tobytes())
    print(name)

# Звук заставки v3: длина ровно под анимацию. 0–1.0 нарастание, 1.0 удар, 2.55–2.95 уход в свет, 2.95 финальный удар.
DUR = 3.6
N = int(SR * DUR); T = np.arange(N) / SR
END = 2.95
D = 38
def master(buf, name, size=2.0, mix=0.28):
    buf = reverb(buf, size, mix)
    buf = sat(buf / np.max(np.abs(buf)) * 1.4, 1.3)
    buf *= np.clip((DUR - T) / 0.5, 0, 1)
    buf /= np.max(np.abs(buf)) * 1.1
    pcm = (buf.T * 32000).astype(np.int16)
    with wave.open(name, "wb") as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes(pcm.tobytes())
    print(name)
def cut_after(x, at, fade=0.25):
    """Хвост удара гасим к моменту at, чтобы звук не тянулся за картинку."""
    t = np.arange(x.shape[-1]) / SR
    return x * np.clip((at - t) / fade, 0, 1)
def heartbeat(at_list, b, gain):
    for at in at_list:
        put(b, at, stereo(sub_drop(0.45, 70, 34, 0.004) * gain, 1))
def ticks(b, gain):
    """Глаза открываются: тихий влажный щелчок век и короткий низкий вздох."""
    for at in EYES:
        t = tt(0.08)
        c = stft_filter(rng.standard_normal(len(t)), lambda s, f: np.exp(-((f - 1800) / 900) ** 2)) * env(t, 0.001, 0.03, 6)
        put(b, at, norm(c) * gain, rng.uniform(-0.9, 0.9))

# A «Трейлер»: сердце, скрежет, на вспышке брам + горн + хор вместе, уход в свет — засос и финальный удар.
b = np.zeros((2, N))
put(b, 0.0, stereo(drone(hz(D - 12), 1.1, 200) * 0.07))
put(b, 0.15, stereo(scrape(0.85) * 0.05, 17))
heartbeat([0.02, 0.24, 0.55, 0.75], b, 0.22)
ticks(b, 0.05)
put(b, FLASH - 0.6, stereo(swell(0.62, 120, 7000, 3.2) * 0.22, 7))
put(b, FLASH, cut_after(braam([D - 12, D, D + 7, D + 12], 1.9) * 0.6, END - FLASH))
put(b, FLASH - 0.02, cut_after(stereo(foghorn(1.75) * 0.55, 6), END - FLASH + 0.02))
put(b, FLASH, cut_after(choir([D + 12, D + 16, D + 19, D + 24], 1.95, "a", 0.05, 6) * 0.35, END - FLASH, 0.4))
put(b, FLASH, stereo(impact(2.0) * 0.9, 1))
put(b, 2.55, stereo(swell(0.4, 200, 9000, 2.2) * 0.3, 9))
put(b, END, stereo(impact(0.7) * 0.55, 1))
put(b, END, cut_after(choir([D + 24, D + 28, D + 31], 0.65, "a", 0.01, 5), 0.6, 0.45) * 0.18)
import os, subprocess, tempfile
tmp = os.path.join(tempfile.mkdtemp(), "splash.wav")
master(b, tmp)
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "audio", "sfx", "splash_1.ogg")
subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", tmp, "-af", "loudnorm=I=-14:TP=-1", "-c:a", "libvorbis", "-q:a", "6", out], check=True)

