import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/core/theme/app_shadows.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/messaging/domain/messaging_contracts.dart';
import 'package:egitim_ussu_mobile/features/messaging/presentation/open_conversation_action.dart';
import 'package:egitim_ussu_mobile/features/scheduling/domain/scheduling_contracts.dart';
import 'package:egitim_ussu_mobile/features/students/domain/student_invitation_contracts.dart';
import 'package:egitim_ussu_mobile/features/students/presentation/cubit/student_invitations_cubit.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/student_scope.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/study_format.dart';
import 'package:egitim_ussu_mobile/features/teacher_profile/domain/teacher_profile_contracts.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/invite_code_field.dart';
import 'package:egitim_ussu_mobile/shared/widgets/role_header.dart';
import 'package:egitim_ussu_mobile/shared/widgets/role_scaffold.dart';
import 'package:egitim_ussu_mobile/shared/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// "Öğretmenim" ekranı (ogrenci_ux §10) — "Diğer" hub'ından açılır (push).
/// Yalnızca öğrencinin bağlı olduğu öğretmen(ler)i gösterir (dersler artık burada
/// listelenmez; onlar Takvim ekranındadır). Bağlı öğretmenler güvenli öğrenci-kapsamlı
/// endpoint'ten (`/scheduling/students/{id}/lessons`, IStudentDirectory ile IDOR korumalı)
/// gelen derslerin [LessonSchedule.teacherUserId] kümesinden türetilir; her öğretmenin
/// profili `/api/teachers/profiles/{userId}` ile getirilip kart olarak gösterilir.
class StudentTeacherPage extends StatefulWidget {
  const StudentTeacherPage({super.key});

  @override
  State<StudentTeacherPage> createState() => _StudentTeacherPageState();
}

class _StudentTeacherPageState extends State<StudentTeacherPage> {
  SchedulingRepository get _repo => injector<SchedulingRepository>();
  TeacherRepository get _teacherRepo => injector<TeacherRepository>();

  String? _studentId;
  List<TeacherProfile> _teachers = <TeacherProfile>[];
  bool _loading = true;
  int _generation = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!mounted) return;
    final generation = ++_generation;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final session = context.read<AuthCubit>().state.session;
      final studentId =
          _studentId ??
          await StudentScope.resolve(
            userId: session?.userId ?? '',
            fullName: session?.fullName ?? '',
          );
      final lessons = await _repo.listStudentLessons(studentId: studentId);
      final teachers = await _loadTeachers(lessons);
      if (!mounted || generation != _generation) return;
      setState(() {
        _studentId = studentId;
        _teachers = teachers;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (mounted && generation == _generation) {
        setState(() {
          _error = e.message;
          _loading = false;
        });
      }
    }
  }

  /// Derslerdeki benzersiz [LessonSchedule.teacherUserId] kümesinden öğretmen
  /// profillerini paralel çeker; hata tekrar deneme görünümüne taşınır. Sonuç ada göre sıralanır.
  Future<List<TeacherProfile>> _loadTeachers(
    List<LessonSchedule> lessons,
  ) async {
    final List<String> userIds = lessons
        .map((LessonSchedule l) => l.teacherUserId)
        .where((String id) => id.isNotEmpty)
        .toSet()
        .toList();
    final List<TeacherProfile> result = <TeacherProfile>[];
    await Future.wait(
      userIds.map((String id) async {
        result.add(await _teacherRepo.getProfile(id));
      }),
    );
    result.sort(
      (TeacherProfile a, TeacherProfile b) =>
          a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase()),
    );
    return result;
  }

  @override
  Widget build(BuildContext context) {
    return RoleScaffold(
      semanticTitle: AppLocalizations.of(context).study_myTeachers,
      actions: <RoleHeaderAction>[
        RoleHeaderAction(
          icon: Icons.person_add_alt_1_rounded,
          tooltip: AppLocalizations.of(context).p21_join,
          onPressed: _join,
        ),
      ],
      body: _loading
          ? LoadingStateView(message: AppLocalizations.of(context).p21_text28)
          : _error != null
          ? ErrorStateView(message: _error!, onRetry: _load)
          : _content(),
    );
  }

  Future<void> _join() async {
    final controller = TextEditingController();
    final key = GlobalKey<FormState>();
    final cubit = StudentInvitationsCubit(
      injector<StudentInvitationRepository>(),
      '',
    );
    final l = AppLocalizations.of(context);
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) =>
          BlocBuilder<StudentInvitationsCubit, StudentInvitationsState>(
            bloc: cubit,
            builder: (context, state) => PopScope(
              canPop: !state.saving,
              child: AlertDialog(
                title: Text(l.p21_join),
                content: Form(
                  key: key,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      InviteCodeField(
                        controller: controller,
                        enabled: !state.saving,
                      ),
                      if (state.error != null)
                        Text(
                          state.error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: state.saving
                        ? null
                        : () => Navigator.pop(dialogContext, false),
                    child: Text(l.finance_vazgec),
                  ),
                  FilledButton(
                    onPressed: state.saving
                        ? null
                        : () async {
                            if (!key.currentState!.validate()) return;
                            if (await cubit.claim(controller.text) &&
                                dialogContext.mounted) {
                              Navigator.pop(dialogContext, true);
                            }
                          },
                    child: Text(l.p21_join),
                  ),
                ],
              ),
            ),
          ),
    );
    await cubit.close();
    // The route exit animation still owns its field for one frame.
    WidgetsBinding.instance.addPostFrameCallback((_) => controller.dispose());
    if (accepted == true && mounted) {
      _studentId = null;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l.p21_claimSuccess)));
      await _load();
    }
  }

  Widget _content() {
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _load,
      child: ListView(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: <Widget>[
          if (_teachers.isNotEmpty) ...<Widget>[
            Text(
              AppLocalizations.of(context).p21_teacherCount(_teachers.length),
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: 14),
          ],
          if (_teachers.isEmpty)
            EmptyStateView(
              title: AppLocalizations.of(context).p21_text29,
              subtitle: AppLocalizations.of(context).p21_text30,
            )
          else
            ..._teachers.map(
              (TeacherProfile t) => Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: _TeacherCard(teacher: t, studentId: _studentId ?? ''),
              ),
            ),
        ],
      ),
    );
  }
}

/// Öğrencinin bağlı olduğu bir öğretmenin bilgi kartı. Uygulamanın gradient hero
/// dilini (ana sayfa çalışma kartı) izler: navy→mavi degrade başlık bandında avatar +
/// ad + doğrulama + branş rozeti; altında beyaz gövdede deneyim/branş/ücret istatistik
/// satırı, konum/format meta bilgisi ve "Hakkında" bölümü.
class _TeacherCard extends StatefulWidget {
  const _TeacherCard({required this.teacher, required this.studentId});

  final TeacherProfile teacher;

  /// D-08: Sohbetin bağlamı olan öğrenci profili — "Mesaj gönder" bunu gönderir.
  final String studentId;

  @override
  State<_TeacherCard> createState() => _TeacherCardState();
}

class _TeacherCardState extends State<_TeacherCard> {
  bool _expanded = false;

  TeacherProfile get teacher => widget.teacher;

  String get _initials {
    final List<String> parts = teacher.fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((String p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }

  String _formatLabel(String format) => switch (format) {
    'InPerson' => AppLocalizations.of(context).dashboard_modeInPerson,
    'Online' => AppLocalizations.of(context).dashboard_modeOnline,
    _ => AppLocalizations.of(context).teacherProfile_onlineInPerson,
  };

  String _currencySymbol(String currency) => switch (currency.toUpperCase()) {
    'TRY' => '₺',
    'USD' => '\$',
    'EUR' => '€',
    _ => currency,
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.skyBorder),
        boxShadow: AppShadows.soft,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // Yalnızca başlık her zaman görünür; ok'a (ya da başlığa) dokununca gövde açılır.
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            child: _header(),
          ),
          AnimatedSize(
            duration: Duration(milliseconds: 220),
            curve: Curves.easeInOut,
            alignment: Alignment.topCenter,
            child: _expanded ? _body() : SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }

  /// Açıldığında görünen gövde: deneyim/eğitim/ücret + konum/format + "Hakkında".
  Widget _body() {
    final bool hasBio =
        teacher.biography != null && teacher.biography!.trim().isNotEmpty;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _statRow(),
          SizedBox(height: 14),
          _metaRow(),
          // D-08 (M16): Öğrenci öğretmenine yazar. Öğrenci kendi profil kimliğini
          // bildiğinden sohbet bağlamı burada tamdır.
          if (widget.studentId.isNotEmpty) ...<Widget>[
            SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: FilledButton.icon(
                onPressed: () => openConversationAndGo(
                  context,
                  counterpartUserId: teacher.userId,
                  counterpartRole: kParticipantRoleTeacher,
                  studentId: widget.studentId,
                ),
                icon: Icon(Icons.chat_bubble_outline_rounded, size: 18),
                label: Text(AppLocalizations.of(context).p21_text31),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
          if (hasBio) ...<Widget>[
            SizedBox(height: 14),
            Divider(height: 1, color: AppColors.divider),
            SizedBox(height: 12),
            Text(
              AppLocalizations.of(context).teacherProfile_about,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 13,
                color: AppColors.textPrimary,
              ),
            ),
            SizedBox(height: 5),
            Text(
              teacher.biography!.trim(),
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Navy→mavi degrade başlık bandı: avatar + ad + doğrulama + branş rozeti.
  Widget _header() {
    final String headline =
        (teacher.headline != null && teacher.headline!.trim().isNotEmpty)
        ? teacher.headline!.trim()
        : teacher.subject;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(16, 18, 16, 18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: <Color>[AppColors.primary, AppColors.secondary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          _avatar(),
          SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        teacher.fullName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    if (teacher.isVerified) ...<Widget>[
                      SizedBox(width: 6),
                      Icon(
                        Icons.verified_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                    ],
                  ],
                ),
                if (headline.trim().isNotEmpty) ...<Widget>[
                  SizedBox(height: 3),
                  Text(
                    headline,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12.5,
                      height: 1.3,
                    ),
                  ),
                ],
                if (teacher.subject.trim().isNotEmpty) ...<Widget>[
                  SizedBox(height: 8),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          Icons.menu_book_rounded,
                          color: Colors.white,
                          size: 13,
                        ),
                        SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            teacher.subject,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(width: 8),
          // Detayları aç/kapat oku — açıkken 180° döner.
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: AnimatedRotation(
              turns: _expanded ? 0.5 : 0.0,
              duration: Duration(milliseconds: 220),
              curve: Curves.easeInOut,
              child: Icon(
                Icons.keyboard_arrow_down_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Deneyim / Branş / Ücret — beyaz gövdede 3'lü istatistik satırı.
  Widget _statRow() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Expanded(
          child: _TeacherStat(
            icon: Icons.workspace_premium_rounded,
            color: AppColors.accentOrange,
            value: teacher.experienceYears > 0
                ? AppLocalizations.of(
                    context,
                  ).p21_experienceYears(teacher.experienceYears)
                : '—',
            label: AppLocalizations.of(context).teacherProfile_experience,
          ),
        ),
        _StatDivider(),
        Expanded(
          child: _TeacherStat(
            icon: Icons.school_rounded,
            color: AppColors.accentBlue,
            value: teacher.educationLevel.trim().isNotEmpty
                ? teacher.educationLevel.trim()
                : '—',
            label: AppLocalizations.of(context).teacherProfile_education,
          ),
        ),
        _StatDivider(),
        Expanded(
          child: _TeacherStat(
            icon: Icons.payments_rounded,
            color: AppColors.accentGreen,
            value: teacher.hourlyRateAmount > 0
                ? '${StudyFormat.net(teacher.hourlyRateAmount)} ${_currencySymbol(teacher.currency)}'
                : '—',
            label: AppLocalizations.of(context).p21_text32,
          ),
        ),
      ],
    );
  }

  /// Konum + ders formatı satır-içi meta bilgisi.
  Widget _metaRow() {
    final String location = teacher.district.trim().isNotEmpty
        ? '${teacher.city} · ${teacher.district}'
        : teacher.city;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.tabBackground,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: <Widget>[
          if (location.trim().isNotEmpty)
            Expanded(
              child: _TeacherMeta(
                icon: Icons.location_on_rounded,
                label: location,
              ),
            ),
          _TeacherMeta(
            icon: Icons.cast_for_education_rounded,
            label: _formatLabel(teacher.lessonFormat),
          ),
        ],
      ),
    );
  }

  Widget _avatar() {
    final String? photo = teacher.profilePhotoUrl;
    final Widget inner = (photo != null && photo.isNotEmpty)
        ? ClipOval(
            child: Image.network(
              photo,
              width: 56,
              height: 56,
              fit: BoxFit.cover,
            ),
          )
        : Text(
            _initials,
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 20,
            ),
          );
    return Container(
      width: 56,
      height: 56,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.55),
          width: 2,
        ),
      ),
      child: inner,
    );
  }
}

/// Öğretmen kartındaki istatistik satırının tek bir sütunu (ikon + değer + etiket).
class _TeacherStat extends StatelessWidget {
  const _TeacherStat({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 19),
        ),
        SizedBox(height: 8),
        Text(
          value,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 14,
            color: AppColors.textPrimary,
          ),
        ),
        SizedBox(height: 2),
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textMuted, fontSize: 11),
        ),
      ],
    );
  }
}

/// İstatistik sütunları arasındaki ince dikey ayraç.
class _StatDivider extends StatelessWidget {
  const _StatDivider();

  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: 38, color: AppColors.divider);
  }
}

/// Satır-içi meta öğesi (ikon + kısa etiket).
class _TeacherMeta extends StatelessWidget {
  const _TeacherMeta({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icon, size: 15, color: AppColors.textSecondary),
        SizedBox(width: 6),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
