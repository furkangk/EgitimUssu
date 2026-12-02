import 'package:egitim_ussu_mobile/features/study/domain/exam_catalog.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/test_entry/test_entry_logic.dart';
import 'package:flutter_test/flutter_test.dart';

String total(List<List<String>> rows, int? divisor) {
  var sum = 0.0;
  for (final r in rows) {
    sum += calcNet(r[0], r[1], r[2], divisor).net;
  }
  return formatNet(sum);
}

void main() {
  test('calcNet bölen 3: bölüm neti backend gibi 2 ondalığa yuvarlanır', () {
    expect(calcNet('20', '15', '1', 3).net, 14.67);
    expect(
      total([
        ['20', '15', '1'],
        ['20', '15', '1'],
        ['20', '15', '1'],
      ], 3),
      '44,01',
    );
  });

  final today = DateTime(2026, 11, 28);

  test('calcNet', () {
    final c = calcNet('20', '15', '3', 4);
    expect(c.b, 2);
    expect(c.net, 14.25);
    expect(formatNet(c.net), '14,25');
    expect(formatNet(calcNet('20', '14', '3', 3).net), '13');
    expect(calcNet('20', '16', '2', null).net, 16);
    expect(calcNet('10', '8', '5', 4).over, isTrue);
    expect(calcNet('10', '8', '5', 4).b, 0);
  });

  test('bolum toplamlari', () {
    expect(total([['40', '32', '5'], ['20', '14', '3'], ['40', '24', '6'], ['20', '11', '4']], 4), '76,5');
    expect(total([['20', '16', '2'], ['20', '12', '4'], ['10', '15', '3'], ['10', '8', '1'], ['10', '9', '0'], ['10', '7', '2']], 3), '63');
    expect(total([['30', '24', '3'], ['30', '18', '6'], ['27', '19', '4'], ['18', '12', '3'], ['9', '6', '2'], ['6', '4', '1']], 4), '78,25');
    expect(total([['20', '15', '3'], ['20', '12', '5'], ['20', '14', '2'], ['10', '8', '1']], null), '49');
  });

  test('formatNet, sanitize, parse, rule', () {
    expect(formatNet(-2), '−2');
    expect(formatNet(10.666), '10,67');
    expect(sanitizeCount('1a2b34'), '123');
    expect(parseCount(''), 0);
    expect(parseCount('x'), 0);
    expect(ruleText(4), '4 yanlış 1 doğruyu götürür');
    expect(ruleText(null), 'Yanlışlar neti düşürmez');
  });

  test('profil eslemeleri', () {
    expect(divisorForTargetExam('LGS'), 3);
    expect(divisorForTargetExam('School'), isNull);
    expect(divisorForTargetExam('yds'), isNull);
    expect(divisorForTargetExam('TYT'), 4);
    expect(divisorForTargetExam('None'), 4);
    expect(defaultExamCodeFor('AYT'), 'TYT');
    expect(defaultExamCodeFor('LGS'), 'LGS');
    expect(defaultExamCodeFor('YDS'), 'YDS');
    expect(defaultExamCodeFor('School'), kOtherExamCode);
    expect(kNoPenaltyDivisor, 2147483647);
    expect(entryKindFromType('Subject'), EntryKind.branch);
    expect(entryKindFromType('Branch'), EntryKind.branch);
    expect(entryKindFromType('General'), EntryKind.general);
    expect(entryKindFromType(null), EntryKind.topic);
    expect(entryKindFromType('foo'), EntryKind.topic);
  });

  test('singleStatus', () {
    final ok = calcNet('20', '15', '3', 4);
    expect(singleStatus(subject: null, calc: ok, date: today, today: today).message, 'Dersi seç.');
    expect(singleStatus(subject: null, calc: ok, date: today, today: today).ok, isFalse);
    final s = singleStatus(subject: 'Mat', calc: ok, date: today, today: today);
    expect(s.message, '20 soru · 15 doğru · 3 yanlış · 2 boş');
    expect(s.ok, isTrue);
    expect(singleStatus(subject: 'Mat', calc: calcNet('0', '0', '0', 4), date: today, today: today).message, 'Soru sayısını gir.');
    final o = singleStatus(subject: 'Mat', calc: calcNet('10', '8', '5', 4), date: today, today: today);
    expect(o.message, 'Doğru ve yanlış toplamı soru sayısını geçemez.');
    expect(o.isError, isTrue);
    final f = singleStatus(subject: 'Mat', calc: ok, date: DateTime(2026, 11, 29), today: today);
    expect(f.message, 'İleri bir tarih seçilemez.');
    expect(f.isError, isTrue);
  });

  test('generalStatus', () {
    EntryStatus g(List<EntrySection> s, {DateTime? date}) =>
        generalStatus(sections: s, divisor: 4, date: date ?? today, today: today);
    expect(g([]).message, 'Denemedeki en az bir dersi ekle.');
    expect(g([const EntrySection(name: 'Geometri')]).message, 'Geometri için soru sayısını gir.');
    final over = g([
      const EntrySection(name: 'A'),
      const EntrySection(name: 'B', q: '10', d: '8', y: '5'),
    ]);
    expect(over.message, 'B: doğru ve yanlış toplamı soru sayısını geçemez.');
    expect(over.isError, isTrue);
    expect(g([const EntrySection(name: 'A', q: '10')]).message, 'Bölüm sonuçlarını gir.');
    final tyt = [
      const EntrySection(name: 'Türkçe', q: '40', d: '32', y: '5'),
      const EntrySection(name: 'Sosyal', q: '20', d: '14', y: '3'),
      const EntrySection(name: 'Mat', q: '40', d: '24', y: '6'),
      const EntrySection(name: 'Fen', q: '20', d: '11', y: '4'),
    ];
    final ok = g(tyt);
    expect(ok.message, 'Toplam 120 soru · 76,5 net');
    expect(ok.ok, isTrue);
    expect(g(tyt, date: DateTime(2026, 12, 1)).message, 'İleri bir tarih seçilemez.');
    expect(tyt.first.copyWith(d: '1').d, '1');
  });

  test('takenOnUtcFor, trDayLabel', () {
    final now = DateTime(2026, 11, 28, 15, 40);
    expect(takenOnUtcFor(DateTime(2026, 11, 27), now), DateTime(2026, 11, 27, 12).toUtc());
    expect(takenOnUtcFor(DateTime(2026, 11, 28), now), now.toUtc());
    expect(trDayLabel(today, today), 'Bugün');
    expect(trDayLabel(DateTime(2026, 11, 27), today), 'Dün');
    expect(trDayLabel(DateTime(2026, 11, 3), today), '3 Kasım');
  });

  test('comparisonOf', () {
    final a = comparisonOf(14.25, 12.5)!;
    expect(a.text, '+1,75 net · önceki 12,5');
    expect(a.up, isTrue);
    final b = comparisonOf(13, 15)!;
    expect(b.text, '−2 net · önceki 15');
    expect(b.up, isFalse);
    expect(comparisonOf(13, null), isNull);
  });
}
