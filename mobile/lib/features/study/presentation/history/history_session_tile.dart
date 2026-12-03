import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/history/history_format.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/history/study_history_cubit.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/home/week_card.dart'
    show homeDuration;
import 'package:egitim_ussu_mobile/features/study/presentation/timer/timer_form_parts.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Düzenleme formundan dönen değerler.
typedef SessionEdit = ({
  String subject,
  String topic,
  int minutes,
  String note,
});

/// G3 seans satırı: dokununca açılır (Saat / Mola / Çalışılan ya da
/// Kaynak / Gün / Çalışılan, not, Düzenle + Sil); düzenlemede kartın içinde
/// form (ders, konu, süre, not). Gün değiştirilemez (sunucu kuralı).
class HistorySessionTile extends StatelessWidget {
  const HistorySessionTile({
    super.key,
    required this.session,
    required this.first,
    required this.expanded,
    required this.editing,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
    required this.onCancelEdit,
    required this.onSave,
  });

  final StudySession session;
  final bool first;
  final bool expanded;
  final bool editing;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onCancelEdit;

  /// `true` dönerse form kapanır.
  final Future<bool> Function(SessionEdit edit) onSave;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String locale = Localizations.localeOf(context).toString();
    final bool manual = isManualSession(session);
    final String range = session.endedAtUtc == null
        ? historyClock(locale, session.startedAtUtc)
        : '${historyClock(locale, session.startedAtUtc)}–'
              '${historyClock(locale, session.endedAtUtc!)}';
    final String sub = manual
        ? l10n.hist_sourceManual
        : '$range · ${l10n.hist_sourceStopwatch}';
    final String duration = homeDuration(l10n, session.effectiveMinutes);
    return Container(
      decoration: BoxDecoration(
        border: first
            ? null
            : const Border(top: BorderSide(color: AppColors.divider)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Semantics(
            button: true,
            expanded: expanded,
            child: InkWell(
              key: Key('hist-session-${session.id}'),
              onTap: onToggle,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 64),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 12, 10),
                  child: Row(
                    children: <Widget>[
                      _SourceIcon(manual: manual),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text(
                              sessionTitle(session),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15,
                                height: 20 / 15,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              sub,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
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
                      const SizedBox(width: 8),
                      Text(
                        duration,
                        style: const TextStyle(
                          fontSize: 15,
                          height: 20 / 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                          fontFeatures: <FontFeature>[
                            FontFeature.tabularFigures(),
                          ],
                        ),
                      ),
                      const SizedBox(width: 4),
                      AnimatedRotation(
                        turns: expanded ? 0.5 : 0,
                        duration: const Duration(milliseconds: 200),
                        child: const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 20,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (expanded && !editing)
            _Details(
              session: session,
              range: range,
              duration: duration,
              onEdit: onEdit,
              onDelete: onDelete,
            ),
          if (editing)
            _SessionEditForm(
              session: session,
              onCancel: onCancelEdit,
              onSave: onSave,
            ),
        ],
      ),
    );
  }
}

class _SourceIcon extends StatelessWidget {
  const _SourceIcon({required this.manual});

  final bool manual;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: manual ? AppColors.tabBackground : AppColors.primaryLight,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
          manual ? Icons.edit_outlined : Icons.timer_outlined,
          size: 20,
          color: manual ? AppColors.textBody : AppColors.primary,
        ),
      ),
    );
  }
}

/// Açık kartın üç bilgi kutusu (ortak: test kartı da kullanır).
class HistoryStatRow extends StatelessWidget {
  const HistoryStatRow({super.key, required this.items});

  final List<(String, String)> items;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (int i = 0; i < items.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: Semantics(
              label: '${items[i].$1}: ${items[i].$2}',
              excludeSemantics: true,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      items[i].$1,
                      style: const TextStyle(
                        fontSize: 11,
                        height: 14 / 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      items[i].$2,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 20 / 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                        fontFeatures: <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Açık kartın Düzenle + Sil satırı (ortak: test kartı da kullanır).
class HistoryActionRow extends StatelessWidget {
  const HistoryActionRow({
    super.key,
    required this.deleteLabel,
    required this.onEdit,
    required this.onDelete,
  });

  final String deleteLabel;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Row(
      children: <Widget>[
        Expanded(
          child: Semantics(
            button: true,
            child: Material(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                key: const Key('hist-edit'),
                borderRadius: BorderRadius.circular(12),
                onTap: onEdit,
                child: SizedBox(
                  height: 44,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      const Icon(
                        Icons.edit_outlined,
                        size: 16,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        l10n.hist_edit,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Semantics(
          button: true,
          label: deleteLabel,
          onTap: onDelete,
          excludeSemantics: true,
          child: Material(
            color: AppColors.errorSurfaceStrong,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              key: const Key('hist-delete'),
              borderRadius: BorderRadius.circular(12),
              onTap: onDelete,
              child: const SizedBox(
                width: 44,
                height: 44,
                child: Icon(
                  Icons.delete_outline_rounded,
                  size: 20,
                  color: AppColors.error,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({
    required this.session,
    required this.range,
    required this.duration,
    required this.onEdit,
    required this.onDelete,
  });

  final StudySession session;
  final String range;
  final String duration;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String locale = Localizations.localeOf(context).toString();
    final bool manual = isManualSession(session);
    final String note = (session.personalNote ?? '').trim();
    final List<(String, String)> stats = manual
        ? <(String, String)>[
            (l10n.hist_statSource, l10n.hist_sourceManual),
            (
              l10n.hist_statDay,
              DateFormat(
                'd MMMM',
                locale,
              ).format(session.startedAtUtc.toLocal()),
            ),
            (l10n.hist_statStudied, duration),
          ]
        : <(String, String)>[
            (l10n.hist_statTime, range),
            (
              l10n.hist_statBreak,
              session.breakMinutes > 0
                  ? homeDuration(l10n, session.breakMinutes)
                  : l10n.hist_none,
            ),
            (l10n.hist_statStudied, duration),
          ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          HistoryStatRow(items: stats),
          if (note.isNotEmpty) ...<Widget>[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                note,
                style: const TextStyle(
                  fontSize: 13,
                  height: 18 / 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textBody,
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          HistoryActionRow(
            deleteLabel: l10n.hist_deleteSessionLabel,
            onEdit: onEdit,
            onDelete: onDelete,
          ),
        ],
      ),
    );
  }
}

class _SessionEditForm extends StatefulWidget {
  const _SessionEditForm({
    required this.session,
    required this.onCancel,
    required this.onSave,
  });

  final StudySession session;
  final VoidCallback onCancel;
  final Future<bool> Function(SessionEdit edit) onSave;

  @override
  State<_SessionEditForm> createState() => _SessionEditFormState();
}

class _SessionEditFormState extends State<_SessionEditForm> {
  late final TextEditingController _subject = TextEditingController(
    text: widget.session.subject,
  );
  late final TextEditingController _topic = TextEditingController(
    text: widget.session.topic ?? '',
  );
  late final TextEditingController _note = TextEditingController(
    text: widget.session.personalNote ?? '',
  );
  late int _minutes = widget.session.effectiveMinutes;
  bool _saving = false;

  static const int _step = 5;

  @override
  void dispose() {
    _subject.dispose();
    _topic.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final bool ok = await widget.onSave((
      subject: _subject.text,
      topic: _topic.text,
      minutes: _minutes,
      note: _note.text,
    ));
    if (mounted && !ok) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    const TextStyle labelStyle = TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: AppColors.textPrimary,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    TimerFieldLabel(text: l10n.hist_subject),
                    const SizedBox(height: 6),
                    TimerTextField(
                      key: const Key('hist-edit-subject'),
                      controller: _subject,
                      hintText: l10n.hist_subjectHint,
                      semanticLabel: l10n.hist_subject,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    TimerFieldLabel(text: l10n.hist_topic),
                    const SizedBox(height: 6),
                    TimerTextField(
                      key: const Key('hist-edit-topic'),
                      controller: _topic,
                      hintText: l10n.hist_topicOptional,
                      semanticLabel: l10n.hist_topic,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TimerStepper(
            stackedLabel: true,
            label: l10n.hist_studied,
            labelStyle: labelStyle,
            valueText: homeDuration(l10n, _minutes),
            decreaseLabel: l10n.hist_decrease,
            increaseLabel: l10n.hist_increase,
            decreaseKey: const Key('hist-edit-minus'),
            increaseKey: const Key('hist-edit-plus'),
            onDecrease: _minutes - _step >= StudyHistoryCubit.minMinutes
                ? () => setState(() => _minutes -= _step)
                : null,
            onIncrease: _minutes + _step <= StudyHistoryCubit.maxEditMinutes
                ? () => setState(() => _minutes += _step)
                : null,
          ),
          const SizedBox(height: 10),
          TimerFieldLabel(text: l10n.hist_note),
          const SizedBox(height: 6),
          TimerTextField(
            key: const Key('hist-edit-note'),
            controller: _note,
            hintText: l10n.hist_noteHint,
            semanticLabel: l10n.hist_note,
            maxLines: 4,
          ),
          const SizedBox(height: 8),
          Text(
            l10n.hist_dayLocked,
            style: const TextStyle(
              fontSize: 12,
              height: 16 / 12,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: TimerOutlineButton(
                  key: const Key('hist-cancel'),
                  label: l10n.hist_cancel,
                  onPressed: _saving ? null : widget.onCancel,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TimerPrimaryButton(
                  key: const Key('hist-save'),
                  label: l10n.hist_save,
                  minHeight: 48,
                  busy: _saving,
                  onPressed: _save,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
