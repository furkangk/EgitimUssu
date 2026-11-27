import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/money/money.dart';
import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/payment_contracts.dart';
import '../cubit/payment_declarations_cubit.dart';

class PaymentDeclarationsPage extends StatelessWidget {
  const PaymentDeclarationsPage({super.key});
  @override
  Widget build(BuildContext context) {
    final teacher = context.select((AuthCubit c) => c.state.session?.userId);
    final l = AppLocalizations.of(context);
    if (teacher == null) {
      return Scaffold(body: Center(child: Text(l.auth_loginTitle)));
    }
    return BlocProvider(
      create: (_) =>
          PaymentDeclarationsCubit(injector<PaymentRepository>())
            ..load(teacher),
      // Program kabugu (TeacherProgramShell) basligi cizer: burada yalniz govde.
      child: Scaffold(
        body: BlocBuilder<PaymentDeclarationsCubit, PaymentDeclarationsState>(
          builder: (context, state) {
            final cubit = context.read<PaymentDeclarationsCubit>();
            return RefreshIndicator(
              onRefresh: () => cubit.load(teacher),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    l.p21pay_declarations,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: AppColors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(l.p21pay_notTransfer),
                  if (state.loading || state.saving)
                    const LinearProgressIndicator(),
                  if (state.error != null)
                    ErrorStateView(
                      message: state.error!,
                      retryLabel: l.p21schedule_refresh,
                      onRetry: () => cubit.load(teacher),
                    ),
                  if (!state.loading && state.items.isEmpty)
                    Text(l.p21pay_noDeclarations),
                  ...state.items.map((d) {
                    final record = state.records[d.paymentRecordId];
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(record?.description ?? l.p21pay_missingRecord),
                            if (record != null)
                              Text(Money(d.amount, record.currency).formatTr()),
                            if (d.note?.isNotEmpty == true) Text(d.note!),
                            Wrap(
                              spacing: 12,
                              children: [
                                OutlinedButton(
                                  onPressed: state.saving
                                      ? null
                                      : () => cubit.resolve(
                                          teacher,
                                          d.id,
                                          confirm: false,
                                        ),
                                  child: Text(l.p21_reject),
                                ),
                                FilledButton(
                                  onPressed: state.saving || record == null
                                      ? null
                                      : () async {
                                          final yes = await showDialog<bool>(
                                            context: context,
                                            builder: (c) => AlertDialog(
                                              title: Text(l.p21pay_confirm),
                                              content: Text(
                                                '${Money(d.amount, record.currency).formatTr()}\n${l.p21pay_confirmHint}',
                                              ),
                                              actions: [
                                                TextButton(
                                                  onPressed: () =>
                                                      Navigator.pop(c, false),
                                                  child: Text(l.common_cancel),
                                                ),
                                                FilledButton(
                                                  onPressed: () =>
                                                      Navigator.pop(c, true),
                                                  child: Text(l.p21pay_confirm),
                                                ),
                                              ],
                                            ),
                                          );
                                          if (yes == true && context.mounted) {
                                            await cubit.resolve(
                                              teacher,
                                              d.id,
                                              confirm: true,
                                            );
                                          }
                                        },
                                  child: Text(l.p21pay_confirm),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
