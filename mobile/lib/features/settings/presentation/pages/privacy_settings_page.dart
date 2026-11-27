import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/settings/domain/settings_contracts.dart';
import 'package:egitim_ussu_mobile/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:egitim_ussu_mobile/features/settings/presentation/widgets/settings_widgets.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/legal_text_sheet.dart';
import 'package:egitim_ussu_mobile/shared/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class PrivacySettingsPage extends StatelessWidget {
  const PrivacySettingsPage({super.key, this.cubit, this.setupFailed = false});
  final SettingsCubit? cubit;
  final bool setupFailed;
  @override
  Widget build(BuildContext context) {
    final userId = context.select((AuthCubit c) => c.state.session?.userId);
    final l = AppLocalizations.of(context);
    if (userId == null) {
      return SettingsScaffold(
        title: l.p21privacy_title,
        child: Center(child: Text(l.auth_loginTitle)),
      );
    }
    return BlocProvider<SettingsCubit>(
      key: ValueKey(userId),
      create: (_) => (cubit ?? SettingsCubit.create())
        ..setLocalizations(l)
        ..load(userId),
      child: _PrivacyView(setupFailed: setupFailed),
    );
  }
}

class _PrivacyView extends StatelessWidget {
  const _PrivacyView({required this.setupFailed});
  final bool setupFailed;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SettingsScaffold(
      title: l.p21privacy_title,
      child: BlocBuilder<SettingsCubit, SettingsState>(
        builder: (context, state) {
          final c = context.read<SettingsCubit>()..setLocalizations(l);
          if (state.isLoading) {
            return LoadingStateView(message: l.p21privacy_loading);
          }
          final s = state.settings;
          if (s == null) {
            return ErrorStateView(
              message: state.errorMessage ?? l.p21privacy_loadFailed,
              retryLabel: l.p21schedule_refresh,
              onRetry: c.refresh,
            );
          }
          final titles = {
            PrivacyLevel.standard: l.p21privacy_standard,
            PrivacyLevel.limited: l.p21privacy_limited,
            PrivacyLevel.hidden: l.p21privacy_hidden,
          };
          final hints = {
            PrivacyLevel.standard: l.p21privacy_standardHint,
            PrivacyLevel.limited: l.p21privacy_limitedHint,
            PrivacyLevel.hidden: l.p21privacy_hiddenHint,
          };
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              if (setupFailed) SettingsHint(l.p21consent_setupFailed),
              if (state.isSaving) const LinearProgressIndicator(),
              if (state.errorMessage != null)
                ErrorStateView(
                  message: state.errorMessage!,
                  retryLabel: l.p21schedule_refresh,
                  onRetry: c.refresh,
                ),
              TextButton(
                onPressed: () => showLegalText(context),
                child: Text(l.p21consent_notice),
              ),
              TextButton(
                onPressed: () => showLegalText(context, sharing: true),
                child: Text(l.p21consent_sharing),
              ),
              SettingsHint(l.p21consent_draft),
              SwitchListTile(
                title: Text(l.p21consent_teacher),
                value: s.shareStudyDataWithTeacher,
                onChanged: state.isSaving
                    ? null
                    : (v) => c.setStudySharing(
                        teacher: v,
                        parent: s.shareStudyDataWithParent,
                      ),
              ),
              SwitchListTile(
                title: Text(l.p21consent_parent),
                value: s.shareStudyDataWithParent,
                onChanged: state.isSaving
                    ? null
                    : (v) => c.setStudySharing(
                        teacher: s.shareStudyDataWithTeacher,
                        parent: v,
                      ),
              ),
              SettingsHint(l.p21consent_withdrawHint),
              const SizedBox(height: 18),
              SettingsSectionTitle(l.p21privacy_scope),
              SettingsPanel(
                children: [
                  for (final level in PrivacyLevel.values)
                    SettingsChoiceRow(
                      title: titles[level]!,
                      subtitle: hints[level]!,
                      selected: s.privacyLevel == level,
                      isSaving: state.isSaving,
                      onTap: () => c.setPrivacyLevel(level),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              SettingsSectionTitle(l.p21privacy_sessions),
              SettingsPanel(
                children: [
                  for (final policy in SessionTerminationPolicy.values)
                    SettingsChoiceRow(
                      title: policy == SessionTerminationPolicy.keepLatest
                          ? l.p21privacy_keep
                          : l.p21privacy_latest,
                      subtitle: policy == SessionTerminationPolicy.keepLatest
                          ? l.p21privacy_keepHint
                          : l.p21privacy_latestHint,
                      selected: s.sessionTerminationPolicy == policy,
                      isSaving: state.isSaving,
                      onTap: () => c.setSessionTerminationPolicy(policy),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
