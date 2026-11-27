import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../domain/scheduling_contracts.dart';
import '../cubit/lesson_requests_cubit.dart';

class LessonRequestsPage extends StatelessWidget {
  const LessonRequestsPage({super.key});
  @override
  Widget build(BuildContext context) {
    final teacher = context.select((AuthCubit c) => c.state.session?.userId);
    final l = AppLocalizations.of(context);
    if (teacher == null) {
      return Scaffold(body: Center(child: Text(l.auth_loginTitle)));
    }
    return BlocProvider(
      create: (_) =>
          LessonRequestsCubit(injector<SchedulingRepository>())..load(teacher),
      // Program kabugu (TeacherProgramShell) basligi cizer: burada yalniz govde.
      child: Scaffold(
        body: BlocBuilder<LessonRequestsCubit, LessonRequestsState>(
          builder: (context, state) {
            final cubit = context.read<LessonRequestsCubit>();
            return RefreshIndicator(
              onRefresh: () => cubit.load(teacher),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    l.p21schedule_requests,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: AppColors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (state.loading || state.saving)
                    const LinearProgressIndicator(),
                  if (state.error != null)
                    ErrorStateView(
                      message: state.error!,
                      retryLabel: l.p21schedule_refresh,
                      onRetry: () => cubit.load(teacher),
                    ),
                  if (!state.loading && state.items.isEmpty)
                    Text(l.p21schedule_noRequests),
                  ...state.items.map(
                    (r) => Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              r.kind == LessonChangeRequestKind.cancel
                                  ? l.p21request_cancel
                                  : l.p21request_reschedule,
                            ),
                            Text(
                              r.reason,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            if (r.occurrenceStartAtUtc != null)
                              Text(
                                '${l.p21schedule_original}: ${DateFormat.yMMMd(Localizations.localeOf(context).toString()).add_Hm().format(r.occurrenceStartAtUtc!.toLocal())}',
                              ),
                            if (r.proposedStartAtUtc != null)
                              Text(
                                '${l.p21schedule_proposed}: ${DateFormat.yMMMd(Localizations.localeOf(context).toString()).add_Hm().format(r.proposedStartAtUtc!.toLocal())}',
                              ),
                            Wrap(
                              spacing: 12,
                              children: [
                                OutlinedButton(
                                  onPressed: state.saving
                                      ? null
                                      : () => cubit.resolve(
                                          teacher,
                                          r.id,
                                          accept: false,
                                        ),
                                  child: Text(l.p21_reject),
                                ),
                                FilledButton(
                                  onPressed: state.saving
                                      ? null
                                      : () =>
                                            _accept(context, cubit, teacher, r),
                                  child: Text(l.p21schedule_accept),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

Future<void> _accept(
  BuildContext context,
  LessonRequestsCubit cubit,
  String teacher,
  LessonChangeRequest request,
) async {
  final l = AppLocalizations.of(context);
  var charge = false;
  final cancel = request.kind == LessonChangeRequestKind.cancel;
  final choice = await showDialog<bool>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, setState) => AlertDialog(
        title: Text(cancel ? l.p21request_cancel : l.p21schedule_accept),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(cancel ? l.p21request_cancelHint : l.p21schedule_acceptHint),
            if (cancel)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l.p21request_charge),
                value: charge,
                onChanged: (v) => setState(() => charge = v ?? false),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: Text(l.common_cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, charge),
            child: Text(l.common_continue),
          ),
        ],
      ),
    ),
  );
  if (choice != null && context.mounted) {
    await cubit.resolve(
      teacher,
      request.id,
      accept: true,
      isChargeable: choice,
    );
  }
}
