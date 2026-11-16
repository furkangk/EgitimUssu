import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/cubit/parent_cubit.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/cubit/parent_state.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/widgets/parent_widgets.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/session_required_view.dart';
import 'package:egitim_ussu_mobile/shared/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class ParentProfilePage extends StatelessWidget {
  const ParentProfilePage({super.key});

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
    final email = context.select((AuthCubit c) => c.state.session?.email ?? '');

    return BlocProvider<ParentCubit>(
      create: (_) => ParentCubit.create()..load(userId, fullName: fullName),
      child: Scaffold(
        backgroundColor: AppColors.background,
        bottomNavigationBar: const ParentBottomNav(
          current: ParentNavTab.profile,
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: <Widget>[
              ParentHeader(
                title: AppLocalizations.of(context).p21parent_profile,
              ),
              const SizedBox(height: 4),
              BlocBuilder<ParentCubit, ParentState>(
                builder: (context, state) => _ProfileHeaderCard(
                  fullName: state.profile?.fullName ?? fullName,
                  email: email,
                ),
              ),
              BlocBuilder<ParentCubit, ParentState>(
                builder: (context, state) => state.isLoading
                    ? const LinearProgressIndicator()
                    : state.status == ParentStatus.error
                    ? ErrorStateView(
                        message:
                            state.errorMessage ??
                            AppLocalizations.of(context).p20parent_error,
                        onRetry: () => context.read<ParentCubit>().load(
                          userId,
                          fullName: fullName,
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
              const SizedBox(height: 14),
              BlocBuilder<ParentCubit, ParentState>(
                builder: (context, state) {
                  final profile = state.profile;
                  return ParentCard(
                    title: AppLocalizations.of(context).p21parent_contact,
                    icon: Icons.contact_phone_rounded,
                    child: Column(
                      children: <Widget>[
                        _InfoRow(
                          icon: Icons.phone_rounded,
                          label: AppLocalizations.of(context).p21_phone,
                          value: profile?.contactPhone ?? '—',
                        ),
                        _InfoRow(
                          icon: Icons.mail_rounded,
                          label: AppLocalizations.of(context).p21_email,
                          value: profile?.contactEmail ?? email,
                        ),
                        _InfoRow(
                          icon: Icons.family_restroom_rounded,
                          label: AppLocalizations.of(
                            context,
                          ).p21parent_linkCount,
                          value: '${state.approvedChildren.length}',
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 14),
              _MenuTile(
                icon: Icons.notifications_rounded,
                label: AppLocalizations.of(context).p21_notifications,
                onTap: () => context.go('/parent/notifications'),
              ),
              _MenuTile(
                icon: Icons.family_restroom_rounded,
                label: AppLocalizations.of(context).p21parent_children,
                onTap: () => context.go('/parent/children'),
              ),
              _MenuTile(
                icon: Icons.chat_bubble,
                label: AppLocalizations.of(context).p20parent_messages,
                onTap: () => context.push('/messages'),
              ),
              _MenuTile(
                icon: Icons.inbox,
                label: AppLocalizations.of(context).p19list_notifications,
                onTap: () => context.push('/notifications'),
              ),
              _MenuTile(icon:Icons.manage_accounts_outlined,label:AppLocalizations.of(context).p21account_title,onTap:()=>context.push('/account-info')),
              _MenuTile(
                icon: Icons.privacy_tip,
                label: AppLocalizations.of(context).p21_privacy,
                onTap: () => context.push('/settings/privacy'),
              ),
              _MenuTile(
                icon: Icons.devices,
                label: AppLocalizations.of(context).p21parent_sessions,
                onTap: () => context.push('/account/sessions'),
              ),
              _MenuTile(
                icon: Icons.workspace_premium,
                label: AppLocalizations.of(context).p21_membership,
                onTap: () => context.push('/membership'),
              ),
              const SizedBox(height: 8),
              _MenuTile(
                icon: Icons.logout_rounded,
                label: AppLocalizations.of(context).more_logoutTitle,
                color: AppColors.accentRed,
                onTap: () => context.read<AuthCubit>().logout(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileHeaderCard extends StatelessWidget {
  const _ProfileHeaderCard({required this.fullName, required this.email});

  final String fullName;
  final String email;

  @override
  Widget build(BuildContext context) {
    return ParentCard(
      child: Row(
        children: <Widget>[
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: <Color>[AppColors.primary, AppColors.primaryDark],
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.person_rounded,
              color: Colors.white,
              size: 30,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  fullName,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 2),
                Text(
                  email.isEmpty
                      ? AppLocalizations.of(context).p21parent_account
                      : email,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 18, color: AppColors.textSecondary),
          const SizedBox(width: 10),
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? AppColors.primary;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: <Widget>[
                Icon(icon, color: tint, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: color ?? AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 15,
                  color: AppColors.textMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
