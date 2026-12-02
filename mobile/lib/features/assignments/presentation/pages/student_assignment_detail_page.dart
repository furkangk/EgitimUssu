import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_client.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/assignments/domain/assignment_contracts.dart';
import 'package:egitim_ussu_mobile/features/assignments/presentation/pages/student_assignments_page.dart';
import 'package:egitim_ussu_mobile/features/assignments/presentation/student/assignment_logic.dart';
import 'package:egitim_ussu_mobile/features/assignments/presentation/student/assignment_teachers.dart';
import 'package:egitim_ussu_mobile/features/assignments/presentation/student/assignment_widgets.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/messaging/domain/messaging_contracts.dart';
import 'package:egitim_ussu_mobile/features/messaging/presentation/open_conversation_action.dart';
import 'package:egitim_ussu_mobile/features/reporting/data/services/device_report_file_opener.dart';
import 'package:egitim_ussu_mobile/features/scheduling/presentation/scheduling_format.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/student_scope.dart';
import 'package:egitim_ussu_mobile/features/teacher_profile/domain/teacher_profile_contracts.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/role_scaffold.dart';
import 'package:egitim_ussu_mobile/shared/widgets/state_views.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Sistem seçicisinden gelen teslim dosyası.
class PickedSubmissionFile {
  const PickedSubmissionFile({
    required this.path,
    required this.name,
    required this.sizeBytes,
  });

  final String path;
  final String name;
  final int sizeBytes;

  bool get tooLarge => sizeBytes > kMaxSubmissionBytes;
}

Future<PickedSubmissionFile?> _pickWithSystem() async {
  final result = await FilePicker.platform.pickFiles();
  final file = result?.files.singleOrNull;
  if (file == null || file.path == null) return null;
  return PickedSubmissionFile(
    path: file.path!,
    name: file.name,
    sizeBytes: file.size,
  );
}

/// ÖD2 (2026-11-29): Tam sayfa ödev — özet kartı (tarih karosu + durum bandı), ödev metni,
/// teslim geçmişi ve altta duruma göre işlemler. Uygulama içi geri yok; sistem geri çalışır.
class StudentAssignmentDetailPage extends StatefulWidget {
  const StudentAssignmentDetailPage({
    super.key,
    required this.assignmentId,
    this.args,
    this.repository,
    this.messaging,
    this.teacherRepository,
    this.clock,
    this.pickFile,
    this.openChat,
  });

  final String assignmentId;
  final StudentAssignmentArgs? args;
  final AssignmentRepository? repository;
  final MessagingRepository? messaging;
  final TeacherRepository? teacherRepository;
  final DateTime Function()? clock;
  final Future<PickedSubmissionFile?> Function()? pickFile;

  /// Testler için; varsayılan [openConversationAndGo].
  final Future<void> Function(
    BuildContext context,
    AssignmentItem item,
    String studentId,
  )?
  openChat;

  @override
  State<StudentAssignmentDetailPage> createState() =>
      _StudentAssignmentDetailPageState();
}

class _StudentAssignmentDetailPageState
    extends State<StudentAssignmentDetailPage> {
  late final AssignmentRepository _repo =
      widget.repository ?? injector<AssignmentRepository>();

  AssignmentItem? _item;
  String? _studentId;
  Map<String, AssignmentTeacher> _teachers =
      const <String, AssignmentTeacher>{};
  bool _loading = true;
  String? _error;
  bool _notFound = false;
  PickedSubmissionFile? _picked;
  bool _busy = false;

  DateTime get _now => (widget.clock ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    final args = widget.args;
    if (args != null && args.item.id == widget.assignmentId) {
      _item = args.item;
      _studentId = args.studentId;
      _teachers = args.teachers;
      _loading = false;
    } else {
      _load();
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
      _notFound = false;
    });
    try {
      final session = context.read<AuthCubit>().state.session;
      final studentId =
          _studentId ??
          await StudentScope.resolve(
            userId: session?.userId ?? '',
            fullName: session?.fullName ?? '',
          );
      final items = await _repo.listByStudent(studentId);
      final item = items.where((x) => x.id == widget.assignmentId).firstOrNull;
      final teachers = item == null
          ? const <String, AssignmentTeacher>{}
          : await loadAssignmentTeachers(
              studentId: studentId,
              teacherUserIds: <String>[item.teacherUserId ?? ''],
              messaging: widget.messaging ?? injector<MessagingRepository>(),
              teachers:
                  widget.teacherRepository ?? injector<TeacherRepository>(),
            );
      if (!mounted) return;
      setState(() {
        _studentId = studentId;
        _item = item;
        _teachers = teachers;
        _loading = false;
        _notFound = item == null;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    }
  }

  void _snack(String message, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: error ? AppColors.error : AppColors.textPrimary,
        ),
      );
  }

  Future<void> _pick() async {
    final picked = await (widget.pickFile ?? _pickWithSystem)();
    if (!mounted || picked == null) return;
    setState(() => _picked = picked);
  }

  Future<void> _submit() async {
    final item = _item;
    final picked = _picked;
    if (item?.id == null || picked == null || picked.tooLarge || _busy) return;
    final l = AppLocalizations.of(context);
    final wasTodo = assignmentPhase(item!.status) == AssignmentPhase.todo;
    setState(() => _busy = true);
    try {
      final updated = await _repo.submitWork(item.id!, picked.path);
      if (!mounted) return;
      setState(() {
        _item = updated;
        _picked = null;
      });
      _snack(
        wasTodo
            ? l.myAssignments_submitted
            : l.myAssignments_resent(effectiveVersions(updated).length),
      );
    } on ApiException catch (e) {
      _snack(e.message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _complete() async {
    final item = _item;
    if (item?.id == null || _busy) return;
    final l = AppLocalizations.of(context);
    final ok = await showCompleteConfirm(context, title: item!.title);
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    try {
      final updated = await _repo.completeAssignment(item.id!);
      if (!mounted) return;
      setState(() => _item = updated);
      _snack(l.myAssignments_completed);
    } on ApiException catch (e) {
      _snack(e.message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _message() async {
    final item = _item;
    final studentId = _studentId;
    if (item == null || studentId == null) return;
    final open = widget.openChat;
    if (open != null) return open(context, item, studentId);
    await openConversationAndGo(
      context,
      counterpartRole: kParticipantRoleTeacher,
      counterpartUserId: item.teacherUserId ?? '',
      studentId: studentId,
    );
  }

  Future<void> _openVersion(AssignmentSubmissionVersion v) async {
    final item = _item;
    if (item?.id == null) return;
    final l = AppLocalizations.of(context);
    try {
      final bytes = await injector<ApiClient>().getBytes(
        '/api/assignments/${item!.id}/attachment?version=${v.number}',
      );
      if (bytes == null) throw StateError('empty');
      await const DeviceReportFileOpener().open(
        fileName: v.fileName ?? 'teslim_${v.number}',
        bytes: bytes,
      );
    } catch (_) {
      _snack(l.myAssignments_downloadFailed, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final item = _item;
    return RoleScaffold(
      semanticTitle: item?.title ?? l.myAssignments_title,
      body: _loading
          ? LoadingStateView(message: l.myAssignments_loading)
          : (_error != null || _notFound || item == null)
          ? ErrorStateView(
              message: _error ?? l.myAssignments_notFound,
              onRetry: _load,
            )
          : Column(
              children: <Widget>[
                Expanded(child: _content(item, l)),
                _bottomBar(item, l),
              ],
            ),
    );
  }

  Widget _content(AssignmentItem item, AppLocalizations l) {
    final now = _now;
    final events = timelineEvents(item);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: <Widget>[
        _SummaryCard(
          item: item,
          now: now,
          teacherLine: teacherLineOf(item, _teachers, l),
          teacherName: teacherNameOf(item, _teachers, l),
        ),
        const SizedBox(height: 12),
        AssignmentBox(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              _CardLabel(l.myAssignments_sectionTask),
              const SizedBox(height: 10),
              Text(
                item.description.trim().isEmpty
                    ? l.myAssignments_noDescription
                    : item.description.trim(),
                style: TextStyle(
                  fontSize: 15,
                  height: 23 / 15,
                  color: item.description.trim().isEmpty
                      ? AppColors.textBody
                      : AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
        if (events.isNotEmpty) ...<Widget>[
          const SizedBox(height: 12),
          AssignmentBox(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _CardLabel(l.myAssignments_sectionHistory),
                const SizedBox(height: 10),
                for (var i = 0; i < events.length; i++)
                  _TimelineRow(
                    event: events[i],
                    last: i == events.length - 1,
                    teacherName: teacherNameOf(item, _teachers, l),
                    onOpen: _openVersion,
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _bottomBar(AssignmentItem item, AppLocalizations l) {
    final actions = assignmentActions(item);
    final picked = _picked;
    final teacherName = teacherNameOf(item, _teachers, l);
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.navBorder)),
      ),
      padding: EdgeInsets.fromLTRB(16, 12, 16, 20 + bottom),
      child: picked != null
          ? _FilePanel(
              file: picked,
              late: uploadWillBeLate(item, _now),
              busy: _busy,
              onCancel: () => setState(() => _picked = null),
              onSubmit: _submit,
            )
          : Row(
              children: <Widget>[
                if (!actions.wideMessage) ...<Widget>[
                  _SquareButton(
                    key: const Key('assignment-message'),
                    label: l.myAssignments_messageLabel(teacherName),
                    icon: Icons.chat_bubble_outline_rounded,
                    onTap: _busy ? null : _message,
                  ),
                  const SizedBox(width: 10),
                ],
                if (actions.canComplete) ...<Widget>[
                  _BarButton(
                    key: const Key('assignment-complete'),
                    label: l.myAssignments_complete,
                    icon: Icons.check_rounded,
                    outlined: true,
                    flex: 2,
                    onTap: _busy ? null : _complete,
                  ),
                  const SizedBox(width: 10),
                ],
                if (actions.canUpload)
                  _BarButton(
                    key: const Key('assignment-upload'),
                    flex: 3,
                    label: actions.isRevisionUpload
                        ? l.myAssignments_uploadRevision
                        : l.myAssignments_upload,
                    icon: Icons.upload_rounded,
                    busy: _busy,
                    onTap: _busy ? null : _pick,
                  ),
                if (actions.canResend)
                  _BarButton(
                    key: const Key('assignment-resend'),
                    label: l.myAssignments_resend,
                    icon: Icons.upload_rounded,
                    outlined: true,
                    onTap: _busy ? null : _pick,
                  ),
                if (actions.wideMessage)
                  _BarButton(
                    key: const Key('assignment-message-wide'),
                    label: l.myAssignments_message,
                    icon: Icons.chat_bubble_outline_rounded,
                    outlined: true,
                    onTap: _message,
                  ),
              ],
            ),
    );
  }
}

/// "Dosya eklemeden bitirilsin mi?" — K6 tarzı alttan onay. Yalnız "Bitirdim" `true` döner.
Future<bool> showCompleteConfirm(
  BuildContext context, {
  required String title,
}) async {
  final l = AppLocalizations.of(context);
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheet) {
      final bottom = MediaQuery.paddingOf(sheet).bottom;
      return SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(16, 12, 16, 28 + bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Semantics(
              header: true,
              child: Text(
                l.myAssignments_confirmTitle,
                style: const TextStyle(
                  fontSize: 18,
                  height: 24 / 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              l.myAssignments_confirmBody(title),
              style: const TextStyle(
                fontSize: 14,
                height: 20 / 14,
                fontWeight: FontWeight.w500,
                color: AppColors.textBody,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: <Widget>[
                Expanded(
                  child: _BarButton(
                    key: const Key('assignment-confirm-back'),
                    expand: false,
                    label: l.myAssignments_cancel,
                    onTap: () => Navigator.of(sheet).pop(false),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _BarButton(
                    key: const Key('assignment-confirm-done'),
                    expand: false,
                    label: l.myAssignments_complete,
                    outlined: true,
                    onTap: () => Navigator.of(sheet).pop(true),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    },
  );
  return result ?? false;
}

class _CardLabel extends StatelessWidget {
  const _CardLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: AppColors.textBody,
      ),
    ),
  );
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.item,
    required this.now,
    required this.teacherLine,
    required this.teacherName,
  });

  final AssignmentItem item;
  final DateTime now;
  final String teacherLine;
  final String teacherName;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final band = statusBand(item, now);
    final created = item.createdOnUtc;
    return AssignmentBox(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              DueTile(item: item, now: now, large: true),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Semantics(
                      header: true,
                      child: Text(
                        item.title,
                        style: const TextStyle(
                          fontSize: 19,
                          height: 25 / 19,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      teacherLine,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textBody,
                      ),
                    ),
                    if (created != null) ...<Widget>[
                      const SizedBox(height: 3),
                      Text(
                        l.myAssignments_given(_dayMonth(created.toLocal())),
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textBody,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _Band(band: band, item: item, teacherName: teacherName),
        ],
      ),
    );
  }
}

/// "2 Aralık" (yerel).
String _dayMonth(DateTime local) => SchedulingFormat.dayHeader(
  local,
).replaceFirst(' ${SchedulingFormat.weekdayLong(local)}', '');

class _Band extends StatelessWidget {
  const _Band({
    required this.band,
    required this.item,
    required this.teacherName,
  });

  final StatusBand band;
  final AssignmentItem item;
  final String teacherName;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final due = band.dueDay;
    final at = band.at;
    final (Color bg, Color fg, String title, String sub) = switch (band.kind) {
      StatusBandKind.revision => (
        AppColors.warningSurfaceStrong,
        AppColors.warningText,
        l.myAssignments_bandRevision,
        due == null
            ? l.myAssignments_bandRevisionSubNoDue
            : l.myAssignments_bandRevisionSub(dayHeaderOf(due)),
      ),
      StatusBandKind.noDue => (
        AppColors.divider,
        AppColors.textPrimary,
        l.myAssignments_bandNoDue,
        l.myAssignments_bandNoDueSub,
      ),
      StatusBandKind.overdue => (
        AppColors.errorSurfaceStrong,
        AppColors.error,
        l.myAssignments_bandOverdue(band.days),
        l.myAssignments_bandOverdueSub(dayHeaderOf(due!)),
      ),
      StatusBandKind.dueToday => (
        AppColors.errorSurfaceStrong,
        AppColors.error,
        l.myAssignments_bandToday,
        l.myAssignments_bandTodaySub,
      ),
      StatusBandKind.dueTomorrow => (
        AppColors.errorSurfaceStrong,
        AppColors.error,
        l.myAssignments_bandTomorrow,
        l.myAssignments_bandEndOfDay(dayHeaderOf(due!)),
      ),
      StatusBandKind.dueLater => (
        AppColors.divider,
        AppColors.textPrimary,
        l.myAssignments_bandLater(_dayMonth(due!)),
        l.myAssignments_bandLaterSub(
          SchedulingFormat.weekdayLong(due),
          band.days,
        ),
      ),
      StatusBandKind.submitted => (
        AppColors.infoSurface,
        AppColors.infoText,
        l.myAssignments_bandSubmitted,
        at == null ? '' : stampOf(at),
      ),
      StatusBandKind.completedNoFile => (
        AppColors.infoSurface,
        AppColors.infoText,
        l.myAssignments_bandCompleted,
        at == null ? '' : l.myAssignments_bandCompletedSub(stampOf(at)),
      ),
      StatusBandKind.approved => (
        AppColors.successSurface,
        AppColors.successText,
        item.score == null
            ? l.myAssignments_bandApproved
            : l.myAssignments_bandApprovedScore(item.score!),
        at == null ? teacherName : '$teacherName · ${stampOf(at)}',
      ),
      StatusBandKind.cancelled => (
        AppColors.divider,
        AppColors.textBody,
        l.myAssignments_bandCancelled,
        l.myAssignments_bandCancelledSub,
      ),
    };
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
            if (sub.isNotEmpty) ...<Widget>[
              const SizedBox(height: 2),
              Text(
                sub,
                style: const TextStyle(
                  fontSize: 13,
                  height: 18 / 13,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.event,
    required this.last,
    required this.teacherName,
    required this.onOpen,
  });

  final TimelineEvent event;
  final bool last;
  final String teacherName;
  final ValueChanged<AssignmentSubmissionVersion> onOpen;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final v = event.version;
    final (
      Color dot,
      bool hollow,
      String title,
      String sub,
      Color? quoteBg,
    ) = switch (event.kind) {
      TimelineKind.submission => (
        AppColors.primary,
        false,
        l.myAssignments_evSubmission(v!.number),
        v.hasFile
            ? stampOf(v.submittedOnUtc)
            : l.myAssignments_evNoFile(stampOf(v.submittedOnUtc)),
        null,
      ),
      TimelineKind.revisionRequested => (
        AppColors.amber,
        false,
        l.myAssignments_evRevision(teacherName),
        '',
        AppColors.warningSurfaceStrong,
      ),
      TimelineKind.yourTurn => (
        AppColors.amber,
        true,
        l.myAssignments_evYourTurn,
        l.myAssignments_evYourTurnSub,
        null,
      ),
      TimelineKind.teacherReviewing => (
        AppColors.accentBlue,
        true,
        l.myAssignments_evReviewing,
        l.myAssignments_evReviewingSub(teacherName),
        null,
      ),
      TimelineKind.approved => (
        AppColors.successText,
        false,
        event.score == null
            ? l.myAssignments_bandApproved
            : l.myAssignments_bandApprovedScore(event.score!),
        event.at == null ? '' : stampOf(event.at!),
        AppColors.successSurface,
      ),
      TimelineKind.cancelled => (
        AppColors.textBody,
        false,
        l.myAssignments_bandCancelled,
        '',
        null,
      ),
    };
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SizedBox(
            width: 14,
            child: Column(
              children: <Widget>[
                const SizedBox(height: 4),
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: hollow ? AppColors.surface : dot,
                    shape: BoxShape.circle,
                    border: Border.all(color: dot, width: 2),
                  ),
                ),
                const SizedBox(height: 4),
                Expanded(
                  child: Container(
                    width: 2,
                    color: last ? Colors.transparent : AppColors.border,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (v != null &&
                          v.isLate &&
                          event.kind == TimelineKind.submission)
                        AssignmentChipPill(
                          chip: AssignmentChip.late,
                          item: const AssignmentItem(
                            title: '',
                            description: '',
                          ),
                        ),
                    ],
                  ),
                  if (sub.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 2),
                    Text(
                      sub,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textBody,
                      ),
                    ),
                  ],
                  if (v != null &&
                      v.hasFile &&
                      event.kind == TimelineKind.submission) ...<Widget>[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.only(left: 10),
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.navBorder),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: <Widget>[
                          const Icon(
                            Icons.insert_drive_file_outlined,
                            size: 16,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              v.fileName ??
                                  l.myAssignments_evSubmission(v.number),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: l.myAssignments_download(
                              v.fileName ??
                                  l.myAssignments_evSubmission(v.number),
                            ),
                            onPressed: () => onOpen(v),
                            icon: const Icon(
                              Icons.download_rounded,
                              size: 18,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (quoteBg != null && event.quote != null) ...<Widget>[
                    const SizedBox(height: 6),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: quoteBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        event.quote!,
                        style: const TextStyle(
                          fontSize: 14,
                          height: 20 / 14,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilePanel extends StatelessWidget {
  const _FilePanel({
    required this.file,
    required this.late,
    required this.busy,
    required this.onCancel,
    required this.onSubmit,
  });

  final PickedSubmissionFile file;
  final bool late;
  final bool busy;
  final VoidCallback onCancel;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.background,
                border: Border.all(color: AppColors.border),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.image_outlined,
                size: 20,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    file.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    l.myAssignments_fileLimit(formatFileSize(file.sizeBytes)),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textBody,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (file.tooLarge) ...<Widget>[
          const SizedBox(height: 10),
          Text(
            l.myAssignments_fileTooLarge,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.error,
            ),
          ),
        ] else if (late) ...<Widget>[
          const SizedBox(height: 10),
          Text(
            l.myAssignments_lateWarning,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.warningText,
            ),
          ),
        ],
        const SizedBox(height: 10),
        Row(
          children: <Widget>[
            Expanded(
              child: _BarButton(
                key: const Key('assignment-file-cancel'),
                expand: false,
                label: l.myAssignments_cancel,
                outlined: true,
                onTap: busy ? null : onCancel,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _BarButton(
                key: const Key('assignment-file-submit'),
                expand: false,
                label: l.myAssignments_submit,
                busy: busy,
                onTap: (busy || file.tooLarge) ? null : onSubmit,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// 52px işlem düğmesi: dolu lacivert ya da beyaz çerçeveli.
class _BarButton extends StatelessWidget {
  const _BarButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.outlined = false,
    this.expand = true,
    this.flex = 1,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final bool outlined;
  final bool expand;
  final int flex;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final fg = outlined ? AppColors.primary : AppColors.surface;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );
    final child = busy
        ? SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(fg),
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (icon != null) ...<Widget>[
                Icon(icon, size: 18),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          );
    final button = outlined
        ? OutlinedButton(
            onPressed: onTap,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 52),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.border),
              shape: shape,
            ),
            child: child,
          )
        : FilledButton(
            onPressed: onTap,
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 52),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.surface,
              shape: shape,
            ),
            child: child,
          );
    return expand ? Expanded(flex: flex, child: button) : button;
  }
}

class _SquareButton extends StatelessWidget {
  const _SquareButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: SizedBox(
        width: 52,
        height: 52,
        child: OutlinedButton(
          onPressed: onTap,
          style: OutlinedButton.styleFrom(
            padding: EdgeInsets.zero,
            foregroundColor: AppColors.primary,
            side: const BorderSide(color: AppColors.border),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: ExcludeSemantics(child: Icon(icon, size: 20)),
        ),
      ),
    );
  }
}
