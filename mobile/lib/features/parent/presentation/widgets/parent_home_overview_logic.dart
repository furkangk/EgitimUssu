import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';

/// Veli ana sayfası (VA2) ödeme kartının özeti: açık satır sayıları ve
/// "Ödedim" satırına çıkacak en acil kayıt.
class ParentPaymentDigest {
  const ParentPaymentDigest({
    required this.overdueCount,
    required this.pendingCount,
    required this.awaitingCount,
    this.actionLine,
    this.actionOverdue = false,
    this.actionOverdueDays,
  });

  final int overdueCount, pendingCount, awaitingCount;
  final ParentPaymentLine? actionLine;
  final bool actionOverdue;

  /// Gecikme günü (yerel takvim, en az 1); son gün bilinmiyorsa `null`.
  final int? actionOverdueDays;

  bool get hasOpen => overdueCount + pendingCount + awaitingCount > 0;
}

DateTime _day(DateTime d) => DateTime.utc(d.year, d.month, d.day);

bool _isOpen(ParentPaymentLine l) =>
    l.status != 'Cancelled' && l.status != 'Paid' && l.outstandingAmount > 0;

bool _isOverdue(ParentPaymentLine l, DateTime today) =>
    l.status == 'Overdue' ||
    (l.dueDate != null && _day(l.dueDate!).isBefore(_day(today)));

int _byDue(ParentPaymentLine a, ParentPaymentLine b) {
  final x = a.dueDate, y = b.dueDate;
  if (x == null && y == null) return 0;
  if (x == null) return 1;
  if (y == null) return -1;
  return x.compareTo(y);
}

/// [today] yerel saattir; gecikme "son gün yerel bugünden önce" ya da sunucu
/// durumunun `Overdue` olmasıdır. Onay bekleyen beyanlı satır ayrı sayılır ve
/// "Ödedim" satırına çıkmaz.
ParentPaymentDigest digestPayments(
  List<ParentPaymentLine> lines,
  DateTime today,
) {
  final open = lines.where(_isOpen).toList();
  final awaiting = open.where((l) => l.isAwaitingApproval).toList();
  final active = open.where((l) => !l.isAwaitingApproval).toList();
  final overdue = active.where((l) => _isOverdue(l, today)).toList()
    ..sort(_byDue);
  final pending = active.where((l) => !_isOverdue(l, today)).toList()
    ..sort(_byDue);
  final declarable = [
    ...overdue,
    ...pending,
  ].where((l) => l.canDeclare).toList();
  final action = declarable.isEmpty ? null : declarable.first;
  final actionOverdue = action != null && overdue.contains(action);
  int? days;
  if (actionOverdue && action.dueDate != null) {
    final diff = _day(today).difference(_day(action.dueDate!)).inDays;
    days = diff < 1 ? 1 : diff;
  }
  return ParentPaymentDigest(
    overdueCount: overdue.length,
    pendingCount: pending.length,
    awaitingCount: awaiting.length,
    actionLine: action,
    actionOverdue: actionOverdue,
    actionOverdueDays: days,
  );
}

class SubjectSlice {
  const SubjectSlice(this.label, this.minutes);
  final String label;
  final int minutes;
}

/// Derslere göre dakika çubuğu: büyükten küçüğe, en çok 4 dilim. 4'ten fazla
/// ders varsa ilk 3 + [otherLabel] (kalanların toplamı).
List<SubjectSlice> subjectSlices(
  List<ChildSubjectMinutes> subjects, {
  required String otherLabel,
}) {
  final sorted = subjects.where((s) => s.minutes > 0).toList()
    ..sort((a, b) => b.minutes.compareTo(a.minutes));
  if (sorted.length <= 4) {
    return [for (final s in sorted) SubjectSlice(s.subject, s.minutes)];
  }
  final rest = sorted.skip(3).fold<int>(0, (a, s) => a + s.minutes);
  return [
    for (final s in sorted.take(3)) SubjectSlice(s.subject, s.minutes),
    SubjectSlice(otherLabel, rest),
  ];
}

/// Son denemenin net farkı; yalnız aynı başlıklı daha önceki bir deneme varsa.
/// Farklı türdeki denemeler (ör. TYT ile LGS) karşılaştırılmaz.
double? latestTestDelta(List<ChildTestItem> items) {
  if (items.isEmpty) return null;
  final sorted = [...items]
    ..sort((a, b) => b.takenOnUtc.compareTo(a.takenOnUtc));
  final latest = sorted.first;
  final key = latest.title.trim().toLowerCase();
  for (final t in sorted.skip(1)) {
    if (t.title.trim().toLowerCase() == key) return latest.net - t.net;
  }
  return null;
}
