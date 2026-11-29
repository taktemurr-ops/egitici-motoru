// Masal Yapıcı ekran görüntüleri (yalnız SHOTS=true ile; CI'da
// workflow_dispatch): seçim kartları, masal sayfaları, soru; tr/ar/ja,
// telefon ve tablet.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:egitici_motoru/egitici_motoru.dart';
import 'package:egitici_motoru/src/kid/read_aloud.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:studio_core/app/game_api.dart';
import 'package:studio_core/app/studio_ui.dart';
import 'package:studio_core/core/game_rules.dart';
import 'package:studio_core/core/level_plan.dart';

const _on = bool.fromEnvironment('SHOTS');

Future<void> _fonts() async {
  final root = Platform.environment['FLUTTER_ROOT'] ?? '';
  final dir = Directory('$root/bin/cache/artifacts/material_fonts');
  if (!dir.existsSync()) return;
  final files = dir.listSync().whereType<File>().toList();
  final roboto = FontLoader('Roboto');
  for (final f in files.where((f) => f.path.contains('Roboto') && f.path.endsWith('.ttf'))) {
    roboto.addFont(Future.value(f.readAsBytesSync().buffer.asByteData()));
  }
  await roboto.load();
  // Tuvale yazılan metinler (TextPainter, aile belirtilmemiş) test motorunun
  // varsayılan ailesini kullanır: onu da gerçek yazı tipiyle doldur.
  for (final fam in const ['FlutterTest', 'Ahem']) {
    final l = FontLoader(fam);
    for (final f in files.where((f) => f.path.contains('Roboto-Regular') || f.path.contains('Roboto-Bold'))) {
      l.addFont(Future.value(f.readAsBytesSync().buffer.asByteData()));
    }
    await l.load();
  }
  // Arapça (RTL) ve CJK görüntüleri için sistem Noto yazı tipleri (CI'da kurulur).
  const extra = {
    'NotoArabic': '/usr/share/fonts/truetype/noto/NotoSansArabic-Regular.ttf',
    'NotoCJK': '/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc',
  };
  for (final e in extra.entries) {
    final f = File(e.value);
    if (!f.existsSync()) continue;
    for (final fam in [e.key, 'FlutterTest', 'Roboto']) {
      final l = FontLoader(fam)..addFont(Future.value(f.readAsBytesSync().buffer.asByteData()));
      await l.load();
    }
  }
  final icons = FontLoader('MaterialIcons');
  for (final f in files.where((f) => f.path.contains('MaterialIcons'))) {
    icons.addFont(Future.value(f.readAsBytesSync().buffer.asByteData()));
  }
  await icons.load();
}

final _key = GlobalKey();

Future<void> _snap(WidgetTester t, String name) async {
  await t.runAsync(() async {
    final b = _key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final img = await b.toImage(pixelRatio: 1);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    File('build/shots/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(data!.buffer.asUint8List());
  });
}

void main() {
  if (!_on) return;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ReadAloud.enabled = false;
  });
  for (final (lang, dev, size, hero, place, thing) in const [
    ('tr', 'p', Size(393, 852), 0, 0, 0),
    ('tr', 't', Size(1280, 800), 1, 2, 3),
    ('ar', 'p', Size(393, 852), 2, 1, 1),
    ('ja', 'p', Size(393, 852), 4, 3, 2),
  ]) {
    testWidgets('shots masal $lang $dev', (t) async {
      await _fonts();
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      final rules = egiticiRulesFor('oyun-masal-yapici', 'masal-yapici');
      final gl = rules.build(LevelPlanner(gameId: rules.gameId, optionalMechanics: const []).spec(300));
      await t.pumpWidget(RepaintBoundary(
        key: _key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
              colorSchemeSeed: const Color(0xFFE07A5F),
              fontFamily: 'Roboto',
              fontFamilyFallback: const ['NotoArabic', 'NotoCJK'],
              extensions: [StudioLook.fromSeed(const Color(0xFFE07A5F))]),
          home: Scaffold(
            body: SafeArea(
              child: Directionality(
                textDirection: lang == 'ar' ? TextDirection.rtl : TextDirection.ltr,
                child: EgiticiStage(
                  rules: rules,
                  ctx: PlayContext(
                    spec: gl.spec,
                    generated: gl,
                    resume: const {},
                    pieceColors: const [Color(0xFF3E6FB0), Color(0xFFC8553D)],
                    background: const [Color(0xFF203040), Color(0xFF304050)],
                    colorBlind: false,
                    reducedMotion: true,
                    leftHanded: false,
                    lang: lang,
                    t: (k, [p = const {}]) => k,
                    finish: (_) {},
                    saveResume: (_) {},
                    requestHint: () async => true,
                    requestBooster: () async => true,
                    requestContinue: () async => false,
                    sfx: (_) {},
                  ),
                ),
              ),
            ),
          ),
        ),
      ));
      await t.pump(const Duration(milliseconds: 600));
      await _snap(t, 'masal_${lang}_${dev}_0kahraman');
      await t.tap(find.byKey(ValueKey('hero$hero')));
      await t.pump(const Duration(milliseconds: 500));
      await _snap(t, 'masal_${lang}_${dev}_1yer');
      await t.tap(find.byKey(ValueKey('place$place')));
      await t.pump(const Duration(milliseconds: 500));
      await _snap(t, 'masal_${lang}_${dev}_2esya');
      await t.tap(find.byKey(ValueKey('thing$thing')));
      for (var pg = 0; pg < 4; pg++) {
        await t.pump(const Duration(milliseconds: 1600));
        await _snap(t, 'masal_${lang}_${dev}_3sayfa$pg');
        await t.tap(find.byKey(const ValueKey('next')));
      }
      await t.pump(const Duration(milliseconds: 800));
      await _snap(t, 'masal_${lang}_${dev}_4soru');
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 3));
      t.view.reset();
    }, timeout: const Timeout(Duration(minutes: 5)));
  }
}
