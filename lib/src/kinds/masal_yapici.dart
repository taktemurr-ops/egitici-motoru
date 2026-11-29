import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:studio_core/app/services/audio.dart';
import 'package:studio_core/core/rng.dart';
import 'package:studio_core/app/studio_look.dart';
import 'package:studio_core/core/strings.dart';

import '../core.dart';
import '../data/masal_yapici_texts.dart';
import '../kid/read_aloud.dart';
import '../kid/store.dart';

/// Masal Yapıcı: çocuk kahraman, yer ve yanına alınacak eşyayı seçer; seçilen
/// öğelerin her biri masala tam bir cümle getirir (şablon; ağ ve dil modeli
/// yok). Dört sayfalık masal cihazın çevrimdışı sesiyle okunur, resimler
/// kodla çizilir. Sonda bir ya da iki kısa soru. Kişisel veri toplanmaz;
/// çocuk yazı yazmaz, yalnız resimli kartlara dokunur.
const kMyHeroes = 5, kMyPlaces = 4, kMyThings = 4;

String myt(String lang, String key) => Strings.pick(kMasalYapiciTexts[key] ?? const [''], lang);

/// Seçimlerden masal: dört sayfa (her biri bir ya da iki cümle).
List<String> composeTale(String lang, int hero, int place, int thing, int moral) => [
      '${myt(lang, 'myHI$hero')} ${myt(lang, 'myPA$place')}',
      myt(lang, 'myPP$place'),
      '${myt(lang, 'myOF$thing')} ${myt(lang, 'myOS$thing')}',
      '${myt(lang, 'myHE$hero')} ${myt(lang, 'myM$moral')}',
    ];

class TaleMakerPuzzle extends EPuzzle {
  /// Sonundaki öğüt (0..1) ve soru sayısı (1 ya da 2).
  final int moral, questions;

  /// Sorulardaki seçeneklerin karışma tohumu.
  final int mix;
  const TaleMakerPuzzle(this.moral, this.questions, this.mix);
}

class MasalYapiciKind extends EgiticiKind {
  const MasalYapiciKind();
  @override
  String get id => 'masal-yapici';

  @override
  EPuzzle? make(int d, SeededRandom r) => TaleMakerPuzzle(r.nextInt(2), d >= 4 ? 2 : 1, r.nextInt(1 << 20));

  @override
  bool check(EPuzzle p) => p is TaleMakerPuzzle && p.moral >= 0 && p.moral < 2 && (p.questions == 1 || p.questions == 2);

  @override
  Widget build(EPlay play) => TaleMakerView(play: play, p: play.puzzle as TaleMakerPuzzle);
}

// ---------------------------------------------------------------- çizimler

const _heroCol = [Color(0xFFE9E4DA), Color(0xFF9C6B3F), Color(0xFFF2A65A), Color(0xFF6BAA75), Color(0xFF8FA3B8)];

void _eyes(Canvas c, Offset o, double s, {bool happy = true}) {
  for (final dx in [-0.18, 0.18]) {
    final e = o + Offset(dx * s, -0.05 * s);
    if (happy) {
      c.drawArc(Rect.fromCircle(center: e, radius: 0.06 * s), math.pi, math.pi, false, stroke(KColors.ink, 0.03 * s));
    } else {
      c.drawCircle(e, 0.045 * s, fill(KColors.ink));
    }
  }
  c.drawCircle(o + Offset(-0.3 * s, 0.08 * s), 0.06 * s, fill(const Color(0x55FF7A8A)));
  c.drawCircle(o + Offset(0.3 * s, 0.08 * s), 0.06 * s, fill(const Color(0x55FF7A8A)));
}

void _mouth(Canvas c, Offset o, double s, bool happy) {
  final m = o + Offset(0, 0.14 * s);
  c.drawArc(Rect.fromCenter(center: happy ? m : m.translate(0, 0.06 * s), width: 0.2 * s, height: 0.12 * s), happy ? 0 : math.pi, math.pi, false,
      stroke(KColors.ink, 0.025 * s));
}

/// Kahraman: [s] baş çapı ölçeği; gövde altta.
void drawMyHero(Canvas c, Offset o, double s, int h, {bool happy = true}) {
  final col = _heroCol[h];
  final body = o + Offset(0, 0.55 * s);
  c.drawOval(Rect.fromCenter(center: o + Offset(0, 0.95 * s), width: 0.9 * s, height: 0.14 * s), fill(const Color(0x33000000)));
  switch (h) {
    case 0: // tavşan
      for (final dx in [-0.16, 0.16]) {
        c.drawOval(Rect.fromCenter(center: o + Offset(dx * s, -0.55 * s), width: 0.18 * s, height: 0.6 * s), fill(col));
        c.drawOval(Rect.fromCenter(center: o + Offset(dx * s, -0.55 * s), width: 0.08 * s, height: 0.42 * s), fill(const Color(0xFFF6B8C4)));
      }
      c.drawOval(Rect.fromCenter(center: body, width: 0.62 * s, height: 0.62 * s), fill(col));
      c.drawCircle(o, 0.36 * s, fill(col));
    case 1: // ayı yavrusu
      for (final dx in [-0.28, 0.28]) {
        c.drawCircle(o + Offset(dx * s, -0.28 * s), 0.13 * s, fill(col));
      }
      c.drawOval(Rect.fromCenter(center: body, width: 0.75 * s, height: 0.7 * s), fill(col));
      c.drawCircle(o, 0.38 * s, fill(col));
      c.drawOval(Rect.fromCenter(center: o + Offset(0, 0.12 * s), width: 0.3 * s, height: 0.2 * s), fill(const Color(0xFFD9B48F)));
    case 2: // kedi
      for (final dx in [-1.0, 1.0]) {
        c.drawPath(
            Path()
              ..moveTo(o.dx + dx * 0.34 * s, o.dy - 0.12 * s)
              ..lineTo(o.dx + dx * 0.3 * s, o.dy - 0.5 * s)
              ..lineTo(o.dx + dx * 0.06 * s, o.dy - 0.3 * s)
              ..close(),
            fill(col));
      }
      c.drawOval(Rect.fromCenter(center: body, width: 0.56 * s, height: 0.62 * s), fill(col));
      c.drawCircle(o, 0.36 * s, fill(col));
      for (final dx in [-1.0, 1.0]) {
        for (final dy in [0.06, 0.13]) {
          c.drawLine(o + Offset(dx * 0.12 * s, dy * s), o + Offset(dx * 0.48 * s, (dy - 0.03) * s), stroke(KColors.ink, 0.012 * s));
        }
      }
      c.drawPath(
          Path()
            ..moveTo(body.dx + 0.25 * s, body.dy + 0.2 * s)
            ..quadraticBezierTo(body.dx + 0.6 * s, body.dy + 0.1 * s, body.dx + 0.5 * s, body.dy - 0.25 * s),
          stroke(col, 0.08 * s));
    case 3: // kaplumbağa
      c.drawOval(Rect.fromCenter(center: body.translate(0, 0.05 * s), width: 0.95 * s, height: 0.55 * s), fill(const Color(0xFF8D6E3F)));
      for (var k = -1; k <= 1; k++) {
        c.drawCircle(body + Offset(k * 0.25 * s, 0.02 * s), 0.1 * s, fill(const Color(0xFFB08A50)));
      }
      c.drawCircle(o.translate(0, 0.08 * s), 0.32 * s, fill(col));
    default: // robot
      c.drawLine(o + Offset(0, -0.34 * s), o + Offset(0, -0.55 * s), stroke(KColors.ink, 0.03 * s));
      c.drawCircle(o + Offset(0, -0.58 * s), 0.06 * s, fill(const Color(0xFFFF6B6B)));
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: body, width: 0.7 * s, height: 0.6 * s), Radius.circular(0.08 * s)), fill(col));
      for (var k = 0; k < 3; k++) {
        c.drawCircle(body + Offset((k - 1) * 0.18 * s, 0), 0.05 * s, fill([const Color(0xFFFFD166), const Color(0xFF06D6A0), const Color(0xFF4F86C6)][k]));
      }
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: o, width: 0.7 * s, height: 0.6 * s), Radius.circular(0.12 * s)), fill(col));
  }
  _eyes(c, o, s, happy: happy);
  _mouth(c, o, s, true);
}

const _friendCol = [Color(0xFFC0703A), Color(0xFFE5533D), Color(0xFFF1EDE4), Color(0xFF7BD389)];

/// Masaldaki dost: sincap, yengeç, keçi yavrusu, uzaylı.
void drawMyFriend(Canvas c, Offset o, double s, int f, {bool sad = false}) {
  final col = _friendCol[f];
  c.drawOval(Rect.fromCenter(center: o + Offset(0, 0.62 * s), width: 0.8 * s, height: 0.12 * s), fill(const Color(0x33000000)));
  switch (f) {
    case 0:
      c.drawPath(
          Path()
            ..moveTo(o.dx + 0.2 * s, o.dy + 0.5 * s)
            ..quadraticBezierTo(o.dx + 0.8 * s, o.dy + 0.3 * s, o.dx + 0.5 * s, o.dy - 0.4 * s)
            ..quadraticBezierTo(o.dx + 0.35 * s, o.dy, o.dx + 0.2 * s, o.dy + 0.5 * s),
          fill(col.withValues(alpha: 0.85)));
      c.drawOval(Rect.fromCenter(center: o + Offset(0, 0.3 * s), width: 0.45 * s, height: 0.5 * s), fill(col));
      for (final dx in [-0.14, 0.14]) {
        c.drawCircle(o + Offset(dx * s, -0.28 * s), 0.08 * s, fill(col));
      }
    case 1:
      for (final dx in [-1.0, 1.0]) {
        c.drawCircle(o + Offset(dx * 0.45 * s, -0.05 * s), 0.13 * s, fill(col));
        for (var k = 0; k < 3; k++) {
          c.drawLine(o + Offset(dx * 0.25 * s, (0.2 + k * 0.1) * s), o + Offset(dx * 0.5 * s, (0.35 + k * 0.1) * s), stroke(col, 0.04 * s));
        }
      }
      c.drawOval(Rect.fromCenter(center: o + Offset(0, 0.2 * s), width: 0.6 * s, height: 0.4 * s), fill(col));
    case 2:
      for (final dx in [-1.0, 1.0]) {
        c.drawLine(o + Offset(dx * 0.1 * s, -0.25 * s), o + Offset(dx * 0.22 * s, -0.48 * s), stroke(const Color(0xFFB59B74), 0.05 * s));
      }
      c.drawOval(Rect.fromCenter(center: o + Offset(0, 0.35 * s), width: 0.55 * s, height: 0.4 * s), fill(col));
    default:
      for (final dx in [-0.12, 0.12]) {
        c.drawLine(o + Offset(dx * s, -0.25 * s), o + Offset(dx * 1.6 * s, -0.5 * s), stroke(col, 0.03 * s));
        c.drawCircle(o + Offset(dx * 1.6 * s, -0.5 * s), 0.05 * s, fill(const Color(0xFFFFD166)));
      }
      c.drawOval(Rect.fromCenter(center: o + Offset(0, 0.35 * s), width: 0.5 * s, height: 0.45 * s), fill(col));
  }
  c.drawCircle(o, 0.28 * s, fill(col));
  _eyes(c, o, s * 0.8, happy: !sad);
  _mouth(c, o, s * 0.8, !sad);
  if (sad) c.drawCircle(o + Offset(0.18 * s, 0.05 * s), 0.035 * s, fill(const Color(0xFF6EC1E4)));
}

/// Eşya: fener, balon, harita, şemsiye.
void drawMyThing(Canvas c, Offset o, double s, int t, {bool glow = false}) {
  switch (t) {
    case 0:
      if (glow) c.drawCircle(o, 0.9 * s, fill(const Color(0x55FFE08A)));
      c.drawLine(o + Offset(0, -0.45 * s), o + Offset(0, -0.3 * s), stroke(KColors.ink, 0.05 * s));
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: o, width: 0.4 * s, height: 0.6 * s), Radius.circular(0.08 * s)), fill(const Color(0xFF6D4C41)));
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: o, width: 0.28 * s, height: 0.44 * s), Radius.circular(0.06 * s)), fill(const Color(0xFFFFD166)));
    case 1:
      c.drawPath(
          Path()
            ..moveTo(o.dx, o.dy + 0.32 * s)
            ..quadraticBezierTo(o.dx - 0.1 * s, o.dy + 0.6 * s, o.dx + 0.05 * s, o.dy + 0.9 * s),
          stroke(KColors.ink, 0.025 * s));
      c.drawOval(Rect.fromCenter(center: o, width: 0.55 * s, height: 0.65 * s), fill(const Color(0xFFE63946)));
      c.drawOval(Rect.fromCenter(center: o + Offset(-0.1 * s, -0.12 * s), width: 0.12 * s, height: 0.2 * s), fill(const Color(0x66FFFFFF)));
    case 2:
      final r = Rect.fromCenter(center: o, width: 0.8 * s, height: 0.6 * s);
      c.drawRect(r, fill(const Color(0xFFF6E7C1)));
      c.drawRect(r, stroke(const Color(0xFFB08A50), 0.03 * s));
      final path = Path()..moveTo(r.left + 0.1 * s, r.bottom - 0.1 * s);
      path.quadraticBezierTo(r.center.dx, r.top, r.right - 0.15 * s, r.top + 0.18 * s);
      c.drawPath(path, stroke(const Color(0xFFE07A5F), 0.03 * s));
      c.drawLine(r.topRight.translate(-0.2 * s, 0.1 * s), r.topRight.translate(-0.1 * s, 0.25 * s), stroke(const Color(0xFFE63946), 0.04 * s));
      c.drawLine(r.topRight.translate(-0.1 * s, 0.1 * s), r.topRight.translate(-0.2 * s, 0.25 * s), stroke(const Color(0xFFE63946), 0.04 * s));
    default:
      c.drawArc(Rect.fromCenter(center: o, width: 1.0 * s, height: 0.8 * s), math.pi, math.pi, true, fill(const Color(0xFFFFC93C)));
      c.drawLine(o, o + Offset(0, 0.55 * s), stroke(KColors.ink, 0.04 * s));
      c.drawArc(Rect.fromCenter(center: o + Offset(0.07 * s, 0.55 * s), width: 0.14 * s, height: 0.14 * s), 0, math.pi, false, stroke(KColors.ink, 0.04 * s));
  }
}

/// Yer: tam sahne zemini.
void drawMyPlace(Canvas c, Rect r, int p) {
  final sky = [const Color(0xFFBFE3F2), const Color(0xFF9ED8F0), const Color(0xFFDCEBF5), const Color(0xFF1B2147)][p];
  final ground = [const Color(0xFF7FB069), const Color(0xFFF2D7A0), const Color(0xFFF4F7FB), const Color(0xFF3A3F6B)][p];
  c.drawRect(r, fill(sky));
  final g = Rect.fromLTWH(r.left, r.top + r.height * 0.68, r.width, r.height * 0.32);
  switch (p) {
    case 0:
      c.drawCircle(r.topRight + Offset(-r.width * 0.15, r.height * 0.15), r.width * 0.07, fill(KColors.sun));
      for (var k = 0; k < 6; k++) {
        final x = r.left + r.width * (0.05 + k * 0.18);
        final h = r.height * (0.32 + (k % 3) * 0.06);
        c.drawRect(Rect.fromLTWH(x - r.width * 0.015, g.top - h * 0.35, r.width * 0.03, h * 0.4), fill(const Color(0xFF7A5230)));
        c.drawCircle(Offset(x, g.top - h * 0.5), r.width * 0.09, fill(const Color(0xFF4E8F4A)));
      }
    case 1:
      c.drawCircle(r.topLeft + Offset(r.width * 0.18, r.height * 0.18), r.width * 0.08, fill(KColors.sun));
      c.drawRect(Rect.fromLTWH(r.left, r.top + r.height * 0.5, r.width, r.height * 0.2), fill(const Color(0xFF4F9ED8)));
      for (var k = 0; k < 5; k++) {
        final x = r.left + r.width * (0.1 + k * 0.2);
        c.drawArc(Rect.fromCenter(center: Offset(x, r.top + r.height * 0.56), width: r.width * 0.12, height: r.height * 0.05), math.pi, math.pi, false,
            stroke(Colors.white, r.width * 0.008));
      }
    case 2:
      c.drawPath(
          Path()
            ..moveTo(r.left, g.top)
            ..lineTo(r.left + r.width * 0.35, r.top + r.height * 0.18)
            ..lineTo(r.left + r.width * 0.6, r.top + r.height * 0.42)
            ..lineTo(r.left + r.width * 0.8, r.top + r.height * 0.26)
            ..lineTo(r.right, g.top)
            ..close(),
          fill(const Color(0xFF9AA7B8)));
      c.drawPath(
          Path()
            ..moveTo(r.left + r.width * 0.27, r.top + r.height * 0.28)
            ..lineTo(r.left + r.width * 0.35, r.top + r.height * 0.18)
            ..lineTo(r.left + r.width * 0.43, r.top + r.height * 0.28)
            ..close(),
          fill(Colors.white));
      for (var k = 0; k < 14; k++) {
        c.drawCircle(Offset(r.left + r.width * ((k * 37 % 100) / 100), r.top + r.height * ((k * 53 % 60) / 100)), r.width * 0.008, fill(Colors.white));
      }
    default:
      for (var k = 0; k < 24; k++) {
        c.drawCircle(Offset(r.left + r.width * ((k * 41 % 100) / 100), r.top + r.height * ((k * 29 % 66) / 100)), r.width * (k.isEven ? 0.006 : 0.01),
            fill(const Color(0xFFFFF3B0)));
      }
      c.drawCircle(r.topRight + Offset(-r.width * 0.2, r.height * 0.2), r.width * 0.09, fill(const Color(0xFFE07A5F)));
      c.drawOval(Rect.fromCenter(center: r.topRight + Offset(-r.width * 0.2, r.height * 0.2), width: r.width * 0.3, height: r.width * 0.05),
          stroke(const Color(0xFFF6C85F), r.width * 0.01));
  }
  c.drawRect(g, fill(ground));
}

/// Masal sayfasının resmi.
void paintTalePage(Canvas c, Size size, int page, int hero, int place, int thing) {
  final r = Offset.zero & size;
  drawMyPlace(c, r, place);
  final s = size.height * 0.28;
  final floor = size.height * 0.62;
  switch (page) {
    case 0:
      drawMyHero(c, Offset(size.width * 0.5, floor), s, hero);
    case 1:
      drawMyFriend(c, Offset(size.width * 0.62, floor + s * 0.2), s * 0.9, place, sad: true);
      drawMyHero(c, Offset(size.width * 0.28, floor), s * 0.8, hero, happy: false);
    case 2:
      if (thing == 3) drawMyThing(c, Offset(size.width * 0.48, floor - s * 0.9), s * 1.6, thing);
      drawMyHero(c, Offset(size.width * 0.34, floor), s * 0.85, hero);
      drawMyFriend(c, Offset(size.width * 0.66, floor + s * 0.2), s * 0.8, place);
      if (thing != 3) drawMyThing(c, Offset(size.width * 0.5, floor - s * 0.5), s * 0.7, thing, glow: true);
    default:
      drawMyHero(c, Offset(size.width * 0.36, floor), s * 0.85, hero);
      drawMyFriend(c, Offset(size.width * 0.64, floor + s * 0.2), s * 0.85, place);
      for (var k = 0; k < 3; k++) {
        final o = Offset(size.width * (0.4 + k * 0.1), floor - s * (1.0 + (k % 2) * 0.2));
        final h = s * 0.12;
        c.drawPath(
            Path()
              ..moveTo(o.dx, o.dy + h)
              ..cubicTo(o.dx - h * 1.6, o.dy - h * 0.2, o.dx - h * 0.5, o.dy - h * 1.3, o.dx, o.dy - h * 0.3)
              ..cubicTo(o.dx + h * 0.5, o.dy - h * 1.3, o.dx + h * 1.6, o.dy - h * 0.2, o.dx, o.dy + h),
            fill(const Color(0xFFFF6B8A)));
      }
  }
}

class _Art extends StatelessWidget {
  final void Function(Canvas c, Size s) paint;
  const _Art(this.paint);
  @override
  Widget build(BuildContext context) => CustomPaint(painter: _ArtP(paint), child: const SizedBox.expand());
}

class _ArtP extends CustomPainter {
  final void Function(Canvas c, Size s) fn;
  _ArtP(this.fn);
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(18)));
    fn(canvas, size);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ArtP old) => true;
}

// ---------------------------------------------------------------- ekran

class TaleMakerView extends StatefulWidget {
  final EPlay play;
  final TaleMakerPuzzle p;
  const TaleMakerView({super.key, required this.play, required this.p});
  @override
  State<TaleMakerView> createState() => _TaleMakerViewState();
}

class _TaleMakerViewState extends State<TaleMakerView> with Clock<TaleMakerView> {
  /// 0 kahraman, 1 yer, 2 eşya, 3..6 sayfalar, 7.. sorular.
  int step = 0;
  int hero = -1, place = -1, thing = -1;
  int mistakes = 0, word = -1;
  final Set<int> wrong = {};
  Timer? reader;
  bool speaking = false;
  int _gen = 0;

  String get lang => widget.play.lang;

  @override
  void initState() {
    super.initState();
    startClock();
    later(300, () => widget.play.say(myt(lang, 'myPickHero')));
  }

  @override
  void dispose() {
    reader?.cancel();
    if (speaking) ReadAloud.instance.stop();
    super.dispose();
  }

  List<String> get pages => composeTale(lang, hero, place, thing, widget.p.moral);

  void _choose(int v) {
    widget.play.sfx(Sfx.tap);
    setState(() {
      if (step == 0) hero = v;
      if (step == 1) place = v;
      if (step == 2) thing = v;
      step++;
    });
    final name = step == 1 ? myt(lang, 'myH$v') : (step == 2 ? myt(lang, 'myP$v') : myt(lang, 'myO$v'));
    widget.play.say(name);
    if (step == 1) later(900, () => widget.play.say(myt(lang, 'myPickPlace')));
    if (step == 2) later(900, () => widget.play.say(myt(lang, 'myPickThing')));
    if (step == 3) later(700, _read);
  }

  void _stop() {
    _gen++;
    reader?.cancel();
    if (speaking) ReadAloud.instance.stop();
    speaking = false;
  }

  Future<void> _read() async {
    if (step < 3 || step > 6) return;
    _stop();
    final my = ++_gen;
    final pg = step;
    final text = pages[step - 3];
    setState(() => word = 0);
    if (KidStore.instance.voiceOn) {
      speaking = true;
      final ok = await ReadAloud.instance.speak(text, lang, onWord: (i) {
        if (mounted && step == pg && speaking) setState(() => word = i);
      }, onDone: () {
        if (mounted && step == pg) {
          setState(() {
            speaking = false;
            word = -1;
          });
        }
      });
      if (!mounted || my != _gen) return;
      if (ok) return;
      speaking = false;
    }
    // Ses yoksa birlikte okuma: sözcükler sırayla vurgulanır.
    final n = text.split(' ').length;
    reader = Timer.periodic(const Duration(milliseconds: 520), (t) {
      if (!mounted || step != pg) {
        t.cancel();
        return;
      }
      setState(() => word++);
      if (word >= n) {
        t.cancel();
        setState(() => word = -1);
      }
    });
  }

  void _next() {
    _stop();
    widget.play.sfx(Sfx.place);
    setState(() {
      step++;
      word = -1;
      wrong.clear();
    });
    if (step <= 6) {
      later(400, _read);
    } else {
      later(300, () => widget.play.say(myt(lang, step == 7 ? 'myQThing' : 'myQFriend')));
    }
  }

  /// Soru seçenekleri: doğru cevap + iki çeldirici (tohumdan karışık).
  List<int> _options(int correct, int count) {
    final r = SeededRandom(mixSeed([widget.p.mix, step, correct]));
    final others = [for (var i = 0; i < count; i++) if (i != correct) i];
    r.shuffle(others);
    final o = [correct, others[0], others[1]];
    r.shuffle(o);
    return o;
  }

  void _answer(int v, int correct) {
    if (ended) return;
    if (v == correct) {
      widget.play.answer(true);
      widget.play.sfx(Sfx.clear);
      final last = step - 7 + 1 >= widget.p.questions;
      if (last) {
        ended = true;
        later(700, () => widget.play.finish(mistakes: mistakes, seconds: seconds));
        setState(() => wrong.add(-1));
      } else {
        later(500, () {
          setState(() {
            step++;
            wrong.clear();
          });
          widget.play.say(myt(lang, 'myQFriend'));
        });
      }
    } else {
      mistakes++;
      widget.play.answer(false);
      widget.play.sfx(Sfx.error);
      setState(() => wrong.add(v));
    }
  }

  Widget _title(String key) => Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
        child: Text(myt(lang, key), textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
      );

  Widget _card(String label, void Function(Canvas, Size) art, VoidCallback? onTap, {Color? tint, Key? key}) => Material(
        key: key,
        color: tint ?? KColors.paper,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(children: [
              Expanded(child: _Art(art)),
              const SizedBox(height: 4),
              Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: KColors.ink)),
            ]),
          ),
        ),
      );

  Widget _grid(List<Widget> cards) => LayoutBuilder(builder: (context, box) {
        // Telefonda iki sütun büyük kart; geniş ekranda hepsi tek sırada.
        final cols = box.maxWidth > 700 ? cards.length.clamp(1, 5) : 2;
        final rows = (cards.length / cols).ceil();
        final w = (box.maxWidth - 24 - (cols - 1) * 12) / cols;
        final h = math.min(w * 1.25, (box.maxHeight - 24 - (rows - 1) * 12) / rows);
        return GridView.count(
          crossAxisCount: cols,
          padding: const EdgeInsets.all(12),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: w / math.max(80, h),
          children: cards,
        );
      });

  @override
  Widget build(BuildContext context) {
    if (step == 0) {
      return Column(children: [
        _title('myPickHero'),
        Expanded(
            child: _grid([
          for (var h = 0; h < kMyHeroes; h++)
            _card(myt(lang, 'myH$h'), (c, s) {
              c.drawRect(Offset.zero & s, fill(KColors.tiles[h % KColors.tiles.length]));
              drawMyHero(c, Offset(s.width / 2, s.height * 0.45), s.height * 0.42, h);
            }, () => _choose(h), key: ValueKey('hero$h')),
        ])),
      ]);
    }
    if (step == 1 || step == 2) {
      final places = step == 1;
      return Column(children: [
        _title(places ? 'myPickPlace' : 'myPickThing'),
        Expanded(
            child: _grid([
          for (var v = 0; v < (places ? kMyPlaces : kMyThings); v++)
            _card(myt(lang, places ? 'myP$v' : 'myO$v'), (c, s) {
              if (places) {
                drawMyPlace(c, Offset.zero & s, v);
              } else {
                c.drawRect(Offset.zero & s, fill(KColors.tiles[(v + 2) % KColors.tiles.length]));
                drawMyThing(c, Offset(s.width / 2, s.height * 0.45), s.height * 0.5, v);
              }
            }, () => _choose(v), key: ValueKey('${places ? 'place' : 'thing'}$v')),
        ])),
      ]);
    }
    if (step <= 6) {
      final pg = step - 3;
      final words = pages[pg].split(' ');
      return Column(children: [
        Padding(padding: const EdgeInsets.only(top: 6), child: StepDots(done: pg + 1, total: 4)),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Container(
              decoration: BoxDecoration(color: KColors.paper, borderRadius: BorderRadius.circular(24)),
              padding: const EdgeInsets.all(10),
              child: LayoutBuilder(builder: (context, box) {
                final wide = box.maxWidth > box.maxHeight * 1.3;
                final art = _Art((c, s) => paintTalePage(c, s, pg, hero, place, thing));
                final text = SingleChildScrollView(
                  child: Wrap(alignment: WrapAlignment.center, spacing: 6, runSpacing: 4, children: [
                    for (var i = 0; i < words.length; i++)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                        decoration: BoxDecoration(
                          color: i == word ? KColors.sun.withValues(alpha: 0.7) : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(words[i], style: const TextStyle(fontSize: 21, color: KColors.ink, fontWeight: FontWeight.w700, height: 1.3)),
                      ),
                    if (pg == 3)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(myt(lang, 'myTheEnd'),
                            style: const TextStyle(fontSize: 24, color: KColors.accent, fontWeight: FontWeight.w900)),
                      ),
                  ]),
                );
                return wide
                    ? Row(children: [Expanded(flex: 5, child: art), const SizedBox(width: 12), Expanded(flex: 4, child: Center(child: text))])
                    : Column(children: [Expanded(flex: 5, child: art), const SizedBox(height: 8), Expanded(flex: 4, child: text)]);
              }),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 10, top: 4),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            BigButton(onTap: _read, tooltip: myt(lang, 'myRead'), child: const Icon(Icons.volume_up_rounded, size: 34)),
            BigButton(
                key: const ValueKey('next'),
                onTap: _next,
                color: StudioLook.good,
                child: Icon(widget.play.rtl ? Icons.arrow_back_rounded : Icons.arrow_forward_rounded, size: 36)),
          ]),
        ),
      ]);
    }
    final friendQ = step == 8;
    final correct = friendQ ? place : thing;
    final opts = _options(correct, friendQ ? kMyPlaces : kMyThings);
    return Column(children: [
      Padding(padding: const EdgeInsets.only(top: 6), child: StepDots(done: step - 7, total: widget.p.questions)),
      _title(friendQ ? 'myQFriend' : 'myQThing'),
      Expanded(
          child: _grid([
        for (final v in opts)
          _card(myt(lang, friendQ ? 'myF$v' : 'myO$v'), (c, s) {
            c.drawRect(Offset.zero & s, fill(KColors.tiles[(v + 1) % KColors.tiles.length]));
            if (friendQ) {
              drawMyFriend(c, Offset(s.width / 2, s.height * 0.42), s.height * 0.5, v);
            } else {
              drawMyThing(c, Offset(s.width / 2, s.height * 0.45), s.height * 0.5, v);
            }
          }, wrong.contains(v) ? null : () => _answer(v, correct),
              tint: wrong.contains(v) ? const Color(0xFFF3D3CB) : (wrong.contains(-1) && v == correct ? const Color(0xFFD7EEDC) : null),
              key: ValueKey('opt$v')),
      ])),
    ]);
  }
}
