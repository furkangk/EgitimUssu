import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/students/domain/student_invitation_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/student_scope.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/invite_code_card.dart';
import 'package:egitim_ussu_mobile/shared/widgets/role_scaffold.dart';
import 'package:egitim_ussu_mobile/shared/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/parent_contracts.dart';
import '../cubit/student_parents_cubit.dart';

class StudentParentsPage extends StatefulWidget {
  const StudentParentsPage({super.key});
  @override
  State<StudentParentsPage> createState() => _StudentParentsPageState();
}

class _StudentParentsPageState extends State<StudentParentsPage> {
  StudentParentsCubit? _cubit;
  String? _error;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final session = context.read<AuthCubit>().state.session!;
      final id = await StudentScope.resolve(
        userId: session.userId,
        fullName: session.fullName,
      );
      if (!mounted) return;
      final cubit = StudentParentsCubit(
        injector<ParentRepository>(),
        injector<StudentInvitationRepository>(),
        id,
      );
      setState(() => _cubit = cubit);
      await cubit.load();
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  @override
  void dispose() {
    _cubit?.close();
    super.dispose();
  }

  Future<void> _respond(ChildLink link, String action) async {
    final l = AppLocalizations.of(context);
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.p21_myParents),
        content: Text(l.p21_confirmParent),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.finance_vazgec),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(switch (action) {
              'approve' => l.p21_approve,
              'reject' => l.p21_reject,
              _ => l.p21_revoke,
            }),
          ),
        ],
      ),
    );
    if (accepted == true && mounted) await _cubit!.respond(link.id, action);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return RoleScaffold(
      semanticTitle: l.p21_myParents,
      body: _error != null
          ? ErrorStateView(message: _error!, onRetry: _load)
          : _cubit == null
          ? const Center(child: CircularProgressIndicator())
          : BlocBuilder<StudentParentsCubit, StudentParentsState>(
              bloc: _cubit,
              builder: (context, state) {
                if (state.loading) {
                  return const Center(child: CircularProgressIndicator());
                }
                return RefreshIndicator(
                  onRefresh: _cubit!.load,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      Text(l.p21_parentCodeHelp),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: state.saving ? null : _cubit!.createInvite,
                        child: Text(l.p21_createSelfInvite),
                      ),
                      if (state.invitation?.code != null &&
                          state.invitation?.expiresOnUtc != null)
                        InviteCodeCard(
                          code: state.invitation!.code!,
                          expiresOnUtc: state.invitation!.expiresOnUtc!,
                        ),
                      if (state.saving) const LinearProgressIndicator(),
                      if (state.error != null)
                        ErrorStateView(
                          message: state.error!,
                          onRetry: _cubit!.load,
                        ),
                      if (state.alreadyApproved) Text(l.p21_alreadyApproved),
                      if (state.links.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(l.p21_noParents),
                        ),
                      for (final link in state.links)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  link.parentDisplayName?.trim().isNotEmpty ==
                                          true
                                      ? link.parentDisplayName!
                                      : l.p21_parentUnknown,
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleMedium,
                                ),
                                Text(switch (link.status) {
                                  'Pending' => l.p21_pending,
                                  'Approved' => l.p21_approved,
                                  'Rejected' => l.p21_rejected,
                                  'Revoked' => l.p21_revoked,
                                  _ => link.status,
                                }),
                                Wrap(
                                  spacing: 8,
                                  children: [
                                    if (link.isPending) ...[
                                      TextButton(
                                        onPressed: state.saving
                                            ? null
                                            : () => _respond(link, 'approve'),
                                        child: Text(l.p21_approve),
                                      ),
                                      TextButton(
                                        onPressed: state.saving
                                            ? null
                                            : () => _respond(link, 'reject'),
                                        child: Text(l.p21_reject),
                                      ),
                                    ],
                                    if (link.isApproved)
                                      TextButton(
                                        onPressed: state.saving
                                            ? null
                                            : () => _respond(link, 'revoke'),
                                        child: Text(l.p21_revoke),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
