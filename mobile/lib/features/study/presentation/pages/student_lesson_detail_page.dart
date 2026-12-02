import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/assignments/domain/assignment_contracts.dart';
import 'package:egitim_ussu_mobile/features/assignments/presentation/pages/student_assignments_page.dart'
    show StudentAssignmentArgs;
import 'package:egitim_ussu_mobile/features/assignments/presentation/widgets/lesson_resources_section.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/lesson_sessions/domain/lesson_occurrence_session.dart';
import 'package:egitim_ussu_mobile/features/lesson_sessions/domain/lesson_session_contracts.dart';
import 'package:egitim_ussu_mobile/features/lesson_sessions/presentation/pages/lesson_detail_page.dart'
    show openLessonMeeting;
import 'package:egitim_ussu_mobile/features/messaging/domain/messaging_contracts.dart'
    show kParticipantRoleTeacher;
import 'package:egitim_ussu_mobile/features/messaging/presentation/open_conversation_action.dart';
import 'package:egitim_ussu_mobile/features/scheduling/domain/scheduling_contracts.dart';
import 'package:egitim_ussu_mobile/features/scheduling/presentation/cubit/student_lesson_requests_cubit.dart';
import 'package:egitim_ussu_mobile/features/scheduling/presentation/scheduling_format.dart';
import 'package:egitim_ussu_mobile/features/scheduling/presentation/widgets/lesson_change_request_sheet.dart';
import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/pages/test_entry_page.dart'
    show kTestTypeTopic;
import 'package:egitim_ussu_mobile/features/study/presentation/student_scope.dart';
import 'package:egitim_ussu_mobile/features/teacher_profile/domain/teacher_profile_contracts.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/role_scaffold.dart';
import 'package:egitim_ussu_mobile/shared/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' as intl;

/// Ders Detayı — push sayfa (`/student/lessons/:id`, spec §3.4, plan Task 5).
///
/// Ç-06 ile birleşen [LessonSchedule] modelinde öğretmen dersi ile öğrencinin kendi
/// (öğretmensiz) dersi aynı kayıttır; ayrım backend'de `TeacherUserId is null` iledir.
/// Dart tarafında bu alan (`LessonScheduleModel.fromJson`) `null` yerine `''` boş
/// dize kullanır (bkz. `lesson_schedule_model.dart`, `student_teacher_page.dart`
/// `.isNotEmpty` filtresiyle aynı sözleşme) — bu yüzden sahiplik burada
/// `teacherUserId.isEmpty` ile belirlenir; brief'teki `== null` bunun mobil karşılığıdır.
///
/// Görünüm D2b (2026-11-28, `docs/superpowers/specs/2026-11-28-ogrenci-ders-detayi-d2b-design.md`):
/// özet kart (tarih bloğu, Katıl/Haritada aç, Mesaj, ⋯ talep, kart içi kısayol çubuğu)
/// + Ödevler/Notlarım/Kaynaklar sekmeleri. Kendi derste öğretmen, Mesaj, talep ve
/// Kaynaklar yoktur.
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
    final String studentId = _studentId ?? '';
    final bool occurrenceKnown = _occurrence != null || !lesson.isRecurring;

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.only(top: 16, bottom: 32),
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child:
                BlocBuilder<
                  StudentLessonRequestsCubit,
                  StudentLessonRequestsState
                >(
                  bloc: _requests,
                  builder: (context, state) =>
                      _top(lesson, isOwn, studentId, occurrenceKnown, state),
                ),
          ),
          const SizedBox(height: 16),
          _LessonTabs(
            lesson: lesson,
            studentId: studentId,
            assignments: _assignments,
            notes: _notes,
            showResources: !isOwn && studentId.isNotEmpty,
            resources: _relatedSession == null
                ? Text(AppLocalizations.of(context).p21request_noResources)
                : LessonResourcesSection(
                    key: ValueKey(_relatedSession!.id),
                    studentId: studentId,
                    teacherUserId: lesson.teacherUserId,
                    lessonSessionId: _relatedSession!.id,
                  ),
          ),
        ],
      ),
    );
  }

  /// Özet kart + talep durumu. Talep (⋯) yalnız öğretmen dersinde, seçili ve gelecekteki
  /// iptal edilmemiş oluşumda görünür; bekleyen talep varken pasiftir.
  Widget _top(
    LessonSchedule lesson,
    bool isOwn,
    String studentId,
    bool occurrenceKnown,
    StudentLessonRequestsState state,
  ) {
    final l = AppLocalizations.of(context);
    final CalendarOccurrence? occurrence = _occurrence;
    final List<LessonChangeRequest> rows = isOwn || occurrence == null
        ? const <LessonChangeRequest>[]
        : state.items
              .where(
                (r) =>
                    r.lessonScheduleId == lesson.id &&
                    r.occurrenceStartAtUtc?.isAtSameMomentAs(
                          occurrence.occurrenceKeyUtc,
                        ) ==
                        true,
              )
              .toList();
    final bool pending = rows.any((r) => r.status == 'Pending');
    final bool canRequest =
        !isOwn &&
        occurrence != null &&
        !occurrence.completed &&
        occurrence.startAtUtc.isAfter(DateTime.now().toUtc()) &&
        lesson.status != 'Cancelled';
    final bool requestEnabled =
        canRequest &&
        !pending &&
        !state.loading &&
        !state.saving &&
        state.error == null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (occurrenceKnown)
          _SummaryCard(
            lesson: lesson,
            isOwn: isOwn,
            teacherName: _teacher?.fullName,
            showMore: canRequest,
            onMore: requestEnabled
                ? () => _chooseRequest(occurrence, studentId)
                : null,
            onMessage: !isOwn && studentId.isNotEmpty
                ? () => openConversationAndGo(
                    context,
                    counterpartUserId: lesson.teacherUserId,
                    counterpartRole: kParticipantRoleTeacher,
                    studentId: studentId,
                  )
                : null,
            shortcuts: studentId.isEmpty
                ? null
                : _LessonShortcuts(lesson: lesson, studentId: studentId),
          )
        else
          Text(lesson.subject, style: Theme.of(context).textTheme.titleLarge),
        if (!isOwn && occurrence == null) ...<Widget>[
          const SizedBox(height: 12),
          Text(l.p21request_choose),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => context.push('/student/calendar'),
            child: Text(l.p21request_calendar),
          ),
        ],
        if (!isOwn && occurrence != null) ...<Widget>[
          if (state.loading || state.saving) ...<Widget>[
            const SizedBox(height: 8),
            const LinearProgressIndicator(),
          ],
          if (state.error != null)
            ErrorStateView(
              message: state.error!,
              retryLabel: l.p21schedule_refresh,
              onRetry: () => _requests.load(studentId),
            ),
          for (final row in rows) ...<Widget>[
            const SizedBox(height: 10),
            _RequestBanner(status: row.status),
          ],
        ],
      ],
    );
  }

  Future<void> _chooseRequest(
    CalendarOccurrence? occurrence,
    String studentId,
  ) async {
    if (occurrence == null) return;
    final l = AppLocalizations.of(context);
    final LessonChangeRequestKind? kind =
        await showModalBottomSheet<LessonChangeRequestKind>(
          context: context,
          showDragHandle: true,
          builder: (sheetContext) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Text(
                      l.studentLessonDetail_requestTitle,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  ListTile(
                    minTileHeight: 56,
                    leading: const Icon(
                      Icons.event_repeat_rounded,
                      color: AppColors.primary,
                    ),
                    title: Text(l.p21request_reschedule),
                    onTap: () => Navigator.of(
                      sheetContext,
                    ).pop(LessonChangeRequestKind.reschedule),
                  ),
                  ListTile(
                    minTileHeight: 56,
                    leading: const Icon(
                      Icons.event_busy_rounded,
                      color: AppColors.error,
                    ),
                    title: Text(l.p21request_cancel),
                    onTap: () => Navigator.of(
                      sheetContext,
                    ).pop(LessonChangeRequestKind.cancel),
                  ),
                ],
              ),
            ),
          ),
        );
    if (kind == null || !mounted) return;
    final bool? changed = await showModalBottomSheet<bool>(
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
  }
}

String _lessonFormatLabel(BuildContext context, String format) =>
    switch (format) {
      'InPerson' => AppLocalizations.of(context).lessonSessions_inPerson,
      'Online' => AppLocalizations.of(context).lessonDetail_online,
      _ => AppLocalizations.of(context).teacherProfile_onlineInPerson,
    };

String _localeName(BuildContext context) =>
    Localizations.localeOf(context).toLanguageTag();

/// Türkçede `i` büyütülünce `İ` olur (Eki → EKİ); Dart `toUpperCase` bunu bilmez.
String _upper(BuildContext context, String value) =>
    Localizations.localeOf(context).languageCode == 'tr'
    ? value.replaceAll('i', 'İ').toUpperCase()
    : value.toUpperCase();

/// Harici bağlantı açar; yalnız http/https ve kullanıcı bilgisi içermeyen adres
/// (bkz. [openLessonMeeting]). Açılamazsa kullanıcıya söylenir.
Future<void> _openExternal(BuildContext context, String url) async {
  final messenger = ScaffoldMessenger.of(context);
  final String failed = AppLocalizations.of(context).p21request_linkFailed;
  final bool ok = await openLessonMeeting(url);
  if (!ok) messenger.showSnackBar(SnackBar(content: Text(failed)));
}

/// D2b özet kartı: tarih bloğu, ders/saat/öğretmen, ⋯ talep, ana eylem satırı ve
/// kartın içinde ayırıcının altında derse özel kısayol çubuğu.
class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.lesson,
    required this.isOwn,
    required this.teacherName,
    required this.showMore,
    required this.onMore,
    required this.onMessage,
    required this.shortcuts,
  });

  final LessonSchedule lesson;
  final bool isOwn;
  final String? teacherName;
  final bool showMore;
  final VoidCallback? onMore;
  final VoidCallback? onMessage;
  final Widget? shortcuts;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final String locale = _localeName(context);
    final DateTime startLocal = lesson.startAtUtc.toLocal();
    final String location = (lesson.locationLabel ?? '').trim();
    final String? name = (teacherName ?? '').trim().isEmpty
        ? null
        : teacherName!.trim();
    final List<String> meta = <String>[
      intl.DateFormat.EEEE(locale).format(startLocal),
      SchedulingFormat.timeRange(lesson.startAtUtc, lesson.endAtUtc),
      // Kendi derste biçim (online/yüz yüze) backend'de yoktur.
      if (!isOwn) _lessonFormatLabel(context, lesson.lessonFormat),
    ];
    final Widget? primary = _primaryAction(context);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.navBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    ExcludeSemantics(
                      // En az 56×60; büyük yazı ölçeğinde (1.5×) boyca büyür, taşmaz.
                      child: Container(
                        constraints: const BoxConstraints(
                          minWidth: 56,
                          minHeight: 60,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            Text(
                              '${startLocal.day}',
                              style: const TextStyle(
                                color: AppColors.surface,
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                height: 1,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              _upper(
                                context,
                                intl.DateFormat.MMM(
                                  locale,
                                ).format(startLocal).replaceAll('.', ''),
                              ),
                              style: const TextStyle(
                                color: AppColors.headerPillText,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            lesson.subject,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            meta.join(' · '),
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          if (name != null) ...<Widget>[
                            const SizedBox(height: 3),
                            Text(
                              name,
                              style: const TextStyle(
                                fontSize: 13.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                          if (!isOwn && location.isNotEmpty) ...<Widget>[
                            const SizedBox(height: 3),
                            Row(
                              children: <Widget>[
                                const Icon(
                                  Icons.location_on_outlined,
                                  size: 15,
                                  color: AppColors.textSecondary,
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    location,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (showMore)
                      IconButton(
                        tooltip: l.studentLessonDetail_more,
                        onPressed: onMore,
                        style: IconButton.styleFrom(
                          fixedSize: const Size(44, 44),
                          backgroundColor: AppColors.divider,
                          foregroundColor: AppColors.textSecondary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.more_horiz_rounded),
                      ),
                  ],
                ),
                if (primary != null || onMessage != null) ...<Widget>[
                  const SizedBox(height: 14),
                  Row(
                    children: <Widget>[
                      if (primary != null) Expanded(child: primary),
                      if (primary != null && onMessage != null)
                        const SizedBox(width: 10),
                      if (onMessage != null && primary != null)
                        SizedBox(
                          width: 108,
                          height: 48,
                          child: _messageButton(l),
                        ),
                      // Ana eylem yoksa (ör. linksiz online ders) Mesaj tam genişlik.
                      if (onMessage != null && primary == null)
                        Expanded(child: _messageButton(l)),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (shortcuts != null) ...<Widget>[
            const Divider(height: 1, thickness: 1, color: AppColors.divider),
            shortcuts!,
          ],
        ],
      ),
    );
  }

  Widget _messageButton(AppLocalizations l) => OutlinedButton.icon(
    onPressed: onMessage,
    icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
    label: Text(l.studentLessonDetail_message),
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(0, 48),
      foregroundColor: AppColors.primary,
      side: const BorderSide(color: AppColors.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      textStyle: const TextStyle(fontWeight: FontWeight.w700),
    ),
  );

  /// Online + link → Katıl (24 saatten yakınsa geri sayımla); yüz yüze + konum →
  /// Haritada aç; tamamlanmış/iptal → durum hapı. Kendi derste eylem yok.
  Widget? _primaryAction(BuildContext context) {
    final l = AppLocalizations.of(context);
    final DateTime now = DateTime.now().toUtc();
    if (lesson.status == 'Completed') {
      return _StatusPill(
        label: l.studentLessonDetail_completed,
        icon: Icons.check_rounded,
        background: AppColors.successSurface,
        foreground: AppColors.successText,
      );
    }
    if (lesson.status == 'Cancelled') {
      return _StatusPill(
        label: l.studentLessonDetail_cancelled,
        icon: Icons.event_busy_rounded,
        background: AppColors.errorSurfaceStrong,
        foreground: AppColors.error,
      );
    }
    if (isOwn || !lesson.endAtUtc.isAfter(now)) return null;
    final String meeting = (lesson.meetingUrl ?? '').trim();
    final String location = (lesson.locationLabel ?? '').trim();
    if (lesson.lessonFormat != 'InPerson' && meeting.isNotEmpty) {
      final Duration left = lesson.startAtUtc.difference(now);
      String label = l.studentLessonDetail_join;
      if (left > Duration.zero && left < const Duration(hours: 24)) {
        final int hours = left.inHours;
        final int minutes = left.inMinutes % 60;
        label = l.studentLessonDetail_joinIn(
          hours > 0
              ? l.studentLessonDetail_inHoursMinutes('$hours', '$minutes')
              : l.studentLessonDetail_inMinutes('${minutes < 1 ? 1 : minutes}'),
        );
      }
      return _primaryButton(
        label: label,
        icon: Icons.videocam_outlined,
        onPressed: () => _openExternal(context, meeting),
      );
    }
    if (location.isNotEmpty) {
      return _primaryButton(
        label: l.studentLessonDetail_openMap,
        icon: Icons.near_me_outlined,
        onPressed: () => _openExternal(
          context,
          'https://www.google.com/maps/search/?api=1&query='
          '${Uri.encodeQueryComponent(location)}',
        ),
      );
    }
    return null;
  }

  Widget _primaryButton({
    required String label,
    required IconData icon,
    required VoidCallback onPressed,
  }) => FilledButton.icon(
    onPressed: onPressed,
    icon: Icon(icon, size: 20),
    label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
    style: FilledButton.styleFrom(
      minimumSize: const Size(0, 48),
      backgroundColor: AppColors.primary,
      foregroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
    ),
  );
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.label,
    required this.icon,
    required this.background,
    required this.foreground,
  });

  final String label;
  final IconData icon;
  final Color background, foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Icon(icon, size: 18, color: foreground),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: foreground,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Kart içi kısayol çubuğu (D2b): Çalış · Not ekle · Testler · Konular — hepsi bu
/// dersle açılır (kronometre ders + plan bağı, test formu ders + "Konu testi").
class _LessonShortcuts extends StatelessWidget {
  const _LessonShortcuts({required this.lesson, required this.studentId});

  final LessonSchedule lesson;
  final String studentId;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final String subject = lesson.subject.trim();
    String route(String path, [Map<String, String> extra = const {}]) => Uri(
      path: path,
      queryParameters: <String, String>{'studentId': studentId, ...extra},
    ).toString();
    final items = <(IconData, String, String)>[
      (
        Icons.timer_outlined,
        l.studentLessonDetail_study,
        route('/study/timer', {'subject': subject, 'lessonId': lesson.id}),
      ),
      (
        Icons.note_add_outlined,
        l.studentLessonDetail_addNote,
        route('/study/notes', {'subject': subject, 'new': '1'}),
      ),
      (
        Icons.checklist_rounded,
        l.studentLessonDetail_tests,
        route('/study/test', {'subject': subject, 'type': kTestTypeTopic}),
      ),
      (
        Icons.menu_book_outlined,
        l.studentLessonDetail_topics,
        route('/study/catalog'),
      ),
    ];
    return Semantics(
      container: true,
      label: l.studentLessonDetail_shortcuts,
      child: Row(
        children: <Widget>[
          for (int i = 0; i < items.length; i++)
            Expanded(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: i == 0
                      ? null
                      : const Border(
                          left: BorderSide(color: AppColors.divider),
                        ),
                ),
                child: InkWell(
                  onTap: () => context.push(items[i].$3),
                  child: SizedBox(
                    height: 64,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Icon(items[i].$1, size: 20, color: AppColors.primary),
                        const SizedBox(height: 5),
                        Text(
                          items[i].$2,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Bu oluşum için gönderilen talebin durumu (bekliyor / kabul / ret).
class _RequestBanner extends StatelessWidget {
  const _RequestBanner({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final (Color bg, Color fg, IconData icon, String text) = switch (status) {
      'Pending' => (
        AppColors.warningSurfaceStrong,
        AppColors.warningText,
        Icons.schedule_rounded,
        l.p21request_pending,
      ),
      'Accepted' => (
        AppColors.successSurface,
        AppColors.successText,
        Icons.check_circle_outline_rounded,
        l.p21request_accepted,
      ),
      _ => (
        AppColors.errorSurfaceStrong,
        AppColors.error,
        Icons.cancel_outlined,
        l.p21request_rejected,
      ),
    };
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: <Widget>[
            Icon(icon, size: 20, color: fg),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: TextStyle(color: fg, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _Tab { assignments, notes, resources }

/// Ödevler · Notlarım · Kaynaklar sekmeleri (D2). Ödevler derse bağlı değildir
/// (`AssignmentItem`'da ders alanı yok) → bekleyen tüm ödevler; notlar ders adıyla
/// eşleşenler. Kaynaklar yalnız öğretmen dersinde.
class _LessonTabs extends StatefulWidget {
  const _LessonTabs({
    required this.lesson,
    required this.studentId,
    required this.assignments,
    required this.notes,
    required this.showResources,
    required this.resources,
  });

  final LessonSchedule lesson;
  final String studentId;
  final List<AssignmentItem> assignments;
  final List<StudyNote> notes;
  final bool showResources;
  final Widget resources;

  @override
  State<_LessonTabs> createState() => _LessonTabsState();
}

class _LessonTabsState extends State<_LessonTabs> {
  _Tab _tab = _Tab.assignments;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final List<AssignmentItem> pending =
        widget.assignments
            .where((a) => a.status != 'Completed' && a.status != 'Cancelled')
            .toList()
          ..sort((a, b) {
            final DateTime? x = a.dueDateUtc, y = b.dueDateUtc;
            if (x == null && y == null) return 0;
            if (x == null) return 1;
            if (y == null) return -1;
            return x.compareTo(y);
          });
    final String subject = widget.lesson.subject.trim().toLowerCase();
    final List<StudyNote> notes =
        widget.notes
            .where((n) => (n.subject ?? '').trim().toLowerCase() == subject)
            .toList()
          ..sort((a, b) => b.updatedOnUtc.compareTo(a.updatedOnUtc));

    final tabs = <(_Tab, String, int?)>[
      (_Tab.assignments, l.studentLessonDetail_tabAssignments, pending.length),
      (_Tab.notes, l.studentLessonDetail_tabNotes, notes.length),
      if (widget.showResources)
        (_Tab.resources, l.studentLessonDetail_tabResources, null),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        DecoratedBox(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border.symmetric(
              horizontal: BorderSide(color: AppColors.navBorder),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: <Widget>[
                for (final t in tabs)
                  Expanded(
                    child: _TabButton(
                      label: t.$2,
                      count: t.$3,
                      selected: _tab == t.$1,
                      onTap: () => setState(() => _tab = t.$1),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          child: switch (_tab) {
            _Tab.assignments => _assignmentsList(context, pending),
            _Tab.notes => _notesList(context, notes),
            _Tab.resources => widget.resources,
          },
        ),
      ],
    );
  }

  Widget _assignmentsList(BuildContext context, List<AssignmentItem> items) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (items.isEmpty)
          _EmptyCard(text: l.study_youHaveNoPendingAssignments)
        else
          for (final a in items) ...<Widget>[
            _ListCard(
              // ÖD2: satır o ödevin tam sayfa detayını açar (kimliksiz kayıtta liste).
              onTap: () => a.id == null
                  ? context.push('/student/assignments')
                  : context.push(
                      '/student/assignments/${a.id}',
                      extra: StudentAssignmentArgs(
                        item: a,
                        studentId: widget.studentId,
                      ),
                    ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          a.title,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        if (a.dueDateUtc != null) ...<Widget>[
                          const SizedBox(height: 6),
                          _DueChip(dueUtc: a.dueDateUtc!),
                        ],
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.navInactive,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
        const SizedBox(height: 4),
        _AllButton(
          label: l.studentLessonDetail_allAssignments,
          onPressed: () => context.push('/student/assignments'),
        ),
      ],
    );
  }

  Widget _notesList(BuildContext context, List<StudyNote> notes) {
    final l = AppLocalizations.of(context);
    final String locale = _localeName(context);
    final String route = '/study/notes?studentId=${widget.studentId}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (notes.isEmpty)
          _EmptyCard(text: l.study_youHaveNoNotesForThisSubject)
        else
          for (final n in notes) ...<Widget>[
            _ListCard(
              onTap: () => context.push(route),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          n.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        intl.DateFormat(
                          'd MMM',
                          locale,
                        ).format(n.updatedOnUtc.toLocal()),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.navInactive,
                        ),
                      ),
                    ],
                  ),
                  if (n.body.trim().isNotEmpty) ...<Widget>[
                    const SizedBox(height: 4),
                    Text(
                      n.body,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.45,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
        const SizedBox(height: 4),
        _AllButton(
          label: l.study_allMyNotes,
          onPressed: () => context.push(route),
        ),
      ],
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int? count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 50,
          child: Stack(
            children: <Widget>[
              Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: selected
                              ? FontWeight.w800
                              : FontWeight.w600,
                          color: selected
                              ? AppColors.primary
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                    if (count != null) ...<Widget>[
                      const SizedBox(width: 6),
                      Container(
                        constraints: const BoxConstraints(minWidth: 20),
                        height: 20,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.primary
                              : AppColors.divider,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '$count',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: selected
                                ? AppColors.surface
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (selected)
                const Positioned(
                  left: 16,
                  right: 16,
                  bottom: 0,
                  child: SizedBox(
                    height: 3,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(3),
                        ),
                      ),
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

class _ListCard extends StatelessWidget {
  const _ListCard({required this.child, required this.onTap});

  final Widget child;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.navBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: const EdgeInsets.all(14), child: child),
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.navBorder),
      ),
      child: Text(text, style: const TextStyle(color: AppColors.textSecondary)),
    );
  }
}

class _AllButton extends StatelessWidget {
  const _AllButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 48),
        foregroundColor: AppColors.primary,
        side: const BorderSide(color: AppColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
      child: Text(label),
    );
  }
}

/// Teslim tarihi hapı: geçmişse "Süresi geçti", 2 günden yakınsa kırmızı, değilse gri.
class _DueChip extends StatelessWidget {
  const _DueChip({required this.dueUtc});

  final DateTime dueUtc;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final DateTime now = DateTime.now().toUtc();
    final bool overdue = dueUtc.isBefore(now);
    final bool soon = !overdue && dueUtc.difference(now).inHours < 48;
    final String text = overdue
        ? l.studentLessonDetail_overdue
        : l.studentLessonDetail_dueOn(
            intl.DateFormat(
              'd MMM',
              _localeName(context),
            ).format(dueUtc.toLocal()),
          );
    final bool urgent = overdue || soon;
    return Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 9),
      decoration: BoxDecoration(
        color: urgent ? AppColors.errorSurfaceStrong : AppColors.divider,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Center(
        widthFactor: 1,
        child: Text(
          text,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: urgent ? AppColors.error : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
