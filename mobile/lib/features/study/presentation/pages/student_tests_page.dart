import 'dart:ui' show PathMetric;

import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/membership/presentation/cubit/membership_cubit.dart';
import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/performance/perf_period_segment.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/performance/perf_subject_card.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/performance/perf_summary_card.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/performance/performance_logic.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/student_scope.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/timer/timer_form_parts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/widgets/student_bottom_nav.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/role_scaffold.dart';
import 'package:egitim_ussu_mobile/shared/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Öğrencinin Performans sekmesi (PF1-B): "hangi derste nasılım?".
///
/// Üstte dönemin genel özeti, altında süreye göre sıralı ders kartları. Hesap
/// `performance_logic.dart` içindedir; sayfa yalnız yüklemeyi ve seçimi
/// (dönem, açık ders, seçili seri ve sonuç) tutar.
class StudentTestsPage extends StatefulWidget {
  const StudentTestsPage({super.key, this.clock});

  /// "Bu hafta / Bu ay" sınırları için saat; testlerde sabitlenir.
  final DateTime Function()? clock;

  @override
  State<StudentTestsPage> createState() => _StudentTestsPageState();
}

class _StudentTestsPageState extends State<StudentTestsPage> {
  StudyRepository get _repo => injector<StudyRepository>();

  String? _studentId;
  List<TestResult> _tests = const <TestResult>[];
  List<StudySession> _sessions = const <StudySession>[];
  StudyGoal? _goal;
  bool _loading = true;
  String? _error;

  PerfPeriod _period = PerfPeriod.month;
  String? _openSubject;
  bool _openInitialized = false;
  final Map<String, String> _seriesBySubject = <String, String>{};

  /// Seri anahtarı → seçili sonucun kimliği. Sıra değil kimlik tutulur: liste
  /// yenilenince ya da grafik penceresi kayınca aynı sonuç seçili kalır.
  final Map<String, String> _resultBySeries = <String, String>{};
  final Map<String, GlobalKey> _cardKeys = <String, GlobalKey>{};

  DateTime get _now => (widget.clock ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// [silent]: ekranda veri varken (aşağı çekme, alt ekrandan dönüş) yükleme
  /// görünümüne dönmeden tazeler; hata olursa eldeki veri kalır.
  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final session = context.read<AuthCubit>().state.session;
      final String studentId =
          _studentId ??
          await StudentScope.resolve(
            userId: session?.userId ?? '',
            fullName: session?.fullName ?? '',
          );
      final List<TestResult> tests = await _repo.listTests(studentId);
      final List<StudySession> sessions = await _repo.listSessions(studentId);
      final StudyGoal? goal = await _repo.getGoals(studentId);
      if (!mounted) return;
      setState(() {
        _studentId = studentId;
        _tests = tests;
        _sessions = sessions;
        _goal = goal;
        _loading = false;
        _error = null;
        if (silent) {
          // Dönüşte yeni girilen sonuç eski seçimin arkasında kalmasın.
          _seriesBySubject.clear();
          _resultBySeries.clear();
        }
        if (!_openInitialized) {
          final List<PerfSubject> subjects = buildPerformance(
            sessions: sessions,
            tests: tests,
            period: _period,
            now: _now,
          ).subjects;
          if (subjects.isNotEmpty) {
            _openSubject = subjects.first.name;
            _openInitialized = true;
          }
        }
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      if (silent) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(e.message)));
        return;
      }
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  /// Alt ekrana gider; dönünce (yeni seans ya da test girilmiş olabilir) tazeler.
  Future<void> _open(
    String path, {
    Map<String, String> query = const <String, String>{},
    bool withStudent = true,
  }) async {
    final String id = _studentId ?? '';
    if (withStudent && id.isEmpty) return;
    final Map<String, String> parameters = <String, String>{
      if (withStudent) 'studentId': id,
      ...query,
    };
    await context.push(
      Uri(
        path: path,
        queryParameters: parameters.isEmpty ? null : parameters,
      ).toString(),
    );
    if (mounted) await _load(silent: true);
  }

  /// "Son 30 gün" notu yalnız üyelik gerçekten yüklenmiş ve ücretsizse çıkar;
  /// sağlayıcı yoksa (izole ağaç) ya da üyelik okunamadıysa gösterilmez.
  bool _isKnownFree(BuildContext context) {
    try {
      return context.select<MembershipCubit, bool>(
        (MembershipCubit c) =>
            c.state.status == MembershipStatus.loaded &&
            !c.state.membership.isPremium,
      );
    } on ProviderNotFoundException {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool free = _isKnownFree(context);
    return RoleScaffold(
      semanticTitle: l10n.finance_performans,
      body: SafeArea(
        top: false,
        bottom: false,
        child: _loading
            ? LoadingStateView(message: l10n.perf_loading)
            : _error != null
            ? ErrorStateView(message: _error!, onRetry: _load)
            : _content(l10n, free),
      ),
      bottomNavigationBar: const StudentBottomNav(
        current: StudentNavTab.performance,
      ),
    );
  }

  Widget _content(AppLocalizations l10n, bool free) {
    final PerfData data = buildPerformance(
      sessions: _sessions,
      tests: _tests,
      period: _period,
      now: _now,
    );
    final int longest = data.subjects.isEmpty ? 0 : data.subjects.first.minutes;
    final String idle = data.idleSubjects
        .map((String name) => name.isEmpty ? l10n.perf_noSubject : name)
        .join(', ');

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => _load(silent: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
        children: data.isEmpty
            ? <Widget>[
                _EmptyCard(
                  showFreeNote: free,
                  onStart: () => _open('/study/timer'),
                  onAddTest: () => _open('/study/test'),
                  onPlus: () =>
                      _open('/membership/paywall', withStudent: false),
                ),
              ]
            : <Widget>[
                PerfPeriodSegment(
                  value: _period,
                  onChanged: (PerfPeriod p) => setState(() => _period = p),
                ),
                const SizedBox(height: 16),
                Semantics(
                  container: true,
                  label: _period == PerfPeriod.week
                      ? l10n.perf_summaryLabelWeek
                      : l10n.perf_summaryLabelMonth,
                  child: PerfSummaryCard(summary: data.summary),
                ),
                const SizedBox(height: 6),
                // Boşluk kartın üstünde ve anahtarın içinde: kart görünür yere
                // getirilirken başlığa yapışmaz.
                for (final PerfSubject subject in data.subjects)
                  Padding(
                    key: _cardKeys.putIfAbsent(subject.name, GlobalKey.new),
                    padding: const EdgeInsets.only(top: 10),
                    child: _card(subject, longest, free),
                  ),
                if (data.subjects.isEmpty)
                  // Bu dönemde gösterilecek ders yok; başlamanın yolu yine de
                  // ekranda olmalı (eylemler normalde kartların içindedir).
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: _StartActions(
                      onStart: () => _open('/study/timer'),
                      onAddTest: () => _open('/study/test'),
                    ),
                  ),
                if (idle.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(2, 16, 2, 0),
                    child: Text(
                      _period == PerfPeriod.week
                          ? l10n.perf_idleWeek(idle)
                          : l10n.perf_idleMonth(idle),
                      style: const TextStyle(
                        fontSize: 13,
                        height: 18 / 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textBody,
                      ),
                    ),
                  ),
                SizedBox(height: idle.isEmpty ? 26 : 16),
                _LinksCard(
                  onProgress: () => _open('/student/progress'),
                  onHistory: () => _open('/study/history'),
                ),
              ],
      ),
    );
  }

  int? _selectedIndex(PerfSeries series) {
    final String? id = _resultBySeries[series.key];
    if (id == null) return null;
    final int index = series.chartPoints.indexWhere(
      (TestResult t) => t.id == id,
    );
    return index < 0 ? null : index;
  }

  /// Üstteki açık kart kapanınca dokunulan kart yukarı kayar; başlığı ekranın
  /// üstünde kalmışsa görünür yere getirilir (zaten görünüyorsa kaydırılmaz).
  void _revealCard(String name) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final BuildContext? card = _cardKeys[name]?.currentContext;
      if (card == null || !card.mounted) return;
      Scrollable.ensureVisible(
        card,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      );
    });
  }

  Widget _card(PerfSubject subject, int longest, bool free) {
    final String name = subject.name;
    final String? seriesKey = _seriesBySubject[name];
    final PerfSeries? current = subject.series.isEmpty
        ? null
        : subject.series.firstWhere(
            (PerfSeries s) => s.key == seriesKey,
            orElse: () => subject.series.first,
          );
    return PerfSubjectCard(
      subject: subject,
      maxMinutes: longest,
      period: _period,
      expanded: _openSubject == name,
      onToggle: () {
        final bool opening = _openSubject != name;
        setState(() {
          _openInitialized = true;
          _openSubject = opening ? name : null;
        });
        if (opening) _revealCard(name);
      },
      seriesKey: current?.key,
      onSeries: (String key) => setState(() => _seriesBySubject[name] = key),
      pointIndex: current == null ? null : _selectedIndex(current),
      onPoint: (int index) {
        if (current == null) return;
        setState(
          () => _resultBySeries[current.key] = current.chartPoints[index].id,
        );
      },
      targetFor: (PerfSeries series) => perfTargetFor(series, _goal),
      showFreeNote: free,
      onStudy: () => _open(
        '/study/timer',
        query: <String, String>{if (name.isNotEmpty) 'subject': name},
      ),
      onAddTest: () => _open(
        '/study/test',
        query: <String, String>{if (name.isNotEmpty) 'subject': name},
      ),
      onPlus: () => _open('/membership/paywall', withStudent: false),
    );
  }
}

/// Hiç seans ve test yokken: ne olacağını söyler, iki başlangıç yolu verir.
class _EmptyCard extends StatelessWidget {
  const _EmptyCard({
    required this.showFreeNote,
    required this.onStart,
    required this.onAddTest,
    required this.onPlus,
  });

  /// Ücretsiz üyelikte 30 günden eski kayıtlar gelmez; ekran "hiç veri yok"
  /// derken bunu da söyler.
  final bool showFreeNote;
  final VoidCallback onStart;
  final VoidCallback onAddTest;
  final VoidCallback onPlus;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            l10n.perf_emptyTitle,
            style: const TextStyle(
              fontSize: 16,
              height: 22 / 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            l10n.perf_emptyBody,
            style: const TextStyle(
              fontSize: 14,
              height: 20 / 14,
              fontWeight: FontWeight.w500,
              color: AppColors.textBody,
            ),
          ),
          if (showFreeNote) ...<Widget>[
            const SizedBox(height: 4),
            PerfFreeNote(onPlus: onPlus),
          ],
          const SizedBox(height: 12),
          _StartActions(onStart: onStart, onAddTest: onAddTest),
        ],
      ),
    );
  }
}

/// İki başlangıç eylemi: kronometre (birincil) ve test sonucu girme (kesikli).
class _StartActions extends StatelessWidget {
  const _StartActions({required this.onStart, required this.onAddTest});

  final VoidCallback onStart;
  final VoidCallback onAddTest;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        TimerPrimaryButton(
          label: l10n.perf_startStudying,
          icon: Icons.play_arrow_rounded,
          onPressed: onStart,
        ),
        const SizedBox(height: 12),
        _DashedButton(label: l10n.perf_addTest, onTap: onAddTest),
      ],
    );
  }
}

/// Kesikli kenarlı ikincil ekleme düğmesi (52px, köşe 12).
class _DashedButton extends StatelessWidget {
  const _DashedButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(12);
    return Semantics(
      button: true,
      child: Material(
        color: AppColors.surface,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: CustomPaint(
            painter: const _DashedBorderPainter(),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    const Icon(
                      Icons.add_rounded,
                      size: 18,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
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

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = AppColors.skyDashed
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final Path path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(0.5),
          const Radius.circular(12),
        ),
      );
    const double dash = 6;
    const double gap = 4;
    for (final PathMetric metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + dash), paint);
        distance += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter oldDelegate) => false;
}

/// Performanstan açılan iki alt ekran: konu gelişimi ve çalışma geçmişi.
class _LinksCard extends StatelessWidget {
  const _LinksCard({required this.onProgress, required this.onHistory});

  final VoidCallback onProgress;
  final VoidCallback onHistory;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _LinkRow(
              title: l10n.perf_topicProgress,
              subtitle: l10n.perf_topicProgressSub,
              onTap: onProgress,
            ),
            const Divider(height: 1, color: AppColors.divider),
            _LinkRow(
              title: l10n.perf_history,
              subtitle: l10n.perf_historySub,
              onTap: onHistory,
            ),
          ],
        ),
      ),
    );
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 15,
                          height: 20 / 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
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
                const ExcludeSemantics(
                  child: Icon(
                    Icons.chevron_right_rounded,
                    size: 22,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
