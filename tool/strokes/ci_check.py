"""CI'da Noto yazı tipleriyle ölçüm: NOTO=1 python3 tool/strokes/ci_check.py

Her yazı için kılavuz/harf oranlarını ve önizleme sayfalarını (base64 JPEG)
günlüğe yazar: "STROKE|harf|içeride|kaplama", "SHEET|ad|veri".
"""
import base64
import os
import re
import sys

sys.path.insert(0, os.path.dirname(__file__))
import sk  # noqa: E402

SRC = os.path.join(os.path.dirname(__file__), '../../lib/src/kinds/strokes.dart')
spec = dict(re.findall(r"^  '(.+?)': '([^']*)',", open(SRC).read(), re.M))
GROUPS = {
    'ar': 'ابتثجحخدذرزسشصضطظعغفقكلمنهويپچژکگیٹڈڑہے',
    'hi': 'अआइईउऊएऐओऔकखगघचछजझटठडढणतथदधनपफबभमयरलवशषसह',
    'bn': 'অআইঈউঊএঐওঔকখগঘচছজঝটঠডঢণতথদধনপফবভমযরলশষসহ',
    'he': 'אבגדהוזחטיכלמנסעפצקרשת',
    'th': 'กขฃคฅฆงจฉชซฌญฎฏฐฑฒณดตถทธนบปผฝพฟภมยรลวศษสหฬอฮ',
    'ja': 'あいうえおかきくけこさしすせそたちつてとなにぬねのはひふへほまみむめもやゆよらりるれろわをん',
}
for name, letters in GROUPS.items():
    items = []
    for g in letters:
        s = spec.get(g, 'M0 0 L0 0.1')
        items.append((g, s))
        if g in spec:
            i, c = sk.check(g, s)
            print(f'STROKE|{g}|{i:.2f}|{float(c):.2f}')
    path = f'/tmp/sheet_{name}.jpg'
    sk.sheet(items, path, 11)
    print(f'SHEET|{name}|' + base64.b64encode(open(path, 'rb').read()).decode())
