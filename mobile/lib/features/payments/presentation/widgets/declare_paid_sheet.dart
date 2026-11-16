import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/money/money.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart'
    show ParentPaymentLine;
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import '../../domain/payment_contracts.dart';

class DeclarePaidSheet extends StatefulWidget {
  const DeclarePaidSheet({super.key, required this.line});
  final ParentPaymentLine line;
  @override
  State<DeclarePaidSheet> createState() => _DeclarePaidSheetState();
}

class _DeclarePaidSheetState extends State<DeclarePaidSheet> {
  final repo = injector<PaymentRepository>();
  final form = GlobalKey<FormState>();
  late final amount = TextEditingController(
    text: Money(widget.line.outstandingAmount).formatTr(withCurrency: false),
  );
  final note = TextEditingController();
  PaymentDeclaration? declaration;
  bool loading = true, saving = false, readFailed = false;
  String? error;
  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    amount.dispose();
    note.dispose();
    super.dispose();
  }

  Future<void> load() async {
    if (mounted) {
      setState(() {
        loading = true;
        readFailed = false;
        error = null;
      });
    }
    try {
      final d = await repo.getMyDeclaration(widget.line.id);
      if (mounted) setState(() => declaration = d);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          error = e.message;
          readFailed = true;
        });
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> save() async {
    if (saving || loading || readFailed || !form.currentState!.validate()) {
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await repo.declarePaid(
        widget.line.id,
        Money.parseTr(amount.text).minor,
        note: note.text.trim(),
      );
      if (!mounted) return;
      await load();
      if (mounted && !readFailed && declaration != null) {
        Navigator.pop(context, true);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.isConflict) await load();
      if (mounted) setState(() => error = e.message);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final pending = declaration?.status == 'Declared',
        confirmed = declaration?.status == 'Confirmed';
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l.p21pay_declare,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              Text(widget.line.description),
              Text(l.p21pay_notTransfer),
              Text(widget.line.currency),
              if (loading || saving) const LinearProgressIndicator(),
              if (error != null) Text(error!),
              if (declaration != null)
                Text(
                  pending
                      ? l.p21pay_pending
                      : confirmed
                      ? l.p21pay_confirmed
                      : l.p21pay_rejected,
                ),
              if (!pending && !confirmed && widget.line.canDeclare) ...[
                TextFormField(
                  controller: amount,
                  enabled: !loading && !saving && !readFailed,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: l.p21pay_amount),
                  validator: (v) {
                    try {
                      if (Money.parseTr(v ?? '').minor !=
                          widget.line.outstandingAmount) {
                        return l.p21pay_exactAmount;
                      }
                      return null;
                    } on FormatException {
                      return l.p21pay_exactAmount;
                    }
                  },
                ),
                TextField(
                  controller: note,
                  enabled: !saving,
                  maxLength: 1000,
                  decoration: InputDecoration(labelText: l.p21schedule_note),
                ),
                FilledButton(
                  onPressed: loading || saving || readFailed ? null : save,
                  child: Text(l.p21pay_declare),
                ),
              ],
              OutlinedButton(
                onPressed: loading || saving ? null : load,
                child: Text(l.p21schedule_refresh),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
