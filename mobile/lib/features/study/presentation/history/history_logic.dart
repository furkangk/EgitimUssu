import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';

/// Çalışma geçmişi (G3) saf hesapları: ay ızgarası, ısı seviyesi, gün
/// gruplaması ve test karşılaştırması. Tarih anahtarları yerel takvim günüdür
/// (`DateTime(y, m, d)`), seansın günü `startedAtUtc`'nin yerel tarihidir.

/// Takvim hücresinin renk kademesi.
enum HeatLevel { none, low, mid, high }

/// 0 → yok, 1–29 → az, 30–59 → orta, 60+ → çok.
HeatLevel heatLevelFor(int minutes) {
  if (minutes <= 0) return HeatLevel.none;
  if (minutes < 30) return HeatLevel.low;
  if (minutes < 60) return HeatLevel.mid;
  return HeatLevel.high;
}

/// Herhangi bir anın yerel takvim günü (UTC girdi önce yerele çevrilir).
DateTime dayOf(DateTime any) {
  final DateTime local = any.isUtc ? any.toLocal() : any;
  return DateTime(local.year, local.month, local.day);
}

/// Pazartesi başlangıçlı ay ızgarası; ayın ilk gününden önceki ve son
/// gününden sonraki hücreler `null`, uzunluk 7'nin katı.
List<DateTime?> monthCells(DateTime month) {
  final DateTime first = DateTime(month.year, month.month);
  // DateTime(y, m + 1, 0) = ayın son günü; gün sayısı yaz saatinden etkilenmez.
  final int days = DateTime(month.year, month.month + 1, 0).day;
  final int lead = first.weekday - DateTime.monday;
  final List<DateTime?> cells = <DateTime?>[
    for (int i = 0; i < lead; i++) null,
    for (int d = 1; d <= days; d++) DateTime(month.year, month.month, d),
  ];
  while (cells.length % 7 != 0) {
    cells.add(null);
  }
  return cells;
}

/// [cells] içinde [day]'i içeren 7'li satır; bulunamazsa ilk satır.
List<DateTime?> weekRowOf(List<DateTime?> cells, DateTime day) {
  final DateTime key = dayOf(day);
  final int index = cells.indexWhere((DateTime? d) => d == key);
  final int row = index < 0 ? 0 : index ~/ 7;
  return cells.sublist(row * 7, row * 7 + 7);
}

/// Gün → toplam çalışılan dakika.
Map<DateTime, int> minutesByDay(Iterable<StudySession> sessions) {
  final Map<DateTime, int> out = <DateTime, int>{};
  for (final StudySession s in sessions) {
    final DateTime key = dayOf(s.startedAtUtc);
    out[key] = (out[key] ?? 0) + s.effectiveMinutes;
  }
  return out;
}

/// [day] gününün kayıtları, en yeni başlangıç üstte.
List<StudySession> sessionsOn(Iterable<StudySession> sessions, DateTime day) {
  final DateTime key = dayOf(day);
  return sessions
      .where((StudySession s) => dayOf(s.startedAtUtc) == key)
      .toList()
    ..sort(
      (StudySession a, StudySession b) =>
          b.startedAtUtc.compareTo(a.startedAtUtc),
    );
}

String? _topicKey(String? topic) {
  final String t = (topic ?? '').trim();
  return t.isEmpty ? null : t;
}

/// Aynı ders, tür ve konudaki (boşluklar kırpılır, boş = konusuz) daha önce
/// çözülmüş sonuçların en yenisi; yoksa null ("İlk sonuç").
TestResult? previousComparable(List<TestResult> all, TestResult t) {
  TestResult? best;
  for (final TestResult p in all) {
    if (p.id == t.id) continue;
    if (p.subject != t.subject || p.testType != t.testType) continue;
    if (_topicKey(p.topic) != _topicKey(t.topic)) continue;
    if (!p.takenOnUtc.isBefore(t.takenOnUtc)) continue;
    if (best == null || p.takenOnUtc.isAfter(best.takenOnUtc)) best = p;
  }
  return best;
}

/// Ücretsiz üyelikte sunucu son 30 günü döndürür; ayın ilk günü bu
/// pencereden eskiyse ekranda bilgi notu gösterilir.
bool monthNeedsFreeNote(DateTime month, DateTime now) {
  final DateTime today = dayOf(now);
  final DateTime windowStart = DateTime(
    today.year,
    today.month,
    today.day - 30,
  );
  return DateTime(month.year, month.month).isBefore(windowStart);
}
