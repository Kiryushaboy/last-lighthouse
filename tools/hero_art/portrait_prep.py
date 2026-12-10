"""Готовит портрет героя для меню из макета (base.png 848x1264 без фона-альфы + слои sp.json):
python3 tools/hero_art/portrait_prep.py <папка макета> <id героя> [слои через запятую]
Пишет art/heroes/portrait/<id>/base.png (636x948, прозрачность = мягкая маска фигуры и круга)
и слои, печатает строку для HeroPortrait.LAYERS."""
import sys, json, os
import numpy as np
from PIL import Image
from scipy import ndimage as ni
src, hid = sys.argv[1], sys.argv[2]
keep = sys.argv[3].split(',') if len(sys.argv) > 3 else None
out = os.path.join(os.path.dirname(__file__), '..', '..', 'art', 'heroes', 'portrait', hid)
os.makedirs(out, exist_ok=True)
im = Image.open(os.path.join(src, 'base.png')).convert('RGB')
a = np.asarray(im).astype(np.float32)
lum = a.max(axis=2)
M = ni.binary_dilation(lum > ni.gaussian_filter(lum, 60) + 6, iterations=10) | ni.binary_dilation(lum > 90, iterations=26)
w = (~M).astype(np.float32)
bg = np.stack([ni.gaussian_filter(a[..., c] * w, 25) / np.maximum(ni.gaussian_filter(w, 25), 1e-3) for c in range(3)], -1)
d = (a - bg).max(axis=2)
m = ni.binary_closing(np.pad(d > 16, 40), iterations=14)[40:-40, 40:-40]
m = ni.binary_fill_holes(m)
lab, n = ni.label(m)
sizes = ni.sum(m, lab, range(1, n + 1))
m = np.isin(lab, [i + 1 for i in range(n) if sizes[i] > 1500])
m = ni.binary_dilation(m, iterations=4)
al = np.clip(ni.gaussian_filter(m.astype(np.float32), 5) * 1.25, 0, 1)
rgba = np.dstack([a, al * 255]).astype(np.uint8)
Image.fromarray(rgba).resize((636, 948), Image.LANCZOS).save(os.path.join(out, 'base.png'))
rows = []
for b in json.load(open(os.path.join(src, 'sp.json'))):
    if keep is not None and b['n'] not in keep:
        continue
    s = Image.open(os.path.join(src, b['n'] + '.png')).convert('RGB')
    s = s.resize((max(1, round(s.width * .75)), max(1, round(s.height * .75))), Image.LANCZOS)
    s.save(os.path.join(out, b['n'] + '.png'))
    rows.append('["%s", %.1f, %.1f, %d, %d]' % (b['n'], b['x'] * .75, b['y'] * .75, s.width, s.height))
print('"%s": [%s],' % (hid, ', '.join(rows)))
