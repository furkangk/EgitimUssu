import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/session_required_view.dart';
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
    if (teacher == null) return const SessionRequiredView();
    return BlocProvider(
      create: (_) =>
          LessonRequestsCubit(injector<SchedulingRepository>())..load(teacher),
      child: Scaffold(
        appBar: AppBar(title: Text(l.p21schedule_requests)),
        body: BlocBuilder<LessonRequestsCubit, LessonRequestsState>(
          builder: (context, state) {
            final cubit = context.read<LessonRequestsCubit>();
            return RefreshIndicator(
              onRefresh: () => cubit.load(teacher),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (state.loading || state.saving)
                    const LinearProgressIndicator(),
                  if (state.error != null)
                    ErrorStateView(
                      message: state.error!,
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
                                      : () async {
                                          final yes = await showDialog<bool>(
                                            context: context,
                                            builder: (c) => AlertDialog(
                                              title: Text(l.p21schedule_accept),
                                              content: Text(
                                                l.p21schedule_acceptHint,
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
                                                  child: Text(
                                                    l.common_continue,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          );
                                          if (yes == true && context.mounted) {
                                            await cubit.resolve(
                                              teacher,
                                              r.id,
                                              accept: true,
                                            );
                                          }
                                        },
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
