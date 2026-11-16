import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/features/messaging/domain/messaging_contracts.dart';
import 'package:egitim_ussu_mobile/features/messaging/presentation/open_conversation_action.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

/// Çocuğa yetkili öğretmen listesinden seçim; sohbet açılmadan navigasyon yok.
class TeacherConversationPicker extends StatefulWidget {
  const TeacherConversationPicker({
    super.key,
    required this.studentId,
    this.repository,
  });
  final String studentId;
  final MessagingRepository? repository;
  @override
  State<TeacherConversationPicker> createState() =>
      _TeacherConversationPickerState();
}

class _TeacherConversationPickerState extends State<TeacherConversationPicker> {
  bool _busy = false;
  Future<void> _choose() async {
    if (_busy) return;
    setState(() => _busy = true);
    final repository = widget.repository ?? injector<MessagingRepository>();
    try {
      final rows = await repository.listStudentTeachers(widget.studentId);
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      final teacher = await showDialog<StudentTeacher>(
        context: context,
        builder: (context) => SimpleDialog(
          title: Text(l10n.p21chat_chooseTeacher),
          children: rows.isEmpty
              ? [
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(l10n.p21chat_noTeacher),
                  ),
                ]
              : [
                  for (final row in rows)
                    SimpleDialogOption(
                      onPressed: () => Navigator.pop(context, row),
                      child: Text(row.displayName ?? l10n.p21chat_deleted),
                    ),
                ],
        ),
      );
      if (!mounted || teacher == null) return;
      await openConversationAndGo(
        context,
        counterpartRole: kParticipantRoleTeacher,
        counterpartUserId: teacher.teacherUserId,
        studentId: widget.studentId,
        repository: repository,
      );
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: _busy ? null : _choose,
    icon: _busy
        ? const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : const Icon(Icons.chat_bubble_outline),
    label: Text(AppLocalizations.of(context).p21chat_messageTeacher),
  );
}
