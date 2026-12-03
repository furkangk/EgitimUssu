import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/cubit/parent_cubit.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/payments/parent_payment_logic.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/payments/parent_payments_view.dart';
import 'package:egitim_ussu_mobile/features/payments/domain/payment_contracts.dart';
import 'package:egitim_ussu_mobile/features/scheduling/presentation/scheduling_format.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Ödemeler ÖM2 detayı: alttan açılır. Ana sayfa ödeme kartı da bu girişi kullanır.
///
/// "Ödedim" kalan tutarın tamamını bildirir (sunucu yalnız onu kabul eder). Başarıda
/// bildirim gösterilir ve panel sessizce yenilenir; çakışmada (başka veli bildirdi /
/// tutar değişti) sayfa açık kalır, hata yazılır ve panel yenilenir.
Future<void> showParentPaymentDetail(
  BuildContext context, {
  required ParentPaymentLine line,
  String? childName,
  DateTime? now,
}) async {
  final cubit = context.read<ParentCubit>();
  final messenger = ScaffoldMessenger.of(context);
  final toast = AppLocalizations.of(context).p22pay_declaredToast;
  final sent = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => ParentPaymentDetailSheet(
      line: line,
      childName: childName,
      now: now,
      onStale: cubit.reloadDashboard,
    ),
  );
  if (sent == true) {
    messenger.showSnackBar(SnackBar(content: Text(toast)));
    if (!cubit.isClosed) await cubit.reloadDashboard();
  }
}

class ParentPaymentDetailSheet extends StatefulWidget {
  const ParentPaymentDetailSheet({
    super.key,
    required this.line,
    this.childName,
    this.now,
    this.onStale,
  });

  final ParentPaymentLine line;
  final String? childName;
  final DateTime? now;

  /// Sunucu kaydın değiştiğini söylediğinde (çakışma / tutar uyuşmazlığı) çağrılır.
  final Future<void> Function()? onStale;

  @override
  State<ParentPaymentDetailSheet> createState() =>
      _ParentPaymentDetailSheetState();
}

class _ParentPaymentDetailSheetState extends State<ParentPaymentDetailSheet> {
  final _note = TextEditingController();
  bool _saving = false, _stale = false;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _declare() async {
    if (_saving || _stale) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final note = _note.text.trim();
    var stale = false;
    try {
      await injector<PaymentRepository>().declarePaid(
        widget.line.id,
        widget.line.outstandingAmount,
        note: note.isEmpty ? null : note,
      );
      if (mounted) Navigator.of(context).pop(true);
      return;
    } on ApiException catch (e) {
      stale = e.isConflict || e.statusCode == 400 || e.statusCode == 422;
      if (mounted) {
        setState(() {
          _stale = stale;
          _error = e.message;
        });
      }
    } finally {
      // Beklenmeyen hatada da düğme dönmeye devam etmesin.
      if (mounted) setState(() => _saving = false);
    }
    if (stale) await widget.onStale?.call();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final line = widget.line;
    final now = widget.now ?? DateTime.now();
    final kind = parentPaymentKind(line, now);
    final steps = parentPaymentSteps(kind);
    final due = line.dueDate;
    final days = due == null ? null : daysUntilDue(due, now);
    final amount = formatParentMoney(
      paymentShownAmount(line, kind),
      line.currency,
    );
    final partial = line.collectedAmount > 0 && line.outstandingAmount > 0;
    final (Color tone, String head, String sub) = switch (kind) {
      ParentPaymentKind.overdue => (
        AppColors.errorText,
        l.p22pay_headLate(lateDays(line, now)),
        l.p22pay_subLate,
      ),
      ParentPaymentKind.dueSoon => (
        AppColors.warningText,
        days == 0 ? l.p22pay_headDueToday : l.p22pay_headDueTomorrow,
        l.p22pay_subPay,
      ),
      ParentPaymentKind.waiting => (
        AppColors.primary,
        days == null ? l.p22pay_stepWaiting : l.p22pay_daysLeft(days),
        l.p22pay_subPay,
      ),
      ParentPaymentKind.awaitingApproval => (
        AppColors.infoText,
        l.p22pay_headAwaiting,
        line.declaredOn == null
            ? l.p22pay_subAwaitingNoDate
            : l.p22pay_subAwaiting(
                _capitalized(declaredWhen(l, line.declaredOn!, now)),
              ),
      ),
      ParentPaymentKind.rejected => (
        AppColors.errorText,
        l.p22pay_headRejected,
        l.p22pay_subRejected,
      ),
      ParentPaymentKind.paid => (
        AppColors.successText,
        l.p22pay_pillPaid,
        l.p22pay_subPaid,
      ),
      ParentPaymentKind.cancelled => (
        AppColors.textBody,
        l.p22pay_cancelledAmount,
        l.p22pay_subCancelled,
      ),
    };
    final canPay =
        line.canDeclare &&
        kind != ParentPaymentKind.paid &&
        kind != ParentPaymentKind.cancelled;
    final childName = widget.childName?.trim();

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        16,
        6,
        16,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Spacer(),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: IconButton(
                    tooltip: l.p22pay_close,
                    onPressed: () => Navigator.of(context).pop(false),
                    icon: const Icon(Icons.close_rounded),
                    color: AppColors.textPrimary,
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                  ),
                ),
              ),
            ],
          ),
          _Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (childName != null && childName.isNotEmpty)
                  Text(
                    childName,
                    style: const TextStyle(
                      fontSize: 12.5,
                      height: 17 / 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textBody,
                    ),
                  ),
                Semantics(
                  header: true,
                  child: Text(
                    line.description,
                    style: const TextStyle(
                      fontSize: 20,
                      height: 26 / 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                if (due != null)
                  Text(
                    l.p22pay_dueLine(SchedulingFormat.dayHeader(due)),
                    style: const TextStyle(
                      fontSize: 13.5,
                      height: 19 / 13.5,
                      color: AppColors.textBody,
                    ),
                  ),
                const SizedBox(height: 10),
                const Divider(height: 1, color: AppColors.navBorder),
                const SizedBox(height: 10),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.end,
                  spacing: 8,
                  children: <Widget>[
                    Text(
                      switch (kind) {
                        ParentPaymentKind.paid => l.p22pay_pillPaid,
                        ParentPaymentKind.cancelled => l.p22pay_cancelledAmount,
                        _ => l.p22pay_remaining,
                      },
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textBody,
                      ),
                    ),
                    Text(
                      amount,
                      style: TextStyle(
                        fontSize: 28,
                        height: 34 / 28,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        decoration: kind == ParentPaymentKind.cancelled
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                  ],
                ),
                if (partial) ...<Widget>[
                  const SizedBox(height: 6),
                  _AmountRow(
                    label: l.p22pay_amount,
                    value: formatParentMoney(
                      line.expectedAmount,
                      line.currency,
                    ),
                    color: AppColors.textPrimary,
                  ),
                  _AmountRow(
                    label: l.p22pay_collected,
                    value: formatParentMoney(
                      line.collectedAmount,
                      line.currency,
                    ),
                    color: AppColors.successText,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          _Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (steps != null) ...<Widget>[
                  _PaymentStepTrack(steps: steps, kind: kind, tone: tone),
                  const SizedBox(height: 14),
                  const Divider(height: 1, color: AppColors.navBorder),
                  const SizedBox(height: 14),
                ],
                Semantics(
                  liveRegion: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        head,
                        style: TextStyle(
                          fontSize: 17,
                          height: 23 / 17,
                          fontWeight: FontWeight.w800,
                          color: tone,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        sub,
                        style: const TextStyle(
                          fontSize: 13.5,
                          height: 20 / 13.5,
                          color: AppColors.textBody,
                        ),
                      ),
                    ],
                  ),
                ),
                if (_error != null) ...<Widget>[
                  const SizedBox(height: 10),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      _error!,
                      style: const TextStyle(
                        fontSize: 13.5,
                        height: 19 / 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.errorText,
                      ),
                    ),
                  ),
                ],
                if (canPay && !_stale) ...<Widget>[
                  const SizedBox(height: 14),
                  Text(
                    l.p22pay_noteLabel,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _note,
                    enabled: !_saving,
                    maxLength: 1000,
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      hintText: l.p22pay_noteHint,
                      counterText: '',
                      semanticCounterText: '',
                      filled: true,
                      fillColor: AppColors.surface,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 14,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: _saving ? null : _declare,
                    icon: _saving
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.surface,
                            ),
                          )
                        : const Icon(Icons.check_rounded, size: 18),
                    label: Text(
                      kind == ParentPaymentKind.rejected
                          ? l.p22pay_redeclare
                          : l.p22pay_declare,
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.surface,
                      minimumSize: const Size.fromHeight(52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    l.p22pay_notCharged,
                    style: const TextStyle(
                      fontSize: 12.5,
                      height: 17 / 12.5,
                      color: AppColors.textBody,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String _capitalized(String text) =>
    text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);

class _Panel extends StatelessWidget {
  const _Panel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.navBorder),
    ),
    child: child,
  );
}

class _AmountRow extends StatelessWidget {
  const _AmountRow({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label, value;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      children: <Widget>[
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 14, color: AppColors.textBody),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    ),
  );
}

/// "Ödeme bekleniyor → Öğretmene bildirildi / Onaylanmadı → Öğretmen onayladı".
class _PaymentStepTrack extends StatelessWidget {
  const _PaymentStepTrack({
    required this.steps,
    required this.kind,
    required this.tone,
  });

  final ParentPaymentSteps steps;
  final ParentPaymentKind kind;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final paid = kind == ParentPaymentKind.paid;
    final doneFg = paid ? AppColors.successText : AppColors.primary;
    final doneBg = paid ? AppColors.successSurface : AppColors.primaryLight;
    final labels = <String>[
      l.p22pay_stepWaiting,
      steps.rejected ? l.p22pay_stepRejected : l.p22pay_stepDeclared,
      l.p22pay_stepApproved,
    ];
    const aligns = <TextAlign>[
      TextAlign.left,
      TextAlign.center,
      TextAlign.right,
    ];
    String word(PaymentStepState s) => switch (s) {
      PaymentStepState.done => l.myAssignments_stepDone,
      PaymentStepState.current => l.myAssignments_stepCurrent,
      PaymentStepState.upcoming => l.myAssignments_stepUpcoming,
    };
    Color labelColor(PaymentStepState s) => switch (s) {
      PaymentStepState.done => AppColors.textBody,
      PaymentStepState.current => tone,
      PaymentStepState.upcoming => AppColors.navInactive,
    };

    return Semantics(
      container: true,
      label: l.p22pay_stepsLabel,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          ExcludeSemantics(
            child: Row(
              children: <Widget>[
                for (var i = 0; i < 3; i++) ...<Widget>[
                  if (i > 0)
                    Expanded(
                      child: Container(
                        height: 2,
                        margin: const EdgeInsets.symmetric(horizontal: 6),
                        decoration: BoxDecoration(
                          color: steps.states[i] == PaymentStepState.upcoming
                              ? AppColors.border
                              : doneFg,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  _StepDot(
                    number: i + 1,
                    state: steps.states[i],
                    tone: tone,
                    doneFg: doneFg,
                    doneBg: doneBg,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              for (var i = 0; i < 3; i++) ...<Widget>[
                if (i > 0) const SizedBox(width: 4),
                Expanded(
                  child: Semantics(
                    label: '${labels[i]}, ${word(steps.states[i])}',
                    excludeSemantics: true,
                    child: Text(
                      labels[i],
                      textAlign: aligns[i],
                      style: TextStyle(
                        fontSize: 12,
                        height: 16 / 12,
                        fontWeight: FontWeight.w700,
                        color: labelColor(steps.states[i]),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _StepDot extends StatelessWidget {
  const _StepDot({
    required this.number,
    required this.state,
    required this.tone,
    required this.doneFg,
    required this.doneBg,
  });

  final int number;
  final PaymentStepState state;
  final Color tone, doneFg, doneBg;

  @override
  Widget build(BuildContext context) {
    final (bg, border, fg) = switch (state) {
      PaymentStepState.done => (doneBg, doneBg, doneFg),
      PaymentStepState.current => (tone, tone, AppColors.surface),
      PaymentStepState.upcoming => (
        AppColors.surface,
        AppColors.dashedBorder,
        AppColors.navInactive,
      ),
    };
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: Border.all(color: border, width: 2),
      ),
      alignment: Alignment.center,
      child: state == PaymentStepState.done
          ? Icon(Icons.check_rounded, size: 14, color: fg)
          : Text(
              '$number',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: fg,
              ),
            ),
    );
  }
}
