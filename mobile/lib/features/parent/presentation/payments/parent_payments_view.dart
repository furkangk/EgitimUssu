import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/core/theme/app_shadows.dart';
import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/payments/parent_payment_detail_sheet.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/payments/parent_payment_logic.dart';
import 'package:egitim_ussu_mobile/features/scheduling/presentation/scheduling_format.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/state_views.dart';
import 'package:flutter/material.dart';

/// Veli Ödemeler ÖM1+ÖM2+ÖM5 (2026-12-02): lacivert "Ödenecek" kartı + ay ay döküm.
/// Satıra dokununca alttan detay açılır ([showParentPaymentDetail]). Çocuk seçici
/// sayfanın ortak `ChildAvatarSelector`'ıdır; bu görünümün parçası değildir.
class ParentPaymentsView extends StatelessWidget {
  const ParentPaymentsView({
    super.key,
    required this.dashboard,
    this.childName,
    this.now,
  });

  final ChildDashboard dashboard;
  final String? childName;

  /// Testler için sabit saat; verilmezse şimdiki yerel saat.
  final DateTime? now;

  /// Sunucu panelde en çok bu kadar satır gönderir.
  static const int serverLineLimit = 20;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final clock = now ?? DateTime.now();
    final overview = parentPaymentOverview(dashboard, clock);
    final lines = dashboard.paymentLines;
    final name = childName?.trim();
    if (overview.main == null && lines.isEmpty) {
      return EmptyStateView(
        title: name == null || name.isEmpty
            ? l.p22pay_emptyTitleNoName
            : l.p22pay_emptyTitle(name),
        subtitle: l.p22pay_emptyBody,
      );
    }
    final months = groupPaymentsByMonth(lines);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (overview.main != null) _OverviewCard(overview: overview),
        for (final month in months) ...<Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 20, 2, 8),
            child: Semantics(
              header: true,
              child: Text(
                month.month == null
                    ? l.p22pay_noDate
                    : SchedulingFormat.monthYear(month.month!),
                style: const TextStyle(
                  fontSize: 13,
                  height: 18 / 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textBody,
                ),
              ),
            ),
          ),
          for (final line in month.lines) ...<Widget>[
            _PaymentRow(
              line: line,
              now: clock,
              onTap: () => showParentPaymentDetail(
                context,
                line: line,
                childName: childName,
                now: now,
              ),
            ),
            const SizedBox(height: 8),
          ],
        ],
        if (lines.length >= serverLineLimit)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              l.p22pay_latestNote,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12.5,
                height: 17 / 12.5,
                color: AppColors.textSecondary,
              ),
            ),
          ),
      ],
    );
  }
}

class _OverviewCard extends StatelessWidget {
  const _OverviewCard({required this.overview});

  final ParentPaymentOverview overview;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final main = overview.main!;
    String money(int minor) => formatParentMoney(minor, main.currency);
    final paid = money(main.collectedTotal), total = money(main.expectedTotal);
    final chips = <Widget>[
      if (overview.lateCount > 0)
        _Chip(
          text: l.p22pay_lateCount(overview.lateCount),
          background: AppColors.amber,
          foreground: AppColors.amberInk,
          weight: FontWeight.w700,
        ),
      if (overview.awaitingAmount > 0)
        _Chip(
          text: l.p22pay_awaitingAmount(money(overview.awaitingAmount)),
          background: AppColors.headerPill,
          foreground: AppColors.headerPillText,
          weight: FontWeight.w600,
        ),
    ];
    return Semantics(
      container: true,
      label: l.p22pay_summaryLabel,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(20),
          boxShadow: AppShadows.soft,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              l.p22pay_due,
              style: const TextStyle(
                fontSize: 13,
                height: 18 / 13,
                fontWeight: FontWeight.w600,
                color: AppColors.headerPillText,
              ),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                overview.allPaid
                    ? l.p22pay_allPaid
                    : money(main.outstandingTotal),
                style: const TextStyle(
                  fontSize: 34,
                  height: 40 / 34,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                  color: AppColors.surface,
                ),
              ),
            ),
            if (chips.isNotEmpty) ...<Widget>[
              const SizedBox(height: 12),
              Wrap(spacing: 6, runSpacing: 6, children: chips),
            ],
            const SizedBox(height: 12),
            Semantics(
              label: l.p22pay_barLabel(paid, total),
              excludeSemantics: true,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: overview.paidRatio,
                  minHeight: 8,
                  backgroundColor: AppColors.headerPill,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppColors.surface,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              overview.allPaid
                  ? l.p22pay_totalPaid(paid)
                  : l.p22pay_paidOfTotal(paid, total),
              style: const TextStyle(
                fontSize: 12.5,
                height: 17 / 12.5,
                fontWeight: FontWeight.w500,
                color: AppColors.headerPillText,
              ),
            ),
            if (overview.others.isNotEmpty) ...<Widget>[
              const SizedBox(height: 10),
              const Divider(
                height: 1,
                thickness: 1,
                color: AppColors.headerPill,
              ),
              const SizedBox(height: 10),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: <Widget>[
                  Text(
                    l.p22pay_alsoDue,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.headerPillText,
                    ),
                  ),
                  Text(
                    overview.others
                        .map(
                          (s) =>
                              formatParentMoney(s.outstandingTotal, s.currency),
                        )
                        .join(' · '),
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.surface,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.text,
    required this.background,
    required this.foreground,
    required this.weight,
  });

  final String text;
  final Color background, foreground;
  final FontWeight weight;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 26),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      text,
      style: TextStyle(fontSize: 12, fontWeight: weight, color: foreground),
    ),
  );
}

/// Durum hapının yazısı ve renkleri.
({String label, Color background, Color foreground}) paymentPill(
  AppLocalizations l,
  ParentPaymentKind kind,
) => switch (kind) {
  ParentPaymentKind.overdue => (
    label: l.p22pay_pillOverdue,
    background: AppColors.errorSurfaceStrong,
    foreground: AppColors.errorText,
  ),
  ParentPaymentKind.dueSoon => (
    label: l.p22pay_pillDueSoon,
    background: AppColors.warningSurfaceStrong,
    foreground: AppColors.warningText,
  ),
  ParentPaymentKind.waiting => (
    label: l.p22pay_pillWaiting,
    background: AppColors.divider,
    foreground: AppColors.textBody,
  ),
  ParentPaymentKind.awaitingApproval => (
    label: l.p22pay_pillAwaiting,
    background: AppColors.primaryLight,
    foreground: AppColors.headerPill,
  ),
  ParentPaymentKind.rejected => (
    label: l.p22pay_pillRejected,
    background: AppColors.errorSurfaceStrong,
    foreground: AppColors.errorText,
  ),
  ParentPaymentKind.paid => (
    label: l.p22pay_pillPaid,
    background: AppColors.successSurface,
    foreground: AppColors.successText,
  ),
  ParentPaymentKind.cancelled => (
    label: l.p22pay_pillCancelled,
    background: AppColors.divider,
    foreground: AppColors.textBody,
  ),
};

/// "bugün" / "dün" / "28 Kas" — beyanın ne zaman verildiği.
String declaredWhen(AppLocalizations l, DateTime declaredOn, DateTime now) =>
    switch (daysUntilDue(declaredOn, now)) {
      0 => l.p22pay_today,
      -1 => l.p22pay_yesterday,
      _ => SchedulingFormat.dayChip(declaredOn),
    };

/// Satırın hap yanındaki kısa açıklaması ("1.000 ₺ ödendi · 2 gün geçti").
String paymentRowSubtitle(
  AppLocalizations l,
  ParentPaymentLine line,
  ParentPaymentKind kind,
  DateTime now,
) {
  final part = line.collectedAmount > 0
      ? l.p22pay_paidPart(
          formatParentMoney(line.collectedAmount, line.currency),
        )
      : null;
  String withPart(String text) => part == null ? text : '$part · $text';
  final due = line.dueDate;
  final days = due == null ? null : daysUntilDue(due, now);
  return switch (kind) {
    ParentPaymentKind.overdue => withPart(
      l.p22pay_daysLate(lateDays(line, now)),
    ),
    ParentPaymentKind.dueSoon => withPart(
      days == 0 ? l.p22pay_dueToday : l.p22pay_dueTomorrow,
    ),
    ParentPaymentKind.waiting =>
      days == null ? (part ?? '') : withPart(l.p22pay_daysLeft(days)),
    ParentPaymentKind.awaitingApproval =>
      line.declaredOn == null
          ? l.p22pay_declaredNoDate
          : l.p22pay_declaredOn(declaredWhen(l, line.declaredOn!, now)),
    ParentPaymentKind.rejected => l.p22pay_canRedeclare,
    ParentPaymentKind.paid || ParentPaymentKind.cancelled => '',
  };
}

/// Satırda gösterilen tutar: ödenmiş/iptal kayıtta tam tutar, açıkta kalan.
int paymentShownAmount(ParentPaymentLine line, ParentPaymentKind kind) =>
    kind == ParentPaymentKind.paid || kind == ParentPaymentKind.cancelled
    ? line.expectedAmount
    : line.outstandingAmount;

class _PaymentRow extends StatelessWidget {
  const _PaymentRow({
    required this.line,
    required this.now,
    required this.onTap,
  });

  final ParentPaymentLine line;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final kind = parentPaymentKind(line, now);
    final pill = paymentPill(l, kind);
    final subtitle = paymentRowSubtitle(l, line, kind, now);
    final amount = formatParentMoney(
      paymentShownAmount(line, kind),
      line.currency,
    );
    final red =
        kind == ParentPaymentKind.overdue || kind == ParentPaymentKind.rejected;
    final closed =
        kind == ParentPaymentKind.paid || kind == ParentPaymentKind.cancelled;
    final tileBg = red
        ? AppColors.errorSurfaceStrong
        : closed
        ? AppColors.divider
        : AppColors.primaryLight;
    final tileFg = red
        ? AppColors.errorText
        : closed
        ? AppColors.textBody
        : AppColors.primary;
    final due = line.dueDate;
    final status = subtitle.isEmpty ? pill.label : '${pill.label}, $subtitle';
    final label = due == null
        ? '${line.description}, $status, $amount'
        : l.p22pay_rowLabel(
            line.description,
            SchedulingFormat.dayHeader(due),
            status,
            amount,
          );

    return Semantics(
      button: true,
      label: label,
      // excludeSemantics InkWell'in dokunma eylemini de düşürür; burada yeniden verilir.
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          splashColor: AppColors.primaryLight,
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.navBorder),
              boxShadow: AppShadows.soft,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 72),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 10, 12, 10),
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 48,
                      // Büyük yazıda karo uzar (sabit yükseklik taşar).
                      constraints: const BoxConstraints(minHeight: 52),
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      decoration: BoxDecoration(
                        color: tileBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Text(
                            due == null ? '–' : '${due.day}',
                            style: TextStyle(
                              fontSize: 19,
                              height: 22 / 19,
                              fontWeight: FontWeight.w800,
                              color: tileFg,
                            ),
                          ),
                          if (due != null)
                            Text(
                              SchedulingFormat.dayChip(due).split(' ').last,
                              style: TextStyle(
                                fontSize: 11,
                                height: 14 / 11,
                                fontWeight: FontWeight.w700,
                                color: tileFg,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            line.description,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              height: 20 / 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: <Widget>[
                              PaymentStatusPill(
                                label: pill.label,
                                background: pill.background,
                                foreground: pill.foreground,
                              ),
                              if (subtitle.isNotEmpty)
                                Text(
                                  subtitle,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    height: 17 / 12.5,
                                    color: AppColors.textBody,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      amount,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: kind == ParentPaymentKind.cancelled
                            ? AppColors.navInactive
                            : AppColors.textPrimary,
                        decoration: kind == ParentPaymentKind.cancelled
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: AppColors.textMuted,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Satır ve detaydaki durum hapı (22 px, 11.5/700; büyük yazıda büyür).
class PaymentStatusPill extends StatelessWidget {
  const PaymentStatusPill({
    super.key,
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background, foreground;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 22),
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      label,
      style: TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w700,
        color: foreground,
      ),
    ),
  );
}
