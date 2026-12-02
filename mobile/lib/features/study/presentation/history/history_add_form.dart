import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/history/study_history_cubit.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/home/week_card.dart'
    show homeDuration;
import 'package:egitim_ussu_mobile/features/study/presentation/timer/timer_form_parts.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

/// Seçili güne elle çalışma ekleme formu (K6 "Geçmişe süre ekle" kalıbı):
/// Ders, Konu (isteğe bağlı), Süre −/+ (5–300, varsayılan 30), Vazgeç / Ekle.
/// Gün formda seçilmez; başlıkta yazar ("24 Kasım için çalışma ekle").
class HistoryAddForm extends StatefulWidget {
  const HistoryAddForm({
    super.key,
    required this.title,
    required this.onCancel,
    required this.onSubmit,
  });

  final String title;
  final VoidCallback onCancel;

  /// `true` dönerse sayfa formu kapatır.
  final Future<bool> Function(String subject, String topic, int minutes)
  onSubmit;

  @override
  State<HistoryAddForm> createState() => _HistoryAddFormState();
}

class _HistoryAddFormState extends State<HistoryAddForm> {
  final TextEditingController _subject = TextEditingController();
  final TextEditingController _topic = TextEditingController();
  int _minutes = 30;
  bool _saving = false;

  static const int _step = 5;

  @override
  void dispose() {
    _subject.dispose();
    _topic.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _saving = true);
    final bool ok = await widget.onSubmit(_subject.text, _topic.text, _minutes);
    if (mounted && !ok) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Semantics(
      container: true,
      label: widget.title,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.primary, width: 2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Semantics(
              header: true,
              child: Text(
                widget.title,
                style: const TextStyle(
                  fontSize: 16,
                  height: 22 / 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: 10),
            TimerFieldLabel(text: l10n.hist_subject),
            const SizedBox(height: 6),
            TimerTextField(
              key: const Key('hist-add-subject'),
              controller: _subject,
              hintText: l10n.hist_subjectHint,
              semanticLabel: l10n.hist_subject,
            ),
            const SizedBox(height: 10),
            TimerFieldLabel(
              text: l10n.hist_topic,
              suffix: l10n.hist_topicOptional,
            ),
            const SizedBox(height: 6),
            TimerTextField(
              key: const Key('hist-add-topic'),
              controller: _topic,
              hintText: l10n.hist_topicOptional,
              semanticLabel: l10n.hist_topic,
            ),
            const SizedBox(height: 10),
            TimerStepper(
              stackedLabel: true,
              label: l10n.hist_duration,
              labelStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
              valueText: homeDuration(l10n, _minutes),
              decreaseLabel: l10n.hist_decrease,
              increaseLabel: l10n.hist_increase,
              decreaseKey: const Key('hist-add-minus'),
              increaseKey: const Key('hist-add-plus'),
              onDecrease: _minutes - _step >= StudyHistoryCubit.minMinutes
                  ? () => setState(() => _minutes -= _step)
                  : null,
              onIncrease: _minutes + _step <= StudyHistoryCubit.maxAddMinutes
                  ? () => setState(() => _minutes += _step)
                  : null,
            ),
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                Expanded(
                  child: TimerOutlineButton(
                    label: l10n.hist_cancel,
                    onPressed: _saving ? null : widget.onCancel,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TimerPrimaryButton(
                    key: const Key('hist-add-submit'),
                    label: l10n.hist_add,
                    minHeight: 48,
                    busy: _saving,
                    onPressed: _submit,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
