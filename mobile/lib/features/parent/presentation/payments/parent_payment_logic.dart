import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';

/// Veli Ödemeler ÖM1+ÖM2+ÖM5 (2026-12-02): ekranın saf mantığı. Saat dışarıdan
/// verilir (`now`, yerel) ki testler tarihten bağımsız olsun.

/// Bir ödeme satırının ekrandaki durumu (hap + adım yolu + detay metni).
enum ParentPaymentKind {
  overdue,
  dueSoon,
  waiting,
  awaitingApproval,
  rejected,
  paid,
  cancelled,
}

/// Son gün ile bugün arasındaki takvim günü farkı (saat ve yaz saati etkisiz).
int daysUntilDue(DateTime dueLocal, DateTime nowLocal) {
  final due = DateTime.utc(dueLocal.year, dueLocal.month, dueLocal.day);
  final today = DateTime.utc(nowLocal.year, nowLocal.month, nowLocal.day);
  return due.difference(today).inDays;
}

ParentPaymentKind parentPaymentKind(ParentPaymentLine line, DateTime now) {
  if (line.status == 'Cancelled') return ParentPaymentKind.cancelled;
  if (line.status == 'Paid' || line.outstandingAmount <= 0) {
    return ParentPaymentKind.paid;
  }
  if (line.isAwaitingApproval) return ParentPaymentKind.awaitingApproval;
  if (line.declarationStatus == 'Rejected') return ParentPaymentKind.rejected;
  if (line.status == 'Overdue') return ParentPaymentKind.overdue;
  final due = line.dueDate;
  if (due == null) return ParentPaymentKind.waiting;
  final days = daysUntilDue(due, now);
  if (days < 0) return ParentPaymentKind.overdue;
  if (days <= 1) return ParentPaymentKind.dueSoon;
  return ParentPaymentKind.waiting;
}

/// Kaç gün gecikti (en az 1; sunucu Overdue deyip yerel gün henüz dönmediyse de).
int lateDays(ParentPaymentLine line, DateTime now) {
  final due = line.dueDate;
  if (due == null) return 1;
  final days = -daysUntilDue(due, now);
  return days < 1 ? 1 : days;
}

/// Ay başlığı altındaki satırlar. [month] o ayın 1'i; tarihsiz satırlarda `null`.
class ParentPaymentMonth {
  const ParentPaymentMonth({required this.month, required this.lines});

  final DateTime? month;
  final List<ParentPaymentLine> lines;
}

/// Son güne göre yeniden eskiye ay ay gruplar; son günü olmayanlar en sonda.
List<ParentPaymentMonth> groupPaymentsByMonth(List<ParentPaymentLine> lines) {
  final dated = lines.where((l) => l.dueDate != null).toList()
    ..sort((a, b) => b.dueDate!.compareTo(a.dueDate!));
  final months = <ParentPaymentMonth>[];
  for (final line in dated) {
    final key = DateTime(line.dueDate!.year, line.dueDate!.month);
    if (months.isEmpty || months.last.month != key) {
      months.add(ParentPaymentMonth(month: key, lines: <ParentPaymentLine>[]));
    }
    months.last.lines.add(line);
  }
  final undated = lines.where((l) => l.dueDate == null).toList();
  if (undated.isNotEmpty) {
    months.add(ParentPaymentMonth(month: null, lines: undated));
  }
  return months;
}

/// Lacivert "Ödenecek" kartının verisi (ÖM1).
class ParentPaymentOverview {
  const ParentPaymentOverview({
    required this.main,
    required this.others,
    required this.lateCount,
    required this.awaitingAmount,
  });

  /// Ana para birimi (TRY varsa TRY) özeti; hiç kayıt yoksa `null`.
  final PaymentSummary? main;

  /// Diğer para birimlerinden ödenecek kalanı olanlar.
  final List<PaymentSummary> others;

  /// Görünen satırlardaki gecikmiş (beyan beklemeyen) ödeme sayısı.
  final int lateCount;

  /// Ana para biriminde öğretmen onayı bekleyen kalan tutar (kuruş).
  final int awaitingAmount;

  bool get allPaid => main == null || main!.outstandingTotal <= 0;

  double get paidRatio {
    final m = main;
    if (m == null || m.expectedTotal <= 0) return 0;
    return (m.collectedTotal / m.expectedTotal).clamp(0.0, 1.0);
  }
}

/// Toplamlar sunucunun tüm kayıtları kapsayan `paymentSummaries`'inden gelir (satırlar
/// yalnız son 20 kayıttır); özet yoksa (eski sunucu) iptal dışı satırlardan hesaplanır.
ParentPaymentOverview parentPaymentOverview(
  ChildDashboard dashboard,
  DateTime now,
) {
  var summaries = dashboard.paymentSummaries;
  if (summaries.isEmpty) {
    summaries = _summariesFromLines(dashboard.paymentLines);
  }
  PaymentSummary? main;
  if (summaries.isNotEmpty) {
    main = summaries.firstWhere(
      (s) => s.currency == 'TRY',
      orElse: () => summaries.first,
    );
  }
  final others =
      summaries.where((s) => s != main && s.outstandingTotal > 0).toList()
        ..sort((a, b) => a.currency.compareTo(b.currency));
  var late = 0, awaiting = 0;
  for (final line in dashboard.paymentLines) {
    final kind = parentPaymentKind(line, now);
    if (kind == ParentPaymentKind.overdue) late++;
    if (kind == ParentPaymentKind.awaitingApproval &&
        line.currency == main?.currency) {
      awaiting += line.outstandingAmount;
    }
  }
  return ParentPaymentOverview(
    main: main,
    others: others,
    lateCount: late,
    awaitingAmount: awaiting,
  );
}

List<PaymentSummary> _summariesFromLines(List<ParentPaymentLine> lines) {
  final totals = <String, List<int>>{};
  for (final line in lines.where((l) => l.status != 'Cancelled')) {
    final t = totals.putIfAbsent(line.currency, () => <int>[0, 0, 0]);
    t[0] += line.expectedAmount;
    t[1] += line.collectedAmount;
    t[2] += line.outstandingAmount;
  }
  return <PaymentSummary>[
    for (final e in totals.entries)
      PaymentSummary(
        currency: e.key,
        expectedTotal: e.value[0],
        collectedTotal: e.value[1],
        outstandingTotal: e.value[2],
      ),
  ];
}

enum PaymentStepState { done, current, upcoming }

/// "Ödeme bekleniyor → Öğretmene bildirildi / Onaylanmadı → Öğretmen onayladı".
class ParentPaymentSteps {
  const ParentPaymentSteps({required this.states, required this.rejected});

  /// Her zaman 3 öğe.
  final List<PaymentStepState> states;

  /// İkinci adım "Onaylanmadı" olarak adlanır.
  final bool rejected;
}

/// İptal edilen ödemede yol yoktur (`null`).
ParentPaymentSteps? parentPaymentSteps(ParentPaymentKind kind) {
  const done = PaymentStepState.done;
  const current = PaymentStepState.current;
  const upcoming = PaymentStepState.upcoming;
  return switch (kind) {
    ParentPaymentKind.cancelled => null,
    ParentPaymentKind.paid => const ParentPaymentSteps(
      states: <PaymentStepState>[done, done, done],
      rejected: false,
    ),
    ParentPaymentKind.awaitingApproval => const ParentPaymentSteps(
      states: <PaymentStepState>[done, current, upcoming],
      rejected: false,
    ),
    ParentPaymentKind.rejected => const ParentPaymentSteps(
      states: <PaymentStepState>[done, current, upcoming],
      rejected: true,
    ),
    _ => const ParentPaymentSteps(
      states: <PaymentStepState>[current, upcoming, upcoming],
      rejected: false,
    ),
  };
}

/// "750 ₺", "1.000,50 ₺", "40 USD" — küsurat yalnız varsa yazılır.
String formatParentMoney(int minor, String currency) {
  final whole = (minor.abs() ~/ 100).toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );
  final cents = minor.abs() % 100;
  final number =
      '${minor < 0 ? '-' : ''}$whole${cents == 0 ? '' : ',${cents.toString().padLeft(2, '0')}'}';
  return currency == 'TRY' ? '$number ₺' : '$number $currency';
}
