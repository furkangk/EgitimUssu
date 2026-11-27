import 'dart:ui' show PathMetric;

import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/timer/timer_form_parts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/timer/timer_records_cubit.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

/// Elle eklenecek süre: 5'er dk, 5–300, varsayılan 30.
const int _addStep = 5;
const int _addMin = 5;
const int _addMax = 300;
const int _addDefault = 30;

/// Kronometre "Kayıtlarım" sekmesi (K6): kesik kenarlı "Unuttuğun bir
/// çalışmayı ekle" düğmesi → yerinde form (Ders, Tarih, Süre; Vazgeç / Ekle)
/// → manuel seans; altında son kayıtlar ve "Tüm geçmişi gör".
/// Sayfanın sağladığı [TimerRecordsCubit]'i kullanır.
class TimerRecordsView extends StatefulWidget {
  const TimerRecordsView({super.key, required this.studentId});

  final String studentId;

  @override
  State<TimerRecordsView> createState() => _TimerRecordsViewState();
}

class _TimerRecordsViewState extends State<TimerRecordsView> {
  final TextEditingController _subject = TextEditingController();
  bool _formOpen = false;
  bool _saving = false;
  late DateTime _day = _yesterday();
  int _minutes = _addDefault;

  static DateTime _today() {
    final DateTime now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  static DateTime _yesterday() => _today().subtract(const Duration(days: 1));

  @override
  void dispose() {
    _subject.dispose();
    super.dispose();
  }

  void _openForm() => setState(() {
    _formOpen = true;
    _day = _yesterday();
    _minutes = _addDefault;
  });

  void _closeForm() => setState(() {
    _formOpen = false;
    _subject.clear();
  });

  Future<void> _pickDay() async {
    final DateTime today = _today();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _day.isAfter(today) ? today : _day,
      firstDate: today.subtract(const Duration(days: 365)),
      // Gelecek tarih seçilemez (manuel seans kuralı).
      lastDate: today,
    );
    if (picked != null && mounted) setState(() => _day = picked);
  }

  Future<void> _submit() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final String subject = _subject.text.trim();
    if (subject.isEmpty) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.krono_subjectRequired)),
      );
      return;
    }
    setState(() => _saving = true);
    final int minutes = _minutes;
    final bool ok = await context.read<TimerRecordsCubit>().addManual(
      studentId: widget.studentId,
      subject: subject,
      day: _day,
      minutes: minutes,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      _closeForm();
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.krono_added(minutes))),
      );
    } else {
      messenger.showSnackBar(SnackBar(content: Text(l10n.krono_addFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final TimerRecordsState state = context.watch<TimerRecordsCubit>().state;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: <Widget>[
        if (_formOpen)
          _AddForm(
            subject: _subject,
            day: _day,
            minutes: _minutes,
            saving: _saving,
            onPickDay: _pickDay,
            onDecrease: _minutes > _addMin
                ? () => setState(() => _minutes -= _addStep)
                : null,
            onIncrease: _minutes < _addMax
                ? () => setState(() => _minutes += _addStep)
                : null,
            onCancel: _closeForm,
            onSubmit: _submit,
          )
        else
          _DashedAddButton(label: l10n.krono_addForgotten, onTap: _openForm),
        const SizedBox(height: 16),
        _RecordsList(
          state: state,
          onRetry: () =>
              context.read<TimerRecordsCubit>().load(widget.studentId),
        ),
        const SizedBox(height: 8),
        Center(
          child: TextButton(
            style: TextButton.styleFrom(
              minimumSize: const Size(44, 44),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              foregroundColor: AppColors.infoText,
              textStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            onPressed: () =>
                context.push('/study/history?studentId=${widget.studentId}'),
            child: Text(l10n.krono_allHistory),
          ),
        ),
      ],
    );
  }
}

class _DashedAddButton extends StatelessWidget {
  const _DashedAddButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: CustomPaint(
            painter: const _DashedRRectPainter(
              color: AppColors.skyDashed,
              radius: 12,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    const Icon(
                      Icons.add_rounded,
                      size: 18,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 1px kesik çizgili yuvarlatılmış dikdörtgen kenar.
class _DashedRRectPainter extends CustomPainter {
  const _DashedRRectPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final Path path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(0.5),
          Radius.circular(radius),
        ),
      );
    const double dash = 6;
    const double gap = 4;
    for (final PathMetric metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + dash), paint);
        distance += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedRRectPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}

class _AddForm extends StatelessWidget {
  const _AddForm({
    required this.subject,
    required this.day,
    required this.minutes,
    required this.saving,
    required this.onPickDay,
    required this.onDecrease,
    required this.onIncrease,
    required this.onCancel,
    required this.onSubmit,
  });

  final TextEditingController subject;
  final DateTime day;
  final int minutes;
  final bool saving;
  final VoidCallback onPickDay;
  final VoidCallback? onDecrease;
  final VoidCallback? onIncrease;
  final VoidCallback onCancel;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Semantics(
      container: true,
      label: l10n.krono_addTitle,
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
                l10n.krono_addTitle,
                style: const TextStyle(
                  fontSize: 16,
                  height: 22 / 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: 10),
            TimerFieldLabel(text: l10n.krono_subject),
            const SizedBox(height: 6),
            TimerTextField(
              key: const Key('krono-add-subject'),
              controller: subject,
              hintText: l10n.krono_subjectHint,
              semanticLabel: l10n.krono_subject,
            ),
            const SizedBox(height: 10),
            TimerFieldLabel(text: l10n.krono_date),
            const SizedBox(height: 6),
            _DateField(
              label: l10n.krono_date,
              text: _dateText(context, day),
              onTap: onPickDay,
            ),
            const SizedBox(height: 10),
            TimerStepper(
              label: l10n.krono_duration,
              labelStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
              valueText: l10n.krono_minutes(minutes),
              decreaseLabel: l10n.krono_decrease,
              increaseLabel: l10n.krono_increase,
              decreaseKey: const Key('krono-add-minus'),
              increaseKey: const Key('krono-add-plus'),
              onDecrease: onDecrease,
              onIncrease: onIncrease,
            ),
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                Expanded(
                  child: _OutlineButton(
                    label: l10n.krono_cancel,
                    onPressed: saving ? null : onCancel,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TimerPrimaryButton(
                    label: l10n.krono_add,
                    minHeight: 48,
                    busy: saving,
                    onPressed: onSubmit,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// "Dün, 25 Kasım" / "Bugün, 26 Kasım" / "23 Kasım".
  static String _dateText(BuildContext context, DateTime day) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String locale = Localizations.localeOf(context).toString();
    final String date = DateFormat('d MMMM', locale).format(day);
    final String? relative = _relativeDay(l10n, day);
    return relative == null ? date : '$relative, $date';
  }
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.text,
    required this.onTap,
  });

  final String label;
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      value: text,
      excludeSemantics: true,
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.border),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.calendar_today_outlined,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OutlineButton extends StatelessWidget {
  const _OutlineButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onPressed != null,
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.border),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textBody,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Son kayıtlar kartı: satır başına ders · konu, "{gün} · kaynak" ve süre.
class _RecordsList extends StatelessWidget {
  const _RecordsList({required this.state, required this.onRetry});

  final TimerRecordsState state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Widget child;
    switch (state.status) {
      case TimerRecordsStatus.initial || TimerRecordsStatus.loading
          when state.items.isEmpty:
        child = const Padding(
          padding: EdgeInsets.all(24),
          child: Center(
            child: SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        );
      case TimerRecordsStatus.failure when state.items.isEmpty:
        child = Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                l10n.krono_recordsError,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size(44, 44),
                  padding: EdgeInsets.zero,
                ),
                onPressed: onRetry,
                child: Text(l10n.krono_retry),
              ),
            ],
          ),
        );
      default:
        child = state.items.isEmpty
            ? Padding(
                padding: const EdgeInsets.all(14),
                child: Text(
                  l10n.krono_recordsEmpty,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
              )
            : Column(
                children: <Widget>[
                  for (int i = 0; i < state.items.length; i++)
                    _RecordRow(session: state.items[i], first: i == 0),
                ],
              );
    }
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}

class _RecordRow extends StatelessWidget {
  const _RecordRow({required this.session, required this.first});

  final StudySession session;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String locale = Localizations.localeOf(context).toString();
    final DateTime local = session.startedAtUtc.toLocal();
    final String day =
        _relativeDay(l10n, local) ?? DateFormat('d MMMM', locale).format(local);
    final String source = session.source == 'Manual'
        ? l10n.krono_sourceManual
        : l10n.krono_sourceStopwatch;
    final String topic = (session.topic ?? '').trim();
    final String title = topic.isEmpty
        ? session.subject
        : '${session.subject} · $topic';
    return Container(
      constraints: const BoxConstraints(minHeight: 64),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        border: first
            ? null
            : const Border(top: BorderSide(color: AppColors.divider)),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  title,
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
                  '$day · $source',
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
          const SizedBox(width: 12),
          Text(
            l10n.krono_minutes(session.effectiveMinutes),
            style: const TextStyle(
              fontSize: 15,
              height: 20 / 15,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

/// Bugün / Dün; diğer günler için null (çağıran tarih biçimine düşer).
String? _relativeDay(AppLocalizations l10n, DateTime day) {
  final DateTime now = DateTime.now();
  // UTC takvim günleri: yaz saati geçişinde 23 saatlik gün farkı şaşmasın.
  final int diff = DateTime.utc(
    now.year,
    now.month,
    now.day,
  ).difference(DateTime.utc(day.year, day.month, day.day)).inDays;
  if (diff == 0) return l10n.krono_today;
  if (diff == 1) return l10n.krono_yesterday;
  return null;
}
