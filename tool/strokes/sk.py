"""Harf İzleme çizgi verisi denetleyicisi (Dart strokes.dart ile aynı anlam).

check(glyph, spec) -> (inside, cover): kılavuz noktalarının harf içinde kalan
oranı ve harf piksellerinin kılavuza yakın oranı. sheet() önizleme üretir.
"""
import math
import unicodedata

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage

ROBOTO = '/usr/share/fonts/truetype/google-fonts/ofl/roboto/Roboto[wdth,wght].ttf'
DEJAVU = '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
FREE = '/usr/share/fonts/truetype/freefont/FreeSansBold.ttf'
CJK = '/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc'
SIDE = 200
_fonts = {}


import os

NOTO = os.environ.get('NOTO') == '1'
_N = '/usr/share/fonts/truetype/noto/'
LOMA = '/usr/share/fonts/opentype/tlwg/Loma-Bold.otf'


def font_for(g):
    cp = ord(g[0])
    if 0x0600 <= cp <= 0x06FF:
        key = _N + 'NotoSansArabic-Bold.ttf' if NOTO else DEJAVU
    elif 0x0900 <= cp <= 0x097F:
        key = _N + 'NotoSansDevanagari-Bold.ttf' if NOTO else FREE
    elif 0x0980 <= cp <= 0x09FF:
        key = _N + 'NotoSansBengali-Bold.ttf' if NOTO else '/usr/share/fonts/truetype/freefont/FreeSerifBold.ttf'
    elif 0x0590 <= cp <= 0x05FF:
        key = _N + 'NotoSansHebrew-Bold.ttf' if NOTO else DEJAVU
    elif 0x0E00 <= cp <= 0x0E7F:
        key = _N + 'NotoSansThai-Bold.ttf' if NOTO else LOMA
    elif 0x3040 <= cp <= 0x30FF or 0x3130 <= cp <= 0x318F or 0xAC00 <= cp <= 0xD7AF:
        key = CJK
    else:
        key = ROBOTO
    idx = (1 if 0x3130 <= cp <= 0xD7AF else 0) if key == CJK else 0
    ck = (key, idx)
    if ck not in _fonts:
        if key == CJK:
            f = ImageFont.truetype(key, 150, index=idx)
        else:
            f = ImageFont.truetype(key, 150)
            if key == ROBOTO:
                try:
                    f.set_variation_by_axes([800, 100])
                except Exception:
                    pass
        _fonts[ck] = f
    return _fonts[ck]


def mask(g):
    im = Image.new('L', (SIDE, SIDE), 0)
    d = ImageDraw.Draw(im)
    f = font_for(g)
    bb = d.textbbox((0, 0), g, font=f)
    w, h = bb[2] - bb[0], bb[3] - bb[1]
    d.text(((SIDE - w) / 2 - bb[0], (SIDE - h) / 2 - bb[1]), g, font=f, fill=255)
    return np.array(im) > 100


def parse(spec):
    out = []
    for part in spec.split('|'):
        t = part.split()
        pts = []
        i = 0

        def n():
            nonlocal i
            v = float(t[i].lstrip('MLC'))
            i += 1
            return v

        while i < len(t):
            cmd = t[i][0]
            if len(t[i]) == 1:
                i += 1
            if cmd in 'ML':
                x = n()
                y = n()
                pts.append((x, y))
            elif cmd == 'C':
                cx, cy, rx, ry, a0, a1 = n(), n(), n(), n(), n(), n()
                steps = max(2, math.ceil(abs(a1 - a0) / 10))
                for k in range(steps + 1):
                    a = math.radians(a0 + (a1 - a0) * k / steps)
                    pts.append((cx + rx * math.cos(a), cy + ry * math.sin(a)))
            else:
                raise ValueError(part)
        out.append(pts)
    return out


def fit(strokes, box, inset=11):
    l, t, r, b = box
    ix, iy = min(inset, (r - l) / 2), min(inset, (b - t) / 2)
    l, t, r, b = l + ix, t + iy, r - ix, b - iy
    return [[(l + x / 10 * (r - l), t + y / 10 * (b - t)) for x, y in st] for st in strokes]


def sample(pts, step=3):
    out = [pts[0]]
    for a, b in zip(pts, pts[1:]):
        d = math.dist(a, b)
        n = max(1, math.ceil(d / step))
        for k in range(1, n + 1):
            out.append((a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n))
    return out


def guide(g, spec):
    m = mask(g)
    ys, xs = np.nonzero(m)
    box = (xs.min(), ys.min(), xs.max() + 1, ys.max() + 1)
    return m, fit(parse(spec), box)


def check(g, spec):
    m, gd = guide(g, spec)
    near = ndimage.binary_dilation(m, iterations=5)
    pts = [p for st in gd for p in sample(st)]
    inside = sum(1 for x, y in pts if 0 <= int(y) < SIDE and 0 <= int(x) < SIDE and near[int(y), int(x)]) / max(1, len(pts))
    gm = np.zeros_like(m)
    for x, y in pts:
        if 0 <= int(y) < SIDE and 0 <= int(x) < SIDE:
            gm[int(y), int(x)] = True
    close = ndimage.binary_dilation(gm, iterations=14)
    cover = (m & close).sum() / max(1, m.sum())
    return inside, cover


def sheet(items, path, cols=10):
    """items: [(glyph, spec)] -> önizleme (harf gri, kılavuz renkli, başlangıç noktası)."""
    cell = 120
    rows = (len(items) + cols - 1) // cols
    im = Image.new('RGB', (cols * cell, rows * cell), 'white')
    d = ImageDraw.Draw(im)
    colors = [(220, 40, 40), (30, 120, 220), (20, 160, 60), (200, 120, 0), (150, 40, 180), (0, 150, 150)]
    for k, (g, spec) in enumerate(items):
        ox, oy = (k % cols) * cell, (k // cols) * cell
        m, gd = guide(g, spec)
        small = Image.fromarray((~m * 255).astype('uint8')).convert('RGB').resize((cell, cell))
        small = Image.blend(small, Image.new('RGB', (cell, cell), 'white'), 0.6)
        im.paste(small, (ox, oy))
        s = cell / SIDE
        for i, st in enumerate(gd):
            c = colors[i % len(colors)]
            d.line([(ox + x * s, oy + y * s) for x, y in st], fill=c, width=2)
            x0, y0 = st[0]
            d.ellipse([ox + x0 * s - 3, oy + y0 * s - 3, ox + x0 * s + 3, oy + y0 * s + 3], fill=c)
            if len(st) > 1:
                x1, y1 = st[-1]
                d.text((ox + x1 * s + 2, oy + y1 * s - 6), str(i + 1), fill=c)
        ins, cov = check(g, spec)
        d.text((ox + 2, oy + 2), f'{ins:.2f}/{cov:.2f}', fill=(0, 0, 0) if ins >= 0.85 and cov >= 0.75 else (255, 0, 0))
    im.save(path, quality=70)
