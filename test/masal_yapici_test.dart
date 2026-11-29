// Masal Yapıcı: 33 dilde şablon masal (her seçim birleşimi), çocuk akışı
// (kahraman → yer → eşya → dört sayfa → soru) telefon/tablet, tr/ar/ja.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:egitici_motoru/egitici_motoru.dart';
import 'package:egitici_motoru/src/data/masal_yapici_texts.dart';
import 'package:egitici_motoru/src/kid/read_aloud.dart';
import 'package:egitici_motoru/src/kinds/masal_yapici.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:studio_core/app/game_api.dart';
import 'package:studio_core/core/game_rules.dart';
import 'package:studio_core/core/level_plan.dart';
import 'package:studio_core/core/strings.dart';

PlayContext _ctx(GeneratedLevel gl, String lang, List<RoundResult> results) => PlayContext(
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
      finish: results.add,
      saveResume: (_) {},
      requestHint: () async => true,
      requestBooster: () async => true,
      requestContinue: () async => false,
      sfx: (_) {},
    );

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ReadAloud.enabled = false;
  });

  test('her metin 33 dilde dolu; her birleşim dört sayfalık masal', () {
    for (final e in kMasalYapiciTexts.entries) {
      expect(e.value.length, Strings.languages.length, reason: e.key);
      expect(e.value.every((s) => s.trim().isNotEmpty), isTrue, reason: e.key);
    }
    for (final lang in Strings.languages) {
      final seen = <String>{};
      for (var h = 0; h < kMyHeroes; h++) {
        for (var p = 0; p < kMyPlaces; p++) {
          for (var t = 0; t < kMyThings; t++) {
            final pages = composeTale(lang, h, p, t, (h + p + t) % 2);
            expect(pages.length, 4);
            for (final s in pages) {
              expect(s.trim(), isNotEmpty);
              expect(s.contains('{') || s.contains('null'), isFalse);
            }
            seen.add(pages.join('|'));
          }
        }
      }
      expect(seen.length, kMyHeroes * kMyPlaces * kMyThings, reason: '$lang: her seçim başka masal');
    }
  });

  test('bölümler kurulur; 4. basamaktan sonra iki soru', () {
    final rules = egiticiRulesFor('oyun-masal-yapici', 'masal-yapici');
    final planner = LevelPlanner(gameId: rules.gameId, optionalMechanics: const []);
    for (final n in const [1, 2, 3, 5, 10, 500, 50000]) {
      final gl = rules.build(planner.spec(n));
      expect(gl.validation.ok, isTrue);
      final p = (gl.puzzle as ELevel).puzzle as TaleMakerPuzzle;
      expect(p.questions, (gl.puzzle as ELevel).d >= 4 ? 2 : 1);
    }
  });

  for (final (lang, size, level) in const [('tr', Size(393, 852), 1), ('ar', Size(393, 852), 300), ('ja', Size(1280, 800), 300), ('en', Size(800, 1280), 2)]) {
    testWidgets('$lang ${size.width.toInt()}: seç, oku, soruyu bil', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final rules = egiticiRulesFor('oyun-masal-yapici', 'masal-yapici');
      final gl = rules.build(LevelPlanner(gameId: rules.gameId, optionalMechanics: const []).spec(level));
      final p = (gl.puzzle as ELevel).puzzle as TaleMakerPuzzle;
      final results = <RoundResult>[];
      await tester.pumpWidget(MaterialApp(
        home: Directionality(
          textDirection: lang == 'ar' ? TextDirection.rtl : TextDirection.ltr,
          child: Scaffold(body: SafeArea(child: EgiticiStage(ctx: _ctx(gl, lang, results), rules: rules))),
        ),
      ));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.byKey(const ValueKey('hero4')));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.byKey(const ValueKey('place3')));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.byKey(const ValueKey('thing1')));
      await tester.pump(const Duration(seconds: 1));
      // Dört sayfa: metin sayfada, sözcükler sırayla vurgulanır (ses kapalı).
      final pages = composeTale(lang, 4, 3, 1, p.moral);
      for (var pg = 0; pg < 4; pg++) {
        expect(find.text(pages[pg].split(' ').first), findsWidgets);
        await tester.pump(const Duration(seconds: 2));
        await tester.tap(find.byKey(const ValueKey('next')));
        await tester.pump(const Duration(milliseconds: 600));
      }
      expect(tester.takeException(), isNull);
      // Soru: yanlış bir kez, sonra doğru.
      final wrong = find.byKey(const ValueKey('opt0'));
      if (wrong.evaluate().isNotEmpty) {
        await tester.tap(wrong);
        await tester.pump(const Duration(milliseconds: 300));
      }
      await tester.tap(find.byKey(const ValueKey('opt1')));
      await tester.pump(const Duration(seconds: 1));
      if (p.questions == 2) {
        await tester.tap(find.byKey(const ValueKey('opt3')));
        await tester.pump(const Duration(seconds: 1));
      }
      for (var i = 0; i < 10 && results.isEmpty; i++) {
        await tester.pump(const Duration(seconds: 1));
        if (find.byIcon(Icons.check_rounded).evaluate().isNotEmpty) await tester.tap(find.byIcon(Icons.check_rounded).first);
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
    });
  }
}
