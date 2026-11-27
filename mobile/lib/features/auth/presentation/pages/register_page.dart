import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/core/theme/app_shadows.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_state.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/legal_text_sheet.dart';
import 'package:egitim_ussu_mobile/shared/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key, this.role = 'ogretmen'});

  /// Rol anahtarı: 'ogretmen' | 'veli' | 'ogrenci'.
  final String role;

  int get roleId {
    switch (role) {
      case 'veli':
        return 4;
      case 'ogrenci':
        return 3;
      default:
        return 2;
    }
  }

  String roleTitle(AppLocalizations l) {
    switch (role) {
      case 'veli':
        return l.p21account_parent;
      case 'ogrenci':
        return l.p21account_student;
      default:
        return l.p21account_teacher;
    }
  }

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _shareTeacher=false, _shareParent=false;

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: constraints.maxHeight - 20,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 430),
                  child: BlocBuilder<AuthCubit, AuthState>(
                    builder: (context, state) {
                      return Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          _LogoHeader(roleTitle: widget.roleTitle(AppLocalizations.of(context))),
                          const SizedBox(height: 8),
                          _RoleSelectionReturnBanner(
                            onTap: () => context.go('/role-selection'),
                          ),
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: AppColors.border),
                              boxShadow: AppShadows.soft,
                            ),
                            child: Form(
                              key: _formKey,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  if (state.errorMessage != null) ...<Widget>[
                                    ErrorStateView(
                                      message: state.errorMessage!,
                                    ),
                                    const SizedBox(height: 10),
                                  ],
                                  _LabeledField(
                                    label: AppLocalizations.of(context).auth_firstName,
                                    child: TextFormField(
                                      controller: _firstNameController,
                                      decoration: _inputDecoration(
                                        hintText: AppLocalizations.of(
                                          context,
                                        ).auth_firstNameHint,
                                        icon: Icons.person_outline_rounded,
                                      ),
                                      validator: _requiredValidator,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  _LabeledField(
                                    label: AppLocalizations.of(
                                      context,
                                    ).auth_lastName,
                                    child: TextFormField(
                                      controller: _lastNameController,
                                      decoration: _inputDecoration(
                                        hintText: AppLocalizations.of(
                                          context,
                                        ).auth_lastNameHint,
                                        icon: Icons.badge_outlined,
                                      ),
                                      validator: _requiredValidator,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  _LabeledField(
                                    label: AppLocalizations.of(
                                      context,
                                    ).auth_phone,
                                    child: TextFormField(
                                      controller: _phoneController,
                                      keyboardType: TextInputType.phone,
                                      decoration: _inputDecoration(
                                        hintText: AppLocalizations.of(
                                          context,
                                        ).auth_phoneHint,
                                        icon: Icons.phone_outlined,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  _LabeledField(
                                    label: AppLocalizations.of(
                                      context,
                                    ).common_email,
                                    child: TextFormField(
                                      controller: _emailController,
                                      keyboardType: TextInputType.emailAddress,
                                      decoration: _inputDecoration(
                                        hintText: AppLocalizations.of(
                                          context,
                                        ).common_emailHint,
                                        icon: Icons.mail_outline_rounded,
                                      ),
                                      validator: (value) {
                                        if (value == null ||
                                            !value.contains('@')) {
                                          return AppLocalizations.of(
                                            context,
                                          ).common_invalidEmail;
                                        }
                                        return null;
                                      },
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  _LabeledField(
                                    label: AppLocalizations.of(
                                      context,
                                    ).common_password,
                                    child: TextFormField(
                                      controller: _passwordController,
                                      obscureText: _obscurePassword,
                                      decoration: _inputDecoration(
                                        hintText: AppLocalizations.of(
                                          context,
                                        ).common_passwordHint,
                                        icon: Icons.lock_outline_rounded,
                                        suffixIcon: IconButton(
                                          onPressed: () {
                                            setState(() {
                                              _obscurePassword =
                                                  !_obscurePassword;
                                            });
                                          },
                                          icon: Icon(
                                            _obscurePassword
                                                ? Icons.visibility_outlined
                                                : Icons.visibility_off_outlined,
                                          ),
                                        ),
                                      ),
                                      validator: (value) {
                                        if (value == null || value.length < 8) {
                                          return AppLocalizations.of(
                                            context,
                                          ).common_passwordTooShort;
                                        }
                                        return null;
                                      },
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  Container(
                                    height: 1,
                                    color: const Color(0xFFEFF2F6),
                                  ),
                                  const SizedBox(height: 14),
                                  Text(AppLocalizations.of(context).p21consent_optional),
                                  TextButton(onPressed:()=>showLegalText(context),child:Text(AppLocalizations.of(context).p21consent_notice)),
                                  if(widget.roleId==3)...[
                                    TextButton(onPressed:()=>showLegalText(context,sharing:true),child:Text(AppLocalizations.of(context).p21consent_sharing)),
                                    Material(color:Colors.transparent,child:CheckboxListTile(contentPadding:EdgeInsets.zero,value:_shareTeacher,title:Text(AppLocalizations.of(context).p21consent_teacher),onChanged:state.status==AuthStatus.loading?null:(v)=>setState(()=>_shareTeacher=v??false))),
                                    Material(color:Colors.transparent,child:CheckboxListTile(contentPadding:EdgeInsets.zero,value:_shareParent,title:Text(AppLocalizations.of(context).p21consent_parent),onChanged:state.status==AuthStatus.loading?null:(v)=>setState(()=>_shareParent=v??false))),
                                  ],
                                  SizedBox(
                                    width: double.infinity,
                                    child: FilledButton(
                                      onPressed:
                                          state.status == AuthStatus.loading
                                          ? null
                                          : () {
                                              if (_formKey.currentState
                                                      ?.validate() ??
                                                  false) {
                                                context
                                                    .read<AuthCubit>()
                                                    .register(
                                                      email: _emailController
                                                          .text
                                                          .trim(),
                                                      password:
                                                          _passwordController
                                                              .text,
                                                      firstName:
                                                          _firstNameController
                                                              .text
                                                              .trim(),
                                                      lastName:
                                                          _lastNameController
                                                              .text
                                                              .trim(),
                                                      phoneNumber:
                                                          _phoneController.text
                                                              .trim(),
                                                      roleId: widget.roleId,
                                                      noticeVersion:consentDocumentVersion,
                                                      shareWithTeacher:_shareTeacher,
                                                      shareWithParent:_shareParent,
                                                    );
                                              }
                                            },
                                      style: FilledButton.styleFrom(
                                        backgroundColor: AppColors.primary,
                                        foregroundColor: Colors.white,
                                        minimumSize: const Size.fromHeight(50),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                        ),
                                        elevation: 0,
                                      ),
                                      child: state.status == AuthStatus.loading
                                          ? const SizedBox(
                                              width: 22,
                                              height: 22,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2.2,
                                                color: Colors.white,
                                              ),
                                            )
                                          : Text(
                                              AppLocalizations.of(
                                                context,
                                              ).auth_signUp,
                                              style: theme.textTheme.titleMedium
                                                  ?.copyWith(
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                            ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Center(
                            child: RichText(
                              text: TextSpan(
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w400,
                                ),
                                children: <InlineSpan>[
                                  TextSpan(
                                    text: AppLocalizations.of(
                                      context,
                                    ).auth_hasAccount,
                                  ),
                                  WidgetSpan(
                                    alignment: PlaceholderAlignment.middle,
                                    child: GestureDetector(
                                      onTap: () =>
                                          context.go('/login?role=${widget.role}'),
                                      child: Text(
                                        AppLocalizations.of(
                                          context,
                                        ).auth_signIn,
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                              color: AppColors.primary,
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hintText,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hintText,
      prefixIcon: Icon(icon),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: const Color(0xFFF9FBFD),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
      ),
    );
  }

  String? _requiredValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return AppLocalizations.of(context).common_requiredField;
    }
    return null;
  }
}

class _LogoHeader extends StatelessWidget {
  const _LogoHeader({required this.roleTitle});

  final String roleTitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      children: <Widget>[
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[AppColors.primary, AppColors.primaryDark],
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: AppShadows.soft,
          ),
          child: const Icon(
            Icons.school_rounded,
            color: Colors.white,
            size: 32,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          AppLocalizations.of(context).auth_signUp,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall?.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          AppLocalizations.of(context).p21consent_createAccount(roleTitle),
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: AppColors.textSecondary,
            height: 1.45,
          ),
        ),
      ],
    );
  }
}

class _RoleSelectionReturnBanner extends StatelessWidget {
  const _RoleSelectionReturnBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.primaryLight,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.people_alt_outlined,
                color: AppColors.primary,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    AppLocalizations.of(context).auth_changeRole,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    AppLocalizations.of(context).auth_backToRoleSelection,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              size: 16,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

class _LabeledField extends StatelessWidget {
  const _LabeledField({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}
