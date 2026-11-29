// Harf İzleme çizgi sırası verisinin kapsamı ve kuralları (EK6 madde 23).
// Kaynaklar: Kore yazı öğretimindeki standart çizgi sayıları (ㄱ1 ㄴ1 ㄷ2 ㄹ3
// ㅁ3 ㅂ4 ㅅ2 ㅇ1 ㅈ2 ㅊ3 ㅋ2 ㅌ3 ㅍ4 ㅎ3; ㅏ2 ㅑ3 ㅓ2 ㅕ3 ㅗ2 ㅛ3 ㅜ2 ㅠ3 ㅡ1
// ㅣ1), Devanagari'de üst çizginin (shirorekha) en son çekilmesi, Arap
// yazısında gövdenin sağdan sola yazılıp noktaların sonra konması.
import 'package:egitici_motoru/src/data/alpha.dart';
import 'package:egitici_motoru/src/kinds/ek4.dart' show kScripts;
import 'package:egitici_motoru/src/kinds/strokes.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Latin dillerinin bütün harfleri (aksanlılar dahil) ve Kiril, Yunan, Arap, Fars, Devanagari, Hangul alfabeleri verili', () {
    const langs = ['tr', 'en', 'de', 'es', 'fr', 'pl', 'cs', 'ro', 'hu', 'it', 'pt', 'nl', 'sv', 'da', 'nb', 'fi', 'id', 'ms', 'vi', 'fil', 'ru', 'uk', 'el', 'ar', 'fa', 'hi', 'ko'];
    final missing = <String>[];
    for (final l in langs) {
      for (final m in [kAlphaUpper[l], kAlphaLower[l]]) {
        for (final g in m ?? const <String>[]) {
          if (g.runes.length == 1 && !kStrokeSpec.containsKey(g)) missing.add('$l:$g');
        }
      }
    }
    expect(missing, isEmpty);
    // Urdu, İbranice, Tay, Japonca (Hiragana) alfabeleri de tam.
    for (final l in ['ur', 'he', 'th', 'ja', 'bn']) {
      for (final g in kAlphaUpper[l]!) {
        expect(kStrokeSpec.containsKey(g), isTrue, reason: '$l $g');
      }
    }
    // Dünya Alfabeleri: Arap, Devanagari, Hangul, Kiril, Yunan yazıları.
    for (final (name, letters) in kScripts) {
      if (!['daArabic', 'daDevanagari', 'daHangul', 'daCyrillic', 'daGreek', 'daHebrew', 'daKana'].contains(name)) continue;
      for (final (g, _) in letters) {
        expect(kStrokeSpec.containsKey(g), isTrue, reason: '$name $g');
      }
    }
  });

  test('Latin-1 ve Genişletilmiş Latin A aksanlıları ile ß Æ Œ Ø Ł Đ Ħ Ơ Ư', () {
    const all = 'ÀÁÂÃÄÅÆÇÈÉÊËÌÍÎÏÑÒÓÔÕÖØÙÚÛÜÝàáâãäåæçèéêëìíîïñòóôõöøùúûüýÿß'
        'ĀāĂăĄąĆćĈĉĊċČčĎďĐđĒēĔĕĖėĘęĚěĜĝĞğĠġĢģĤĥĦħĨĩĪīĬĭĮįİıĴĵĶķĹĺĻļĽľŁłŃńŅņŇňŌōŎŏŐőŒœŔŕŖŗŘřŚśŜŝŞşŠšŢţŤťŦŧŨũŪūŬŭŮůŰűŲųŴŵŶŷŸŹźŻżŽžƠơƯư';
    for (final g in all.split('')) {
      expect(kStrokeSpec.containsKey(g), isTrue, reason: g);
    }
    // Üst işaret son çizgidir ve harfin üst bölgesindedir.
    for (final g in 'ÁÂÄăğĞÉêÖü'.split('')) {
      final s = strokesFor(g)!;
      expect(s.last.every((p) => p.dy <= 2.4 + 1e-9), isTrue, reason: g);
    }
    // Alt işaret (çengel, kuyruk, virgül) son çizgidir ve alttadır.
    for (final g in 'ÇşĄęȚķ'.split('')) {
      final s = strokesFor(g)!;
      expect(s.last.every((p) => p.dy >= 7.4 - 1e-9), isTrue, reason: g);
    }
  });

  test('Hangul: standart çizgi sayıları', () {
    const counts = {
      'ㄱ': 1, 'ㄴ': 1, 'ㄷ': 2, 'ㄹ': 3, 'ㅁ': 3, 'ㅂ': 4, 'ㅅ': 2, 'ㅇ': 1, 'ㅈ': 2, 'ㅊ': 3, 'ㅋ': 2, 'ㅌ': 3, 'ㅍ': 4, 'ㅎ': 3,
      'ㅏ': 2, 'ㅑ': 3, 'ㅓ': 2, 'ㅕ': 3, 'ㅗ': 2, 'ㅛ': 3, 'ㅜ': 2, 'ㅠ': 3, 'ㅡ': 1, 'ㅣ': 1,
    };
    counts.forEach((g, n) => expect(strokesFor(g)!.length, n, reason: g));
    // Yukarıdan aşağı, soldan sağa: ilk çizgi üst ya da sol kenardan başlar.
    for (final g in counts.keys) {
      final p = strokesFor(g)!.first.first;
      expect(p.dx < 5.5 || p.dy < 1, isTrue, reason: g);
    }
  });

  test('Devanagari ve Bengalce: üst çizgi en son ve soldan sağa yatay', () {
    for (final g in [...kAlphaUpper['hi']!, ...kAlphaUpper['bn']!]) {
      final s = strokesFor(g)!;
      final hl = s.last;
      expect((hl.first.dy - hl.last.dy).abs() < 0.01 || 'ईऐओऔঈঐঔ'.contains(g), isTrue, reason: g);
      final heads = s.where((st) => st.length == 2 && st.first.dx == 0 && st.last.dx == 10 && (st.first.dy - st.last.dy).abs() < 0.01).toList();
      expect(heads, isNotEmpty, reason: '$g: üst çizgi');
      expect(s.indexOf(heads.first), greaterThanOrEqualTo(s.length - 3), reason: '$g: üst çizgi sonlarda');
    }
  });

  test('Arap: harflerin çoğu sağdan başlar (ج ح خ, د, م gibi soldan başlayanlar dışında); noktalar gövdeden sonra', () {
    var right = 0, total = 0;
    for (final g in kAlphaUpper['ar']!) {
      if (g == 'ا') continue;
      final s = strokesFor(g)!;
      total++;
      if (s.first.first.dx >= 5) right++;
      // Gövde ilk çizgidir; noktalar (kısa çizgiler) ondan sonra gelir.
      expect(pathLength(s.first), greaterThan(3), reason: g);
      final dots = [for (var i = 0; i < s.length; i++) if (pathLength(s[i]) < 1.2) i];
      expect(dots.every((i) => i > 0), isTrue, reason: g);
    }
    expect(right / total, greaterThan(0.7));
  });

  test('Hiragana: standart çizgi sayıları (Japon okul yazımı)', () {
    const counts = 'あ3い2う2え2お3か3き4く1け3こ2さ3し1す2せ3そ1た4ち2つ1て1と2な4に3ぬ2ね2の1は3ひ1ふ4へ1ほ4ま3み2む3め2も3や3ゆ2よ2ら2り2る1れ2ろ1わ2を3ん1';
    for (var i = 0; i < counts.length; i += 2) {
      final g = counts[i], n = int.parse(counts[i + 1]);
      expect(strokesFor(g)!.length, n, reason: g);
    }
  });
}
