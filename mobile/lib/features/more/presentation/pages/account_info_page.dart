import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/more/domain/account_contracts.dart';
import 'package:egitim_ussu_mobile/features/more/presentation/cubit/account_cubit.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/role_scaffold.dart';
import 'package:egitim_ussu_mobile/shared/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class AccountInfoPage extends StatelessWidget {
  const AccountInfoPage({super.key});
  @override
  Widget build(BuildContext context) {
    final user = context.select((AuthCubit c) => c.state.session?.userId);
    final l = AppLocalizations.of(context);
    if (user == null) {
      return RoleScaffold(body: Center(child: Text(l.auth_loginTitle)));
    }
    return BlocProvider(
      key: ValueKey(user),
      create: (_) => AccountCubit(injector<AccountRepository>())..load(),
      child: const _AccountView(),
    );
  }
}

class _AccountView extends StatelessWidget {
  const _AccountView();
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return RoleScaffold(
      semanticTitle: l.p21account_title,
      body: BlocBuilder<AccountCubit, AccountState>(
        builder: (context, s) {
          final c = context.read<AccountCubit>();
          if (s.loading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (s.account == null) {
            return ErrorStateView(
              message: s.error ?? l.p21account_loadFailed,
              retryLabel: l.p21schedule_refresh,
              onRetry: c.load,
            );
          }
          final account = s.account!;
          String date(DateTime? d) => d == null
              ? '—'
              : DateFormat.yMMMd(
                  Localizations.localeOf(context).toString(),
                ).add_Hm().format(d.toLocal());
          String role(String r) => switch (r) {
            'Teacher' => l.p21account_teacher,
            'Student' => l.p21account_student,
            'Parent' => l.p21account_parent,
            'Admin' => l.p21account_admin,
            _ => l.p21account_title,
          };
          return RefreshIndicator(
            onRefresh: c.load,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (s.saving) const LinearProgressIndicator(),
                if (s.error != null)
                  ErrorStateView(
                    message: s.error!,
                    retryLabel: l.p21schedule_refresh,
                    onRetry: c.load,
                  ),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          account.fullName,
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 8),
                        Text(account.email),
                        const SizedBox(height: 8),
                        Text(account.roles.map(role).join(', ')),
                      ],
                    ),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.event_available),
                  title: Text(l.p21account_created),
                  subtitle: Text(date(account.createdOnUtc)),
                ),
                ListTile(
                  leading: const Icon(Icons.verified_user_outlined),
                  title: Text(
                    account.emailConfirmed
                        ? l.p21account_verified
                        : l.p21account_unverified,
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.password),
                  title: Text(l.p21account_password),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(
                    Uri(
                      path: '/password-reset',
                      queryParameters: {'email': account.email},
                    ).toString(),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.devices),
                  title: Text(l.sessions_title),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/account/sessions'),
                ),
                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: Text(l.p21_privacy),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/settings/privacy'),
                ),
                const Divider(),
                if (s.deletion?.pending == true) ...[
                  Text(
                    l.p21account_pending,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  ListTile(
                    title: Text(l.p21account_requested),
                    subtitle: Text(date(s.deletion?.requestedOnUtc)),
                  ),
                  ListTile(
                    title: Text(l.p21account_scheduled),
                    subtitle: Text(date(s.deletion?.scheduledForUtc)),
                  ),
                  OutlinedButton(
                    onPressed: s.saving ? null : c.cancelDeletion,
                    child: Text(l.p21account_cancelDeletion),
                  ),
                ] else ...[
                  Text(l.p21account_deleteHint),
                  const SizedBox(height: 12),
                  FilledButton.tonal(
                    onPressed: s.saving ? null : () => _confirm(context, c),
                    child: Text(l.p21account_delete),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _confirm(BuildContext context, AccountCubit c) async {
    final l = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(l.p21account_delete),
        content: Text(l.p21account_deleteHint),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d, false),
            child: Text(l.common_cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(d, true),
            child: Text(l.common_continue),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) await c.requestDeletion();
  }
}
