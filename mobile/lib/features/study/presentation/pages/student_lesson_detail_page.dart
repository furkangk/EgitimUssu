import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/assignments/domain/assignment_contracts.dart';
import 'package:egitim_ussu_mobile/features/assignments/presentation/widgets/lesson_resources_section.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/lesson_sessions/domain/lesson_occurrence_session.dart';
import 'package:egitim_ussu_mobile/features/lesson_sessions/domain/lesson_session_contracts.dart';
import 'package:egitim_ussu_mobile/features/scheduling/domain/scheduling_contracts.dart';
import 'package:egitim_ussu_mobile/features/scheduling/presentation/cubit/student_lesson_requests_cubit.dart';
import 'package:egitim_ussu_mobile/features/scheduling/presentation/scheduling_format.dart';
import 'package:egitim_ussu_mobile/features/scheduling/presentation/widgets/lesson_change_request_sheet.dart';
import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/lessons/lesson_detail_permissions.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/student_scope.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/widgets/study_tab_widgets.dart';
import 'package:egitim_ussu_mobile/features/teacher_profile/domain/teacher_profile_contracts.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/adaptive_card_grid.dart';
import 'package:egitim_ussu_mobile/shared/widgets/role_scaffold.dart';
import 'package:egitim_ussu_mobile/shared/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Ders Detayı — push sayfa (`/student/lessons/:id`, spec §3.4, plan Task 5).
///
/// Ç-06 ile birleşen [LessonSchedule] modelinde öğretmen dersi ile öğrencinin kendi
/// (öğretmensiz) dersi aynı kayıttır; ayrım backend'de `TeacherUserId is null` iledir.
/// Dart tarafında bu alan (`LessonScheduleModel.fromJson`) `null` yerine `''` boş
/// dize kullanır (bkz. `lesson_schedule_model.dart`, `student_teacher_page.dart`
/// `.isNotEmpty` filtresiyle aynı sözleşme) — bu yüzden sahiplik burada
/// `teacherUserId.isEmpty` ile belirlenir; brief'teki `== null` bunun mobil karşılığıdır.
///
/// Öğretmen dersinde (`!isOwn`) öğretmen bilgisi kartı gösterilir, ödev/konu ekleme
/// gizlenir (bkz. [LessonDetailPermissions]); kendi derste tüm hızlı erişimler açıktır.
class StudentLessonDetailPage extends StatefulWidget {
  const StudentLessonDetailPage({
    super.key,
    required this.lessonId,
    this.occurrenceStartAtUtc,
    this.displayStartAtUtc,
  });

  final String lessonId;
  final DateTime? occurrenceStartAtUtc, displayStartAtUtc;

  @override
  State<StudentLessonDetailPage> createState() =>
      _StudentLessonDetailPageState();
}

class _StudentLessonDetailPageState extends State<StudentLessonDetailPage> {
  String? _studentId;
  int _generation = 0;
  late final _requests = StudentLessonRequestsCubit(
    injector<SchedulingRepository>(),
  );
  CalendarOccurrence? _occurrence;
  LessonSession? _relatedSession;
  @override
  void dispose() {
    _requests.close();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant StudentLessonDetailPage old) {
    super.didUpdateWidget(old);
    if (old.lessonId != widget.lessonId ||
        old.occurrenceStartAtUtc != widget.occurrenceStartAtUtc ||
        old.displayStartAtUtc != widget.displayStartAtUtc) {
      _load();
    }
  }

  LessonSchedule? _lesson;

  /// `lesson.teacherUserId.trim().isEmpty` — bir kez `_load`'da hesaplanır,
  /// `_content`'te tekrar hesaplanmaz (tek doğruluk kaynağı, bkz. sınıf
  /// dokümantasyonu üstte).
  bool _isOwn = false;
  TeacherProfile? _teacher;
  List<AssignmentItem> _assignments = const <AssignmentItem>[];
  List<StudyNote> _notes = const <StudyNote>[];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final generation = ++_generation;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final session = context.read<AuthCubit>().state.session;
      final studentId =
          _studentId ??
          await StudentScope.resolve(
            userId: session?.userId ?? '',
            fullName: session?.fullName ?? '',
          );
      final lesson = await injector<SchedulingRepository>().getLesson(
        widget.lessonId,
      );
      if (!mounted || generation != _generation) return;
      if (lesson.studentId != studentId) {
        throw ApiException(
          message: AppLocalizations.of(context).study_lessonNotFound,
          statusCode: 403,
        );
      }
      final bool isOwn = lesson.teacherUserId.trim().isEmpty;
      CalendarOccurrence? occurrence;
      LessonSession? relatedSession;
      final key =
          widget.occurrenceStartAtUtc ??
          (!lesson.isRecurring ? lesson.startAtUtc : null);
      if (key != null) {
        final anchor = widget.displayStartAtUtc ?? key;
        final candidates = await injector<SchedulingRepository>()
            .getStudentCalendar(
              studentId: studentId,
              startAtUtc: anchor.subtract(const Duration(days: 1)),
              endAtUtc: anchor.add(const Duration(days: 2)),
            );
        occurrence = candidates
            .where(
              (o) =>
                  o.entryId == lesson.id &&
                  o.occurrenceKeyUtc.isAtSameMomentAs(key),
            )
            .firstOrNull;
        if (occurrence != null && !isOwn) {
          final from = key.isBefore(occurrence.startAtUtc)
              ? key
              : occurrence.startAtUtc;
          final to = key.isAfter(occurrence.startAtUtc)
              ? key
              : occurrence.startAtUtc;
          final sessions = await injector<LessonSessionRepository>()
              .listStudentSessions(
                studentId,
                dateFromUtc: from.subtract(const Duration(days: 1)),
                dateToUtc: to.add(const Duration(days: 2)),
              );
          relatedSession = findOccurrenceSession(
            sessions,
            studentId: studentId,
            lessonScheduleId: lesson.id,
            teacherUserId: lesson.teacherUserId,
            occurrenceStartAtUtc: key,
          );
        }
      }
      if (!mounted || generation != _generation) return;
      if (!isOwn) await _requests.load(studentId);

      TeacherProfile? teacher;
      if (!isOwn) {
        try {
          teacher = await injector<TeacherRepository>().getProfile(
            lesson.teacherUserId,
          );
        } on ApiException {
          teacher = null; // Profil alınamazsa kart sessizce gizlenir.
        }
      }

      final assignments = await injector<AssignmentRepository>().listByStudent(
        studentId,
      );
      final notes = await injector<StudyRepository>().listNotes(studentId);

      if (!mounted || generation != _generation) return;
      setState(() {
        _occurrence = occurrence;
        _relatedSession = relatedSession;
        _studentId = studentId;
        _lesson = occurrence == null
            ? lesson
            : LessonSchedule(
                id: lesson.id,
                teacherUserId: lesson.teacherUserId,
                studentId: lesson.studentId,
                subject: lesson.subject,
                lessonFormat: lesson.lessonFormat,
                startAtUtc: occurrence.startAtUtc,
                endAtUtc: occurrence.endAtUtc,
                timeZone: lesson.timeZone,
                status: occurrence.completed ? 'Completed' : lesson.status,
                recurrenceRule: lesson.recurrenceRule,
                reminderOffsetMinutes: lesson.reminderOffsetMinutes,
                locationLabel: lesson.locationLabel,
                meetingUrl: lesson.meetingUrl,
                notes: lesson.notes,
                occurrenceStartAtUtc: occurrence.occurrenceKeyUtc,
              );
        _isOwn = isOwn;
        _teacher = teacher;
        _assignments = assignments;
        _notes = notes;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (mounted && generation == _generation) {
        setState(() {
          _error = e.message;
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return RoleScaffold(
      semanticTitle: AppLocalizations.of(context).lessonDetail_title,
      body: SafeArea(
        top: false,
        bottom: false,
        child: _loading
            ? LoadingStateView(
                message: AppLocalizations.of(context).study_loadingLesson,
              )
            : _error != null
            ? ErrorStateView(message: _error!, onRetry: _load)
            : _content(),
      ),
    );
  }

  Widget _content() {
    final lesson = _lesson;
    if (lesson == null) {
      return ErrorStateView(
        message: AppLocalizations.of(context).study_lessonNotFound,
      );
    }
    final bool isOwn = _isOwn;
    final perms = LessonDetailPermissions.forOwnership(isOwn);
    final studentId = _studentId ?? '';

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
        children: <Widget>[
          if (_occurrence != null || !lesson.isRecurring)
            _HeaderCard(lesson: lesson, isOwn: isOwn)
          else
            Text(lesson.subject, style: Theme.of(context).textTheme.titleLarge),
          if (!isOwn) _requestSection(lesson, studentId),
          if (!isOwn) ...<Widget>[
            const SizedBox(height: 14),
            _TeacherCard(teacher: _teacher),
          ],
          if (studentId.isNotEmpty) ...<Widget>[
            const SizedBox(height: 20),
            StudySectionHeader(
              title: AppLocalizations.of(context).study_quickAccess,
            ),
            const SizedBox(height: 12),
            _QuickAccessGrid(
              lesson: lesson,
              perms: perms,
              studentId: studentId,
            ),
          ],
          const SizedBox(height: 24),
          _AssignmentsSection(items: _assignments),
          const SizedBox(height: 24),
          _NotesSection(notes: _notes, lesson: lesson, studentId: studentId),
          if (studentId.isNotEmpty) ...<Widget>[
            const SizedBox(height: 24),
            // M06-1: öğretmenin bu derse (veya tüm öğrencilerine) paylaştığı kaynaklar.
            if (_relatedSession != null)
              LessonResourcesSection(
                key: ValueKey(_relatedSession!.id),
                studentId: studentId,
                teacherUserId: lesson.teacherUserId,
                lessonSessionId: _relatedSession!.id,
              )
            else
              Text(AppLocalizations.of(context).p21request_noResources),
          ],
        ],
      ),
    );
  }

  Widget _requestSection(LessonSchedule lesson, String studentId) {
    final l = AppLocalizations.of(context);
    final occurrence = _occurrence;
    if (occurrence == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.p21request_choose),
          OutlinedButton(
            onPressed: () => context.push('/student/calendar'),
            child: Text(l.p21request_calendar),
          ),
        ],
      );
    }
    return BlocBuilder<StudentLessonRequestsCubit, StudentLessonRequestsState>(
      bloc: _requests,
      builder: (context, state) {
        final rows = state.items
            .where(
              (r) =>
                  r.lessonScheduleId == lesson.id &&
                  r.occurrenceStartAtUtc?.isAtSameMomentAs(
                        occurrence.occurrenceKeyUtc,
                      ) ==
                      true,
            )
            .toList();
        final pending = rows.any((r) => r.status == 'Pending');
        final canRequest =
            !occurrence.completed &&
            occurrence.startAtUtc.isAfter(DateTime.now().toUtc()) &&
            lesson.status != 'Cancelled';
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (state.loading || state.saving) const LinearProgressIndicator(),
            if (state.error != null)
              ErrorStateView(
                message: state.error!,
                retryLabel: l.p21schedule_refresh,
                onRetry: () => _requests.load(studentId),
              ),
            for (final row in rows)
              Text(
                row.status == 'Pending'
                    ? l.p21request_pending
                    : row.status == 'Accepted'
                    ? l.p21request_accepted
                    : l.p21request_rejected,
              ),
            if (canRequest)
              Wrap(
                spacing: 12,
                children: [
                  for (final kind in LessonChangeRequestKind.values)
                    OutlinedButton(
                      onPressed:
                          pending ||
                              state.loading ||
                              state.saving ||
                              state.error != null
                          ? null
                          : () async {
                              final changed = await showModalBottomSheet<bool>(
                                context: context,
                                isScrollControlled: true,
                                builder: (_) => LessonChangeRequestSheet(
                                  studentId: studentId,
                                  occurrence: occurrence,
                                  kind: kind,
                                  cubit: _requests,
                                ),
                              );
                              if (changed == true && mounted) await _load();
                            },
                      child: Text(
                        kind == LessonChangeRequestKind.cancel
                            ? l.p21request_cancel
                            : l.p21request_reschedule,
                      ),
                    ),
                ],
              ),
          ],
        );
      },
    );
  }
}

String _lessonFormatLabel(BuildContext context, String format) =>
    switch (format) {
      'InPerson' => AppLocalizations.of(context).lessonSessions_inPerson,
      'Online' => AppLocalizations.of(context).lessonDetail_online,
      _ => AppLocalizations.of(context).teacherProfile_onlineInPerson,
    };

String _statusLabel(BuildContext context, String status) => switch (status) {
  'Completed' => AppLocalizations.of(context).p19list_completed,
  'Cancelled' => AppLocalizations.of(context).lessonSessions_cancelledStatus,
  'Planned' => AppLocalizations.of(context).lessonSessions_planned,
  _ => status,
};

Color _statusColor(String status) => switch (status) {
  'Completed' => AppColors.accentGreen,
  'Cancelled' => AppColors.accentRed,
  _ => AppColors.accentBlue,
};

/// Başlık kartı — ders adı, tarih/saat, tür (yalnız öğretmen dersinde; kendi derste
/// [LessonSchedule.lessonFormat] backend'de yoktur, bkz. sınıf dokümantasyonu), sahiplik
/// rozeti, durum.
class _HeaderCard extends StatelessWidget {
  const _HeaderCard({required this.lesson, required this.isOwn});

  final LessonSchedule lesson;
  final bool isOwn;

  @override
  Widget build(BuildContext context) {
    final DateTime startLocal = lesson.startAtUtc.toLocal();
    final bool hasLocation = (lesson.locationLabel ?? '').trim().isNotEmpty;
    final bool hasMeetingUrl = (lesson.meetingUrl ?? '').trim().isNotEmpty;

    return StudyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  lesson.subject,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              StudyOwnershipBadge(isOwn: isOwn),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              const Icon(
                Icons.event_rounded,
                size: 15,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${SchedulingFormat.dayHeader(startLocal)} · '
                  '${SchedulingFormat.timeRange(lesson.startAtUtc, lesson.endAtUtc)}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _statusColor(lesson.status).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  _statusLabel(context, lesson.status),
                  style: TextStyle(
                    color: _statusColor(lesson.status),
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          // Ders tür/konum yalnızca öğretmen dersinde anlamlıdır — kendi (self) derste
          // backend LessonFormat taşımaz (bkz. sınıf dokümantasyonu üstte).
          if (!isOwn) ...<Widget>[
            const SizedBox(height: 12),
            const Divider(height: 1, color: AppColors.divider),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Icon(
                  lesson.lessonFormat == 'InPerson'
                      ? Icons.location_on_rounded
                      : Icons.videocam_rounded,
                  size: 15,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 6),
                Text(
                  _lessonFormatLabel(context, lesson.lessonFormat),
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            if (hasLocation) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                lesson.locationLabel!,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12.5,
                ),
              ),
            ],
            if (hasMeetingUrl) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                lesson.meetingUrl!,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

/// Öğretmen bilgisi kartı — yalnız öğretmen dersinde gösterilir; profil alınamazsa
/// (ör. ağ hatası) kart tamamen gizlenir (bkz. `_load`).
class _TeacherCard extends StatelessWidget {
  const _TeacherCard({required this.teacher});

  final TeacherProfile? teacher;

  @override
  Widget build(BuildContext context) {
    final t = teacher;
    if (t == null) return const SizedBox.shrink();
    final List<String> parts = t.fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((String p) => p.isNotEmpty)
        .toList();
    final String initials = parts.isEmpty
        ? '?'
        : parts.length == 1
        ? parts.first.substring(0, 1).toUpperCase()
        : (parts.first.substring(0, 1) + parts.last.substring(0, 1))
              .toUpperCase();

    return StudyCard(
      child: Row(
        children: <Widget>[
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.primaryLight,
              shape: BoxShape.circle,
            ),
            child: Text(
              initials,
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        t.fullName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    if (t.isVerified) ...<Widget>[
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.verified_rounded,
                        color: AppColors.accentBlue,
                        size: 15,
                      ),
                    ],
                  ],
                ),
                if (t.subject.trim().isNotEmpty) ...<Widget>[
                  const SizedBox(height: 2),
                  Text(
                    t.subject,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Hızlı erişim kartları — Not/Test/Deneme her zaman açık; Ödev/Konu etiketi ve hedefi
/// yetkiye göre değişir (brief Step 5, madde 3). Öğrenci ödev **oluşturamaz** (yalnız
/// öğretmen atar, bkz. `AssignmentRepository` — create metodu yok); bu yüzden "ekle" ve
/// "teslim et" aynı `/student/assignments` sayfasına gider (gerçek yetenek budur).
class _QuickAccessGrid extends StatelessWidget {
  const _QuickAccessGrid({
    required this.lesson,
    required this.perms,
    required this.studentId,
  });

  final LessonSchedule lesson;
  final LessonDetailPermissions perms;
  final String studentId;

  @override
  Widget build(BuildContext context) {
    if (studentId.isEmpty) return const SizedBox.shrink();
    return AdaptiveCardGrid(
      children: <Widget>[
        StudyQuickAccessCard(
          icon: Icons.sticky_note_2_rounded,
          color: AppColors.accentOrange,
          label: AppLocalizations.of(context).finance_not,
          onTap: () => context.push('/study/notes?studentId=$studentId'),
        ),
        StudyQuickAccessCard(
          icon: Icons.fact_check_rounded,
          color: AppColors.accentBlue,
          label: AppLocalizations.of(context).study_test,
          onTap: () => context.push('/study/test?studentId=$studentId'),
        ),
        StudyQuickAccessCard(
          icon: Icons.emoji_events_rounded,
          color: AppColors.accentTeal,
          label: AppLocalizations.of(context).study_practiceExam,
          onTap: () => context.push('/study/test?studentId=$studentId'),
        ),
        StudyQuickAccessCard(
          icon: Icons.assignment_turned_in_rounded,
          color: AppColors.primary,
          label: perms.canAddHomework
              ? AppLocalizations.of(context).study_addAssignment
              : AppLocalizations.of(context).study_submitAssignment,
          onTap: () => context.push('/student/assignments'),
        ),
        StudyQuickAccessCard(
          icon: Icons.menu_book_rounded,
          color: AppColors.accentGreen,
          label: perms.canAddTopic
              ? AppLocalizations.of(context).study_addTopic
              : AppLocalizations.of(context).study_topic,
          onTap: () => context.push('/study/catalog?studentId=$studentId'),
        ),
      ],
    );
  }
}

/// Ödev listesi — `AssignmentItem`'da `lessonId` alanı yok (yalnız öğretmen atar, ders
/// bazlı bağ backend'de tutulmaz); bu yüzden derse özgü filtre uygulanamaz, öğrencinin
/// tüm ödevleri kısa önizleme olarak gösterilir.
class _AssignmentsSection extends StatelessWidget {
  const _AssignmentsSection({required this.items});

  final List<AssignmentItem> items;

  @override
  Widget build(BuildContext context) {
    final List<AssignmentItem> pending = items
        .where(
          (AssignmentItem a) =>
              a.status != 'Completed' && a.status != 'Cancelled',
        )
        .toList();
    final List<AssignmentItem> preview = pending.take(3).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        StudySectionHeader(
          title: AppLocalizations.of(context).study_myPendingAssignments,
          action: StudySectionAction(
            label: AppLocalizations.of(context).p19list_all,
            onTap: () => context.push('/student/assignments'),
          ),
        ),
        const SizedBox(height: 12),
        if (preview.isEmpty)
          StudyCard(
            child: Text(
              AppLocalizations.of(context).study_youHaveNoPendingAssignments,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          )
        else
          ...preview.map(
            (AssignmentItem a) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _AssignmentTile(item: a),
            ),
          ),
      ],
    );
  }
}

class _AssignmentTile extends StatelessWidget {
  const _AssignmentTile({required this.item});

  final AssignmentItem item;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => context.push('/student/assignments'),
      child: StudyCard(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: <Widget>[
            const Icon(
              Icons.assignment_rounded,
              color: AppColors.primary,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                item.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

/// Not listesi — dersle eşleşen `StudyNote` (best-effort, `subject` metin eşleşmesiyle).
class _NotesSection extends StatelessWidget {
  const _NotesSection({
    required this.notes,
    required this.lesson,
    required this.studentId,
  });

  final List<StudyNote> notes;
  final LessonSchedule lesson;
  final String studentId;

  @override
  Widget build(BuildContext context) {
    final String subject = lesson.subject.trim().toLowerCase();
    final List<StudyNote> matched =
        notes
            .where(
              (StudyNote n) =>
                  (n.subject ?? '').trim().toLowerCase() == subject,
            )
            .toList()
          ..sort(
            (StudyNote a, StudyNote b) =>
                b.updatedOnUtc.compareTo(a.updatedOnUtc),
          );
    final List<StudyNote> preview = matched.take(3).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        StudySectionHeader(
          title: AppLocalizations.of(context).study_mySubjectNotes,
          action: StudySectionAction(
            label: AppLocalizations.of(context).study_allMyNotes,
            onTap: () => context.push('/study/notes?studentId=$studentId'),
          ),
        ),
        const SizedBox(height: 12),
        if (preview.isEmpty)
          StudyCard(
            child: Text(
              AppLocalizations.of(context).study_youHaveNoNotesForThisSubject,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          )
        else
          ...preview.map(
            (StudyNote n) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: StudyCard(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      n.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      n.body,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12.5,
                      ),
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
