import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/notes/note_autosaver.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/notes/note_delete_sheet.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/notes/note_list_parts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/notes/notes_logic.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/role_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Not sayfasının tek `pop` sonucu; × / sistem geri sonuç döndürmez.
enum NoteEditorResult { closed, deleted }

/// Tam ekran not yazma sayfası (§7). Kayıt `autosaver` ile yapılır; sahibi
/// liste sayfasıdır.
class StudyNoteEditorPage extends StatefulWidget {
  const StudyNoteEditorPage({
    super.key,
    required this.studentId,
    required this.autosaver,
    this.existing,
    this.initialSubject,
    this.knownSubjects = const <String>[],
    this.now,
    this.onDeleted,
  });

  final String studentId;
  final NoteAutosaver autosaver;
  final StudyNote? existing;
  final String? initialSubject;
  final List<String> knownSubjects;

  /// Test dikişi; varsayılan `DateTime.now`.
  final DateTime Function()? now;

  /// Silme başarılı olunca (sayfa hâlâ açık olmasa da) çağrılır.
  final void Function(String noteId)? onDeleted;

  @override
  State<StudyNoteEditorPage> createState() => _StudyNoteEditorPageState();
}

class _StudyNoteEditorPageState extends State<StudyNoteEditorPage> {
  late final TextEditingController _title;
  late final TextEditingController _body;
  late final TextEditingController _topic;
  String? _subject;
  bool _chipsOpen = false;
  bool _busy = false;
  List<String> _catalog = const <String>[];

  DateTime _now() => (widget.now ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    final n = widget.existing;
    _title = TextEditingController(text: n?.title ?? '');
    _body = TextEditingController(text: n?.body ?? '');
    _topic = TextEditingController(text: n?.topic ?? '');
    final s = (n?.subject ?? widget.initialSubject)?.trim();
    _subject = (s == null || s.isEmpty) ? null : s;
    _loadCatalog();
  }

  Future<void> _loadCatalog() async {
    try {
      final all = await injector<StudyRepository>().listSubjects(
        widget.studentId,
      );
      if (!mounted) return;
      setState(() {
        _catalog = <String>[
          for (final s in all)
            if (s.isActive) s.name,
        ];
      });
    } catch (_) {
      // Katalog yüklenemezse seçenekler yalnız notlardan gelir.
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    _topic.dispose();
    super.dispose();
  }

  void _push() {
    if (_busy) return;
    widget.autosaver.update(
      NoteDraft(
        title: _title.text,
        body: _body.text,
        subject: _subject,
        topic: _topic.text,
      ),
    );
  }

  void _pickSubject(String? subject) {
    setState(() {
      _subject = subject;
      _chipsOpen = false;
    });
    _push();
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final shown =
        (widget.autosaver.state.value.saved?.title ?? widget.existing?.title)
            ?.trim();
    final title = (shown == null || shown.isEmpty) ? _title.text.trim() : shown;
    final ok = await showNoteDeleteConfirm(context, title: title);
    if (!ok || !mounted) return;
    setState(() {
      _busy = true;
      _chipsOpen = false;
    });
    try {
      await widget.autosaver.settle();
      final id = widget.autosaver.noteId;
      if (id != null) {
        await injector<StudyRepository>().deleteNote(id);
      }
      widget.autosaver.close();
      if (id != null) widget.onDeleted?.call(id);
      if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
        Navigator.of(context).pop(NoteEditorResult.deleted);
      }
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            e is ApiException ? e.message : l10n.notes_deleteFailed,
          ),
        ),
      );
      if (mounted) {
        setState(() => _busy = false);
        _push();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final options = noteSubjectOptions(
      catalog: _catalog,
      noteSubjects: widget.knownSubjects,
      extras: <String?>[widget.initialSubject, widget.existing?.subject],
    );
    return RoleScaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        children: <Widget>[
          _toolbar(l10n),
          if (_chipsOpen) Flexible(child: _chips(l10n, options)),
          Expanded(
            flex: 2,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _titleField(l10n),
                  _statusLine(l10n),
                  _bodyField(l10n),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _toolbar(AppLocalizations l10n) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.navBorder)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 4, 6),
        child: Row(
          children: <Widget>[
            _subjectPill(l10n),
            const SizedBox(width: 8),
            Expanded(
              child: SizedBox(
                height: 44,
                child: TextField(
                  controller: _topic,
                  readOnly: _busy,
                  maxLines: 1,
                  textInputAction: TextInputAction.next,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textBody,
                  ),
                  decoration: _bare(l10n.notes_topicHint),
                  onChanged: (_) => _push(),
                ),
              ),
            ),
            ValueListenableBuilder<NoteSaveState>(
              valueListenable: widget.autosaver.state,
              builder: (context, _, _) {
                if (widget.autosaver.noteId == null) {
                  return const SizedBox.shrink();
                }
                return IconButton(
                  tooltip: l10n.notes_delete,
                  constraints: const BoxConstraints(
                    minWidth: 44,
                    minHeight: 44,
                  ),
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.error,
                  ),
                  onPressed: _busy ? null : _delete,
                );
              },
            ),
            IconButton(
              tooltip: l10n.notes_close,
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              icon: const Icon(Icons.close_rounded, color: AppColors.textBody),
              onPressed: _busy ? null : () => Navigator.maybePop(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _subjectPill(AppLocalizations l10n) {
    final subject = _subject;
    final (Color bg, Color fg) = subject == null
        ? (AppColors.surface, AppColors.textBody)
        : noteSubjectPalette[subjectPaletteIndex(subject)];
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 160, minHeight: 44),
      child: Material(
        color: bg,
        shape: StadiumBorder(
          side: subject == null
              ? const BorderSide(color: Color(0xFFD1D5DB))
              : BorderSide.none,
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: _busy
              ? null
              : () {
                  FocusScope.of(context).unfocus();
                  setState(() => _chipsOpen = !_chipsOpen);
                },
          child: Padding(
            padding: const EdgeInsets.only(left: 14, right: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Flexible(
                  child: Text(
                    subject ?? l10n.notes_subjectPick,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: fg,
                    ),
                  ),
                ),
                Icon(Icons.keyboard_arrow_down_rounded, size: 20, color: fg),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _chips(AppLocalizations l10n, List<String> options) {
    final current = _subject == null ? null : foldTr(_subject!);
    Widget chip(String label, bool selected, VoidCallback onTap) {
      return ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Material(
          color: selected ? AppColors.primary : AppColors.surface,
          shape: StadiumBorder(
            side: selected
                ? BorderSide.none
                : const BorderSide(color: AppColors.border),
          ),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Flexible(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: selected
                            ? AppColors.surface
                            : AppColors.textBody,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 180),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final o in options)
                chip(o, foldTr(o) == current, () => _pickSubject(o)),
              chip(l10n.notes_subjectNone, false, () => _pickSubject(null)),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _bare(String hint) => InputDecoration(
    hintText: hint,
    filled: false,
    isDense: true,
    border: InputBorder.none,
    enabledBorder: InputBorder.none,
    focusedBorder: InputBorder.none,
    disabledBorder: InputBorder.none,
    errorBorder: InputBorder.none,
    focusedErrorBorder: InputBorder.none,
    contentPadding: EdgeInsets.zero,
  );

  Widget _titleField(AppLocalizations l10n) {
    return TextField(
      controller: _title,
      readOnly: _busy,
      autofocus: widget.existing == null,
      maxLines: 1,
      textInputAction: TextInputAction.next,
      inputFormatters: <TextInputFormatter>[
        LengthLimitingTextInputFormatter(200),
      ],
      style: const TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w800,
        color: AppColors.textPrimary,
      ),
      decoration: _bare(l10n.notes_titleHint).copyWith(
        hintStyle: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: AppColors.textSecondary,
        ),
      ),
      onChanged: (_) => _push(),
    );
  }

  Widget _statusLine(AppLocalizations l10n) {
    return ValueListenableBuilder<NoteSaveState>(
      valueListenable: widget.autosaver.state,
      builder: (context, st, _) {
        String stamp(DateTime utc) =>
            noteStampLabel(utc.toLocal(), _now(), l10n);
        String text;
        Color color = AppColors.textSecondary;
        bool saved = false;
        bool failed = false;
        switch (st.status) {
          case NoteSaveStatus.idle:
            final e = widget.existing;
            text = e != null
                ? l10n.notes_statusLastEdit(stamp(e.updatedOnUtc))
                : l10n.notes_statusNeedBoth;
          case NoteSaveStatus.invalid:
            if (widget.autosaver.noteId != null) {
              text = l10n.notes_statusEmptyExisting;
              color = AppColors.error;
            } else {
              text = l10n.notes_statusNeedBoth;
            }
          case NoteSaveStatus.pending:
          case NoteSaveStatus.saving:
            text = l10n.notes_statusSaving;
          case NoteSaveStatus.saved:
            final n = st.saved;
            text = n == null
                ? l10n.notes_statusSaving
                : l10n.notes_statusSaved(stamp(n.updatedOnUtc));
            color = AppColors.successText;
            saved = n != null;
          case NoteSaveStatus.failed:
            text = l10n.notes_statusFailed(st.error ?? l10n.notes_saveFailed);
            color = AppColors.error;
            failed = true;
        }
        final label = Text(
          text,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        );
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: <Widget>[
              if (saved)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const Icon(
                      Icons.check_circle_rounded,
                      size: 14,
                      color: AppColors.successText,
                    ),
                    const SizedBox(width: 4),
                    Flexible(child: label),
                  ],
                )
              else
                label,
              if (failed)
                TextButton(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(44, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    foregroundColor: AppColors.primary,
                  ),
                  onPressed: _busy ? null : () => widget.autosaver.retry(),
                  child: Text(
                    l10n.notes_retry,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _bodyField(AppLocalizations l10n) {
    return TextField(
      controller: _body,
      readOnly: _busy,
      minLines: 12,
      maxLines: null,
      keyboardType: TextInputType.multiline,
      inputFormatters: <TextInputFormatter>[
        LengthLimitingTextInputFormatter(8000),
      ],
      style: const TextStyle(
        fontSize: 16,
        height: 26 / 16,
        color: AppColors.textBody,
      ),
      decoration: _bare(l10n.notes_bodyHint),
      onChanged: (_) => _push(),
    );
  }
}
