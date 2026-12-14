#!/usr/bin/env python3
"""Музыка и звуки вылазки «Причал» по одобренному образцу (sound/vylazka-zvuk-v2-obrazcy.mp4).
Всё синтезировано numpy, без чужих сэмплов и генераторов: лицензия не нужна.
Запуск из корня проекта: python3 tools/sound/make_music.py   (нужны numpy и ffmpeg)

Дорожки — циклы по 8 тактов (96 BPM, ровно 20 с) без щелчка на стыке: всё считается по кругу
(шум фильтруется через FFT, хвосты нот и эхо заворачиваются в начало, частоты гудения кратны циклу).
Слои вылазки (audio/music/sortie_*.ogg) одной длины и играют вместе; громкость слоёв растёт с тьмой (scripts/sound.gd).
"""
import numpy as np, wave, subprocess, os, tempfile

SR = 44100
BPM = 96; BEAT = 60 / BPM; BAR = BEAT * 4
LOOP = BAR * 8                     # 20 с
N = int(round(LOOP * SR))
TT = np.arange(N) / SR
rng = np.random.default_rng(11)
MUSIC = 'audio/music'; SFX = 'audio/sfx'


def mtof(m): return 440 * 2 ** ((m - 69) / 12)
def T(d): return np.arange(int(d * SR)) / SR
def snap(f): return round(f * LOOP) / LOOP          # целое число периодов в цикле
def norm(x):
    m = np.abs(x).max(); return x / m if m > 0 else x


def filt(x, lo=None, hi=None, order=2):
    """Фильтр через FFT: для цикла он круговой, стык не щёлкает."""
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR); g = np.ones_like(f)
    if hi: g *= 1 / np.sqrt(1 + (f / hi) ** (2 * order))
    if lo: g *= 1 / np.sqrt(1 + (lo / np.maximum(f, 1e-3)) ** (2 * order))
    return np.fft.irfft(X * g, len(x))


def put(buf, sig, st, wrap=True):
    """Положить звук с момента st; в цикле хвост за концом уходит в начало."""
    i = int(round(st * SR))
    if wrap:
        idx = (i + np.arange(len(sig))) % len(buf); np.add.at(buf, idx, sig)
    else:
        if i >= len(buf): return
        j = min(len(buf), i + len(sig)); buf[i:j] += sig[:j - i]


def smooth(t, a, b):
    u = np.clip((t - a) / (b - a), 0, 1); return u * u * (3 - 2 * u)


def adsr(n, a, r, s=0.85):
    e = np.ones(n) * s; an = min(int(a * SR), n); rn = min(int(r * SR), n)
    e[:an] = np.linspace(0, s, an, False); e[n - rn:] *= np.linspace(1, 0, rn); return e


def saw(f, n, detune=0.0, harm=12, phase=0.0, tilt=1.2, loop=False):
    tt = np.arange(n) / SR; s = np.zeros(n)
    for k in range(1, harm + 1):
        fk = f * (1 + detune) * k
        if fk > 9000: break
        if loop: fk = snap(fk)
        s += np.sin(2 * np.pi * fk * tt + phase * k) / k ** tilt
    return s


def bell(f, dur=4.0, bright=1.0):
    tt = T(dur)
    mod = np.sin(2 * np.pi * f * 1.4 * tt) * (2.2 * bright) * np.exp(-tt * 3.0)
    s = np.sin(2 * np.pi * f * tt + mod) * np.exp(-tt * 1.1)
    s += 0.35 * np.sin(2 * np.pi * f * 2.76 * tt) * np.exp(-tt * 3.5)
    s += 0.25 * np.sin(2 * np.pi * f * 0.5 * tt) * np.exp(-tt * 0.9)
    return s * np.minimum(tt / 0.004, 1)


def reverb(x, secs=2.6, seed=1, loop=True):
    r = np.random.default_rng(seed); tt = T(secs)
    ir = filt(r.standard_normal(len(tt)) * np.exp(-tt * 6.9 / secs), hi=4500); ir /= np.sqrt((ir ** 2).sum())
    m = len(x) if loop else len(x) + len(ir)
    irp = np.zeros(m); irp[:len(ir)] = ir
    return np.fft.irfft(np.fft.rfft(x, m) * np.fft.rfft(irp, m), m)[:len(x)]


# ---------- слои ----------
CH_A = [[57, 60, 64, 69], [53, 57, 60, 65], [55, 60, 64, 67], [55, 59, 62, 67]]   # Am F C G
ROOTS_A = [45, 41, 48, 43]
CH_C = [[53, 57, 60, 65], [55, 60, 64, 67], [57, 60, 64, 69], [60, 64, 67, 72]]   # F G Am C
ROOTS_C = [41, 43, 45, 48]
THEME = [(0, 76), (1, 72), (2, 74), (3, 69)]      # тема маяка E-C-D-A


def sea(calm=1.0):
    """Ночное море: розовый шум по кругу, волна каждые 6,7 с (3 волны на цикл)."""
    X = np.fft.rfft(rng.standard_normal(N)); f = np.fft.rfftfreq(N, 1 / SR)
    br = np.fft.irfft(X / np.maximum(f, 8.0), N)
    s = norm(filt(br, lo=60, hi=700))
    per = LOOP / 3
    sw = 0.55 + 0.45 * np.sin(2 * np.pi * TT / per - 1.2) ** 2
    fo = norm(filt(rng.standard_normal(N), lo=1500, hi=6000)) * np.clip(np.sin(2 * np.pi * TT / per - 0.6), 0, 1) ** 3
    return 0.30 * s * sw + 0.10 * fo * calm


def wind():
    w = rng.standard_normal(N); sw = 0.5 + 0.5 * np.sin(2 * np.pi * TT / 5.0)
    return norm(filt(w, lo=300, hi=900) * (1 - sw) + filt(w, lo=700, hi=2200) * sw)


def pad(chords, dark=False, bars=8):
    out = np.zeros(N)
    for b in range(bars):
        ch = chords[b % len(chords)]; m_n = int((BAR + 1.2) * SR); e = adsr(m_n, 0.9, 1.2)
        s = np.zeros(m_n)
        for m in ch:
            if dark: s += saw(mtof(m) / 2, m_n, 0.003, harm=6, phase=0.7, tilt=1.8)
            else:
                for dt, ph in ((-0.004, 0.3), (0.0, 1.1), (0.005, 2.0)):
                    s += saw(mtof(m), m_n, dt, harm=10, phase=ph, tilt=1.25)
        put(out, s * e, b * BAR)
    return norm(filt(out, hi=700 if dark else 1600))


def theme(start, oct_=0, bright=1.0, notes=THEME, beat=BEAT):
    out = np.zeros(N)
    for b, m in notes: put(out, bell(mtof(m + 12 * oct_), bright=bright), start + b * beat)
    return out


def bass(roots, acc2=0.6, decay=9):
    out = np.zeros(N)
    for b in range(8):
        f = mtof(roots[b % len(roots)])
        for e8 in range(8):
            tt = T(BEAT / 2); env = np.exp(-tt * decay) * np.minimum(tt / 0.003, 1)
            s = np.sin(2 * np.pi * f * tt) + 0.45 * np.sin(4 * np.pi * f * tt) + 0.25 * np.sin(6 * np.pi * f * tt)
            put(out, s * env * (1 if e8 % 2 == 0 else acc2), b * BAR + e8 * BEAT / 2)
    return out


def arp(chords, oct_=12):
    out = np.zeros(N)
    for b in range(8):
        ch = chords[b % len(chords)]; notes = [ch[1] + oct_, ch[2] + oct_, ch[3] + oct_, ch[2] + oct_]
        for s16 in range(16):
            tt = T(0.4); f = mtof(notes[s16 % 4]); s = np.zeros(len(tt))
            for k in range(1, 9): s += np.sin(2 * np.pi * f * k * tt) / k * np.exp(-tt * (6 + 5 * k))
            put(out, s * np.minimum(tt / 0.002, 1) * (1 if s16 % 4 == 0 else 0.7), b * BAR + s16 * BEAT / 4)
    return filt(out, lo=200)


def kick():
    tt = T(0.45); f = 50 + 90 * np.exp(-tt * 30); ph = 2 * np.pi * np.cumsum(f) / SR
    return np.sin(ph) * np.exp(-tt * 7) + 0.25 * np.sin(2 * ph) * np.exp(-tt * 14)   # обертон для динамика телефона


def tom(fr, d=0.6):
    tt = T(d); f = fr * (1 + 0.5 * np.exp(-tt * 20))
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-tt * 5)


def shaker():
    tt = T(0.08); return filt(rng.standard_normal(len(tt)), lo=4500) * np.exp(-tt * 60)


def drone(notes=(33, 34, 40)):
    d = np.zeros(N)
    for i, m in enumerate(notes): d += saw(mtof(m), N, 0, harm=12, phase=i * 1.3, tilt=1.4, loop=True)
    return norm(filt(d, hi=500)) * (0.8 + 0.2 * np.sin(2 * np.pi * TT * 0.4))


def crackle():
    out = np.zeros(N)
    for _ in range(int(LOOP * 14)):
        tt = T(rng.uniform(0.004, 0.02))
        put(out, rng.standard_normal(len(tt)) * np.exp(-tt * 300) * rng.uniform(0.2, 1.0), rng.uniform(0, LOOP))
    base = filt(rng.standard_normal(N), lo=200, hi=900) * 0.08 * (0.7 + 0.3 * np.sin(2 * np.pi * TT / 2.0))
    return filt(out, lo=900, hi=7000) + base


def boom(d=3.2):
    tt = T(d)
    s = (np.sin(2 * np.pi * 36 * tt) + 0.5 * np.sin(2 * np.pi * 72 * tt) + 0.3 * np.sin(2 * np.pi * 108 * tt)) * np.exp(-tt * 1.3)
    return s * np.minimum(tt / 0.01, 1)


def riser(d):
    tt = T(d); return norm(filt(rng.standard_normal(len(tt)), lo=800, hi=5000)) * (tt / d) ** 2


# ---------- сведение ----------
class Mix:
    def __init__(self, n=N, loop=True):
        self.n = n; self.loop = loop
        self.L = np.zeros(n); self.R = np.zeros(n); self.wL = np.zeros(n); self.wR = np.zeros(n)

    def add(self, sig, gain=1.0, pan=0.5, st=0.0, wet=0.0, delay_r=0):
        a = np.zeros(self.n); put(a, sig * gain, st, self.loop)
        b = np.roll(a, delay_r) if delay_r else a
        k = 2 ** 0.5
        self.L += a * (1 - pan) * k; self.R += b * pan * k
        if wet: self.wL += a * wet * (1 - pan) * 1.4; self.wR += b * wet * pan * 1.4

    def out(self, rev=2.6):
        return (self.L + 0.4 * reverb(self.wL, rev, 1, self.loop), self.R + 0.4 * reverb(self.wR, rev, 2, self.loop))


def write_ogg(path, L, R, q=3, mono=False):
    pcm = (np.stack([L, R], 1).clip(-1, 1) * 32767).astype('<i2')
    with tempfile.NamedTemporaryFile(suffix='.wav', delete=False) as tmp:
        wp = tmp.name
    with wave.open(wp, 'wb') as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes(pcm.tobytes())
    args = ['ffmpeg', '-hide_banner', '-loglevel', 'error', '-y', '-i', wp]
    if mono: args += ['-ac', '1']
    subprocess.run(args + ['-c:a', 'libvorbis', '-q:a', str(q), path], check=True)
    os.remove(wp)
    print('%-34s %6.1f КБ' % (path, os.path.getsize(path) / 1024))


def master(L, R, peak=0.89, gain=1.0):
    """Мягкое ограничение; gain — общая громкость слоя относительно остальных."""
    m = max(np.abs(L).max(), np.abs(R).max())
    return L / m * peak * gain, R / m * peak * gain


# ---------- дорожки ----------
def track_menu():
    m = Mix()
    m.add(sea(), 0.65, 0.45, delay_r=4000)
    m.add(pad(CH_A), 0.15, 0.5, wet=0.5, delay_r=400)
    m.add(theme(0.6), 0.22, 0.42, wet=0.9)
    m.add(theme(4 * BAR + 0.6, oct_=1, bright=0.6), 0.08, 0.6, wet=1.0)
    return master(*m.out())


def stems_sortie():
    """Слои вылазки. Громкость каждого внутри слоя — как в образце при полной тьме, сводит sound.gd."""
    st = {}
    m = Mix(); m.add(sea(), 0.7, 0.45, delay_r=4000); st['sea'] = m.out()
    m = Mix(); w = wind(); m.add(w, 0.10, 0.5, delay_r=3000); st['wind'] = m.out()
    m = Mix(); m.add(pad(CH_A), 0.15, 0.5, wet=0.5, delay_r=400); m.add(theme(0.3), 0.18, 0.45, wet=0.8); st['pad'] = m.out()
    m = Mix(); m.add(bass(ROOTS_A), 0.17); st['bass'] = m.out()
    m = Mix(); a = arp(CH_A); m.add(a, 0.08, 0.35, wet=0.4); m.add(np.roll(a, int(BEAT * 0.75 * SR)), 0.05, 0.75); st['arp'] = m.out()
    d = np.zeros(N)
    for b in range(8):
        for bt in range(4):
            if bt in (0, 2) or (bt == 3 and b % 2): put(d, kick() * 0.9, b * BAR + bt * BEAT)
        if b == 7:
            for k in range(4): put(d, tom(110 - k * 9) * 0.45, b * BAR + 2 * BEAT + k * BEAT / 2)
        for s16 in range(16): put(d, shaker() * (0.8 if s16 % 4 == 2 else 0.35) * 0.18, b * BAR + s16 * BEAT / 4)
    m = Mix(); m.add(d, 0.30); st['drums'] = m.out()
    m = Mix(); m.add(pad(CH_A, dark=True), 0.15, 0.5, wet=0.3, delay_r=300); m.add(drone(), 0.12, 0.5, delay_r=220)
    m.add(theme(4 * BAR, oct_=-1, bright=0.6), 0.18, 0.5, wet=0.7); st['dark'] = m.out()
    # Общий масштаб: самый громкий момент (всё вместе) не выше 0.89, пропорции как в образце.
    sL = sum(v[0] for v in st.values()); sR = sum(v[1] for v in st.values())
    k = 0.89 / max(np.abs(sL).max(), np.abs(sR).max())
    return {n: (L * k, R * k) for n, (L, R) in st.items()}


def track_camp():
    m = Mix()
    m.add(sea(calm=0.5), 0.5, 0.45, delay_r=4000)
    m.add(crackle(), 0.5, 0.42)
    m.add(pad(CH_C), 0.10, 0.5, wet=0.6, delay_r=400)
    m.add(theme(BAR, oct_=1, bright=0.5, beat=BEAT * 1.5), 0.10, 0.58, wet=1.0)
    return master(*m.out(), gain=0.8)


def track_leader():
    """Вожаки (Краб-король, Морской змей): гул, томы, тема маяка внизу."""
    m = Mix()
    m.add(drone((33, 34)), 0.13, 0.5)
    m.add(pad(CH_A, dark=True), 0.14, 0.5, wet=0.3)
    m.add(bass(ROOTS_A, acc2=0.5), 0.15)
    d = np.zeros(N)
    for b in range(8):
        for bt in range(4):
            put(d, kick() * (0.9 if bt in (0, 2) else 0.5), b * BAR + bt * BEAT)
            put(d, tom(82 if bt % 2 == 0 else 87) * 0.4, b * BAR + bt * BEAT + BEAT / 2)
        for s16 in range(16): put(d, shaker() * (0.9 if s16 % 2 else 0.3) * 0.15, b * BAR + s16 * BEAT / 4)
    m.add(d, 0.30, 0.5, wet=0.15)
    a = arp(CH_A); m.add(a, 0.05, 0.35, wet=0.4)
    m.add(theme(0, oct_=-1, bright=0.5), 0.18, 0.5, wet=0.6)
    m.add(theme(4 * BAR, oct_=-1, bright=0.4, notes=[(0, 76), (1, 72), (2, 71), (3, 69)]), 0.18, 0.5, wet=0.6)
    m.add(wind(), 0.06, 0.5, delay_r=3000)
    return master(*m.out())


def track_kraken():
    m = Mix()
    m.add(drone((33, 34, 40, 41)), 0.16, 0.5, delay_r=220)
    m.add(pad([[45, 48, 52], [46, 50, 53], [45, 48, 52], [44, 48, 51]], dark=True), 0.16, 0.5, wet=0.3)
    bs = np.zeros(N); pat = [33, 33, 34, 33, 33, 36, 34, 33]
    for b in range(8):
        for e8 in range(8):
            tt = T(BEAT / 2); f = mtof(pat[e8] + 12); env = np.exp(-tt * 7) * np.minimum(tt / 0.003, 1)
            put(bs, sum(np.sin(2 * np.pi * f * k * tt) / k for k in range(1, 7)) * env, b * BAR + e8 * BEAT / 2)
    m.add(filt(bs, hi=1400), 0.2)
    d = np.zeros(N)
    for b in range(8):
        for bt in range(4):
            put(d, kick(), b * BAR + bt * BEAT)
            if bt == 3: put(d, tom(73) * 0.6, b * BAR + bt * BEAT + BEAT / 2)
        if b >= 4:
            for s16 in range(16): put(d, shaker() * (0.9 if s16 % 2 else 0.3) * 0.18, b * BAR + s16 * BEAT / 4)
    m.add(d, 0.32, 0.5, wet=0.15)
    m.add(theme(0, oct_=-1, bright=0.4, notes=[(0, 63), (1, 60), (2, 62), (3, 57)]), 0.20, 0.5, wet=0.6)
    m.add(theme(4 * BAR, oct_=-1, bright=0.4, notes=[(0, 63), (1, 60), (2, 62), (3, 56)]), 0.20, 0.5, wet=0.6)
    m.add(wind(), 0.08, 0.5, delay_r=3000)
    return master(*m.out())


def track_kraken_lit():
    """Маяк зажёгся: та же сила, но светло (мажор), тема высоко."""
    m = Mix()
    m.add(pad(CH_C), 0.15, 0.5, wet=0.5, delay_r=400)
    m.add(bass(ROOTS_C, acc2=0.7), 0.16)
    a = arp(CH_C, oct_=24); m.add(a, 0.07, 0.35, wet=0.5); m.add(np.roll(a, int(BEAT * 0.75 * SR)), 0.05, 0.75)
    d = np.zeros(N)
    for b in range(8):
        for bt in range(4): put(d, kick() * (1 if bt in (0, 2) else 0.6), b * BAR + bt * BEAT)
        for s16 in range(16): put(d, shaker() * (0.8 if s16 % 4 == 2 else 0.35) * 0.15, b * BAR + s16 * BEAT / 4)
    m.add(d, 0.28)
    m.add(theme(BAR, oct_=1, bright=0.9), 0.15, 0.55, wet=0.9)
    m.add(theme(5 * BAR, oct_=0, bright=0.9), 0.15, 0.45, wet=0.9)
    return master(*m.out())


# ---------- звуки ----------
def sfx(dur, fn, peak=0.89):
    m = Mix(int(dur * SR), loop=False); fn(m)
    L, R = m.out(1.6)
    n = len(L); fade = np.clip((n - np.arange(n)) / (0.05 * SR), 0, 1)
    return master(L * fade, R * fade, peak)


def s_leader(m):   # выход вожака: удар, низкий колокол
    hit = np.zeros(int(3.2 * SR)); put(hit, kick(), 0, False)
    m.add(0.5 * boom() + 0.6 * hit + 0.30 * bell(mtof(45), dur=3.2, bright=0.5), 1.0, 0.5, wet=0.6)


def s_phase(m):    # Кракен переходит во 2-ю фазу: нарастание и удар
    m.add(riser(1.2), 0.25, 0.5, wet=0.5)
    m.add(0.6 * boom(1.8) + 0.4 * bell(mtof(44), 1.8, 0.5), 0.9, 0.5, st=1.2, wet=0.5)


def s_win(m):      # победа над Кракеном: тема маяка целиком и светлый аккорд
    for k, (b, mm) in enumerate(THEME + [(4, 81)]):
        m.add(bell(mtof(mm), dur=3.5), 0.22, 0.38 + 0.06 * k, st=0.05 + b * 0.3, wet=0.8)
    ch = np.zeros(int(4.0 * SR))
    for mm in [48, 55, 60, 64, 67, 72]:
        for dt in (-0.003, 0, 0.004): ch += saw(mtof(mm), len(ch), dt, harm=8, tilt=1.3)
    tt = T(4.0); ch = filt(norm(ch), hi=3000) * np.clip(tt / 0.4, 0, 1) * np.exp(-np.clip(tt - 1.0, 0, None) * 0.9)
    m.add(ch, 0.2, 0.5, st=1.25, wet=0.6, delay_r=300)
    m.add(kick(), 0.5, 0.5, st=1.25)


def s_lose(m):     # поражение: тема вниз, глухо
    for b, mm in [(0, 69), (1, 65), (2, 64), (3.5, 57)]:
        m.add(filt(bell(mtof(mm - 12), dur=2.6, bright=0.4), hi=1200), 0.30, 0.5, st=b * 0.5, wet=0.9)


def s_harpoon(m):
    tt = T(0.35); wh = filt(rng.standard_normal(len(tt)), lo=1500, hi=5000) * np.exp(-tt * 18) * 0.5
    f = 900 * np.exp(-tt * 8) + 200; tw = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-tt * 14)
    m.add(wh + 0.4 * tw + 0.4 * np.sin(2 * np.pi * 2600 * tt) * np.exp(-tt * 90), 1.0, 0.5, wet=0.1)


def s_zap(m):
    tt = T(0.32)
    car = np.sin(2 * np.pi * 1400 * tt + 6 * np.sin(2 * np.pi * 90 * tt)) * np.exp(-tt * 12)
    nz = filt(rng.standard_normal(len(tt)), lo=2000, hi=8000) * (rng.random(len(tt)) > 0.6) * np.exp(-tt * 16)
    m.add(0.5 * car + 0.6 * nz + 0.3 * np.sin(2 * np.pi * 180 * tt) * np.exp(-tt * 20), 1.0, 0.5, wet=0.1)


def s_squeak(m):
    d = 0.18; tt = T(d); f = 2200 + 1600 * tt / d + 300 * np.sin(2 * np.pi * 40 * tt)
    s = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * tt / d) ** 2
    flap = filt(rng.standard_normal(len(tt)), lo=500, hi=2500) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 30 * tt))) * 0.15
    m.add(0.5 * s + flap, 1.0, 0.5, wet=0.1)


def s_song(m):
    tt = T(0.6); f0 = mtof(76) * (1 + 0.012 * np.sin(2 * np.pi * 5.5 * tt)); s = np.zeros(len(tt))
    for k, a in ((1, 1), (2, 0.5), (3, 0.35), (4, 0.15)): s += a * np.sin(2 * np.pi * np.cumsum(f0 * k) / SR)
    s = filt(s, lo=300, hi=3000) * np.sin(np.pi * np.clip(tt / 0.6, 0, 1)) ** 1.5
    m.add(s + 0.2 * bell(mtof(88), 0.6, 0.4), 1.0, 0.5, wet=0.3)


def s_story(m):    # табличка сюжета: шорох и тихий колокол
    tt = T(0.45); m.add(filt(rng.standard_normal(len(tt)), lo=1200, hi=6000) * np.sin(np.pi * tt / 0.45) ** 2, 0.25, 0.5)
    for k, mm in enumerate([69, 76]): m.add(bell(mtof(mm), dur=2.0, bright=0.5), 0.35, 0.45 + 0.05 * k, st=0.25 + k * 0.22, wet=0.6)


def s_buy(m):      # покупка: звон вверх
    for k, mm in enumerate([72, 76, 79, 84]): m.add(bell(mtof(mm), dur=1.6, bright=1.0), 0.3, 0.45 + 0.05 * k, st=k * 0.08, wet=0.5)
    for k in range(3):
        tt = T(0.12); m.add(np.sin(2 * np.pi * (3100 + 400 * k) * tt) * np.exp(-tt * 40), 0.12, 0.6, st=0.05 + k * 0.06)


def s_nope(m):     # не хватает ракушек: мягкий глухой стук
    th = np.zeros(int(0.5 * SR)); put(th, tom(140, 0.4) * 0.8, 0, False); put(th, tom(120, 0.4) * 0.6, 0.12, False)
    m.add(filt(th, hi=900), 1.0, 0.5)


def main():
    write_ogg(f'{MUSIC}/menu.ogg', *track_menu())
    for name, (L, R) in stems_sortie().items():
        write_ogg(f'{MUSIC}/sortie_{name}.ogg', L, R, q=2 if name in ('bass', 'drums', 'wind') else 3,
                  mono=name in ('bass', 'drums'))
    write_ogg(f'{MUSIC}/camp.ogg', *track_camp())
    write_ogg(f'{MUSIC}/leader.ogg', *track_leader())
    write_ogg(f'{MUSIC}/kraken.ogg', *track_kraken())
    write_ogg(f'{MUSIC}/kraken_lit.ogg', *track_kraken_lit())
    for name, dur, fn in [('leader_1', 3.2, s_leader), ('phase_1', 3.0, s_phase), ('win_1', 5.2, s_win),
                          ('lose_1', 4.2, s_lose), ('story_1', 2.4, s_story), ('buy_1', 1.8, s_buy),
                          ('nope_1', 0.6, s_nope)]:
        write_ogg(f'{SFX}/{name}.ogg', *sfx(dur, fn), q=4)
    for name, dur, fn in [('harpoon', 0.4, s_harpoon), ('zap', 0.4, s_zap), ('squeak', 0.25, s_squeak), ('song', 0.9, s_song)]:
        for v in (1, 2, 3):   # 3 варианта: разный шум в каждом
            write_ogg(f'{SFX}/{name}_{v}.ogg', *sfx(dur, fn, peak=0.89), q=3)


if __name__ == '__main__':
    main()
