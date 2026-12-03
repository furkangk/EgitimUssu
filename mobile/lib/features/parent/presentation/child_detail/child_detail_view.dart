import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/core/theme/app_shadows.dart';
import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/child_detail/child_detail_logic.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/lessons/parent_lessons_logic.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/payments/parent_payment_logic.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/widgets/child_avatar.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/widgets/parent_home_overview_logic.dart';
import 'package:egitim_ussu_mobile/features/reporting/presentation/analysis/analysis_logic.dart';
import 'package:egitim_ussu_mobile/features/reporting/presentation/cubit/student_report_cubit.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Veli Çocuk detayı ÇD1 · Gelişim (2026-12-03). Sırasıyla:
/// 1. kimlik + Mesaj;
/// 2. Çalışma (son 7 gün, kıyas, 8 hafta, derslere göre dakika);
/// 3. Derslere göre başarı;
/// 4. Deneme sonuçları;
/// 5. Dersler / Ödevler / Ödemeler bağlantıları.
///
/// Veri parametreyle gelir; kaydırmayı sayfa sağlar. Pano ([dashboard]) son 7
/// günü ve denemeleri, rapor ([report]) haftaları ve aylık net oranlarını taşır.
class ParentChildDetailView extends StatefulWidget {
  const ParentChildDetailView({
    super.key,
    required this.dashboard,
    required this.childName,
    required this.colorIndex,
    required this.report,
    required this.onRetryReport,
    required this.onLessons,
    required this.onAssignments,
    required this.onPayments,
    this.messageButton,
    this.now,
  });

  final ChildDashboard dashboard;
  final String childName;
  final int colorIndex;
  final StudentReportState report;
  final VoidCallback onRetryReport;
  final VoidCallback onLessons;
  final VoidCallback onAssignments;
  final VoidCallback onPayments;

  /// Kimlik satırının sağındaki "Mesaj" hapı (sayfa verir; testlerde boş).
  final Widget? messageButton;

  /// Yerel saat; testler sabitler.
  final DateTime? now;

  @override
  State<ParentChildDetailView> createState() => _ParentChildDetailViewState();
}

class _ParentChildDetailViewState extends State<ParentChildDetailView> {
  int? _selectedWeek;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final now = widget.now ?? DateTime.now();
    final d = widget.dashboard;
    final r = widget.report;
    final reportLoaded = r.status == ReportingStatus.loaded;
    final reportLoading =
        r.status == ReportingStatus.initial ||
        r.status == ReportingStatus.loading;
    final studyShared = d.study.isShared && (!reportLoaded || r.isStudyShared);
    final testsShared = d.tests.isShared && (!reportLoaded || r.isTestsShared);

    final subjectRows = reportLoaded && testsShared
        ? childSubjectRows(r.performance, now)
        : const <ChildSubjectRow>[];
    final testRows = testsShared
        ? childTestRows(d.tests.items)
        : const <ChildTestRow>[];
    // Çalışma gizliyken rapor durumu (yükleniyor / hata) Çalışma kartında
    // görünmez; başarı bölümü kendi durumunu gösterir.
    final successPending = testsShared && !studyShared && !reportLoaded;
    final testsPlaceholder =
        !testsShared ||
        (!reportLoading &&
            !successPending &&
            subjectRows.isEmpty &&
            testRows.isEmpty);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _IdentityRow(
          name: widget.childName,
          colorIndex: widget.colorIndex,
          subtitle: l.childDetail_subtitle,
          trailing: widget.messageButton,
        ),
        const SizedBox(height: 12),
        _studyCard(context, now, studyShared, testsShared),
        if (subjectRows.isNotEmpty) ...<Widget>[
          const SizedBox(height: 12),
          _SuccessCard(rows: subjectRows),
        ],
        if (successPending) ...<Widget>[
          const SizedBox(height: 12),
          _DetailCard(
            icon: Icons.bar_chart_rounded,
            tileColor: AppColors.infoSurface,
            iconColor: AppColors.infoText,
            title: l.childDetail_successTitle,
            child: reportLoading
                ? const SizedBox(
                    height: 64,
                    child: Center(
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  )
                : Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          l.childDetail_successError,
                          style: _bodyStyle,
                        ),
                      ),
                      TextButton(
                        onPressed: widget.onRetryReport,
                        child: Text(l.childDetail_retry),
                      ),
                    ],
                  ),
          ),
        ],
        if (testRows.isNotEmpty) ...<Widget>[
          const SizedBox(height: 12),
          _TestsCard(rows: testRows),
        ],
        if (testsPlaceholder) ...<Widget>[
          const SizedBox(height: 12),
          _DetailCard(
            icon: Icons.assignment_turned_in_outlined,
            tileColor: AppColors.purpleSurface,
            iconColor: AppColors.purpleText,
            title: l.childDetail_testsCardTitle,
            child: _InfoBox(
              icon: testsShared
                  ? Icons.info_outline_rounded
                  : Icons.visibility_off_outlined,
              text: testsShared
                  ? l.childDetail_noTestsBody(widget.childName)
                  : l.share_testsHidden(widget.childName),
            ),
          ),
        ],
        const SizedBox(height: 12),
        _LinksSection(
          dashboard: d,
          now: now,
          onLessons: widget.onLessons,
          onAssignments: widget.onAssignments,
          onPayments: widget.onPayments,
        ),
      ],
    );
  }

  Widget _studyCard(
    BuildContext context,
    DateTime now,
    bool studyShared,
    bool testsShared,
  ) {
    final l = AppLocalizations.of(context);
    final d = widget.dashboard;
    final r = widget.report;
    final study = d.study;
    final reportLoaded = r.status == ReportingStatus.loaded;
    final reportFailed = r.status == ReportingStatus.failure;
    final buckets = reportLoaded
        ? weeklyBuckets(r.weeks, now)
        : const <AnalysisBucket>[];
    final slices = subjectSlices(
      study.subjectBreakdown,
      otherLabel: l.parentHome_other,
    );
    final empty =
        reportLoaded &&
        study.weeklyStudyMinutes == 0 &&
        buckets.every((b) => b.minutes == 0) &&
        slices.isEmpty;

    final Widget body;
    if (!studyShared) {
      body = _InfoBox(
        icon: Icons.visibility_off_outlined,
        text: l.share_studyHidden(widget.childName),
      );
    } else if (empty) {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            l.childDetail_noStudyTitle,
            style: const TextStyle(
              fontSize: 15,
              height: 20 / 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(l.childDetail_noStudyBody(widget.childName), style: _bodyStyle),
        ],
      );
    } else {
      final diff = reportLoaded
          ? studyAverageDiff(buckets, study.weeklyStudyMinutes)
          : null;
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: 6,
            children: <Widget>[
              Text(
                _duration(l, study.weeklyStudyMinutes),
                style: const TextStyle(
                  fontSize: 28,
                  height: 34 / 28,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                  fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  l.childDetail_last7Days,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 20 / 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textBody,
                  ),
                ),
              ),
            ],
          ),
          if (diff != null) ...<Widget>[
            const SizedBox(height: 4),
            _Comparison(diff: diff, format: (m) => _duration(l, m)),
          ],
          const SizedBox(height: 14),
          if (reportLoaded)
            _WeekBars(
              buckets: buckets,
              selected: _selectedWeek ?? buckets.length - 1,
              showTests: testsShared,
              format: (m) => _duration(l, m),
              onSelect: (i) => setState(() => _selectedWeek = i),
            )
          else if (reportFailed)
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(l.childDetail_weeksError, style: _bodyStyle),
                ),
                TextButton(
                  onPressed: widget.onRetryReport,
                  child: Text(l.childDetail_retry),
                ),
              ],
            )
          else
            const SizedBox(
              height: 112,
              child: Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
          if (slices.isNotEmpty) ...<Widget>[
            const SizedBox(height: 14),
            _SubjectMinutes(slices: slices),
          ],
        ],
      );
    }

    return _DetailCard(
      icon: Icons.schedule_rounded,
      tileColor: AppColors.tealSurface,
      iconColor: AppColors.tealText,
      title: l.childDetail_studyTitle,
      trailing: studyShared && study.streakDays > 0
          ? _StreakPill(text: l.parentHome_streak(study.streakDays))
          : null,
      child: body,
    );
  }
}

const TextStyle _bodyStyle = TextStyle(
  fontSize: 13,
  height: 19 / 13,
  fontWeight: FontWeight.w500,
  color: AppColors.textBody,
);

const TextStyle _captionStyle = TextStyle(
  fontSize: 12,
  height: 16 / 12,
  fontWeight: FontWeight.w600,
  color: AppColors.textSecondary,
);

String _locale(BuildContext context) =>
    Localizations.localeOf(context).toString();

/// "4 sa 5 dk", "4 sa", "45 dk".
String _duration(AppLocalizations l, int minutes) {
  final h = minutes ~/ 60, m = minutes % 60;
  if (h == 0) return l.parentHome_minutes(m);
  return m == 0 ? l.childDetail_hours(h) : l.parentHome_hoursMinutes(h, m);
}

class _IdentityRow extends StatelessWidget {
  const _IdentityRow({
    required this.name,
    required this.colorIndex,
    required this.subtitle,
    this.trailing,
  });

  final String name;
  final int colorIndex;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        ChildAvatar(name: name, colorIndex: colorIndex),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Semantics(
                header: true,
                child: Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 20,
                    height: 26 / 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 13,
                  height: 18 / 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textBody,
                ),
              ),
            ],
          ),
        ),
        if (trailing != null) ...<Widget>[const SizedBox(width: 12), trailing!],
      ],
    );
  }
}

/// Beyaz kart: 32 px renkli ikon karosu + başlık (+ sağda isteğe bağlı öğe).
class _DetailCard extends StatelessWidget {
  const _DetailCard({
    required this.icon,
    required this.tileColor,
    required this.iconColor,
    required this.title,
    required this.child,
    this.trailing,
    this.padding = const EdgeInsets.all(16),
  });

  final IconData icon;
  final Color tileColor;
  final Color iconColor;
  final String title;
  final Widget child;
  final Widget? trailing;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              _IconTile(icon: icon, background: tileColor, color: iconColor),
              const SizedBox(width: 10),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      height: 22 / 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
              if (trailing != null) ...<Widget>[
                const SizedBox(width: 8),
                Flexible(child: trailing!),
              ],
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _IconTile extends StatelessWidget {
  const _IconTile({
    required this.icon,
    required this.background,
    required this.color,
  });

  final IconData icon;
  final Color background;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 18, color: color),
      ),
    );
  }
}

class _StreakPill extends StatelessWidget {
  const _StreakPill({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 26),
      padding: const EdgeInsets.fromLTRB(8, 3, 10, 3),
      decoration: BoxDecoration(
        color: AppColors.warningSurfaceStrong,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(
            Icons.local_fire_department_rounded,
            size: 14,
            color: AppColors.warningText,
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.warningText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Gri bilgi kutusu: paylaşılmıyor / henüz veri yok.
class _InfoBox extends StatelessWidget {
  const _InfoBox({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 18, color: AppColors.textSecondary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 13,
                height: 18 / 13,
                fontWeight: FontWeight.w500,
                color: AppColors.textBody,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Comparison extends StatelessWidget {
  const _Comparison({required this.diff, required this.format});

  final int diff;
  final String Function(int minutes) format;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final same = diff.abs() < kStudySameThreshold;
    final up = !same && diff > 0;
    final text = same
        ? l.childDetail_cmpSame
        : up
        ? l.childDetail_cmpMore(format(diff))
        : l.childDetail_cmpLess(format(-diff));
    final color = up ? AppColors.successText : AppColors.textBody;
    return Row(
      children: <Widget>[
        Icon(
          same
              ? Icons.trending_flat_rounded
              : up
              ? Icons.trending_up_rounded
              : Icons.trending_down_rounded,
          size: 16,
          color: color,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 13,
              height: 18 / 13,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}

/// Son 8 haftanın dokunulabilir çubukları + seçili haftanın satırı.
class _WeekBars extends StatelessWidget {
  const _WeekBars({
    required this.buckets,
    required this.selected,
    required this.showTests,
    required this.format,
    required this.onSelect,
  });

  final List<AnalysisBucket> buckets;
  final int selected;
  final bool showTests;
  final String Function(int minutes) format;
  final ValueChanged<int> onSelect;

  static const double _area = 112;
  static const double _tallest = 100;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final dayMonth = DateFormat('d MMM', _locale(context));
    final max = buckets.fold<int>(1, (a, b) => b.minutes > a ? b.minutes : a);
    String label(AnalysisBucket b) => b.isCurrent
        ? l.childDetail_thisWeek
        : l.childDetail_weekOf(dayMonth.format(b.start));

    final current = buckets[selected.clamp(0, buckets.length - 1)];
    final line = <String>[
      label(current),
      format(current.minutes),
      l.childDetail_sessions(current.sessions),
      if (showTests) l.childDetail_tests(current.tests),
    ].join(' · ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(l.childDetail_weeksHint, style: _captionStyle),
        const SizedBox(height: 8),
        // Sütunun tamamı (aradaki boşluk ve alttaki tarih dahil) dokunma
        // alanıdır; çubuğun kendisi 3 px iç boşlukla çizilir.
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            for (var i = 0; i < buckets.length; i++)
              Expanded(
                child: _column(
                  i,
                  buckets[i],
                  max,
                  dayMonth.format(buckets[i].start),
                  '${label(buckets[i])}, '
                  '${format(buckets[i].minutes)}',
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Semantics(
          liveRegion: true,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              line,
              style: const TextStyle(
                fontSize: 13,
                height: 18 / 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
                fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _column(
    int i,
    AnalysisBucket b,
    int max,
    String dateText,
    String semanticLabel,
  ) {
    final on = i == selected;
    final height = (b.minutes / max * _tallest).roundToDouble().clamp(
      4.0,
      _tallest,
    );
    final Color color;
    BoxBorder? border;
    if (on) {
      color = AppColors.primary;
    } else if (b.isCurrent) {
      color = AppColors.tealSurface;
      border = Border.all(color: AppColors.tealText);
    } else {
      color = AppColors.accentTeal;
    }
    void select() => onSelect(i);
    return Semantics(
      button: true,
      selected: on,
      label: semanticLabel,
      onTap: select,
      excludeSemantics: true,
      child: GestureDetector(
        key: ValueKey('child-detail-week-$i'),
        behavior: HitTestBehavior.opaque,
        onTap: select,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              SizedBox(
                height: _area,
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Container(
                    height: height,
                    decoration: BoxDecoration(
                      color: color,
                      border: border,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  dateText,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 10,
                    height: 14 / 10,
                    fontWeight: on ? FontWeight.w800 : FontWeight.w500,
                    color: on ? AppColors.textPrimary : AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Son 7 gün derslere göre": yığılmış çubuk + gösterge.
class _SubjectMinutes extends StatelessWidget {
  const _SubjectMinutes({required this.slices});

  final List<SubjectSlice> slices;

  static const List<Color> _colors = <Color>[
    AppColors.heatMidText,
    AppColors.tealText,
    AppColors.accentTeal,
    AppColors.heatMid,
  ];

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final summary = slices
        .map((s) => '${s.label} ${l.parentHome_minutes(s.minutes)}')
        .join(', ');
    return Container(
      padding: const EdgeInsets.only(top: 12),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.divider)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(l.childDetail_bySubject, style: _captionStyle),
          const SizedBox(height: 10),
          Semantics(
            label: '${l.childDetail_bySubject}: $summary',
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: SizedBox(
                height: 10,
                child: Row(
                  children: <Widget>[
                    for (var i = 0; i < slices.length; i++) ...<Widget>[
                      if (i > 0) const SizedBox(width: 2),
                      Expanded(
                        flex: slices[i].minutes,
                        child: ColoredBox(color: _colors[i % _colors.length]),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          ExcludeSemantics(
            child: Wrap(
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
                          color: _colors[i % _colors.length],
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          slices[i].label,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        l.parentHome_minutes(slices[i].minutes),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SuccessCard extends StatelessWidget {
  const _SuccessCard({required this.rows});

  final List<ChildSubjectRow> rows;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = _locale(context);
    final percent = NumberFormat.percentPattern(locale);
    final monthName = DateFormat('MMMM', locale);
    return _DetailCard(
      icon: Icons.bar_chart_rounded,
      tileColor: AppColors.infoSurface,
      iconColor: AppColors.infoText,
      title: l.childDetail_successTitle,
      trailing: Text(
        l.childDetail_vsPrevMonth,
        textAlign: TextAlign.right,
        style: _captionStyle,
      ),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (var i = 0; i < rows.length; i++)
            _successRow(
              l,
              rows[i],
              first: i == 0,
              percentText: percent.format(rows[i].month.percent / 100),
              month: monthName.format(
                DateTime(rows[i].month.year, rows[i].month.month),
              ),
            ),
        ],
      ),
    );
  }

  Widget _successRow(
    AppLocalizations l,
    ChildSubjectRow row, {
    required bool first,
    required String percentText,
    required String month,
  }) {
    final p = row.month.percent;
    final (Color text, Color bar) = p >= 75
        ? (AppColors.successText, AppColors.accentGreen)
        : p >= 50
        ? (AppColors.infoText, AppColors.accentBlue)
        : p >= 25
        ? (AppColors.warningText, AppColors.accentOrange)
        : (AppColors.errorText, AppColors.accentRed);
    final delta = row.deltaPoints;
    return Container(
      padding: EdgeInsets.only(top: first ? 0 : 10, bottom: 10),
      decoration: BoxDecoration(
        border: first
            ? null
            : const Border(top: BorderSide(color: AppColors.divider)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  row.subject,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 19 / 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              if (delta != null && delta != 0) ...<Widget>[
                _DeltaPill(points: delta),
                const SizedBox(width: 8),
              ],
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 44),
                child: Text(
                  percentText,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontSize: 16,
                    height: 20 / 16,
                    fontWeight: FontWeight.w800,
                    color: text,
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Semantics(
            label: l.childDetail_successBar(row.subject),
            value: percentText,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: SizedBox(
                height: 8,
                child: ColoredBox(
                  color: AppColors.divider,
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: (p / 100).clamp(0.0, 1.0),
                    child: ColoredBox(color: bar),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            l.childDetail_monthTests(month, row.month.testCount),
            style: const TextStyle(
              fontSize: 12,
              height: 16 / 12,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _DeltaPill extends StatelessWidget {
  const _DeltaPill({required this.points});

  final int points;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final up = points > 0;
    return Semantics(
      label: up
          ? l.childDetail_deltaUp(points)
          : l.childDetail_deltaDown(-points),
      excludeSemantics: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: 22),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: up ? AppColors.successSurface : AppColors.errorSurfaceStrong,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          up ? '+$points' : '−${-points}',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: up ? AppColors.successText : AppColors.errorText,
            fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}

class _TestsCard extends StatelessWidget {
  const _TestsCard({required this.rows});

  final List<ChildTestRow> rows;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = _locale(context);
    final date = DateFormat('d MMM EEEE', locale);
    final net = NumberFormat.decimalPattern(locale)..maximumFractionDigits = 2;
    return _DetailCard(
      icon: Icons.assignment_turned_in_outlined,
      tileColor: AppColors.purpleSurface,
      iconColor: AppColors.purpleText,
      title: l.share_testsTitle,
      trailing: Text(
        l.childDetail_lastN(rows.length),
        textAlign: TextAlign.right,
        style: _captionStyle,
      ),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (var i = 0; i < rows.length; i++)
            Container(
              constraints: const BoxConstraints(minHeight: 56),
              padding: const EdgeInsets.symmetric(vertical: 6),
              decoration: BoxDecoration(
                border: i == 0
                    ? null
                    : const Border(top: BorderSide(color: AppColors.divider)),
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          rows[i].item.title,
                          style: const TextStyle(
                            fontSize: 14,
                            height: 20 / 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          date.format(rows[i].item.takenOnUtc.toLocal()),
                          style: const TextStyle(
                            fontSize: 12,
                            height: 16 / 12,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: <Widget>[
                        Text.rich(
                          TextSpan(
                            children: <InlineSpan>[
                              TextSpan(
                                text: net.format(rows[i].item.net),
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary,
                                ),
                              ),
                              TextSpan(
                                text: ' ${l.childDetail_netUnit}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            height: 20 / 16,
                            fontFeatures: <FontFeature>[
                              FontFeature.tabularFigures(),
                            ],
                          ),
                        ),
                        if (rows[i].delta != null) ...<Widget>[
                          const SizedBox(height: 2),
                          _testDelta(l, net, rows[i].delta!),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _testDelta(AppLocalizations l, NumberFormat net, double delta) {
    final sign = delta > 0
        ? '+'
        : delta < 0
        ? '−'
        : '';
    final color = delta > 0
        ? AppColors.successText
        : delta < 0
        ? AppColors.errorText
        : AppColors.textSecondary;
    return Text(
      l.childDetail_netDiff('$sign${net.format(delta.abs())}'),
      textAlign: TextAlign.right,
      style: TextStyle(
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w700,
        color: color,
        fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
      ),
    );
  }
}

/// "Dersler, ödevler ve ödemeler": üç sekmeye giden satırlar.
class _LinksSection extends StatelessWidget {
  const _LinksSection({
    required this.dashboard,
    required this.now,
    required this.onLessons,
    required this.onAssignments,
    required this.onPayments,
  });

  final ChildDashboard dashboard;
  final DateTime now;
  final VoidCallback onLessons;
  final VoidCallback onAssignments;
  final VoidCallback onPayments;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = _locale(context);

    final next = nextChildLesson(dashboard.upcomingLessons, now.toUtc());
    final String lessonLine;
    if (next == null) {
      lessonLine = l.childDetail_noLesson;
    } else {
      final start = next.startAtUtc.toLocal();
      final day = switch (dayRelation(start, now)) {
        DayRelation.today => l.parentHome_today,
        DayRelation.tomorrow => l.parentHome_tomorrow,
        DayRelation.other => DateFormat('EEE d MMM', locale).format(start),
      };
      final time = DateFormat('HH:mm', locale).format(start);
      lessonLine = l.childDetail_nextLesson('$day $time', next.subject);
    }

    final a = dashboard.assignments;
    final assignmentLine = a.totalCount == 0 && a.openCount == 0
        ? l.childDetail_assignNone
        : a.openCount > 0
        ? l.childDetail_assignOpen(a.openCount, a.completedCount)
        : l.childDetail_assignNoOpen(a.completedCount);

    final overview = parentPaymentOverview(dashboard, now);
    final main = overview.main;
    final String paymentLine;
    var paymentLate = false;
    // Kalan: ana birim + diğer birimler. "Hepsi ödendi" yalnız hiçbir
    // birimde kalan ve gecikme yokken.
    final due = <PaymentSummary>[
      if (main != null && main.outstandingTotal > 0) main,
      ...overview.others,
    ];
    if (main == null) {
      paymentLine = l.childDetail_payNone;
    } else if (due.isEmpty && overview.lateCount == 0) {
      paymentLine = l.childDetail_payAllPaid;
    } else {
      final amount = due.isEmpty
          ? formatParentMoney(main.outstandingTotal, main.currency)
          : due
                .map((s) => formatParentMoney(s.outstandingTotal, s.currency))
                .join(' + ');
      paymentLate = overview.lateCount > 0;
      paymentLine = paymentLate
          ? l.childDetail_payLate(overview.lateCount, amount)
          : l.childDetail_payRemaining(amount);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Semantics(
          header: true,
          child: Text(
            l.childDetail_linksTitle,
            style: const TextStyle(
              fontSize: 16,
              height: 22 / 16,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
            boxShadow: AppShadows.soft,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: Material(
              color: Colors.transparent,
              child: Column(
                children: <Widget>[
                  _LinkRow(
                    icon: Icons.event_rounded,
                    tileColor: AppColors.successSurface,
                    iconColor: AppColors.successText,
                    title: l.childDetail_lessons,
                    subtitle: lessonLine,
                    onTap: onLessons,
                  ),
                  const Divider(height: 1, color: AppColors.divider),
                  _LinkRow(
                    icon: Icons.assignment_rounded,
                    tileColor: AppColors.warningSurfaceStrong,
                    iconColor: AppColors.warningText,
                    title: l.childDetail_assignments,
                    subtitle: assignmentLine,
                    subtitleColor: a.openCount > 0
                        ? AppColors.warningText
                        : AppColors.textBody,
                    onTap: onAssignments,
                  ),
                  const Divider(height: 1, color: AppColors.divider),
                  _LinkRow(
                    icon: Icons.account_balance_wallet_rounded,
                    tileColor: AppColors.primaryLight,
                    iconColor: AppColors.primary,
                    title: l.childDetail_payments,
                    subtitle: paymentLine,
                    subtitleColor: paymentLate
                        ? AppColors.errorText
                        : AppColors.textBody,
                    onTap: onPayments,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({
    required this.icon,
    required this.tileColor,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.subtitleColor = AppColors.textBody,
  });

  final IconData icon;
  final Color tileColor;
  final Color iconColor;
  final String title;
  final String subtitle;
  final Color subtitleColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
            child: Row(
              children: <Widget>[
                _IconTile(icon: icon, background: tileColor, color: iconColor),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 14,
                          height: 19 / 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 13,
                          height: 18 / 13,
                          fontWeight: FontWeight.w500,
                          color: subtitleColor,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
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
