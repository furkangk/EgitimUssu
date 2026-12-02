import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_client.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/assignments/domain/assignment_contracts.dart';
import 'package:egitim_ussu_mobile/features/assignments/presentation/pages/student_assignments_page.dart';
import 'package:egitim_ussu_mobile/features/assignments/presentation/student/assignment_detail_widgets.dart';
import 'package:egitim_ussu_mobile/features/assignments/presentation/student/assignment_logic.dart';
import 'package:egitim_ussu_mobile/features/assignments/presentation/student/assignment_teachers.dart';
import 'package:egitim_ussu_mobile/features/assignments/presentation/student/assignment_widgets.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/messaging/domain/messaging_contracts.dart';
import 'package:egitim_ussu_mobile/features/messaging/presentation/open_conversation_action.dart';
import 'package:egitim_ussu_mobile/features/reporting/data/services/device_report_file_opener.dart';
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

/// ÖDD1 (2026-12-02): Tam sayfa ödev — ödev kartı (ders · öğretmen · mesaj, açıklama),
/// durum kartı (3 adımlı yol, durum satırı, öğretmen notu, işlemler) ve katlı "Teslimlerin".
/// Alt sabit çubuk yok. Uygulama içi geri yok; sistem geri çalışır.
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
  bool _historyOpen = false;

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
          : _content(item, l),
    );
  }

  Widget _content(AssignmentItem item, AppLocalizations l) {
    final versions = effectiveVersions(item);
    final teacherName = teacherNameOf(item, _teachers, l);
    final bottom = MediaQuery.paddingOf(context).bottom;
    return ListView(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 24 + bottom),
      children: <Widget>[
        _TaskCard(
          item: item,
          subject: _teachers[item.teacherUserId ?? '']?.subject,
          teacherName: teacherName,
          onMessage: _busy ? null : _message,
        ),
        const SizedBox(height: 12),
        _statusCard(item, l, teacherName),
        if (versions.isNotEmpty) ...<Widget>[
          const SizedBox(height: 12),
          AssignmentHistoryCard(
            versions: versions,
            open: _historyOpen,
            onToggle: () => setState(() => _historyOpen = !_historyOpen),
            onOpen: _openVersion,
          ),
        ],
      ],
    );
  }

  Widget _statusCard(
    AssignmentItem item,
    AppLocalizations l,
    String teacherName,
  ) {
    final now = _now;
    final track = assignmentSteps(item, now);
    final note = teacherNote(item);
    final actions = assignmentActions(item);
    final picked = _picked;
    final hasActions = actions.canUpload || actions.canResend;
    return AssignmentBox(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (track != null) ...<Widget>[
            AssignmentStepTrackView(
              key: const Key('assignment-steps'),
              track: track,
            ),
            const SizedBox(height: 14),
            const Divider(height: 1, thickness: 1, color: AppColors.navBorder),
            const SizedBox(height: 14),
          ],
          AssignmentStatusLine(item: item, now: now, teacherName: teacherName),
          if (note != null) ...<Widget>[
            const SizedBox(height: 14),
            AssignmentTeacherNote(
              note: note,
              teacherName: teacherName,
              initials: initialsOf(_teachers[item.teacherUserId ?? '']?.name),
            ),
          ],
          if (picked != null) ...<Widget>[
            const SizedBox(height: 14),
            AssignmentFilePanel(
              name: picked.name,
              sizeBytes: picked.sizeBytes,
              late: uploadWillBeLate(item, now),
              busy: _busy,
              onCancel: () => setState(() => _picked = null),
              onSubmit: _submit,
            ),
          ] else if (hasActions) ...<Widget>[
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                if (actions.canUpload)
                  AssignmentBarButton(
                    key: const Key('assignment-upload'),
                    flex: 3,
                    label: actions.isRevisionUpload
                        ? l.myAssignments_uploadRevision
                        : l.myAssignments_upload,
                    icon: Icons.upload_rounded,
                    busy: _busy,
                    onTap: _busy ? null : _pick,
                  ),
                if (actions.canComplete) ...<Widget>[
                  const SizedBox(width: 10),
                  AssignmentBarButton(
                    key: const Key('assignment-complete'),
                    flex: 2,
                    label: l.myAssignments_complete,
                    icon: Icons.check_rounded,
                    outlined: true,
                    onTap: _busy ? null : _complete,
                  ),
                ],
                if (actions.canResend)
                  AssignmentBarButton(
                    key: const Key('assignment-resend'),
                    label: actions.resendAddsFile
                        ? l.myAssignments_addFile
                        : l.myAssignments_resend,
                    icon: Icons.upload_rounded,
                    outlined: true,
                    busy: _busy,
                    onTap: _busy ? null : _pick,
                  ),
              ],
            ),
          ],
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
                  child: AssignmentBarButton(
                    key: const Key('assignment-confirm-back'),
                    expand: false,
                    label: l.myAssignments_cancel,
                    onTap: () => Navigator.of(sheet).pop(false),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AssignmentBarButton(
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

/// Ödev kartı: ders hapı · öğretmen · mesaj düğmesi, başlık, açıklama, verilme günü.
class _TaskCard extends StatelessWidget {
  const _TaskCard({
    required this.item,
    required this.subject,
    required this.teacherName,
    required this.onMessage,
  });

  final AssignmentItem item;
  final String? subject;
  final String teacherName;
  final VoidCallback? onMessage;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = subject?.trim();
    final description = item.description.trim();
    final created = item.createdOnUtc;
    return AssignmentBox(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              if (s != null && s.isNotEmpty) ...<Widget>[
                Container(
                  constraints: const BoxConstraints(minHeight: 24),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    s,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(
                  teacherName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textBody,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 44,
                height: 44,
                child: OutlinedButton(
                  key: const Key('assignment-message'),
                  onPressed: onMessage,
                  style: OutlinedButton.styleFrom(
                    padding: EdgeInsets.zero,
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Icon(
                    Icons.chat_bubble_outline_rounded,
                    size: 19,
                    semanticLabel: l.myAssignments_messageLabel(teacherName),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Semantics(
            container: true,
            header: true,
            child: Text(
              item.title,
              style: const TextStyle(
                fontSize: 20,
                height: 26 / 20,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            description.isEmpty ? l.myAssignments_noDescription : description,
            style: TextStyle(
              fontSize: 15,
              height: 23 / 15,
              color: description.isEmpty
                  ? AppColors.textBody
                  : AppColors.textPrimary,
            ),
          ),
          if (created != null) ...<Widget>[
            const SizedBox(height: 10),
            Text(
              l.myAssignments_given(dayMonthOf(created.toLocal())),
              style: const TextStyle(fontSize: 12.5, color: AppColors.textBody),
            ),
          ],
        ],
      ),
    );
  }
}
