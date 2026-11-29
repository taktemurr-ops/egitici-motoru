"""Aksanlı Latin harflerinin çizgi verisini taban harf + işaretten üretir."""
import re
import sys
import unicodedata

sys.path.insert(0, __import__('os').path.dirname(__file__))
import sk  # noqa: E402

SRC = __import__('os').path.join(__import__('os').path.dirname(__file__), '../../lib/src/kinds/strokes.dart')


def existing():
    src = open(SRC).read()
    return dict(re.findall(r"^\s*'(.)': '([^']*)',", src, re.M))


BASE_EXTRA = {
    # Çift katlı a (Roboto/SF): üst kanca + gövde, sonra karın.
    'a': 'C4.8 2.6 4.2 2.6 200 360 L9 10|M9 4.9 L4.6 4.9 C4.6 7.5 4.4 2.5 -90 -270 L9 9',
    # Tek katlı g: karın, sonra gövde ve alt kanca.
    'g': 'C4.8 3.2 4.6 3.2 -20 -380|M9.4 0 L9.4 7.4 C5 7.4 4.4 2.6 0 180',
    'ı': 'M5 0 L5 10',
    'ȷ': 'M7.6 0 L7.6 8 C3.8 8 3.8 2 0 180',
}

# İşaretin yatay merkezi (gövdesi kenarda olan harfler).
MARK_CX = {'J': 7.4, 'ȷ': 7.6}


def tr(spec, sx=1.0, ox=0.0, sy=1.0, oy=0.0):
    """Spec'i x' = ox + x*sx, y' = oy + y*sy ile dönüştür."""
    out = []
    for part in spec.split('|'):
        t = part.split()
        res = []
        i = 0
        while i < len(t):
            tok = t[i]
            cmd = tok[0]
            if len(tok) == 1:
                i += 1
                rest = []
            else:
                rest = [tok[1:]]
                i += 1
            need = 2 if cmd in 'ML' else 6
            while len(rest) < need:
                rest.append(t[i])
                i += 1
            v = [float(x) for x in rest]
            if cmd in 'ML':
                v = [ox + v[0] * sx, oy + v[1] * sy]
            else:
                v = [ox + v[0] * sx, oy + v[1] * sy, v[2] * sx, v[3] * sy, v[4], v[5]]
            res.append(cmd + ' '.join(_f(x) for x in v))
        out.append(' '.join(res))
    return '|'.join(out)


def _f(x):
    s = f'{x:.2f}'.rstrip('0').rstrip('.')
    return '0' if s == '-0' else s


def mark(code, h, x0=0.0, x1=10.0, top=0.0, cx0=None, spread=1.0):
    """Üst işaret çizgileri [top, top+h] aralığında, yatayda [x0, x1] içinde ortalı."""
    w = x1 - x0
    cx = x0 + w / 2 if cx0 is None else cx0
    if cx0 is not None:
        w = min(w, 2 * min(cx0, 10 - cx0) + 2)

    def X(f):
        return _f(cx + (f - 5) * w / 10 * spread)

    def Y(f):
        return _f(top + f * h)

    m = {
        '0301': f'M{X(6)} {Y(0)} L{X(4)} {Y(1)}',
        '0300': f'M{X(4)} {Y(0)} L{X(6)} {Y(1)}',
        '0302': f'M{X(3)} {Y(1)} L{X(5)} {Y(0)} L{X(7)} {Y(1)}',
        '030C': f'M{X(3)} {Y(0)} L{X(5)} {Y(1)} L{X(7)} {Y(0)}',
        '0306': f'C{X(5)} {Y(0)} {_f(2 * w / 10)} {Y(1)} 180 0',
        '0303': f'M{X(2.8)} {Y(1)} L{X(4.2)} {Y(0)} L{X(5.8)} {Y(1)} L{X(7.2)} {Y(0)}',
        '0304': f'M{X(3)} {Y(0.5)} L{X(7)} {Y(0.5)}',
        '0307': f'M{X(5)} {Y(0.35)} L{X(5)} {Y(0.65)}',
        '0308': f'M{X(3.2)} {Y(0.35)} L{X(3.2)} {Y(0.65)}|M{X(6.8)} {Y(0.35)} L{X(6.8)} {Y(0.65)}',
        '030A': f'C{X(5)} {Y(0.5)} {_f(h / 2 * w / 10 * 2.2)} {_f(h / 2)} -90 -450',
        '030B': f'M{X(4.4)} {Y(0)} L{X(3.4)} {Y(1)}|M{X(7)} {Y(0)} L{X(6)} {Y(1)}',
    }
    return m[code]


TOP = {'0300', '0301', '0302', '0303', '0304', '0306', '0307', '0308', '030A', '030B', '030C'}
BOTTOM = {
    '0327': ('M5 {a} L5.8 {b} L4.6 10', ),
    '0328': ('M8.8 {a} L8 10 L9.8 10', ),
    '0326': ('M5.2 {a} L4.4 10', ),
    '0323': ('M5 {c} L5 {d}', ),
}
NARROW = set('IilıJj')


def is_lower_x(base):
    return base.islower() and base not in 'bdfhklt'


def compose(g, base_spec, base, marks):
    upper = base.isupper()
    tall = upper or base in 'bdfhklt'
    tops = [m for m in marks if m in TOP]
    bots = [m for m in marks if m not in TOP]
    spec = base_spec
    if tops and bots:
        return None
    if tops:
        mh = 1.7 if tall else 2.3
        b0 = 2.4 if tall else 3.4
        spec = tr(spec, sy=(10 - b0) / 10, oy=b0)
        for k, m in enumerate(tops):
            narrow = base in NARROW
            x0, x1 = (0, 10) if not narrow else (0, 10)
            spec += '|' + mark(m, mh, x0, x1, cx0=MARK_CX.get(base), spread=2.2 if base in 'ıI' else 1.0)
    elif bots:
        m = bots[0]
        b1 = 7.6 if tall else 7.4
        spec = tr(spec, sy=b1 / 10)
        if m == '0323':
            spec += f'|M5 {_f(b1 + 1.2)} L5 {_f(b1 + 1.8)}'
        elif m == '0327':
            spec += f'|M5 {_f(b1 + 0.4)} L5.8 {_f(b1 + 1.4)} L4.6 10'
        elif m == '0328':
            spec += f'|M8.8 {_f(b1 + 0.4)} L8 10 L9.8 10'
        elif m == '0326':
            spec += f'|M5.2 {_f(b1 + 0.4)} L4.4 10'
        else:
            return None
    return spec


SPECIAL = {
    # Çizgili / bileşik harfler (elle).
    'Đ': 'M1.6 0 L1.6 10|M1.6 0 L4.6 0 C4.6 5 5.4 5 -90 90 L1.6 10|M0 5 L4.6 5',
    'đ': 'C4.2 6.6 4.2 3.4 0 -360|M8.4 0 L8.4 10|M5.6 1.6 L10 1.6',
    'Ł': 'M2.6 0 L2.6 10 L10 10|M0 6.4 L5.4 3.6',
    'ł': 'M5 0 L5 10|M1.8 6.2 L8.2 3.8',
    'Ø': 'C5 5 4.6 5 -90 -450|M0.6 10 L9.4 0',
    'ø': 'C5 5 4.4 4.6 -90 -450|M0.8 10 L9.2 0',
    'Æ': 'M5.4 0 L0 10|M5.4 0 L5.4 10 L10 10|M5.4 0 L10 0|M5.4 5 L9.2 5|M2 7 L5.4 7',
    'æ': 'C2.6 2.8 2.2 2.4 200 360 L4.8 10|M4.8 5 L2.4 5 C2.4 7.6 2.2 2.4 -90 -270 L4.8 9|M5 5.4 L10 5.4 C7.5 5 2.5 5 0 -315',
    'Œ': 'C3.6 5 3.6 5 -90 -450|M7.2 0 L7.2 10|M7.2 0 L10 0|M7.2 5 L9.6 5|M7.2 10 L10 10',
    'œ': 'C2.6 5 2.6 5 -90 -450|M5.2 5.4 L10 5.4 C7.6 5 2.4 5 0 -315',
    'ß': 'M1.2 10 L1.2 2.8 C4.2 2.8 3 2.8 180 360 C5 4.6 2.6 1.6 -90 90 C5.2 7.6 4.2 2.4 -90 90 L4.2 10',
    'Ħ': 'M1.6 0 L1.6 10|M8.4 0 L8.4 10|M1.6 5.4 L8.4 5.4|M0 2.4 L10 2.4',
    'ħ': 'M2 0 L2 10|M2 6.2 C5.6 6.2 3.6 2.8 180 360 L9.2 10|M0 2 L5.4 2',
    'Ơ': 'C4.4 6.2 4.4 3.8 -90 -450|M7.6 3.4 L9.4 2.6 L9.4 2',
    'ơ': 'C4.2 6.7 4.2 3.3 -90 -450|M7.4 4.4 L9.6 3.4 L9.6 2.6',
    'Ư': 'M0.4 1.6 L0.4 7.3 C4.2 7.3 3.8 2.7 180 0 L8 1.6|M8 2.4 L9.6 1.2 L9.6 0',
    'ư': 'M0.4 2.6 L0.4 7.4 C3.9 7.4 3.5 2.6 180 0|M7.4 2.6 L7.4 10|M7.4 3.4 L9.6 1.8 L9.6 0.4',
    'ơ': 'C4 6.7 4 3.3 -90 -450|M7.2 4 L9.6 2 L9.6 0.4',
    'ď': 'C3.8 6.6 3.8 3.4 0 -360|M7.6 0 L7.6 10|M9.8 0 L9.2 2.4',
    'ť': 'M3 0 L3 10|M0 3 L7.2 3|M9.8 0 L9.2 2.4',
    'ľ': 'M2.6 0 L2.6 10|M9.4 0 L8.4 2.8',
    'ģ': 'C4.8 6.2 4.6 2.6 -20 -380|M9.4 3.6 L9.4 8.2 C5 8.2 4.4 1.8 0 180|M5.6 0 L4.6 2.2',
    'Ĵ': 'M7.4 2.4 L7.4 7.7 C3.8 7.7 3.6 2.3 0 180|M5.4 1.7 L7.2 0 L9 1.7',
    'Ŧ': 'M5 0 L5 10|M0 0 L10 0|M2 5 L8 5',
    'ŧ': 'M3.5 0 L3.5 10|M0 3 L9 3|M0.4 6.2 L6.6 6.2',
    'Ľ': 'M0 0 L0 10 L8 10|M6.4 0 L5.8 2.6',
}

# Kapsam: Latin-1 ve Genişletilmiş Latin A'daki aksanlı harfler + Vietnam ve
# birkaç bileşik harf (ß, Æ, Œ, Ø, Ł, Đ, Ħ).
SKIP = set('ĸŉſĲĳŊŋĿŀÐðÞþ')


def targets():
    out = []
    for cp in list(range(0xC0, 0x100)) + list(range(0x100, 0x180)) + [0x1A0, 0x1A1, 0x1AF, 0x1B0, 0x218, 0x219, 0x21A, 0x21B]:
        c = chr(cp)
        if not c.isalpha() or c in SKIP or c in '×÷ªº':
            continue
        out.append(c)
    return out


def build():
    ex = existing()
    base = dict(ex)
    base.update(BASE_EXTRA)
    result = {}
    for g in targets():
        if g in ex:
            continue
        if g in SPECIAL:
            result[g] = SPECIAL[g]
            continue
        d = unicodedata.decomposition(g).split()
        if not d or d[0].startswith('<'):
            continue
        b = chr(int(d[0], 16))
        if b == 'i' and d[1:] and d[1] in TOP:
            b = 'ı'
        if b == 'j' and d[1:] and d[1] in TOP:
            b = 'ȷ'
        marks = d[1:]
        # İki düzeyli ayrışım (ör. Ǻ) yok; tek düzey yeter.
        if b not in base:
            bd = unicodedata.decomposition(b).split()
            continue
        s = compose(g, base[b], b, marks)
        if s:
            result[g] = s
    for k, v in BASE_EXTRA.items():
        if k not in ex:
            result[k] = v
    return result


if __name__ == '__main__':
    res = build()
    weak = []
    for g, s in res.items():
        i, c = sk.check(g, s)
        if i < 0.85 or c < 0.75:
            weak.append((g, round(i, 2), round(float(c), 2)))
    print(len(res), 'yeni; zayıf:', weak)
    missing = [g for g in targets() if g not in res and g not in existing()]
    print('eksik:', ''.join(missing))
    items = sorted(res.items())
    sk.sheet(items[:80], '/tmp/lat1.jpg')
    sk.sheet(items[80:], '/tmp/lat2.jpg')
