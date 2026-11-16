import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/core/theme/app_shadows.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/lesson_sessions/domain/lesson_session_contracts.dart';
import 'package:egitim_ussu_mobile/features/lesson_sessions/domain/scheduled_session_completion.dart';
import 'package:egitim_ussu_mobile/features/lesson_sessions/presentation/pages/lesson_detail_page.dart';
import 'package:egitim_ussu_mobile/features/scheduling/domain/scheduling_contracts.dart';
import 'package:egitim_ussu_mobile/features/scheduling/presentation/cubit/scheduling_cubit.dart';
import 'package:egitim_ussu_mobile/features/scheduling/presentation/cubit/scheduling_state.dart';
import 'package:egitim_ussu_mobile/features/scheduling/presentation/widgets/lesson_form_sheet.dart';
import 'package:egitim_ussu_mobile/features/students/presentation/cubit/students_cubit.dart';
import 'package:egitim_ussu_mobile/features/students/presentation/cubit/students_state.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/app_bottom_nav.dart';
import 'package:egitim_ussu_mobile/shared/widgets/app_page_header.dart';
import 'package:egitim_ussu_mobile/shared/widgets/state_views.dart';
import 'package:egitim_ussu_mobile/shared/widgets/teacher_program_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class LessonSessionsPage extends StatefulWidget {
  const LessonSessionsPage({
    super.key,
    this.openCreateOnStart = false,
    this.embedded = false,
  });

  final bool openCreateOnStart;
  final bool embedded;

  @override
  State<LessonSessionsPage> createState() => _LessonSessionsPageState();
}

class _LessonSessionsPageState extends State<LessonSessionsPage> {
  List<String> get _tabs => [
    AppLocalizations.of(context).lessonSessions_upcoming,
    AppLocalizations.of(context).lessonSessions_past,
    AppLocalizations.of(context).lessonSessions_cancelled,
  ];
  bool _completionBusy = false;
  final _completedOccurrences = <(String, DateTime)>{};

  int _selectedTab = 0;
  bool _didOpenInitialCreate = false;

  late final SchedulingCubit _schedulingCubit = SchedulingCubit.create();
  late final StudentsCubit _studentsCubit = StudentsCubit.create();
  Future<void>? _loadFuture;
  bool _wasActive = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final active = !widget.embedded || TeacherProgramScope.isActive(context, 1);
    if (_loadFuture == null || (active && !_wasActive)) {
      final userId = context.read<AuthCubit>().state.session?.userId ?? '';
      _loadFuture = Future.wait([
        _schedulingCubit.loadForCalendar(userId),
        _studentsCubit.load(userId),
      ]);
    }
    _wasActive = active;
  }

  @override
  void didUpdateWidget(LessonSessionsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.openCreateOnStart && !oldWidget.openCreateOnStart) {
      _didOpenInitialCreate = false;
    }
  }

  @override
  void dispose() {
    _schedulingCubit.close();
    _studentsCubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = context.select((AuthCubit cubit) => cubit.state.session);
    final teacherUserId = session?.userId ?? '';
    final teacherName = session?.fullName.trim().isNotEmpty == true
        ? session!.fullName
        : AppLocalizations.of(context).lessonSessions_teacher;

    return MultiBlocProvider(
      providers: [
        BlocProvider<SchedulingCubit>.value(value: _schedulingCubit),
        BlocProvider<StudentsCubit>.value(value: _studentsCubit),
      ],
      child: Builder(
        builder: (ctx) {
          if (widget.openCreateOnStart &&
              !_didOpenInitialCreate &&
              _wasActive) {
            _didOpenInitialCreate = true;
            WidgetsBinding.instance.addPostFrameCallback((_) async {
              await _loadFuture;
              if (!ctx.mounted) return;
              if (!_wasActive) {
                _didOpenInitialCreate = false;
                return;
              }
              await _showCreateLessonSheet(
                context: ctx,
                teacherUserId: teacherUserId,
              );
            });
          }
          return Scaffold(
            backgroundColor: AppColors.background,
            body: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: Column(
                  children: <Widget>[
                    if (!widget.embedded)
                      AppPageHeader(
                        title: teacherName,
                        subtitle: AppLocalizations.of(
                          context,
                        ).lessonSessions_title,
                      ),
                    if (!widget.embedded) const SizedBox(height: 12),
                    _EgitimUssuTabBar(
                      tabs: _tabs,
                      selectedIndex: _selectedTab,
                      onChanged: (index) =>
                          setState(() => _selectedTab = index),
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: BlocConsumer<SchedulingCubit, SchedulingState>(
                        listenWhen: (prev, curr) =>
                            prev.successMessage != curr.successMessage ||
                            prev.errorMessage != curr.errorMessage,
                        listener: (context, schedulingState) {
                          final message =
                              schedulingState.errorMessage ??
                              schedulingState.successMessage;
                          if (message == null) return;
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              SnackBar(
                                content: Text(message),
                                behavior: SnackBarBehavior.floating,
                                backgroundColor:
                                    schedulingState.errorMessage != null
                                    ? AppColors.accentRed
                                    : AppColors.accentGreen,
                              ),
                            );
                        },
                        builder: (context, schedulingState) =>
                            BlocBuilder<StudentsCubit, StudentsState>(
                              builder: (context, studentsState) =>
                                  AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 180),
                                    switchInCurve: Curves.easeOut,
                                    switchOutCurve: Curves.easeOut,
                                    child: KeyedSubtree(
                                      key: ValueKey<int>(_selectedTab),
                                      child: _buildContent(
                                        context,
                                        schedulingState,
                                        studentsState,
                                      ),
                                    ),
                                  ),
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            floatingActionButton: FloatingActionButton.extended(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              onPressed: () => _showCreateLessonSheet(
                context: ctx,
                teacherUserId: teacherUserId,
              ),
              icon: const Icon(Icons.add_rounded),
              label: Text(AppLocalizations.of(context).lessonSessions_add),
            ),
            bottomNavigationBar: widget.embedded
                ? null
                : const AppBottomNav(current: AppNavTab.lessons),
          );
        },
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    SchedulingState schedulingState,
    StudentsState studentsState,
  ) {
    if (schedulingState.isLoading && schedulingState.lessons.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (schedulingState.errorMessage != null &&
        schedulingState.lessons.isEmpty) {
      return SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 96),
        child: ErrorStateView(
          message: schedulingState.errorMessage!,
          retryLabel: AppLocalizations.of(context).program_retry,
          onRetry: () => _schedulingCubit.loadForCalendar(
            context.read<AuthCubit>().state.session?.userId ?? '',
          ),
        ),
      );
    }

    void onComplete(_LessonCardData data) {
      final lesson = data.lesson;
      if (lesson == null) return;
      _completeOccurrence(context, lesson);
    }

    final isBusy = schedulingState.isSaving || _completionBusy;

    final now = DateTime.now().toUtc();
    final namesById = <String, String>{
      for (final s in studentsState.students) s.id: s.fullName,
    };

    final upcoming =
        schedulingState.lessons
            .where((l) => l.startAtUtc.isAfter(now) && l.status != 'Cancelled')
            .toList()
          ..sort((a, b) => a.startAtUtc.compareTo(b.startAtUtc));

    final past =
        schedulingState.lessons
            .where((l) => !l.startAtUtc.isAfter(now) && l.status != 'Cancelled')
            .toList()
          ..sort((a, b) => b.startAtUtc.compareTo(a.startAtUtc));

    final cancelled =
        schedulingState.lessons.where((l) => l.status == 'Cancelled').toList()
          ..sort((a, b) => b.startAtUtc.compareTo(a.startAtUtc));

    final visible = switch (_selectedTab) {
      0 => upcoming,
      1 => past,
      _ => cancelled,
    };
    if (visible.isEmpty) {
      return LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 96),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (constraints.maxHeight - 96).clamp(0, double.infinity),
            ),
            child: EmptyStateView(
              title: AppLocalizations.of(context).dashboard_lessonsEmptyTitle,
              subtitle: AppLocalizations.of(context).program_emptyFilter,
            ),
          ),
        ),
      );
    }

    switch (_selectedTab) {
      case 0:
        return _DateGroupedLessonsView(
          lessons: upcoming.map((l) => _toCardData(l, namesById)).toList(),
          onComplete: onComplete,
          isBusy: isBusy,
        );
      case 1:
        return _LessonListView(
          lessons: past.map((l) => _toCardData(l, namesById)).toList(),
          onComplete: onComplete,
          isBusy: isBusy,
        );
      case 2:
        return _LessonListView(
          lessons: cancelled.map((l) => _toCardData(l, namesById)).toList(),
        );
      default:
        return const SizedBox.shrink();
    }
  }

  _LessonCardData _toCardData(LessonSchedule l, Map<String, String> namesById) {
    final studentName =
        namesById[l.studentId] ??
        AppLocalizations.of(context).lessonSessions_student;
    final isOnline = l.lessonFormat.toLowerCase().contains('online');
    final start = l.startAtUtc.toLocal();
    final end = l.endAtUtc.toLocal();
    String fmt(DateTime dt) =>
        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    final modeStr = isOnline
        ? AppLocalizations.of(context).lessonDetail_online
        : AppLocalizations.of(context).lessonSessions_inPerson;
    final levelAndMode = (l.locationLabel != null && l.locationLabel != modeStr)
        ? '$modeStr · ${l.locationLabel}'
        : modeStr;
    return _LessonCardData(
      student: studentName,
      subject: l.subject,
      timeRange: '${fmt(start)} - ${fmt(end)}',
      levelAndMode: levelAndMode,
      date: _LessonDate(start.year, start.month, start.day),
      accent: _accentForStudentId(l.studentId),
      isOnline: isOnline,
      meetingUrl: l.meetingUrl,
      lesson: l,
      completed: _completedOccurrences.contains((l.id, l.occurrenceKeyUtc)),
    );
  }

  static Color _accentForStudentId(String studentId) {
    const colors = <Color>[
      AppColors.accentBlue,
      AppColors.accentGreen,
      AppColors.amber,
      AppColors.accentTeal,
      AppColors.accentRed,
    ];
    return colors[studentId.hashCode.abs() % colors.length];
  }

  Future<void> _completeOccurrence(
    BuildContext context,
    LessonSchedule lesson,
  ) async {
    if (_completionBusy) return;
    setState(() => _completionBusy = true);
    try {
      await completeScheduledSession(
        injector<LessonSessionRepository>(),
        lesson,
      );
      if (!mounted || !context.mounted) return;
      setState(
        () => _completedOccurrences.add((lesson.id, lesson.occurrenceKeyUtc)),
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context).lessonSessions_completedMessage,
          ),
        ),
      );
    } on ApiException catch (error) {
      if (!mounted || !context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _completionBusy = false);
    }
  }

  Future<void> _showCreateLessonSheet({
    required BuildContext context,
    required String teacherUserId,
  }) async {
    final schedulingCubit = context.read<SchedulingCubit>();
    final students = context.read<StudentsCubit>().state.students;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) {
        return BlocProvider<SchedulingCubit>.value(
          value: schedulingCubit,
          child: LessonFormSheet(
            teacherUserId: teacherUserId,
            students: students,
            existingLessons: schedulingCubit.state.lessons,
          ),
        );
      },
    );
    if (mounted) {
      schedulingCubit.loadForCalendar(teacherUserId);
    }
  }
}

class _EgitimUssuTabBar extends StatelessWidget {
  const _EgitimUssuTabBar({
    required this.tabs,
    required this.selectedIndex,
    required this.onChanged,
  });

  final List<String> tabs;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final scrollable = MediaQuery.textScalerOf(context).scale(12) > 16;
    final buttons = List<Widget>.generate(tabs.length, (index) {
      final isSelected = index == selectedIndex;
      final button = Semantics(
        selected: isSelected,
        button: true,
        child: InkWell(
          onTap: () => onChanged(index),
          borderRadius: BorderRadius.circular(10),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            constraints: const BoxConstraints(minHeight: 48),
            padding: EdgeInsets.symmetric(
              horizontal: scrollable ? 16 : 4,
              vertical: 8,
            ),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isSelected ? AppColors.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              tabs[index],
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected ? Colors.white : AppColors.textSecondary,
              ),
            ),
          ),
        ),
      );
      return scrollable ? button : Expanded(child: button);
    });
    final row = Row(mainAxisSize: MainAxisSize.min, children: buttons);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.tabBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: scrollable
          ? SingleChildScrollView(scrollDirection: Axis.horizontal, child: row)
          : row,
    );
  }
}

class _DateGroupedLessonsView extends StatelessWidget {
  const _DateGroupedLessonsView({
    required this.lessons,
    this.onComplete,
    this.isBusy = false,
  });

  final List<_LessonCardData> lessons;
  final ValueChanged<_LessonCardData>? onComplete;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    final grouped = <_LessonDate, List<_LessonCardData>>{};
    for (final lesson in lessons) {
      grouped.putIfAbsent(lesson.date, () => <_LessonCardData>[]).add(lesson);
    }

    final dates = grouped.keys.toList()
      ..sort((a, b) => a.asDateTime.compareTo(b.asDateTime));

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 120),
      itemCount: dates.length,
      itemBuilder: (context, index) {
        final date = dates[index];
        final items = grouped[date]!;
        return Padding(
          padding: EdgeInsets.only(bottom: index == dates.length - 1 ? 0 : 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                date.formattedLabel(context),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              ...List<Widget>.generate(items.length, (itemIndex) {
                final lesson = items[itemIndex];
                return Padding(
                  padding: EdgeInsets.only(
                    bottom: itemIndex == items.length - 1 ? 0 : 12,
                  ),
                  child: _LessonTimelineCard(
                    data: lesson,
                    onTap: () => _openDetail(context, lesson),
                    onComplete: onComplete == null
                        ? null
                        : () => onComplete!(lesson),
                    isBusy: isBusy,
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }

  Future<void> _openDetail(BuildContext context, _LessonCardData lesson) async {
    final changed = await context.push<bool>(
      '/lesson-sessions/detail',
      extra: LessonDetailPayload(
        studentName: lesson.student,
        subject: lesson.subject,
        dateLabel: lesson.date.formattedLabel(context),
        timeLabel: lesson.timeRange,
        modeLabel: lesson.isOnline
            ? AppLocalizations.of(context).lessonDetail_online
            : AppLocalizations.of(context).lessonSessions_inPerson,
        accent: lesson.accent,
        meetingUrl: lesson.meetingUrl,
        lessonId: lesson.lesson?.id,
        lessonStatus: lesson.completed ? 'Completed' : lesson.lesson?.status,
        lesson: lesson.lesson,
      ),
    );
    if (changed == true && context.mounted) {
      final teacherUserId =
          context.read<AuthCubit>().state.session?.userId ?? '';
      await context.read<SchedulingCubit>().loadForCalendar(teacherUserId);
    }
  }
}

class _LessonListView extends StatelessWidget {
  const _LessonListView({
    required this.lessons,
    this.onComplete,
    this.isBusy = false,
  });

  final List<_LessonCardData> lessons;
  final ValueChanged<_LessonCardData>? onComplete;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 120),
      itemCount: lessons.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final lesson = lessons[index];
        return _LessonTimelineCard(
          data: lesson,
          showDate: true,
          onTap: () => _openDetail(context, lesson),
          onComplete: onComplete == null ? null : () => onComplete!(lesson),
          isBusy: isBusy,
        );
      },
    );
  }

  Future<void> _openDetail(BuildContext context, _LessonCardData lesson) async {
    final changed = await context.push<bool>(
      '/lesson-sessions/detail',
      extra: LessonDetailPayload(
        studentName: lesson.student,
        subject: lesson.subject,
        dateLabel: lesson.date.formattedLabel(context),
        timeLabel: lesson.timeRange,
        modeLabel: lesson.isOnline
            ? AppLocalizations.of(context).lessonDetail_online
            : AppLocalizations.of(context).lessonSessions_inPerson,
        accent: lesson.accent,
        meetingUrl: lesson.meetingUrl,
        lessonId: lesson.lesson?.id,
        lessonStatus: lesson.completed ? 'Completed' : lesson.lesson?.status,
        lesson: lesson.lesson,
      ),
    );
    if (changed == true && context.mounted) {
      final teacherUserId =
          context.read<AuthCubit>().state.session?.userId ?? '';
      await context.read<SchedulingCubit>().loadForCalendar(teacherUserId);
    }
  }
}

class _LessonTimelineCard extends StatelessWidget {
  const _LessonTimelineCard({
    required this.data,
    this.showDate = false,
    this.onTap,
    this.onComplete,
    this.isBusy = false,
  });

  final _LessonCardData data;
  final bool showDate;
  final VoidCallback? onTap;

  /// Karttan hizli "Dersi Tamamla" aksiyonu. null ise buton gosterilmez
  /// (or. iptal sekmesi).
  final VoidCallback? onComplete;

  /// Tamamlama isteği surerken butonu kilitler ve spinner gosterir.
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    final status = _LessonStatusView.of(
      context,
      data.completed ? 'Completed' : data.lesson?.status,
      data.lesson,
    );
    final canComplete = status.isCompletable && onComplete != null;

    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.border),
          boxShadow: AppShadows.soft,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _AvatarCircle(label: data.student, accent: data.accent),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        data.student,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        data.subject,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        showDate
                            ? '${data.date.formattedLabel(context)} - ${data.timeRange}'
                            : data.timeRange,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        data.levelAndMode,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                _StatusChip(status: status),
              ],
            ),
            if (canComplete) ...<Widget>[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.accentGreen,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: isBusy ? null : onComplete,
                  icon: isBusy
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(
                          Icons.check_circle_outline_rounded,
                          size: 18,
                        ),
                  label: Text(
                    AppLocalizations.of(context).lessonDetail_complete,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Bir dersin durumunu (renk + etiket + ikon) ve tamamlanabilirligini tarif eder.
class _LessonStatusView {
  const _LessonStatusView({
    required this.label,
    required this.color,
    required this.icon,
    required this.isCompletable,
  });

  final String label;
  final Color color;
  final IconData icon;
  final bool isCompletable;

  /// [status] ham backend durumu ('Planned'/'Completed'/'Cancelled'/'Draft').
  /// Planli ve baslama saati gecmis dersler "tamamlanabilir" sayilir.
  factory _LessonStatusView.of(
    BuildContext context,
    String? status,
    LessonSchedule? lesson,
  ) {
    switch (status) {
      case 'Completed':
        return _LessonStatusView(
          label: AppLocalizations.of(context).lessonSessions_completed,
          color: AppColors.accentGreen,
          icon: Icons.check_circle_rounded,
          isCompletable: false,
        );
      case 'Cancelled':
        return _LessonStatusView(
          label: AppLocalizations.of(context).lessonSessions_cancelledStatus,
          color: AppColors.accentRed,
          icon: Icons.cancel_rounded,
          isCompletable: false,
        );
      case 'Draft':
        return _LessonStatusView(
          label: AppLocalizations.of(context).lessonSessions_draft,
          color: AppColors.textMuted,
          icon: Icons.edit_note_rounded,
          isCompletable: false,
        );
      default:
        final started =
            lesson != null &&
            !lesson.startAtUtc.isAfter(DateTime.now().toUtc());
        if (started) {
          return _LessonStatusView(
            label: AppLocalizations.of(context).lessonSessions_pending,
            color: AppColors.amber,
            icon: Icons.hourglass_bottom_rounded,
            isCompletable: true,
          );
        }
        return _LessonStatusView(
          label: AppLocalizations.of(context).lessonSessions_planned,
          color: AppColors.secondary,
          icon: Icons.event_available_rounded,
          isCompletable: false,
        );
    }
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final _LessonStatusView status;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: status.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(status.icon, size: 14, color: status.color),
          const SizedBox(width: 4),
          Text(
            status.label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: status.color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _AvatarCircle extends StatelessWidget {
  const _AvatarCircle({required this.label, required this.accent});

  final String label;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final parts = label.trim().split(RegExp(r'\s+'));
    final initials = parts.length > 1
        ? '${parts.first[0]}${parts.last[0]}'.toUpperCase()
        : label.substring(0, 1).toUpperCase();
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: <Color>[
            accent.withValues(alpha: 0.92),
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
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _LessonCardData {
  const _LessonCardData({
    required this.student,
    required this.subject,
    required this.timeRange,
    required this.levelAndMode,
    required this.date,
    required this.accent,
    this.isOnline = false,
    this.meetingUrl,
    this.lesson,
    this.completed = false,
  });

  final String student;
  final String subject;
  final String timeRange;
  final String levelAndMode;
  final _LessonDate date;
  final Color accent;
  final bool isOnline;
  final String? meetingUrl;
  final LessonSchedule? lesson;
  final bool completed;
}

class _LessonDate {
  const _LessonDate(this.year, this.month, this.day);

  final int year;
  final int month;
  final int day;

  DateTime get asDateTime => DateTime(year, month, day);

  String formattedLabel(BuildContext context) => DateFormat.yMMMMEEEEd(
    Localizations.localeOf(context).toString(),
  ).format(asDateTime);

  @override
  bool operator ==(Object other) {
    return other is _LessonDate &&
        other.year == year &&
        other.month == month &&
        other.day == day;
  }

  @override
  int get hashCode => Object.hash(year, month, day);
}
