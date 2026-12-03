import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/assignments/parent_assignments_view.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/cubit/parent_cubit.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/cubit/parent_state.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/widgets/child_avatar_selector.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/widgets/parent_widgets.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/role_scaffold.dart';
import 'package:egitim_ussu_mobile/shared/widgets/session_required_view.dart';
import 'package:egitim_ussu_mobile/shared/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Veli Ödevler sayfası (VÖ1 + ÖM5 çocuk seçici). `/parent/assignments?child=<id>`.
/// Kabuk `ParentLessonsPage` ile aynı desendir; veri çocuk panelinden gelir
/// (`ChildDashboard.assignmentItems`), ek istek yoktur.
class ParentAssignmentsPage extends StatelessWidget {
  const ParentAssignmentsPage({super.key, this.initialChildId, this.now});

  /// `?child=<studentId>`: açılışta seçilecek çocuk (onaylı değilse yok sayılır).
  final String? initialChildId;

  /// Testler için sabit saat.
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final userId = context.select((AuthCubit c) => c.state.session?.userId);
    if (userId == null) return const SessionRequiredView();
    final fullName = context.select(
      (AuthCubit c) => c.state.session?.fullName ?? l10n.p20parent_role,
    );

    return BlocProvider<ParentCubit>(
      create: (_) => ParentCubit.create()
        ..load(userId, fullName: fullName, preferredStudentId: initialChildId),
      child: RoleScaffold(
        semanticTitle: l10n.parentAssignments_title,
        bottomNavigationBar: const ParentBottomNav(current: ParentNavTab.none),
        body: SafeArea(
          top: false,
          child: BlocBuilder<ParentCubit, ParentState>(
            builder: (context, state) {
              final cubit = context.read<ParentCubit>();
              if (state.isLoading) {
                return LoadingStateView(message: l10n.p20parent_loading);
              }
              if (state.status == ParentStatus.error) {
                return Padding(
                  padding: const EdgeInsets.all(20),
                  child: ErrorStateView(
                    message: state.errorMessage ?? l10n.p20parent_error,
                    onRetry: () => cubit.load(userId, fullName: fullName),
                  ),
                );
              }
              if (state.approvedChildren.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        EmptyStateView(
                          title: l10n.p20parent_empty,
                          subtitle: l10n.p20parent_linkHint,
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: () => context.go('/parent/children'),
                          icon: const Icon(Icons.person_add_alt_1_rounded),
                          label: Text(l10n.p20parent_linkChild),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            minimumSize: const Size(220, 48),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }
              final dashboard = state.dashboard;
              return RefreshIndicator(
                color: AppColors.primary,
                onRefresh: () => cubit.refresh(userId, fullName: fullName),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: <Widget>[
                    if (state.approvedChildren.length > 1) ...<Widget>[
                      ChildAvatarSelector(
                        children: state.approvedChildren,
                        selectedId: state.selectedStudentId,
                        onSelect: (id) => cubit.selectChild(userId, id),
                      ),
                      const SizedBox(height: 14),
                    ],
                    if (state.dashboardLoading)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 40),
                        child: LoadingStateView(
                          message: l10n.p20parent_loadingProgress,
                        ),
                      )
                    else if (state.accessDenied)
                      EmptyStateView(
                        title: l10n.p21parent_accessEnded,
                        subtitle: l10n.p21parent_childrenHint,
                      )
                    else if (state.errorMessage != null || dashboard == null)
                      ErrorStateView(
                        message: state.errorMessage ?? l10n.p20parent_error,
                        onRetry: () =>
                            cubit.refresh(userId, fullName: fullName),
                      )
                    else
                      ParentAssignmentsView(
                        // Çocuk değişince açık satır ve katlı bölüm sıfırlanır.
                        key: ValueKey<String>(dashboard.studentId),
                        items: dashboard.assignmentItems,
                        childName: _childName(
                          state.approvedChildren,
                          dashboard,
                        ),
                        now: now,
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Bağdaki ad, yoksa panodaki ad; ikisi de yoksa `null` (adsız başlıklar).
String? _childName(List<ChildLink> children, ChildDashboard dashboard) {
  for (final c in children) {
    if (c.studentId == dashboard.studentId) {
      final name = c.childDisplayName?.trim();
      if (name != null && name.isNotEmpty) return name;
    }
  }
  final name = dashboard.childDisplayName?.trim();
  return name == null || name.isEmpty ? null : name;
}
