import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/cubit/parent_claim_cubit.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/invite_code_field.dart';
import 'package:egitim_ussu_mobile/shared/widgets/role_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Tam sayfa "Çocuk ekle" (`/parent/children/add`, Çocuklarım ÇK1): çocuğun ya
/// da öğretmeninin verdiği 8 karakterlik davet koduyla bağ kurar
/// (`POST /api/parents/children/claim-invite`).
///
/// Başarıda bildirim gösterip `true` ile geri döner; liste yenilenir.
/// Başarısızlıkta form açık kalır ve hata gösterilir.
class ParentAddChildPage extends StatefulWidget {
  const ParentAddChildPage({super.key});

  @override
  State<ParentAddChildPage> createState() => _ParentAddChildPageState();
}

class _ParentAddChildPageState extends State<ParentAddChildPage> {
  final TextEditingController _controller = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final ParentClaimCubit _cubit = ParentClaimCubit(
    injector<ParentRepository>(),
  );

  @override
  void dispose() {
    _controller.dispose();
    _cubit.close();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_cubit.state.saving) return;
    if (!_formKey.currentState!.validate()) return;
    final success = AppLocalizations.of(context).parentChildren_addSuccess;
    final joined = await _cubit.claim(_controller.text);
    if (!joined || !mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(success)));
    context.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return RoleScaffold(
      semanticTitle: l.parentChildren_addTitle,
      body: BlocBuilder<ParentClaimCubit, ParentClaimState>(
        bloc: _cubit,
        builder: (context, state) => ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          children: <Widget>[
            Text(
              l.parentChildren_addTitle,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              l.parentChildren_addIntro,
              style: const TextStyle(
                color: AppColors.textBody,
                fontSize: 14,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 16),
            Form(
              key: _formKey,
              child: InviteCodeField(
                controller: _controller,
                enabled: !state.saving,
              ),
            ),
            if (state.error != null) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                state.error!,
                style: const TextStyle(color: AppColors.error),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              l.parentChildren_addHint,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: state.saving ? null : _submit,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.surface,
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: state.saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primary,
                      ),
                    )
                  : Text(l.p21parent_claim),
            ),
          ],
        ),
      ),
    );
  }
}
