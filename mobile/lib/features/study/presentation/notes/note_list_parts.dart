import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/notes/notes_logic.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

/// Ders karosu renk çiftleri (§6), not sayfasındaki ders hapıyla aynı sıra.
const List<(Color, Color)> noteSubjectPalette = <(Color, Color)>[
  (AppColors.primaryLight, AppColors.primary),
  (AppColors.tealSurface, AppColors.tealText),
  (AppColors.purpleSurface, AppColors.purpleText),
  (AppColors.warningSurfaceStrong, AppColors.warningText),
  (AppColors.successSurface, AppColors.successText),
  (AppColors.infoSurface, AppColors.infoText),
];

String _blankToEmpty(String? s) => s?.trim() ?? '';

/// Üst satırdaki arama alanı (§2.1). Yalnız not varken gösterilir.
class NoteSearchField extends StatelessWidget {
  const NoteSearchField({
    super.key,
    required this.controller,
    required this.onChanged,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: color),
    );
    return Semantics(
      label: l10n.notes_searchLabel,
      textField: true,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        maxLines: 1,
        textInputAction: TextInputAction.search,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: AppColors.textPrimary,
        ),
        decoration: InputDecoration(
          hintText: l10n.notes_search,
          hintStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
          prefixIcon: const Icon(
            Icons.search_rounded,
            size: 18,
            color: AppColors.textSecondary,
          ),
          filled: true,
          fillColor: AppColors.surface,
          constraints: const BoxConstraints(minHeight: 48),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 14,
          ),
          border: border(AppColors.border),
          enabledBorder: border(AppColors.border),
          focusedBorder: border(AppColors.primary),
        ),
      ),
    );
  }
}

/// "Yeni not" düğmesi (§2.1); not yokken çağıran tam genişliğe yayar.
class NewNoteButton extends StatelessWidget {
  const NewNoteButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.surface,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
      icon: const Icon(Icons.edit_outlined, size: 18),
      label: Text(
        AppLocalizations.of(context).notes_new,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

/// Hiç not yokken gösterilen beyaz kutu (§2.2).
class NoteEmptyBox extends StatelessWidget {
  const NoteEmptyBox({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              l10n.notes_emptyTitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                height: 22 / 15,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              l10n.notes_emptyBody,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                height: 19 / 13,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bir grup: etiket + tek beyaz kutu içinde satırlar (§2.4).
class NoteGroupSection extends StatelessWidget {
  const NoteGroupSection({
    super.key,
    required this.label,
    required this.notes,
    required this.now,
    required this.onOpen,
  });

  final String label;
  final List<StudyNote> notes;
  final DateTime now;
  final ValueChanged<StudyNote> onOpen;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
          child: Semantics(
            header: true,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                height: 18 / 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Material(
          color: AppColors.surface,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppColors.border),
          ),
          child: Column(
            children: <Widget>[
              for (var i = 0; i < notes.length; i++) ...<Widget>[
                if (i > 0)
                  const Divider(
                    height: 1,
                    thickness: 1,
                    color: AppColors.navBorder,
                  ),
                NoteListRow(
                  key: ValueKey<String>('note-row-${notes[i].id}'),
                  note: notes[i],
                  now: now,
                  onTap: () => onOpen(notes[i]),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Not satırı (§2.5): ders karosu, başlık + ikinci satır, sağ üstte zaman.
class NoteListRow extends StatelessWidget {
  const NoteListRow({
    super.key,
    required this.note,
    required this.now,
    required this.onTap,
  });

  final StudyNote note;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final topic = _blankToEmpty(note.topic);
    final first = noteFirstLine(note.body);
    final line = <String>[
      if (topic.isNotEmpty) topic,
      if (first.isNotEmpty) first,
    ].join(' · ');
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 68),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: <Widget>[
              NoteSubjectTile(subject: note.subject),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    // Zaman etiketi en çok yarı genişliği alır; büyük yazıda
                    // ("24 Kas 2025", "Çarşamba") `…` ile kısalır.
                    LayoutBuilder(
                      builder: (context, constraints) => Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              note.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15,
                                height: 20 / 15,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: constraints.maxWidth * 0.5,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(
                                noteRowLabel(
                                  note.updatedOnUtc.toLocal(),
                                  now,
                                  l10n,
                                ),
                                maxLines: 1,
                                softWrap: false,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  height: 16 / 12,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (line.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(
                        line,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 18 / 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 40×40 ders karosu (§6): dersin ilk iki harfi ya da gri not ikonu.
class NoteSubjectTile extends StatelessWidget {
  const NoteSubjectTile({super.key, required this.subject});

  final String? subject;

  @override
  Widget build(BuildContext context) {
    final s = _blankToEmpty(subject);
    final (Color bg, Color fg) = s.isEmpty
        ? (AppColors.tabBackground, AppColors.textBody)
        : noteSubjectPalette[subjectPaletteIndex(s)];
    return ExcludeSemantics(
      child: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: s.isEmpty
            ? Icon(Icons.description_outlined, size: 18, color: fg)
            : Text(
                subjectAbbrev(s),
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.clip,
                textScaler: MediaQuery.textScalerOf(
                  context,
                ).clamp(maxScaleFactor: 1.2),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: fg,
                ),
              ),
      ),
    );
  }
}
