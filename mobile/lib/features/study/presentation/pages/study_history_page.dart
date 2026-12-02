import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/membership/presentation/cubit/membership_cubit.dart';
import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/history/history_add_form.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/history/history_format.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/history/history_logic.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/history/history_month_card.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/history/history_session_tile.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/history/history_test_card.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/history/study_history_cubit.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/home/week_card.dart'
    show homeDuration;
import 'package:egitim_ussu_mobile/features/study/presentation/timer/discard_confirm_sheet.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/timer/timer_form_parts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/widgets/underline_tab_bar.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/role_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Öğrenci çalışma geçmişi (G3): Çalışmalar (ay ısı takvimi + seçili günün
/// kayıtları, yerinde düzenle / sil / ekle) ve Testler (fark hapı, yerinde
/// düzenle / sil) sekmeleri. Giriş: Kronometre › Kayıtlarım › Tüm geçmişi gör.
class StudyHistoryPage extends StatelessWidget {
  const StudyHistoryPage({super.key, required this.studentId, this.clock});

  final String studentId;

  /// Testlerde sabit "şimdi"; uygulamada `DateTime.now`.
  @visibleForTesting
  final DateTime Function()? clock;

  @override
  Widget build(BuildContext context) {
    // `create` içinde dinleyerek okunamaz; dil metinleri build'de alınır.
    final AppLocalizations l10n = AppLocalizations.of(context);
    return BlocProvider<StudyHistoryCubit>(
      create: (_) => StudyHistoryCubit(
        injector<StudyRepository>(),
        studentId: studentId,
        clock: clock,
        l10n: l10n,
      )..load(),
      child: _StudyHistoryView(
        studentId: studentId,
        clock: clock ?? DateTime.now,
      ),
    );
  }
}

class _StudyHistoryView extends StatefulWidget {
  const _StudyHistoryView({required this.studentId, required this.clock});

  final String studentId;
  final DateTime Function() clock;

  @override
  State<_StudyHistoryView> createState() => _StudyHistoryViewState();
}

class _StudyHistoryViewState extends State<_StudyHistoryView> {
  int _tab = 0;
  bool _compact = false;

  // Çalışmalar: tek açık kart, tek düzenleme, ekleme formu.
  String? _openId;
  String? _editingId;
  bool _adding = false;

  // Testler.
  String? _subject;
  String? _openTestId;
  String? _editingTestId;

  StudyHistoryCubit get _cubit => context.read<StudyHistoryCubit>();

  /// Gün, ay ya da sekme değişince açık kart/form kapanır.
  void _resetUi() {
    _openId = null;
    _editingId = null;
    _adding = false;
    _openTestId = null;
    _editingTestId = null;
  }

  /// Yalnız üyelik yüklendikten sonra ve ücretsizse `true`: yükleme bitmeden
  /// Premium kullanıcıya "son 30 gün" notu gösterilmesin.
  bool _isKnownFree(BuildContext context) {
    try {
      return context.select<MembershipCubit, bool>(
        (MembershipCubit c) =>
            c.state.status == MembershipStatus.loaded && !c.state.isPremium,
      );
    } on ProviderNotFoundException {
      // Test/izole ağaç: üyelik bilinmiyor → not gösterilmez.
      return false;
    }
  }

  void _snack(ScaffoldMessengerState messenger, String text) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return RoleScaffold(
      semanticTitle: l10n.hist_title,
      body: Column(
        children: <Widget>[
          UnderlineTabBar(
            keyPrefix: 'hist-tab',
            labels: <String>[l10n.hist_tabSessions, l10n.hist_tabTests],
            selected: _tab,
            onChanged: (int i) => setState(() {
              _tab = i;
              _resetUi();
            }),
          ),
          Expanded(
            child: BlocBuilder<StudyHistoryCubit, StudyHistoryState>(
              builder: (BuildContext context, StudyHistoryState state) =>
                  _tab == 0
                  ? _sessions(context, state)
                  : _tests(context, state),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- Çalışmalar

  Widget _sessions(BuildContext context, StudyHistoryState state) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String locale = Localizations.localeOf(context).toString();
    final DateTime now = widget.clock();
    final DateTime day = state.selectedDay;
    final List<StudySession> daySessions = sessionsOn(state.sessions, day);
    final int dayMinutes = daySessions.fold<int>(
      0,
      (int sum, StudySession s) => sum + s.effectiveMinutes,
    );
    final bool future = day.isAfter(dayOf(now));
    final String dayLabel = historyDayLabel(l10n, locale, day, now);
    final bool free = _isKnownFree(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: <Widget>[
        HistoryMonthCard(
          month: state.month,
          now: now,
          selectedDay: day,
          minutesByDay: minutesByDay(state.sessions),
          compact: _compact,
          canGoPrevious: state.canGoPrevious,
          canGoNext: state.canGoNext,
          showFreeNote: free && monthNeedsFreeNote(state.month, now),
          onPrevious: () {
            setState(_resetUi);
            _cubit.showPreviousMonth();
          },
          onNext: () {
            setState(_resetUi);
            _cubit.showNextMonth();
          },
          onSelectDay: (DateTime d) {
            setState(_resetUi);
            _cubit.selectDay(d);
          },
          onToggleCompact: () => setState(() => _compact = !_compact),
          onUpgrade: () => context.push('/membership/paywall'),
        ),
        const SizedBox(height: 16),
        _DayHeader(
          label: dayLabel,
          weekday: historyWeekday(locale, day),
          total: dayMinutes > 0 ? homeDuration(l10n, dayMinutes) : '',
        ),
        const SizedBox(height: 8),
        if (state.sessionsStatus == HistoryLoad.loading &&
            state.sessions.isEmpty)
          const _LoadingBox()
        else if (state.sessionsStatus == HistoryLoad.failure)
          _ErrorBox(
            message: state.sessionsError ?? l10n.hist_loadError,
            retryLabel: l10n.hist_retry,
            onRetry: _cubit.reloadMonth,
          )
        else if (daySessions.isEmpty)
          _MessageBox(text: l10n.hist_dayEmpty)
        else
          _WhiteBox(
            child: Column(
              children: <Widget>[
                for (int i = 0; i < daySessions.length; i++)
                  _sessionTile(daySessions[i], i == 0),
              ],
            ),
          ),
        if (!future) ...<Widget>[
          const SizedBox(height: 12),
          if (_adding)
            HistoryAddForm(
              title: l10n.hist_addFor(dayLabel),
              onCancel: () => setState(() => _adding = false),
              onSubmit: _add,
            )
          else
            TimerDashedButton(
              key: const Key('hist-add-open'),
              label: l10n.hist_addFor(dayLabel),
              onTap: () => setState(() {
                _openId = null;
                _editingId = null;
                _adding = true;
              }),
            ),
        ],
      ],
    );
  }

  Widget _sessionTile(StudySession s, bool first) {
    return HistorySessionTile(
      key: ValueKey<String>('tile-${s.id}'),
      session: s,
      first: first,
      expanded: _openId == s.id,
      editing: _editingId == s.id,
      onToggle: () => setState(() {
        _openId = _openId == s.id ? null : s.id;
        _editingId = null;
      }),
      onEdit: () => setState(() {
        _editingId = s.id;
        _adding = false;
      }),
      onDelete: () => _deleteSession(s),
      onCancelEdit: () => setState(() => _editingId = null),
      onSave: (SessionEdit e) => _saveSession(s, e),
    );
  }

  Future<bool> _add(String subject, String topic, int minutes) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final String? error = await _cubit.addManual(
      subject: subject,
      topic: topic,
      minutes: minutes,
    );
    if (!mounted) return false;
    _snack(messenger, error ?? l10n.hist_added(homeDuration(l10n, minutes)));
    if (error == null) setState(() => _adding = false);
    return error == null;
  }

  Future<bool> _saveSession(StudySession s, SessionEdit e) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final String? error = await _cubit.editSession(
      s,
      subject: e.subject,
      topic: e.topic,
      minutes: e.minutes,
      note: e.note,
    );
    if (!mounted) return false;
    _snack(messenger, error ?? l10n.hist_updated);
    if (error == null) setState(() => _editingId = null);
    return error == null;
  }

  Future<void> _deleteSession(StudySession s) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final StudyHistoryCubit cubit = _cubit;
    final bool confirmed = await showDangerConfirm(
      context,
      title: l10n.hist_deleteSessionTitle,
      body: l10n.hist_deleteSessionBody(
        sessionTitle(s),
        homeDuration(l10n, s.effectiveMinutes),
      ),
      keepLabel: l10n.hist_confirmKeep,
      confirmLabel: l10n.hist_confirmDelete,
      keepKey: const Key('hist-confirm-keep'),
      confirmKey: const Key('hist-confirm-delete'),
    );
    if (!confirmed || !mounted) return;
    final String? error = await cubit.deleteSession(s);
    if (!mounted) return;
    if (error == null) setState(() => _openId = null);
    _snack(messenger, error ?? l10n.hist_deleted);
  }

  // ------------------------------------------------------------------- Testler

  Widget _tests(BuildContext context, StudyHistoryState state) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String locale = Localizations.localeOf(context).toString();
    final DateTime now = widget.clock();
    final List<String> subjects = <String>[];
    for (final TestResult t in state.tests) {
      if (!subjects.contains(t.subject)) subjects.add(t.subject);
    }
    final String? subject = subjects.contains(_subject) ? _subject : null;
    final List<TestResult> shown = state.tests
        .where((TestResult t) => subject == null || t.subject == subject)
        .toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: <Widget>[
        TimerDashedButton(
          key: const Key('hist-add-test'),
          label: l10n.hist_addTest,
          onTap: _openTestEntry,
        ),
        if (subjects.length > 1) ...<Widget>[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final String? name in <String?>[null, ...subjects])
                _SubjectPill(
                  key: Key('hist-subject-${name ?? 'all'}'),
                  label: name ?? l10n.hist_allSubjects,
                  selected: name == subject,
                  onTap: () => setState(() {
                    _subject = name;
                    _openTestId = null;
                    _editingTestId = null;
                  }),
                ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        if (state.testsStatus == HistoryLoad.loading && state.tests.isEmpty)
          const _LoadingBox()
        else if (state.testsStatus == HistoryLoad.failure)
          _ErrorBox(
            message: state.testsError ?? l10n.hist_loadError,
            retryLabel: l10n.hist_retry,
            onRetry: _cubit.reloadTests,
          )
        else if (shown.isEmpty)
          _MessageBox(text: l10n.hist_testsEmpty)
        else
          for (final TestResult t in shown) ...<Widget>[
            HistoryTestCard(
              key: ValueKey<String>('card-${t.id}'),
              test: t,
              previous: previousComparable(state.tests, t),
              dayLabel: historyDayLabel(l10n, locale, t.takenOnUtc, now),
              expanded: _openTestId == t.id,
              editing: _editingTestId == t.id,
              onToggle: () => setState(() {
                _openTestId = _openTestId == t.id ? null : t.id;
                _editingTestId = null;
              }),
              onEdit: () => setState(() => _editingTestId = t.id),
              onDelete: () => _deleteTest(t),
              onCancelEdit: () => setState(() => _editingTestId = null),
              onSave: (int total, int correct, int wrong) =>
                  _saveTest(t, total, correct, wrong),
            ),
            const SizedBox(height: 10),
          ],
      ],
    );
  }

  Future<void> _openTestEntry() async {
    final StudyHistoryCubit cubit = _cubit;
    await context.push('/study/test?studentId=${widget.studentId}');
    if (mounted) await cubit.reloadTests();
  }

  Future<bool> _saveTest(
    TestResult t,
    int total,
    int correct,
    int wrong,
  ) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final String? error = await _cubit.editTest(
      t,
      total: total,
      correct: correct,
      wrong: wrong,
    );
    if (!mounted) return false;
    _snack(messenger, error ?? l10n.hist_testUpdated);
    if (error == null) setState(() => _editingTestId = null);
    return error == null;
  }

  Future<void> _deleteTest(TestResult t) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String locale = Localizations.localeOf(context).toString();
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final StudyHistoryCubit cubit = _cubit;
    final bool confirmed = await showDangerConfirm(
      context,
      title: l10n.hist_deleteTestTitle,
      body: l10n.hist_deleteTestBody(testTitle(t), formatNet(t.net, locale)),
      keepLabel: l10n.hist_confirmKeep,
      confirmLabel: l10n.hist_confirmDelete,
      keepKey: const Key('hist-confirm-keep'),
      confirmKey: const Key('hist-confirm-delete'),
    );
    if (!confirmed || !mounted) return;
    final String? error = await cubit.deleteTest(t);
    if (!mounted) return;
    if (error == null) setState(() => _openTestId = null);
    _snack(messenger, error ?? l10n.hist_testDeleted);
  }
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({
    required this.label,
    required this.weekday,
    required this.total,
  });

  final String label;
  final String weekday;
  final String total;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          Expanded(
            child: Semantics(
              header: true,
              child: Text.rich(
                TextSpan(
                  children: <InlineSpan>[
                    TextSpan(text: label),
                    TextSpan(
                      text: ' · $weekday',
                      style: const TextStyle(
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                style: const TextStyle(
                  fontSize: 14,
                  height: 20 / 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ),
          if (total.isNotEmpty)
            Text(
              total,
              style: const TextStyle(
                fontSize: 13,
                height: 18 / 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textBody,
                fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
        ],
      ),
    );
  }
}

class _WhiteBox extends StatelessWidget {
  const _WhiteBox({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Material(type: MaterialType.transparency, child: child),
    );
  }
}

class _MessageBox extends StatelessWidget {
  const _MessageBox({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return _WhiteBox(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 14,
            height: 20 / 14,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _LoadingBox extends StatelessWidget {
  const _LoadingBox();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(24),
      child: Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }
}

class _ErrorBox extends StatelessWidget {
  const _ErrorBox({
    required this.message,
    required this.retryLabel,
    required this.onRetry,
  });

  final String message;
  final String retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return _WhiteBox(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              message,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            TextButton(
              style: TextButton.styleFrom(
                minimumSize: const Size(44, 44),
                padding: EdgeInsets.zero,
              ),
              onPressed: onRetry,
              child: Text(retryLabel),
            ),
          ],
        ),
      ),
    );
  }
}

class _SubjectPill extends StatelessWidget {
  const _SubjectPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.primary : AppColors.surface,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Center(
                widthFactor: 1,
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: selected ? AppColors.surface : AppColors.textBody,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
