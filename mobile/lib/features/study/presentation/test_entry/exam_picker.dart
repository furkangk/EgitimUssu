import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/study/domain/exam_catalog.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/test_entry/entry_parts.dart';
import 'package:flutter/material.dart';

/// Genel denemede sınav seçimi: 60px alan + yerinde açılan aranabilir, gruplu
/// liste (alt sayfa/menü yok). En altta "Listede yoksa" → Diğer her zaman
/// görünür. Seçince liste kapanır, arama temizlenir.
class ExamPicker extends StatefulWidget {
  const ExamPicker({
    super.key,
    required this.selectedCode,
    required this.label,
    required this.subtitle,
    required this.open,
    required this.onToggle,
    required this.onSelect,
  });

  final String selectedCode;
  final String label;
  final String subtitle;
  final bool open;
  final VoidCallback onToggle;
  final ValueChanged<String> onSelect;

  @override
  State<ExamPicker> createState() => _ExamPickerState();
}

class _ExamPickerState extends State<ExamPicker> {
  final TextEditingController _query = TextEditingController();

  @override
  void didUpdateWidget(ExamPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.open != widget.open) _query.clear();
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _field(),
        if (widget.open) ...<Widget>[
          const SizedBox(height: 8),
          _search(),
          const SizedBox(height: 8),
          _list(),
        ],
      ],
    );
  }

  Widget _field() {
    final bool open = widget.open;
    return Semantics(
      container: true,
      button: true,
      expanded: open,
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: open ? AppColors.primary : kEntryControlBorder,
          ),
        ),
        child: InkWell(
          key: const ValueKey<String>('exam-field'),
          borderRadius: BorderRadius.circular(12),
          onTap: widget.onToggle,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 60),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 12, 8),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          widget.label,
                          style: const TextStyle(
                            fontSize: 16,
                            height: 22 / 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.subtitle,
                          style: const TextStyle(
                            fontSize: 12,
                            height: 16 / 12,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  AnimatedRotation(
                    turns: open ? 0.5 : 0,
                    duration: const Duration(milliseconds: 150),
                    child: const Icon(
                      Icons.expand_more_rounded,
                      size: 24,
                      color: AppColors.textBody,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _search() {
    OutlineInputBorder outline(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: c, width: w),
    );
    return TextField(
      key: const ValueKey<String>('exam-search'),
      controller: _query,
      onChanged: (_) => setState(() {}),
      textInputAction: TextInputAction.search,
      style: const TextStyle(fontSize: 15, color: AppColors.textPrimary),
      decoration: InputDecoration(
        hintText: 'Sınav ara',
        hintStyle: const TextStyle(
          fontSize: 15,
          color: AppColors.textSecondary,
        ),
        prefixIcon: const Icon(
          Icons.search_rounded,
          size: 20,
          color: AppColors.textSecondary,
        ),
        isDense: true,
        filled: true,
        fillColor: AppColors.surface,
        constraints: const BoxConstraints(minHeight: 48),
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        enabledBorder: outline(kEntryControlBorder),
        border: outline(kEntryControlBorder),
        focusedBorder: outline(AppColors.primary, 1.5),
      ),
    );
  }

  Widget _list() {
    final String query = _query.text.trim();
    final List<ExamGroup> groups = searchExamGroups(query);
    return Container(
      key: const ValueKey<String>('exam-list'),
      constraints: const BoxConstraints(maxHeight: 392),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (final (int i, ExamGroup g) in groups.indexed) ...<Widget>[
              _GroupHeader(name: g.name, topBorder: i > 0),
              for (final ExamDef e in g.exams)
                _OptionRow(
                  label: e.label,
                  meta: '${e.totalQuestions} soru',
                  selected: e.code == widget.selectedCode,
                  onTap: () => widget.onSelect(e.code),
                ),
            ],
            if (query.isNotEmpty && groups.isEmpty)
              Padding(
                padding: const EdgeInsets.all(14),
                child: Text(
                  '“$query” listede yok. Diğer\'i seçip dersleri kendin '
                  'ekleyebilirsin.',
                  style: const TextStyle(
                    fontSize: 14,
                    height: 20 / 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textBody,
                  ),
                ),
              ),
            _GroupHeader(name: 'Listede yoksa', topBorder: groups.isNotEmpty),
            _OptionRow(
              label: 'Diğer',
              subtitle: 'Dersleri ve soru sayılarını sen belirlersin',
              selected: widget.selectedCode == kOtherExamCode,
              onTap: () => widget.onSelect(kOtherExamCode),
            ),
          ],
        ),
      ),
    );
  }
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader({required this.name, required this.topBorder});

  final String name;
  final bool topBorder;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
      decoration: BoxDecoration(
        color: AppColors.background,
        border: topBorder
            ? const Border(top: BorderSide(color: AppColors.border))
            : null,
      ),
      child: Semantics(
        header: true,
        child: Text(
          name,
          style: const TextStyle(
            fontSize: 12,
            height: 16 / 12,
            fontWeight: FontWeight.w700,
            color: AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _OptionRow extends StatelessWidget {
  const _OptionRow({
    required this.label,
    required this.selected,
    required this.onTap,
    this.meta,
    this.subtitle,
  });

  final String label;
  final String? meta;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final String? sub = subtitle;
    final String? metaText = meta;
    final Text title = Text(
      label,
      style: TextStyle(
        fontSize: 15,
        height: 20 / 15,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        color: AppColors.textPrimary,
      ),
    );
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.primaryLight : AppColors.surface,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: BoxConstraints(minHeight: sub == null ? 48 : 60),
            padding: const EdgeInsets.fromLTRB(14, 8, 12, 8),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.divider)),
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: sub == null
                      ? title
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            title,
                            const SizedBox(height: 2),
                            Text(
                              sub,
                              style: const TextStyle(
                                fontSize: 12,
                                height: 16 / 12,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                ),
                if (metaText != null) ...<Widget>[
                  const SizedBox(width: 10),
                  Text(
                    metaText,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                      fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
                    ),
                  ),
                ],
                const SizedBox(width: 10),
                Opacity(
                  opacity: selected ? 1 : 0,
                  child: const Icon(
                    Icons.check_rounded,
                    size: 20,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
