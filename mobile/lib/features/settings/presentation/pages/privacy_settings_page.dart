import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/settings/domain/settings_contracts.dart';
import 'package:egitim_ussu_mobile/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:egitim_ussu_mobile/features/settings/presentation/sharing/study_sharing_card.dart';
import 'package:egitim_ussu_mobile/features/settings/presentation/widgets/settings_widgets.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/student_scope.dart';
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
      child: _PrivacyView(userId: userId, setupFailed: setupFailed),
    );
  }
}

class _PrivacyView extends StatelessWidget {
  const _PrivacyView({required this.userId, required this.setupFailed});
  final String userId;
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
              _PrivacySharingSection(
                userId: userId,
                value: s.sharing,
                busy: state.isSaving,
                onChanged: c.setStudySharing,
              ),
              SettingsHint(l.p21consent_withdrawHint),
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

/// Paylaşım kartı + kişi adları. Adlar oturumdaki kullanıcının öğrenci profil
/// kimliğiyle yüklenir.
class _PrivacySharingSection extends StatefulWidget {
  const _PrivacySharingSection({
    required this.userId,
    required this.value,
    required this.busy,
    required this.onChanged,
  });

  final String userId;
  final StudySharingChoice value;
  final bool busy;
  final Future<bool> Function(StudySharingChoice) onChanged;

  @override
  State<_PrivacySharingSection> createState() => _PrivacySharingSectionState();
}

class _PrivacySharingSectionState extends State<_PrivacySharingSection> {
  SharingPeople _people = SharingPeople.empty;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// Veli/öğretmen uçları öğrenci **profil** kimliği ister (oturum kullanıcı
  /// kimliği değil). Profil yoksa (öğretmen/veli) ya da sorgu hata verirse kart
  /// boş kişilerle çalışır.
  Future<void> _load() async {
    String? profileId;
    try {
      profileId = await StudentScope.existing(widget.userId);
    } catch (_) {
      profileId = null;
    }
    if (profileId == null) return;
    final people = await loadSharingPeople(profileId);
    if (mounted) setState(() => _people = people);
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return StudySharingCard(
      value: widget.value,
      busy: widget.busy,
      people: _people,
      onChanged: widget.onChanged,
      onToast: _toast,
      hint: l.sharing_hintPrivacy,
      closeLocation: l.sharing_locGoals,
    );
  }
}
