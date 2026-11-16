import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/money/money.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/core/theme/app_shadows.dart';
import 'package:egitim_ussu_mobile/features/assignments/domain/assignment_contracts.dart';
import 'package:egitim_ussu_mobile/features/assignments/presentation/pages/assignment_follow_up_page.dart';
import 'package:egitim_ussu_mobile/features/assignments/presentation/widgets/lesson_resources_section.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/lesson_sessions/domain/lesson_session_contracts.dart';
import 'package:egitim_ussu_mobile/features/lesson_sessions/domain/scheduled_session_completion.dart';
import 'package:egitim_ussu_mobile/features/lesson_sessions/presentation/pages/lesson_note_form_page.dart';
import 'package:egitim_ussu_mobile/features/payments/domain/payment_contracts.dart';
import 'package:egitim_ussu_mobile/features/scheduling/domain/scheduling_contracts.dart';
import 'package:egitim_ussu_mobile/features/scheduling/presentation/cubit/scheduling_cubit.dart';
import 'package:egitim_ussu_mobile/features/scheduling/presentation/cubit/scheduling_state.dart';
import 'package:egitim_ussu_mobile/features/scheduling/presentation/widgets/lesson_form_sheet.dart';
import 'package:egitim_ussu_mobile/features/scheduling/presentation/widgets/occurrence_scope_sheet.dart';
import 'package:egitim_ussu_mobile/features/scheduling/presentation/widgets/reschedule_lesson_sheet.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/adaptive_card_grid.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

class LessonDetailPayload {
  const LessonDetailPayload({
    required this.studentName,
    required this.subject,
    required this.dateLabel,
    required this.timeLabel,
    required this.modeLabel,
    required this.accent,
    this.lessonId,
    this.lessonStatus,
    this.meetingUrl,
    this.lesson,
  });

  final String studentName;
  final String subject;
  final String dateLabel;
  final String timeLabel;
  final String modeLabel;
  final Color accent;
  final String? lessonId;
  final String? lessonStatus;

  /// Online dersler icin toplanti baglantisi.
  final String? meetingUrl;

  /// Kalıcı düzenleme ve oluşuma bağlı kayıtlar için kaynak ders.
  final LessonSchedule? lesson;
}

class LessonDetailPage extends StatefulWidget {
  const LessonDetailPage({super.key, this.payload});

  final LessonDetailPayload? payload;

  @override
  State<LessonDetailPage> createState() => _LessonDetailPageState();
}

class _LessonDetailPageState extends State<LessonDetailPage> {
  int _selectedTab = 0;
  LessonSession? _relatedSession;
  FollowUpAssignment? _followUp;
  List<PaymentRecord> _payments = [];
  bool _relatedLoading = false;
  bool _relatedFailed = false;
  int _relatedRequest = 0;
  bool get _canAddFollowUp =>
      !_relatedLoading &&
      !_relatedFailed &&
      _relatedSession?.status == 'Completed';

  List<String> get _tabs => <String>[
    AppLocalizations.of(context).lessonDetail_note,
    AppLocalizations.of(context).lessonDetail_homework,
    AppLocalizations.of(context).lessonDetail_resources,
    AppLocalizations.of(context).lessonDetail_payment,
  ];

  LessonDetailPayload? _editedPayload;
  SchedulingCubit? _schedulingCubit;
  String? _lessonStatus;

  /// M05-2: Plandan turetilen ders oturumunun durumu (`Planned`/`InProgress`/`Cancelled`).
  /// Ekran bir `LessonSchedule` tasir; oturum kimligi `from-schedule` ile elde edilir.
  String? _sessionStatus;
  bool _sessionBusy = false;

  /// Bu detayda kalici bir degisiklik (tamamlama/duzenleme) olduysa geri
  /// donulurken kaynak ekran (dersler listesi / ana sayfa) tazelensin diye
  /// `true` dondurulur.
  bool _didChange = false;

  LessonDetailPayload get _payload => _editedPayload ?? widget.payload!;

  bool get _canComplete =>
      _payload.lesson != null && _lessonStatus == 'Planned';

  /// M05-1: Ders henuz baslamadiysa "baslat" gosterilir.
  bool get _canStartSession =>
      _canComplete &&
      _sessionStatus != 'InProgress' &&
      _sessionStatus != 'Cancelled';

  /// M05-1: Planli veya devam eden ders iptal edilebilir.
  bool get _canCancelSession => _canComplete && _sessionStatus != 'Cancelled';

  @override
  void initState() {
    super.initState();
    _lessonStatus = widget.payload?.lessonStatus;
    if (widget.payload?.lessonId != null) {
      _schedulingCubit = SchedulingCubit.create();
      _loadRelated();
    }
  }

  @override
  void dispose() {
    _schedulingCubit?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.payload == null) {
      return Scaffold(
        appBar: AppBar(
          title: Text(AppLocalizations.of(context).lessonDetail_title),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(AppLocalizations.of(context).audit_missingLesson),
          ),
        ),
      );
    }
    final payload = _payload;
    final lessonStart = payload.lesson?.startAtUtc;
    final lessonStarted =
        lessonStart != null && !lessonStart.isAfter(DateTime.now().toUtc());

    final scaffold = Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        title: Text(AppLocalizations.of(context).lessonDetail_title),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: NestedScrollView(
            headerSliverBuilder: (context, innerBoxIsScrolled) => [
              SliverToBoxAdapter(
                child: Column(
                  children: <Widget>[
                    _HeroCard(
                      payload: payload,
                      status: _lessonStatus,
                      started: lessonStarted,
                    ),
                    const SizedBox(height: 16),
                    AdaptiveCardGrid(
                      maxColumns: 3,
                      minCardWidth: 90,
                      children: <Widget>[
                        if (payload.lesson != null &&
                            payload.lesson!.status != 'Completed' &&
                            payload.lesson!.status != 'Cancelled')
                          _ActionCard(
                            icon: Icons.schedule,
                            label: AppLocalizations.of(
                              context,
                            ).p21schedule_reschedule,
                            onTap: () async {
                              final changed = await showRescheduleLessonSheet(
                                context,
                                payload.lesson!,
                              );
                              if (changed && context.mounted) {
                                Navigator.of(context).pop(true);
                              }
                            },
                          ),
                        _ActionCard(
                          icon: Icons.edit_calendar_rounded,
                          label: AppLocalizations.of(context).lessonDetail_edit,
                          onTap: payload.lesson == null
                              ? null
                              : _showEditLessonSheet,
                        ),

                        _ActionCard(
                          icon: Icons.note_add_rounded,
                          label: AppLocalizations.of(
                            context,
                          ).lessonDetail_addNote,
                          onTap: _canAddFollowUp
                              ? () => _openFollowUp(note: true)
                              : null,
                        ),

                        _ActionCard(
                          icon: Icons.post_add_rounded,
                          label: AppLocalizations.of(
                            context,
                          ).lessonDetail_addHomework,
                          onTap: _canAddFollowUp
                              ? () => _openFollowUp(note: false)
                              : null,
                        ),
                      ],
                    ),
                    if (!_canAddFollowUp && !_relatedLoading && !_relatedFailed)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(
                          AppLocalizations.of(context).audit_waitingSession,
                        ),
                      ),
                    if (_canComplete) ...<Widget>[
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.accentGreen,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          onPressed: _sessionBusy ? null : _completeSession,
                          icon: _sessionBusy
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.check_circle_outline_rounded),
                          label: Text(
                            AppLocalizations.of(context).lessonDetail_complete,
                          ),
                        ),
                      ),
                    ],
                    if (_canStartSession || _canCancelSession) ...<Widget>[
                      const SizedBox(height: 10),
                      Row(
                        children: <Widget>[
                          if (_canStartSession)
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _sessionBusy ? null : _startSession,
                                icon: const Icon(
                                  Icons.play_arrow_rounded,
                                  size: 18,
                                ),
                                label: Text(
                                  _sessionBusy
                                      ? AppLocalizations.of(
                                          context,
                                        ).lessonDetail_processing
                                      : AppLocalizations.of(
                                          context,
                                        ).lessonDetail_start,
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.accentGreen,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                              ),
                            ),
                          if (_canStartSession && _canCancelSession)
                            const SizedBox(width: 10),
                          if (_canCancelSession)
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _sessionBusy ? null : _cancelSession,
                                icon: const Icon(
                                  Icons.cancel_outlined,
                                  size: 18,
                                ),
                                label: Text(
                                  AppLocalizations.of(
                                    context,
                                  ).lessonDetail_cancel,
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.accentRed,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      if (_sessionStatus == 'InProgress') ...<Widget>[
                        const SizedBox(height: 6),
                        Row(
                          children: <Widget>[
                            const Icon(
                              Icons.circle,
                              size: 8,
                              color: AppColors.accentGreen,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              AppLocalizations.of(
                                context,
                              ).lessonDetail_inProgress,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: AppColors.accentGreen),
                            ),
                          ],
                        ),
                      ],
                    ],
                    if (payload.modeLabel ==
                            AppLocalizations.of(context).lessonDetail_online &&
                        (payload.meetingUrl?.trim().isNotEmpty ??
                            false)) ...<Widget>[
                      const SizedBox(height: 10),
                      _JoinMeetingCard(url: payload.meetingUrl!.trim()),
                    ],
                    const SizedBox(height: 18),
                    _DetailTabs(
                      tabs: _tabs,
                      selectedIndex: _selectedTab,
                      onChanged: (index) =>
                          setState(() => _selectedTab = index),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ],
            body: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: KeyedSubtree(
                key: ValueKey<int>(_selectedTab),
                child: _buildTabContent(),
              ),
            ),
          ),
        ),
      ),
    );

    final cubit = _schedulingCubit;
    final Widget body = cubit == null
        ? scaffold
        : BlocListener<SchedulingCubit, SchedulingState>(
            bloc: cubit,
            listener: (context, state) {
              if (state.successMessage != null) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text(state.successMessage!)));
              }
              if (state.errorMessage != null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(state.errorMessage!),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            child: scaffold,
          );

    // Geri donulurken degisiklik bilgisini kaynaga dondur (PopScope ile sistem/
    // geri butonu pop'u yakalanir; sonuc `_didChange`).
    return PopScope<bool>(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        Navigator.of(context).pop(_didChange);
      },
      child: body,
    );
  }

  Future<void> _completeSession() async {
    final lesson = _payload.lesson;
    if (lesson == null || _sessionBusy) return;
    setState(() => _sessionBusy = true);
    try {
      final completed = await completeScheduledSession(
        injector<LessonSessionRepository>(),
        lesson,
      );
      if (!mounted) return;
      setState(() {
        _sessionStatus = completed.status;
        _lessonStatus = completed.status;
        _didChange = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context).lessonSessions_completedMessage,
          ),
        ),
      );
      await _loadRelated();
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _sessionBusy = false);
    }
  }

  /// M05-1 + M05-2: Plandan oturum turetir (idempotent) ve dersi baslatir.
  Future<void> _startSession() => _runSessionAction(
    (repository, sessionId) => repository.startSession(sessionId),
    AppLocalizations.of(context).lessonDetail_started,
  );

  Future<void> _cancelSession() async {
    final lesson = _payload.lesson;
    if (lesson == null || _sessionBusy || _schedulingCubit == null) return;
    final scope = lesson.isRecurring
        ? await showOccurrenceScopeSheet(context)
        : OccurrenceScope.single;
    if (scope == null || !mounted) return;
    final choice = await _askCancellationReason();
    if (choice == null || !mounted) return;
    setState(() => _sessionBusy = true);
    await _schedulingCubit!.cancelLesson(
      lesson: lesson,
      scope: scope,
      reason: choice.$1,
      isChargeable: choice.$2,
      cancellationNote: choice.$3,
    );
    if (!mounted) return;
    setState(() {
      _sessionBusy = false;
      if (_schedulingCubit!.state.errorMessage == null) {
        _sessionStatus = 'Cancelled';
        _lessonStatus = 'Cancelled';
        _didChange = true;
      }
    });
  }

  Future<(LessonCancellationReason, bool, String)?>
  _askCancellationReason() async {
    var note = '';
    var reason = LessonCancellationReason.teacherCancelled;
    var free = false;
    final l10n = AppLocalizations.of(context);
    final result = await showDialog<(LessonCancellationReason, bool, String)>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(l10n.lessonDetail_cancelDialog),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<LessonCancellationReason>(
                  initialValue: reason,
                  decoration: InputDecoration(
                    labelText: l10n.lessonDetail_cancelReason,
                  ),
                  items: [
                    DropdownMenuItem(
                      value: LessonCancellationReason.teacherCancelled,
                      child: Text(l10n.cancellation_teacher),
                    ),
                    DropdownMenuItem(
                      value: LessonCancellationReason.studentCancelled,
                      child: Text(l10n.cancellation_student),
                    ),
                    DropdownMenuItem(
                      value: LessonCancellationReason.holiday,
                      child: Text(l10n.cancellation_holiday),
                    ),
                    DropdownMenuItem(
                      value: LessonCancellationReason.other,
                      child: Text(l10n.cancellation_other),
                    ),
                  ],
                  onChanged: (value) => setDialogState(() => reason = value!),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.cancellation_free),
                  value: free,
                  onChanged: (value) =>
                      setDialogState(() => free = value ?? false),
                ),
                TextField(
                  onChanged: (value) => note = value,
                  maxLength: 500,
                  decoration: InputDecoration(
                    labelText: l10n.cancellation_note,
                    hintText: l10n.lessonDetail_cancelHint,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(l10n.lessonDetail_dismiss),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.of(dialogContext).pop((reason, !free, note.trim())),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.accentRed,
              ),
              child: Text(l10n.lessonDetail_cancelDialog),
            ),
          ],
        ),
      ),
    );
    return result;
  }

  /// Ortak akis: plandan oturum turet -> eylemi calistir -> durumu/mesaji guncelle.
  /// Ekranin elinde yalnizca `LessonSchedule` kimligi vardir; oturum kimligi
  /// `POST /from-schedule/{id}` ile alinir (ayni plan icin idempotent).
  Future<void> _runSessionAction(
    Future<LessonSession> Function(LessonSessionRepository, String) action,
    String successMessage,
  ) async {
    final scheduleId = _payload.lessonId;
    if (scheduleId == null || _sessionBusy) {
      return;
    }

    setState(() => _sessionBusy = true);
    try {
      final repository = injector<LessonSessionRepository>();
      final session = await repository.createSessionFromSchedule(
        scheduleId,
        occurrenceStartAtUtc: _payload.lesson?.occurrenceKeyUtc,
      );
      final updated = await action(repository, session.id);
      if (!mounted) return;
      setState(() {
        _sessionStatus = updated.status;
        _didChange = true;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(successMessage)));
    } on ApiException catch (error) {
      if (!mounted) return;
      // 409: gecersiz durum gecisi (lesson_sessions.invalid_transition).
      final message = error.isConflict
          ? AppLocalizations.of(context).lessonDetail_transitionError
          : error.message;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: AppColors.accentRed,
          ),
        );
    } finally {
      if (mounted) {
        setState(() => _sessionBusy = false);
      }
    }
  }

  Future<void> _loadRelated() async {
    final request = ++_relatedRequest;
    final lesson = _editedPayload?.lesson ?? widget.payload?.lesson;
    final teacherId = lesson?.teacherUserId;
    if (lesson == null || teacherId == null) return;
    setState(() {
      _relatedLoading = true;
      _relatedFailed = false;
      _relatedSession = null;
      _followUp = null;
      _payments = [];
    });
    try {
      final sessions = await injector<LessonSessionRepository>()
          .listTeacherSessions(teacherId);
      final session = sessions
          .where(
            (s) =>
                s.teacherUserId == teacherId &&
                s.studentId == lesson.studentId &&
                s.lessonScheduleId == lesson.id &&
                (s.occurrenceStartAtUtc ?? s.plannedStartAtUtc)
                        ?.isAtSameMomentAs(lesson.occurrenceKeyUtc) ==
                    true,
          )
          .firstOrNull;
      final followUp = session?.status == 'Completed'
          ? await injector<AssignmentRepository>().getFollowUp(session!.id)
          : null;
      final records = session == null
          ? <PaymentRecord>[]
          : await injector<PaymentRepository>().listTeacherRecords(teacherId);
      if (!mounted || request != _relatedRequest) return;
      setState(() {
        _relatedSession = session;
        _sessionStatus = session?.status;
        _followUp = followUp;
        _payments = records
            .where(
              (r) =>
                  r.relatedLessonSessionId == session?.id &&
                  r.studentId == lesson.studentId,
            )
            .toList();
        _relatedLoading = false;
      });
    } catch (_) {
      if (!mounted || request != _relatedRequest) return;
      setState(() {
        _relatedLoading = false;
        _relatedFailed = true;
      });
    }
  }

  Future<void> _openFollowUp({required bool note}) async {
    final session = _relatedSession;
    if (!_canAddFollowUp || session == null) return;
    if (note) {
      await context.push(
        '/lesson-notes/new',
        extra: LessonNoteFormContext(
          studentName: _payload.studentName,
          lessonName: session.subject,
          studentId: session.studentId,
          lessonSessionId: session.id,
          lockSelection: true,
        ),
      );
    } else {
      await context.push(
        '/assignments/${session.id}',
        extra: AssignmentFormContext(
          studentName: _payload.studentName,
          lessonName: session.subject,
          lockSelection: true,
        ),
      );
    }
    if (mounted) await _loadRelated();
  }

  Widget _buildTabContent() {
    final l10n = AppLocalizations.of(context);
    if (_relatedLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_relatedFailed) {
      return ListView(
        children: [
          Text(l10n.audit_loadError),
          TextButton(onPressed: _loadRelated, child: Text(l10n.audit_retry)),
        ],
      );
    }
    if (_selectedTab == 2 && _relatedSession != null) {
      return SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 24),
        child: LessonResourcesSection(
          teacherUserId: context.read<AuthCubit>().state.session?.userId,
          lessonSessionId: _relatedSession!.id,
          canManage: true,
        ),
      );
    }
    final children = <Widget>[];
    String empty;
    switch (_selectedTab) {
      case 0:
        empty = l10n.audit_noNotes;
        final note = _followUp;
        if (note != null) {
          for (final text in [
            note.summary,
            note.coveredTopics,
            note.recommendations,
          ]) {
            if (text.trim().isNotEmpty) children.add(_recordCard(text));
          }
        }
      case 1:
        empty = l10n.audit_noAssignments;
        for (final assignment in _followUp?.assignments ?? <AssignmentItem>[]) {
          children.add(
            _recordCard(
              assignment.title,
              subtitle: [
                assignment.description,
                if (assignment.dueDateUtc != null)
                  DateFormat.yMMMd(
                    Localizations.localeOf(context).toString(),
                  ).format(assignment.dueDateUtc!.toLocal()),
              ].where((s) => s.isNotEmpty).join('\n'),
            ),
          );
        }
      case 3:
        empty = l10n.audit_noPayments;
        for (final payment in _payments) {
          children.add(
            _recordCard(
              payment.description,
              subtitle:
                  '${l10n.audit_outstanding}: ${Money(payment.outstandingAmount, payment.currency).formatTr()}',
            ),
          );
        }
      default:
        empty = l10n.audit_waitingSession;
    }
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: children.isEmpty
          ? [Padding(padding: const EdgeInsets.all(16), child: Text(empty))]
          : children,
    );
  }

  Widget _recordCard(String title, {String? subtitle}) => Card(
    margin: const EdgeInsets.only(bottom: 12),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleSmall),
          if (subtitle != null && subtitle.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(subtitle),
          ],
        ],
      ),
    ),
  );

  Future<void> _showEditLessonSheet() async {
    final lesson = _payload.lesson;
    final cubit = _schedulingCubit;
    // Düzenleme yalnız kaynak ders kaydıyla yapılır.
    if (lesson == null || cubit == null) {
      return;
    }

    final base = _payload;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) {
        return BlocProvider<SchedulingCubit>.value(
          value: cubit,
          child: LessonFormSheet(
            teacherUserId: lesson.teacherUserId,
            existingLessons: cubit.state.lessons,
            initialLesson: lesson,
            studentName: base.studentName,
          ),
        );
      },
    );

    final matches = cubit.state.lessons.where((l) => l.id == lesson.id);
    if (matches.isNotEmpty && mounted) {
      setState(() {
        _editedPayload = _payloadFromLesson(matches.first, base);
        _didChange = true;
      });
      await _loadRelated();
    }
  }

  LessonDetailPayload _payloadFromLesson(
    LessonSchedule lesson,
    LessonDetailPayload base,
  ) {
    final start = lesson.startAtUtc.toLocal();
    final end = lesson.endAtUtc.toLocal();
    final isOnline = lesson.lessonFormat.toLowerCase().contains('online');
    String hm(DateTime d) =>
        '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    return LessonDetailPayload(
      studentName: base.studentName,
      subject: lesson.subject,
      dateLabel: _formatTrDate(
        start,
        Localizations.localeOf(context).toString(),
      ),
      timeLabel: '${hm(start)} - ${hm(end)}',
      modeLabel: isOnline
          ? AppLocalizations.of(context).lessonDetail_online
          : AppLocalizations.of(context).lessonDetail_faceToFace,
      accent: base.accent,
      lessonId: lesson.id,
      lessonStatus: lesson.status,
      meetingUrl: lesson.meetingUrl,
      lesson: lesson,
    );
  }
}

class _JoinMeetingCard extends StatelessWidget {
  const _JoinMeetingCard({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () async {
        final opened = await openLessonMeeting(url);
        if (!opened && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                AppLocalizations.of(context).p21schedule_openFailed,
              ),
            ),
          );
        }
      },
      onLongPress: () async {
        await Clipboard.setData(ClipboardData(text: url));
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                AppLocalizations.of(context).lessonDetail_linkCopied,
              ),
            ),
          );
        }
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.accentGreen.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppColors.accentGreen.withValues(alpha: 0.35),
          ),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.accentGreen.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.videocam_rounded,
                color: AppColors.accentGreen,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    AppLocalizations.of(context).lessonDetail_joinMeeting,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    url,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.accentGreen,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              tooltip: AppLocalizations.of(context).p21_copy,
              icon: const Icon(
                Icons.copy_rounded,
                color: AppColors.accentGreen,
                size: 18,
              ),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: url));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        AppLocalizations.of(context).lessonDetail_linkCopied,
                      ),
                    ),
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.payload, this.status, this.started = false});

  final LessonDetailPayload payload;

  /// Dersin guncel durumu ('Planned'/'Completed'/'Cancelled'/'Draft'). Bilinen
  /// her durumda basliga bir durum rozeti eklenir.
  final String? status;

  /// Dersin baslama saati gecmis mi (planli ders "Bekliyor" mu gosterilsin).
  final bool started;

  @override
  Widget build(BuildContext context) {
    final (statusLabel, statusColor, statusIcon) = switch (status) {
      'Completed' => (
        AppLocalizations.of(context).lessonDetail_completed,
        AppColors.accentGreen,
        Icons.check_circle_rounded,
      ),
      'Cancelled' => (
        AppLocalizations.of(context).lessonDetail_cancelled,
        AppColors.accentRed,
        Icons.cancel_rounded,
      ),
      'Draft' => (
        AppLocalizations.of(context).lessonDetail_draft,
        AppColors.textMuted,
        Icons.edit_note_rounded,
      ),
      'Planned' =>
        started
            ? (
                AppLocalizations.of(context).lessonDetail_waiting,
                AppColors.amber,
                Icons.hourglass_bottom_rounded,
              )
            : (
                AppLocalizations.of(context).lessonDetail_planned,
                AppColors.secondary,
                Icons.event_available_rounded,
              ),
      _ => (null, AppColors.textSecondary, Icons.info_outline_rounded),
    };

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.soft,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _Avatar(name: payload.studentName, accent: payload.accent),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        payload.studentName,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (statusLabel != null) ...<Widget>[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(statusIcon, size: 14, color: statusColor),
                            const SizedBox(width: 4),
                            Text(
                              statusLabel,
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                    color: statusColor,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  payload.subject,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    _MetaChip(
                      icon: Icons.calendar_today_rounded,
                      label: payload.dateLabel,
                    ),
                    _MetaChip(
                      icon: Icons.schedule_rounded,
                      label: payload.timeLabel,
                    ),
                    _MetaChip(
                      icon:
                          payload.modeLabel ==
                              AppLocalizations.of(context).lessonDetail_online
                          ? Icons.videocam_rounded
                          : Icons.groups_rounded,
                      label: payload.modeLabel,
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

class _ActionCard extends StatelessWidget {
  const _ActionCard({required this.icon, required this.label, this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 92),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(
                icon,
                color: onTap == null
                    ? AppColors.textSecondary
                    : AppColors.primary,
                size: 20,
              ),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _formatTrDate(DateTime d, String locale) =>
    DateFormat('d MMMM y EEEE', locale).format(d);

class _DetailTabs extends StatelessWidget {
  const _DetailTabs({
    required this.tabs,
    required this.selectedIndex,
    required this.onChanged,
  });

  final List<String> tabs;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 38,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.tabBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: List<Widget>.generate(tabs.length, (index) {
          final selected = index == selectedIndex;
          return Expanded(
            child: GestureDetector(
              onTap: () => onChanged(index),
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? AppColors.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  tabs[index],
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: selected ? Colors.white : AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.tabBackground,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 14, color: AppColors.primary),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.name, required this.accent});

  final String name;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final parts = name.trim().split(RegExp(r'\s+'));
    final initials = parts.length > 1
        ? '${parts.first[0]}${parts.last[0]}'.toUpperCase()
        : name.substring(0, 1).toUpperCase();
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: <Color>[
            accent.withValues(alpha: 0.9),
            accent.withValues(alpha: 0.62),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

Future<bool> openLessonMeeting(
  String value, {
  Future<bool> Function(Uri)? launcher,
}) async {
  final uri = Uri.tryParse(value.trim());
  if (uri == null ||
      !['http', 'https'].contains(uri.scheme) ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty) {
    return false;
  }
  try {
    return await (launcher?.call(uri) ??
        launchUrl(uri, mode: LaunchMode.externalApplication));
  } catch (_) {
    return false;
  }
}
