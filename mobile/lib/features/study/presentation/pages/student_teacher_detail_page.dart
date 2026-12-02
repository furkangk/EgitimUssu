import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/core/theme/app_shadows.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/messaging/domain/messaging_contracts.dart';
import 'package:egitim_ussu_mobile/features/messaging/presentation/open_conversation_action.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/student_scope.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/study_format.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/teachers/my_teachers.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/teachers/teacher_widgets.dart';
import 'package:egitim_ussu_mobile/features/teacher_profile/domain/teacher_profile_contracts.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/role_scaffold.dart';
import 'package:egitim_ussu_mobile/shared/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Tam sayfa öğretmen ayrıntısı (`/student/teacher/:teacherUserId`, Ö1).
///
/// Listeden `extra` ile gelen profil anında çizilir; yalnız kimlikle (rota geri
/// yükleme / derin bağlantı) gelinirse profil buradan çekilir. Profil 404 →
/// yalnız ad + "Mesaj gönder"; diğer hatalar yeniden denenebilir hata görünümü.
/// Geri dönüş yalnız sistem geri tuşu/hareketiyle (ux_rules §2).
class StudentTeacherDetailPage extends StatefulWidget {
  const StudentTeacherDetailPage({
    super.key,
    required this.teacherUserId,
    this.studentId,
    this.initial,
  });

  final String teacherUserId;

  /// Sohbet bağlamı olan öğrenci profili; yoksa oturumdan çözülür.
  final String? studentId;
  final MyTeacher? initial;

  @override
  State<StudentTeacherDetailPage> createState() =>
      _StudentTeacherDetailPageState();
}

class _StudentTeacherDetailPageState extends State<StudentTeacherDetailPage> {
  TeacherProfile? _profile;

  /// Bağdaki ad. `extra` router yenilemesinde (oturum olayı) düşebildiği için
  /// açılışta saklanır; sonraki yeniden çizimler `widget.initial`a güvenmez.
  String _linkName = '';
  bool _loading = false;
  String? _error;
  String _studentId = '';

  @override
  void initState() {
    super.initState();
    _profile = widget.initial?.profile;
    _linkName = widget.initial?.displayName.trim() ?? '';
    _studentId = widget.studentId?.trim() ?? '';
    if (_profile == null) {
      _loading = true;
      _fetchProfile();
    }
    if (_studentId.isEmpty) _resolveStudent();
  }

  Future<void> _fetchProfile() async {
    try {
      final TeacherProfile profile = await injector<TeacherRepository>()
          .getProfile(widget.teacherUserId);
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        // 404: bağlı ama profili olmayan öğretmen — profilsiz görünüm.
        if (e.statusCode != 404) _error = e.message;
      });
    }
  }

  Future<void> _retry() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    await _fetchProfile();
  }

  Future<void> _resolveStudent() async {
    final session = context.read<AuthCubit>().state.session;
    try {
      final String id = await StudentScope.resolve(
        userId: session?.userId ?? '',
        fullName: session?.fullName ?? '',
      );
      if (!mounted) return;
      setState(() => _studentId = id);
    } on ApiException {
      // Öğrenci kimliği çözülemezse mesaj düğmesi gizli kalır; profil yine görünür.
    }
  }

  String _name(AppLocalizations l) {
    final String fromProfile = _profile?.fullName.trim() ?? '';
    if (fromProfile.isNotEmpty) return fromProfile;
    return _linkName.isNotEmpty ? _linkName : l.myTeachers_unknownTeacher;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final String name = _name(l);
    return RoleScaffold(
      semanticTitle: name,
      body: _loading
          ? LoadingStateView(message: l.p19list_loading)
          : _error != null
          ? ListView(
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                ErrorStateView(message: _error!, onRetry: _retry),
              ],
            )
          : _content(l, name),
    );
  }

  Widget _content(AppLocalizations l, String name) {
    final TeacherProfile? profile = _profile;
    final String biography = profile?.biography?.trim() ?? '';
    return CustomScrollView(
      slivers: <Widget>[
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          sliver: SliverList(
            delegate: SliverChildListDelegate(<Widget>[
              _ProfileCard(
                teacherUserId: widget.teacherUserId,
                name: name,
                profile: profile,
              ),
              if (profile != null) ...<Widget>[
                const SizedBox(height: 12),
                _InfoBoxes(profile: profile),
                const SizedBox(height: 12),
                _MetaCard(profile: profile),
                if (biography.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 12),
                  _DetailCard(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      biography,
                      style: const TextStyle(
                        color: AppColors.textBody,
                        fontSize: 14,
                        height: 1.55,
                      ),
                    ),
                  ),
                ],
              ],
            ]),
          ),
        ),
        SliverFillRemaining(
          hasScrollBody: false,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Align(
                alignment: Alignment.bottomCenter,
                child: _studentId.isEmpty
                    ? const SizedBox.shrink()
                    : FilledButton.icon(
                        onPressed: () => openConversationAndGo(
                          context,
                          counterpartUserId: widget.teacherUserId,
                          counterpartRole: kParticipantRoleTeacher,
                          studentId: _studentId,
                        ),
                        icon: const Icon(
                          Icons.chat_bubble_outline_rounded,
                          size: 18,
                        ),
                        label: Text(l.p21_text31),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.surface,
                          minimumSize: const Size.fromHeight(52),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Beyaz, kenarlıklı, yumuşak gölgeli kart.
class _DetailCard extends StatelessWidget {
  const _DetailCard({required this.child, required this.padding});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.soft,
      ),
      child: child,
    );
  }
}

/// Avatar 64 · ad + rozet · branş hapı · kısa tanıtım (başlık).
class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.teacherUserId,
    required this.name,
    required this.profile,
  });

  final String teacherUserId;
  final String name;
  final TeacherProfile? profile;

  @override
  Widget build(BuildContext context) {
    final TeacherProfile? p = profile;
    final String subject = p?.subject.trim() ?? '';
    final String headline = p?.headline?.trim() ?? '';
    // Ö1: avatar solda; ad + rozet ve branş hapı sağında; kısa tanıtım altta.
    return _DetailCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              TeacherAvatar(
                teacherUserId: teacherUserId,
                name: name,
                photoUrl: p?.profilePhotoUrl,
                size: 64,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Flexible(
                          child: Text(
                            name,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (p?.isVerified ?? false) ...<Widget>[
                          const SizedBox(width: 6),
                          const TeacherVerifiedBadge(size: 18),
                        ],
                      ],
                    ),
                    if (subject.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          subject,
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (headline.isNotEmpty) ...<Widget>[
            const SizedBox(height: 12),
            Text(
              headline,
              style: const TextStyle(
                color: AppColors.textBody,
                fontSize: 14,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Deneyim / Eğitim / Saatlik — üç eşit bilgi kutusu; boş/0 değer "—".
class _InfoBoxes extends StatelessWidget {
  const _InfoBoxes({required this.profile});

  final TeacherProfile profile;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final String education = profile.educationLevel.trim();
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(
            child: _InfoBox(
              value: profile.experienceYears > 0
                  ? l.p21_experienceYears(profile.experienceYears)
                  : '—',
              label: l.teacherProfile_experience,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _InfoBox(
              value: education.isNotEmpty ? education : '—',
              label: l.teacherProfile_education,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _InfoBox(
              value: profile.hourlyRateAmount > 0
                  ? '${StudyFormat.net(profile.hourlyRateAmount)} ${_currencySymbol(profile.currency)}'
                  : '—',
              label: l.p21_text32,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoBox extends StatelessWidget {
  const _InfoBox({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          // Değer kırpılmaz (para birimi dahil); sığmazsa küçülür.
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 4),
          // Dar kutuda kelime ortasından bölünmez; gerekirse küçülür.
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Konum (boşsa satır yok) + Ders biçimi satırları.
class _MetaCard extends StatelessWidget {
  const _MetaCard({required this.profile});

  final TeacherProfile profile;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final String city = profile.city.trim();
    final String district = profile.district.trim();
    final String location = city.isNotEmpty && district.isNotEmpty
        ? '$city · $district'
        : (city.isNotEmpty ? city : district);
    return _DetailCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        children: <Widget>[
          if (location.isNotEmpty) ...<Widget>[
            _MetaRow(
              icon: Icons.location_on_rounded,
              label: l.myTeachers_location,
              value: location,
            ),
            const SizedBox(height: 12),
          ],
          _MetaRow(
            icon: Icons.cast_for_education_rounded,
            label: l.myTeachers_lessonFormat,
            value: teacherFormatLabel(l, profile.lessonFormat),
          ),
        ],
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: AppColors.tabBackground,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: AppColors.textSecondary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

String _currencySymbol(String currency) => switch (currency.toUpperCase()) {
  'TRY' => '₺',
  'USD' => '\$',
  'EUR' => '€',
  _ => currency,
};
