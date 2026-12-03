import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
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
    this.compact = false,
  });
  final String studentId;
  final MessagingRepository? repository;

  /// Veli Çocuk detayı ÇD1: kimlik satırında 44 px "Mesaj" hapı. Erişilebilirlik
  /// etiketi yine "Öğretmene mesaj"tır; davranış aynıdır.
  final bool compact;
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
  Widget build(BuildContext context) =>
      widget.compact ? _compact(context) : _regular(context);

  Widget _compact(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // excludeSemantics düğmenin kendi dokunma eylemini siler; ekran okuyucu
    // için eylem ve etkinlik burada yeniden verilir.
    return Semantics(
      button: true,
      enabled: !_busy,
      onTap: _busy ? null : _choose,
      label: l10n.p21chat_messageTeacher,
      excludeSemantics: true,
      child: OutlinedButton.icon(
        key: const ValueKey('teacher-picker-compact'),
        onPressed: _busy ? null : _choose,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 44),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          padding: const EdgeInsets.fromLTRB(12, 0, 14, 0),
          shape: const StadiumBorder(),
          side: const BorderSide(color: AppColors.border),
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.primary,
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
        icon: _busy
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.chat_bubble_outline_rounded, size: 18),
        label: Text(l10n.childDetail_message),
      ),
    );
  }

  Widget _regular(BuildContext context) => OutlinedButton.icon(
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
