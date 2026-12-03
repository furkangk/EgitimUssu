import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/cubit/parent_cubit.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/cubit/parent_state.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/payments/parent_payments_view.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/widgets/child_avatar_selector.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/widgets/parent_home_overview.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/widgets/parent_widgets.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/role_scaffold.dart';
import 'package:egitim_ussu_mobile/shared/widgets/session_required_view.dart';
import 'package:egitim_ussu_mobile/shared/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

enum ParentHomeSection { overview, assignments, payments }

class ParentHomePage extends StatelessWidget {
  const ParentHomePage({
    super.key,
    this.section = ParentHomeSection.overview,
    this.initialChildId,
  });

  final ParentHomeSection section;

  /// `?child=<studentId>`: açılışta seçilecek çocuk (onaylı değilse yok sayılır).
  final String? initialChildId;

  @override
  Widget build(BuildContext context) {
    final userId = context.select((AuthCubit c) => c.state.session?.userId);
    if (userId == null) {
      // D-17: Sahte kullanici sentinel'i yok — oturum yoksa veri de yok.
      return const SessionRequiredView();
    }

    final fullName = context.select(
      (AuthCubit c) =>
          c.state.session?.fullName ??
          AppLocalizations.of(context).p20parent_role,
    );

    return BlocProvider<ParentCubit>(
      create: (_) => ParentCubit.create()
        ..load(userId, fullName: fullName, preferredStudentId: initialChildId),
      child: RoleScaffold(
        semanticTitle: AppLocalizations.of(
          context,
        ).p20parent_greeting(fullName.split(' ').first),
        bottomNavigationBar: ParentBottomNav(
          current: section == ParentHomeSection.overview
              ? ParentNavTab.home
              : ParentNavTab.none,
        ),
        body: SafeArea(
          top: false,
          child: Column(
            children: <Widget>[
              Expanded(
                child: BlocBuilder<ParentCubit, ParentState>(
                  builder: (context, state) {
                    if (state.isLoading) {
                      return LoadingStateView(
                        message: AppLocalizations.of(context).p20parent_loading,
                      );
                    }
                    if (state.status == ParentStatus.error) {
                      return Padding(
                        padding: const EdgeInsets.all(20),
                        child: ErrorStateView(
                          message:
                              state.errorMessage ??
                              AppLocalizations.of(context).p20parent_error,
                          onRetry: () => context.read<ParentCubit>().load(
                            userId,
                            fullName: fullName,
                          ),
                        ),
                      );
                    }
                    if (state.approvedChildren.isEmpty) {
                      return _EmptyChildren(
                        onLink: () => context.go('/parent/children'),
                      );
                    }
                    return _HomeContent(
                      userId: userId,
                      fullName: fullName,
                      section: section,
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyChildren extends StatelessWidget {
  const _EmptyChildren({required this.onLink});

  final VoidCallback onLink;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            EmptyStateView(
              title: AppLocalizations.of(context).p20parent_empty,
              subtitle: AppLocalizations.of(context).p20parent_linkHint,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onLink,
              icon: const Icon(Icons.person_add_alt_1_rounded),
              label: Text(AppLocalizations.of(context).p20parent_linkChild),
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
}

class _HomeContent extends StatelessWidget {
  const _HomeContent({
    required this.userId,
    required this.fullName,
    required this.section,
  });

  final ParentHomeSection section;

  final String userId;
  final String fullName;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<ParentCubit>().state;
    final cubit = context.read<ParentCubit>();
    final children = state.approvedChildren;
    final dashboard = state.dashboard;

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => cubit.refresh(userId, fullName: fullName),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: <Widget>[
          if (children.length > 1) ...<Widget>[
            ChildAvatarSelector(
              children: children,
              selectedId: state.selectedStudentId,
              onSelect: (id) => cubit.selectChild(userId, id),
            ),
            const SizedBox(height: 14),
          ],
          if (state.dashboardLoading)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: LoadingStateView(
                message: AppLocalizations.of(context).p20parent_loadingProgress,
              ),
            )
          else if (state.accessDenied)
            EmptyStateView(
              title: AppLocalizations.of(context).p21parent_accessEnded,
              subtitle: AppLocalizations.of(context).p21parent_childrenHint,
            )
          else if (state.errorMessage != null || dashboard == null)
            ErrorStateView(
              message:
                  state.errorMessage ??
                  AppLocalizations.of(context).p20parent_error,
              onRetry: () => cubit.refresh(userId, fullName: fullName),
            )
          else if (section != ParentHomeSection.overview)
            _SectionSummary(dashboard: dashboard, section: section)
          else
            ParentHomeOverview(
              dashboard: dashboard,
              childName: _childName(
                children,
                dashboard,
                AppLocalizations.of(context).finance_ogrenci,
              ),
              colorIndex: children
                  .indexWhere((c) => c.studentId == dashboard.studentId)
                  .clamp(0, 1 << 20),
              onDetail: () => context.push(
                '/parent/child-detail',
                extra: dashboard.studentId,
              ),
              onLessons: () => context.push(
                '/parent/lessons?child=${Uri.encodeQueryComponent(dashboard.studentId)}',
              ),
              onPayments: () => context.push(
                '/parent/payments?child=${Uri.encodeQueryComponent(dashboard.studentId)}',
              ),
            ),
        ],
      ),
    );
  }
}

/// Kartta görünen ad: bağdaki ad, yoksa panodaki ad, o da yoksa [fallback].
String _childName(
  List<ChildLink> children,
  ChildDashboard dashboard,
  String fallback,
) {
  for (final c in children) {
    if (c.studentId == dashboard.studentId) return c.displayName;
  }
  final name = dashboard.childDisplayName?.trim();
  return name == null || name.isEmpty ? fallback : name;
}

class _SectionSummary extends StatelessWidget {
  const _SectionSummary({required this.dashboard, required this.section});
  final ChildDashboard dashboard;
  final ParentHomeSection section;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (section == ParentHomeSection.payments) {
      // Ödemeler ÖM1+ÖM2+ÖM5 (2026-12-02).
      return ParentPaymentsView(
        dashboard: dashboard,
        childName: _childName(
          context.read<ParentCubit>().state.approvedChildren,
          dashboard,
          l10n.finance_ogrenci,
        ),
      );
    }
    final (title, icon, rows) = switch (section) {
      ParentHomeSection.payments => (
        l10n.p20parent_payments,
        Icons.account_balance_wallet_rounded,
        <Widget>[ParentPaymentSection(dashboard: dashboard)],
      ),
      ParentHomeSection.assignments => (
        l10n.p20parent_assignments,
        Icons.assignment_rounded,
        <Widget>[
          _CountRow(
            label: l10n.p20parent_totalAssignments,
            count: dashboard.assignments.totalCount,
          ),
          _CountRow(
            label: l10n.p20parent_completed,
            count: dashboard.assignments.completedCount,
          ),
          _CountRow(
            label: l10n.p20parent_openAssignments,
            count: dashboard.assignments.openCount,
          ),
        ],
      ),
      ParentHomeSection.overview => (
        l10n.p20parent_lessons,
        Icons.menu_book_rounded,
        <Widget>[
          _CountRow(
            label: l10n.p20parent_completedLessons,
            count: dashboard.lessons.completedLessonCount,
          ),
          _CountRow(
            label: l10n.p20parent_plannedLessons,
            count: dashboard.lessons.plannedLessonCount,
          ),
        ],
      ),
    };
    return ParentCard(
      title: title,
      icon: icon,
      child: Column(children: rows),
    );
  }
}

class _CountRow extends StatelessWidget {
  const _CountRow({required this.label, required this.count});
  final String label;
  final int count;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(child: Text(label)),
        Text('$count'),
      ],
    ),
  );
}
