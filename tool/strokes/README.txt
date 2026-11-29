Harf İzleme çizgi verisi araçları (Python 3, Pillow, numpy, scipy).
sk.py      : Dart strokes.dart ile aynı söz dizimini çözer, kılavuzu harfin
             kutusuna oturtur; check() kılavuzun harf içinde kalan ve harfi
             kaplayan oranını verir, sheet() önizleme üretir.
latin.py   : aksanlı Latin harflerini taban harf + işaretten üretir.
scripts.py : Kiril, Yunan, Hangul; ar.py: Arap/Fars/Urdu; hi.py: Devanagari.
Eşik: içeride >= 0.8, kaplama >= 0.6 (Latin/Kiril/Yunan/Hangul >= 0.85 / 0.7).
