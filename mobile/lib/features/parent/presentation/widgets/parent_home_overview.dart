import 'package:egitim_ussu_mobile/core/money/money.dart';
import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/core/theme/app_shadows.dart';
import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/payments/parent_payment_detail_sheet.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/widgets/child_avatar.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/widgets/parent_home_overview_logic.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Veli ana sayfası gövdesi (VA2, 2026-12-02): çocuk kartı → yaklaşan dersler →
/// ödemeler → öğretmen notu. Çocuk seçici (S1 avatar şeridi) üstte, çağıranda.
class ParentHomeOverview extends StatelessWidget {
  const ParentHomeOverview({
    super.key,
    required this.dashboard,
    required this.childName,
    required this.colorIndex,
    required this.onDetail,
    required this.onLessons,
    required this.onPayments,
    this.now,
  });

  final ChildDashboard dashboard;
  final String childName;
  final int colorIndex;
  final VoidCallback onDetail, onLessons, onPayments;

  /// Testler için sabit "şimdi" (yerel saat); verilmezse [DateTime.now].
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final today = now ?? DateTime.now();
    final note = dashboard.teacherNotes.isEmpty
        ? null
        : dashboard.teacherNotes.first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _ChildCard(
          dashboard: dashboard,
          name: childName,
          colorIndex: colorIndex,
          today: today,
          onDetail: onDetail,
        ),
        const SizedBox(height: 16),
        _UpcomingLessons(
          lessons: dashboard.upcomingLessons,
          today: today,
          onAll: onLessons,
        ),
        const SizedBox(height: 16),
        _PaymentsCard(
          dashboard: dashboard,
          childName: childName,
          today: today,
          onAll: onPayments,
        ),
        if (note != null) ...<Widget>[
          const SizedBox(height: 12),
          _TeacherNoteCard(note: note),
        ],
      ],
    );
  }
}

String _locale(BuildContext context) =>
    Localizations.localeOf(context).toString();

String _duration(AppLocalizations l, int minutes) {
  final h = minutes ~/ 60, m = minutes % 60;
  return h > 0 ? l.parentHome_hoursMinutes(h, m) : l.parentHome_minutes(m);
}

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

/// "Bugün" / "Yarın" / "Cmt 28 Kas" (yerel tarih).
String _dayLabel(BuildContext context, DateTime local, DateTime today) {
  final l = AppLocalizations.of(context);
  final diff = _day(local).difference(_day(today)).inDays;
  if (diff == 0) return l.parentHome_today;
  if (diff == 1) return l.parentHome_tomorrow;
  return DateFormat('E d MMM', _locale(context)).format(local);
}

BoxDecoration _cardDecoration(double radius) => BoxDecoration(
  color: AppColors.surface,
  borderRadius: BorderRadius.circular(radius),
  border: Border.all(color: AppColors.border),
  boxShadow: AppShadows.soft,
);

const Widget _divider = Divider(
  height: 1,
  thickness: 1,
  color: AppColors.divider,
);

class _Pill extends StatelessWidget {
  const _Pill({
    required this.text,
    required this.background,
    required this.foreground,
    this.icon,
  });

  final String text;
  final Color background, foreground;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 26),
      padding: EdgeInsets.fromLTRB(icon == null ? 10 : 8, 4, 10, 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 14, color: foreground),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              text,
              style: TextStyle(
                color: foreground,
                fontSize: 12,
                height: 16 / 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 48 px dokunma hedefli "Detaylı gelişim" / "Tüm ödemeler" satırı.
class _LinkRow extends StatelessWidget {
  const _LinkRow({required this.label, required this.onTap, this.icon});

  final String label;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
            child: Row(
              children: <Widget>[
                if (icon != null) ...<Widget>[
                  Icon(icon, size: 18, color: AppColors.primary),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 14,
                      height: 19 / 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Çocuk kartı
// ---------------------------------------------------------------------------

class _ChildCard extends StatelessWidget {
  const _ChildCard({
    required this.dashboard,
    required this.name,
    required this.colorIndex,
    required this.today,
    required this.onDetail,
  });

  final ChildDashboard dashboard;
  final String name;
  final int colorIndex;
  final DateTime today;
  final VoidCallback onDetail;

  static const List<Color> _sliceColors = <Color>[
    AppColors.heatMidText,
    AppColors.tealText,
    AppColors.accentTeal,
    AppColors.heatMid,
  ];

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final study = dashboard.study;
    final firstName = name.trim().split(RegExp(r'\s+')).first;
    final studyLine = !study.isShared
        ? l.parentHome_notSharing(firstName)
        : study.weeklyStudyMinutes > 0
        ? l.parentHome_studyLine(_duration(l, study.weeklyStudyMinutes))
        : l.parentHome_noStudy;
    final slices = study.isShared
        ? subjectSlices(study.subjectBreakdown, otherLabel: l.parentHome_other)
        : const <SubjectSlice>[];

    return Container(
      decoration: _cardDecoration(20),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: <Widget>[
                  ChildAvatar(name: name, colorIndex: colorIndex, size: 52),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Semantics(
                          header: true,
                          child: Text(
                            name,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 18,
                              height: 23 / 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          studyLine,
                          style: const TextStyle(
                            color: AppColors.textBody,
                            fontSize: 13,
                            height: 18 / 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (study.isShared && study.streakDays > 0) ...<Widget>[
                    const SizedBox(width: 8),
                    _Pill(
                      text: l.parentHome_streak(study.streakDays),
                      background: AppColors.warningSurfaceStrong,
                      foreground: AppColors.warningText,
                      icon: Icons.local_fire_department_rounded,
                    ),
                  ],
                ],
              ),
            ),
            _divider,
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Expanded(child: _nextLessonCell(context)),
                  const VerticalDivider(
                    width: 1,
                    thickness: 1,
                    color: AppColors.divider,
                  ),
                  Expanded(child: _assignmentCell(context)),
                  const VerticalDivider(
                    width: 1,
                    thickness: 1,
                    color: AppColors.divider,
                  ),
                  Expanded(child: _testCell(context)),
                ],
              ),
            ),
            if (slices.isNotEmpty) ...<Widget>[
              _divider,
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                child: _SubjectBar(slices: slices, colors: _sliceColors),
              ),
            ],
            _divider,
            _LinkRow(
              label: l.parentHome_detail,
              icon: Icons.trending_up_rounded,
              onTap: onDetail,
            ),
          ],
        ),
      ),
    );
  }

  Widget _nextLessonCell(BuildContext context) {
    final l = AppLocalizations.of(context);
    final next = dashboard.upcomingLessons.isEmpty
        ? null
        : dashboard.upcomingLessons.first;
    if (next == null) {
      return _Cell(
        label: l.parentHome_nextLesson,
        value: l.parentHome_none,
        sub: l.parentHome_noPlan,
        first: true,
      );
    }
    final start = next.startAtUtc.toLocal();
    return _Cell(
      label: l.parentHome_nextLesson,
      value: DateFormat.Hm(_locale(context)).format(start),
      sub: '${_dayLabel(context, start, today)} · ${next.subject}',
      first: true,
    );
  }

  Widget _assignmentCell(BuildContext context) {
    final l = AppLocalizations.of(context);
    final a = dashboard.assignments;
    return _Cell(
      label: l.parentHome_openAssignments,
      value: '${a.openCount}',
      sub: a.totalCount == 0
          ? l.parentHome_noAssignments
          : l.parentHome_completedCount(a.completedCount),
    );
  }

  Widget _testCell(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tests = dashboard.tests;
    if (!tests.isShared) {
      return _Cell(
        label: l.parentHome_lastTest,
        value: l.parentHome_hidden,
        sub: l.parentHome_notShared,
        muted: true,
      );
    }
    if (tests.items.isEmpty) {
      return _Cell(
        label: l.parentHome_lastTest,
        value: '—',
        sub: l.parentHome_noTests,
        muted: true,
      );
    }
    final latest = [...tests.items]
      ..sort((a, b) => b.takenOnUtc.compareTo(a.takenOnUtc));
    final nf = NumberFormat('#,##0.##', _locale(context));
    final delta = latestTestDelta(tests.items);
    final String sub;
    Color subColor = AppColors.textBody;
    if (delta != null) {
      final sign = delta > 0 ? '+' : (delta < 0 ? '−' : '');
      sub = l.parentHome_net('$sign${nf.format(delta.abs())}');
      if (delta > 0) subColor = AppColors.successText;
    } else {
      sub = DateFormat(
        'd MMM',
        _locale(context),
      ).format(latest.first.takenOnUtc.toLocal());
    }
    return _Cell(
      label: l.parentHome_lastTest,
      value: l.parentHome_net(nf.format(latest.first.net)),
      sub: sub,
      subColor: subColor,
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({
    required this.label,
    required this.value,
    required this.sub,
    this.first = false,
    this.muted = false,
    this.subColor,
  });

  final String label, value, sub;
  final bool first, muted;
  final Color? subColor;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Padding(
        padding: EdgeInsets.fromLTRB(first ? 16 : 12, 12, 8, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
                height: 16 / 12,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: TextStyle(
                color: muted ? AppColors.textSecondary : AppColors.textPrimary,
                fontSize: 16,
                height: 21 / 16,
                fontWeight: FontWeight.w800,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 2),
            Text(
              sub,
              style: TextStyle(
                color: muted
                    ? AppColors.textSecondary
                    : (subColor ?? AppColors.textBody),
                fontSize: 12,
                height: 16 / 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SubjectBar extends StatelessWidget {
  const _SubjectBar({required this.slices, required this.colors});

  final List<SubjectSlice> slices;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final label = l.parentHome_subjectsLabel(
      slices
          .map((s) => '${s.label} ${l.parentHome_minutes(s.minutes)}')
          .join(', '),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          l.parentHome_bySubject,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12,
            height: 16 / 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 10),
        Semantics(
          label: label,
          child: ExcludeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: SizedBox(
                    height: 10,
                    child: Row(
                      children: <Widget>[
                        for (var i = 0; i < slices.length; i++) ...<Widget>[
                          if (i > 0) const SizedBox(width: 2),
                          Expanded(
                            flex: slices[i].minutes,
                            child: ColoredBox(color: colors[i % colors.length]),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 14,
                  runSpacing: 6,
                  children: <Widget>[
                    for (var i = 0; i < slices.length; i++)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: colors[i % colors.length],
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            slices[i].label,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 12,
                              height: 16 / 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            l.parentHome_minutes(slices[i].minutes),
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                              height: 16 / 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Yaklaşan dersler
// ---------------------------------------------------------------------------

class _UpcomingLessons extends StatelessWidget {
  const _UpcomingLessons({
    required this.lessons,
    required this.today,
    required this.onAll,
  });

  final List<ChildUpcomingLesson> lessons;
  final DateTime today;
  final VoidCallback onAll;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  l.parentHome_upcoming,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 16,
                    height: 22 / 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            Semantics(
              button: true,
              label: l.parentHome_seeAllLessons,
              onTap: onAll,
              excludeSemantics: true,
              child: InkWell(
                onTap: onAll,
                borderRadius: BorderRadius.circular(12),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: 48,
                    minWidth: 48,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(8, 0, 4, 0),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          l.parentHome_seeAll,
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        if (lessons.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.dashedBorder),
            ),
            child: Text(
              l.parentHome_noLessons,
              style: const TextStyle(
                color: AppColors.textBody,
                fontSize: 13,
                height: 19 / 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          )
        else
          // Sayfa kenarına taşar (Clip.none): son kart yarım görünür.
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                for (var i = 0; i < lessons.length; i++) ...<Widget>[
                  if (i > 0) const SizedBox(width: 8),
                  _LessonCard(
                    lesson: lessons[i],
                    today: today,
                    highlighted: i == 0,
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _LessonCard extends StatelessWidget {
  const _LessonCard({
    required this.lesson,
    required this.today,
    required this.highlighted,
  });

  final ChildUpcomingLesson lesson;
  final DateTime today;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final start = lesson.startAtUtc.toLocal();
    final fg = highlighted ? Colors.white : AppColors.textPrimary;
    return MergeSemantics(
      child: Container(
        width: 136,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: highlighted ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: highlighted ? AppColors.primary : AppColors.border,
          ),
          boxShadow: AppShadows.soft,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _Pill(
              text: _dayLabel(context, start, today),
              background: highlighted
                  ? AppColors.headerPill
                  : AppColors.primaryLight,
              foreground: highlighted ? Colors.white : AppColors.primary,
            ),
            const SizedBox(height: 6),
            Text(
              DateFormat.Hm(_locale(context)).format(start),
              style: TextStyle(
                color: fg,
                fontSize: 20,
                height: 24 / 20,
                fontWeight: FontWeight.w800,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 6),
            Text(
              lesson.subject,
              style: TextStyle(
                color: highlighted
                    ? AppColors.headerPillText
                    : AppColors.textBody,
                fontSize: 13,
                height: 18 / 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Ödemeler
// ---------------------------------------------------------------------------

class _PaymentsCard extends StatelessWidget {
  const _PaymentsCard({
    required this.dashboard,
    required this.childName,
    required this.today,
    required this.onAll,
  });

  final ChildDashboard dashboard;
  final String childName;
  final DateTime today;
  final VoidCallback onAll;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final digest = digestPayments(dashboard.paymentLines, today);
    final summaries = dashboard.paymentSummaries;
    final empty = summaries.isEmpty && !digest.hasOpen;
    final pill = _pill(l, digest, summaries);
    final action = digest.actionLine;

    return Container(
      decoration: _cardDecoration(16),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: AppColors.warningSurfaceStrong,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.account_balance_wallet_outlined,
                      size: 18,
                      color: AppColors.warningText,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        l.parentHome_payments,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 16,
                          height: 22 / 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  if (pill != null) ...<Widget>[
                    const SizedBox(width: 8),
                    Flexible(flex: 2, child: pill),
                  ],
                ],
              ),
            ),
            if (empty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                child: Text(
                  l.parentHome_noPayments,
                  style: const TextStyle(
                    color: AppColors.textBody,
                    fontSize: 13,
                    height: 18 / 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            for (var i = 0; i < summaries.length; i++) ...<Widget>[
              if (i > 0) _divider,
              _SummaryBlock(summary: summaries[i]),
            ],
            if (action != null) ...<Widget>[
              _divider,
              _ActionRow(
                line: action,
                childName: childName,
                today: today,
                overdue: digest.actionOverdue,
                overdueDays: digest.actionOverdueDays,
              ),
            ],
            _divider,
            _LinkRow(label: l.parentHome_allPayments, onTap: onAll),
          ],
        ),
      ),
    );
  }

  Widget? _pill(
    AppLocalizations l,
    ParentPaymentDigest d,
    List<PaymentSummary> summaries,
  ) {
    final parts = <String>[
      if (d.overdueCount > 0) l.parentHome_overdueCount(d.overdueCount),
      if (d.pendingCount > 0) l.parentHome_pendingCount(d.pendingCount),
      if (d.awaitingCount > 0) l.parentHome_awaitingCount(d.awaitingCount),
    ];
    if (parts.isEmpty) {
      final settled =
          summaries.isNotEmpty &&
          summaries.every((s) => s.outstandingTotal == 0);
      return settled
          ? _Pill(
              text: l.parentHome_allPaid,
              background: AppColors.successSurface,
              foreground: AppColors.successText,
            )
          : null;
    }
    final (bg, fg) = d.overdueCount > 0
        ? (AppColors.errorSurfaceStrong, AppColors.errorText)
        : d.pendingCount > 0
        ? (AppColors.warningSurfaceStrong, AppColors.warningText)
        : (AppColors.infoSurface, AppColors.infoText);
    return _Pill(text: parts.join(' · '), background: bg, foreground: fg);
  }
}

class _SummaryBlock extends StatelessWidget {
  const _SummaryBlock({required this.summary});

  final PaymentSummary summary;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = summary;
    final ratio = s.expectedTotal <= 0
        ? 0.0
        : (s.collectedTotal / s.expectedTotal).clamp(0.0, 1.0);
    final percent = (ratio * 100).round();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: 6,
            runSpacing: 2,
            children: <Widget>[
              Text(
                Money(s.outstandingTotal, s.currency).formatTr(),
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 24,
                  height: 30 / 24,
                  fontWeight: FontWeight.w800,
                  fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  l.parentHome_remaining,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                    height: 18 / 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          Text(
            l.parentHome_total(Money(s.expectedTotal, s.currency).formatTr()),
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
              height: 16 / 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Semantics(
            label: l.parentHome_paidProgress,
            value: '%$percent',
            child: ExcludeSemantics(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: SizedBox(
                  height: 8,
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      const ColoredBox(color: AppColors.divider),
                      FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: ratio,
                        child: const ColoredBox(color: AppColors.accentGreen),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            l.parentHome_paidAmount(
              Money(s.collectedTotal, s.currency).formatTr(),
            ),
            style: const TextStyle(
              color: AppColors.successText,
              fontSize: 12,
              height: 16 / 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.line,
    required this.childName,
    required this.today,
    required this.overdue,
    required this.overdueDays,
  });

  final ParentPaymentLine line;
  final String childName;
  final DateTime today;
  final bool overdue;
  final int? overdueDays;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final amount = Money(line.outstandingAmount, line.currency).formatTr();
    final String when;
    if (overdue) {
      when = overdueDays == null
          ? l.parentHome_late
          : l.parentHome_daysLate(overdueDays!);
    } else {
      final due = line.dueDate;
      when = due == null
          ? ''
          : l.parentHome_dueOn(
              DateFormat('d MMM', _locale(context)).format(due),
            );
    }
    final sub = when.isEmpty ? amount : '$amount · $when';
    final style = overdue
        ? FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            minimumSize: const Size(64, 44),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          )
        : OutlinedButton.styleFrom(
            foregroundColor: AppColors.primary,
            side: const BorderSide(color: AppColors.border),
            minimumSize: const Size(64, 44),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          );
    final label = Text(
      l.parentHome_declare,
      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  line.description,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                    height: 19 / 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  sub,
                  style: TextStyle(
                    color: overdue
                        ? AppColors.errorText
                        : AppColors.warningText,
                    fontSize: 13,
                    height: 18 / 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          overdue
              ? FilledButton(
                  onPressed: () => _declare(context),
                  style: style,
                  child: label,
                )
              : OutlinedButton(
                  onPressed: () => _declare(context),
                  style: style,
                  child: label,
                ),
        ],
      ),
    );
  }

  /// Ödemeler sekmesiyle ortak detay/bildirim penceresi (ÖM, egitimussu-f2):
  /// tutar alanı yok, kalan tutar bildirilir; başarıda panel yüklemesiz yenilenir.
  Future<void> _declare(BuildContext context) => showParentPaymentDetail(
    context,
    line: line,
    childName: childName,
    now: today,
  );
}

// ---------------------------------------------------------------------------
// Öğretmen notu
// ---------------------------------------------------------------------------

class _TeacherNoteCard extends StatelessWidget {
  const _TeacherNoteCard({required this.note});

  final ChildTeacherNote note;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        decoration: _cardDecoration(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: AppColors.tealSurface,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.chat_bubble_outline_rounded,
                size: 18,
                color: AppColors.tealText,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          l.parentHome_teacherNote,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 14,
                            height: 19 / 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        DateFormat(
                          'd MMM',
                          _locale(context),
                        ).format(note.createdOnUtc.toLocal()),
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                          height: 16 / 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    note.content,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 14,
                      height: 21 / 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
