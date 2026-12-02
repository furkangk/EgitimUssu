import 'dart:math' as math;

import '../../domain/exam_catalog.dart';

enum EntryKind { topic, branch, general }

EntryKind entryKindFromType(String? type) {
  switch (type) {
    case 'Branch':
    case 'Subject':
      return EntryKind.branch;
    case 'General':
      return EntryKind.general;
    default:
      return EntryKind.topic;
  }
}

/// Backend'in "yanlış götürmez" için sakladığı değer (int.MaxValue).
const int kNoPenaltyDivisor = 2147483647;

/// LGS→3, School|YDS→null (götürmez), diğerleri→4.
int? divisorForTargetExam(String targetExam) {
  switch (targetExam.toLowerCase()) {
    case 'lgs':
      return 3;
    case 'school':
    case 'yds':
      return null;
    default:
      return 4;
  }
}

String defaultExamCodeFor(String targetExam) {
  switch (targetExam.toLowerCase()) {
    case 'lgs':
      return 'LGS';
    case 'tyt':
    case 'ayt':
      return 'TYT';
    case 'yds':
      return 'YDS';
    default:
      return kOtherExamCode;
  }
}

String sanitizeCount(String raw) {
  final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
  return digits.length > 3 ? digits.substring(0, 3) : digits;
}

int parseCount(String raw) => int.tryParse(raw) ?? 0;

class NetCalc {
  const NetCalc({
    required this.q,
    required this.d,
    required this.y,
    required this.b,
    required this.over,
    required this.net,
  });
  final int q, d, y, b;
  final bool over;
  final double net;
}

NetCalc calcNet(String q, String d, String y, int? divisor) {
  final qi = parseCount(q), di = parseCount(d), yi = parseCount(y);
  return NetCalc(
    q: qi,
    d: di,
    y: yi,
    b: math.max(0, qi - di - yi),
    over: di + yi > qi,
    net: divisor == null ? di.toDouble() : _round2(di - yi / divisor),
  );
}

/// Backend ile aynı: 2 ondalığa, sıfırdan uzağa yarım yukarı (AwayFromZero).
double _round2(double v) {
  final double r = (v.abs() * 100).round() / 100;
  return v < 0 ? -r : r;
}

String ruleText(int? divisor) => divisor == null
    ? 'Yanlışlar neti düşürmez'
    : '$divisor yanlış 1 doğruyu götürür';

/// En çok 2 ondalık, Türkçe virgül, sondaki sıfırlar atılır, eksi U+2212.
String formatNet(double value) {
  var s = value.abs().toStringAsFixed(2);
  if (s.contains('.')) {
    s = s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
  }
  if (s == '0') return '0';
  return '${value < 0 ? '−' : ''}${s.replaceFirst('.', ',')}';
}

class EntrySection {
  const EntrySection({
    required this.name,
    this.q = '',
    this.d = '',
    this.y = '',
  });
  final String name, q, d, y;

  EntrySection copyWith({String? q, String? d, String? y}) =>
      EntrySection(name: name, q: q ?? this.q, d: d ?? this.d, y: y ?? this.y);
}

class EntryStatus {
  const EntryStatus(this.message, {required this.ok, this.isError = false});
  final String message;
  final bool ok;
  final bool isError;
}

DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

bool _isFuture(DateTime date, DateTime today) =>
    _dayOnly(date).isAfter(_dayOnly(today));

const _futureMsg = 'İleri bir tarih seçilemez.';

EntryStatus singleStatus({
  required String? subject,
  required NetCalc calc,
  required DateTime date,
  required DateTime today,
}) {
  if (subject == null || subject.isEmpty) {
    return const EntryStatus('Dersi seç.', ok: false);
  }
  if (calc.q == 0) return const EntryStatus('Soru sayısını gir.', ok: false);
  if (calc.over) {
    return const EntryStatus(
      'Doğru ve yanlış toplamı soru sayısını geçemez.',
      ok: false,
      isError: true,
    );
  }
  if (_isFuture(date, today)) {
    return const EntryStatus(_futureMsg, ok: false, isError: true);
  }
  return EntryStatus(
    '${calc.q} soru · ${calc.d} doğru · ${calc.y} yanlış · ${calc.b} boş',
    ok: true,
  );
}

EntryStatus generalStatus({
  required List<EntrySection> sections,
  required int? divisor,
  required DateTime date,
  required DateTime today,
}) {
  if (sections.isEmpty) {
    return const EntryStatus('Denemedeki en az bir dersi ekle.', ok: false);
  }
  final calcs = [for (final s in sections) calcNet(s.q, s.d, s.y, divisor)];
  for (var i = 0; i < sections.length; i++) {
    if (calcs[i].over) {
      return EntryStatus(
        '${sections[i].name}: doğru ve yanlış toplamı soru sayısını geçemez.',
        ok: false,
        isError: true,
      );
    }
  }
  for (var i = 0; i < sections.length; i++) {
    if (calcs[i].q == 0) {
      return EntryStatus(
        '${sections[i].name} için soru sayısını gir.',
        ok: false,
      );
    }
  }
  if (calcs.every((c) => c.d == 0 && c.y == 0)) {
    return const EntryStatus('Bölüm sonuçlarını gir.', ok: false);
  }
  if (_isFuture(date, today)) {
    return const EntryStatus(_futureMsg, ok: false, isError: true);
  }
  final totalQ = calcs.fold<int>(0, (s, c) => s + c.q);
  final totalNet = calcs.fold<double>(0, (s, c) => s + c.net);
  return EntryStatus(
    'Toplam $totalQ soru · ${formatNet(totalNet)} net',
    ok: true,
  );
}

/// Aynı gün → şimdi; değilse seçilen günün yerel 12:00'si. UTC döner.
DateTime takenOnUtcFor(DateTime pickedDay, DateTime now) {
  if (_dayOnly(pickedDay) == _dayOnly(now)) return now.toUtc();
  return DateTime(pickedDay.year, pickedDay.month, pickedDay.day, 12).toUtc();
}

const _months = [
  'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
  'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık',
];

String trDayLabel(DateTime day, DateTime today) {
  final d = _dayOnly(day), t = _dayOnly(today);
  if (d == t) return 'Bugün';
  if (d == DateTime(t.year, t.month, t.day - 1)) return 'Dün';
  return '${d.day} ${_months[d.month - 1]}';
}

({String text, bool up})? comparisonOf(double net, double? previous) {
  if (previous == null) return null;
  final diff = net - previous;
  final up = diff >= 0;
  return (
    text: '${up ? '+' : '−'}${formatNet(diff.abs())} net · önceki ${formatNet(previous)}',
    up: up,
  );
}
