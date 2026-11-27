import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/cubit/parent_cubit.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/cubit/parent_state.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/widgets/parent_widgets.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/invite_code_field.dart';
import 'package:egitim_ussu_mobile/shared/widgets/role_scaffold.dart';
import 'package:egitim_ussu_mobile/shared/widgets/session_required_view.dart';
import 'package:egitim_ussu_mobile/shared/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class ParentChildrenPage extends StatelessWidget {
  const ParentChildrenPage({super.key});
  @override
  Widget build(BuildContext context) {
    final session = context.watch<AuthCubit>().state.session;
    if (session == null) return const SessionRequiredView();
    return BlocProvider(
      create: (_) =>
          ParentCubit.create()
            ..load(session.userId, fullName: session.fullName),
      child: _ChildrenContent(
        userId: session.userId,
        fullName: session.fullName,
      ),
    );
  }
}

class _ChildrenContent extends StatefulWidget {
  const _ChildrenContent({required this.userId, required this.fullName});
  final String userId, fullName;
  @override
  State<_ChildrenContent> createState() => _ChildrenContentState();
}

class _ChildrenContentState extends State<_ChildrenContent> {
  final _code = TextEditingController();
  final _form = GlobalKey<FormState>();
  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _claim() async {
    if (!_form.currentState!.validate()) return;
    final success = await context.read<ParentCubit>().claimInvite(
      widget.userId,
      _code.text,
      fullName: widget.fullName,
    );
    if (success && mounted) _code.clear();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cubit = context.read<ParentCubit>();
    return RoleScaffold(
      semanticTitle: l.p21parent_children,
      bottomNavigationBar: const ParentBottomNav(
        current: ParentNavTab.children,
      ),
      body: SafeArea(
        top: false,
        child: BlocBuilder<ParentCubit, ParentState>(
          builder: (context, state) {
            final current = state.children.where(
              (c) => c.isPending || c.isApproved,
            );
            final history = state.children.where(
              (c) => !c.isPending && !c.isApproved,
            );
            return RefreshIndicator(
              onRefresh: () async {
                if (!state.claiming) {
                  await cubit.refresh(widget.userId, fullName: widget.fullName);
                }
              },
              child: ListView(
                padding: const EdgeInsets.all(16),
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      l.p21parent_childrenHint,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  ParentCard(
                    child: Form(
                      key: _form,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l.p21parent_codeHelp),
                          const SizedBox(height: 12),
                          InviteCodeField(
                            controller: _code,
                            enabled: !state.claiming && !state.isLoading,
                          ),
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: state.claiming || state.isLoading
                                ? null
                                : _claim,
                            child: Text(l.p21parent_claim),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (state.isLoading || state.claiming)
                    const LinearProgressIndicator(),
                  if (state.errorMessage != null ||
                      state.status == ParentStatus.error)
                    ErrorStateView(
                      message: state.errorMessage ?? l.p20parent_error,
                      onRetry: () => cubit.refresh(
                        widget.userId,
                        fullName: widget.fullName,
                      ),
                    ),
                  if (!state.isLoading && state.children.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(l.p21parent_noLinks),
                    ),
                  for (final child in current) _ChildLinkCard(link: child),
                  if (history.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Text(
                        l.p21parent_history,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  for (final child in history) _ChildLinkCard(link: child),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ChildLinkCard extends StatelessWidget {
  const _ChildLinkCard({required this.link});
  final ChildLink link;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: ParentCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                link.childDisplayName?.trim().isNotEmpty == true
                    ? link.childDisplayName!
                    : l.finance_ogrenci,
              ),
              subtitle: link.relationship == null
                  ? null
                  : Text(link.relationship!),
              trailing: ParentStatusBadge(status: link.status),
              onTap: link.isApproved
                  ? () => context.push(
                      '/parent/child-detail',
                      extra: link.studentId,
                    )
                  : null,
            ),
            if (link.isPending) Text(l.p21parent_pendingHelp),
            if (link.isApproved && link.progress != null)
              Wrap(
                spacing: 16,
                runSpacing: 8,
                children: [
                  Text(
                    '${l.p20parent_completedLessons}: ${link.progress!.completedLessonCount}',
                  ),
                  Text(
                    '${l.p20parent_openAssignments}: ${link.progress!.openAssignmentCount}',
                  ),
                  Text(l.p20parent_minutes(link.progress!.weeklyStudyMinutes)),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
