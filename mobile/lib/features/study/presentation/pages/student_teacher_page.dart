import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/core/theme/app_shadows.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/messaging/domain/messaging_contracts.dart';
import 'package:egitim_ussu_mobile/features/messaging/presentation/open_conversation_action.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/student_scope.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/teachers/my_teachers.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/teachers/teacher_widgets.dart';
import 'package:egitim_ussu_mobile/features/teacher_profile/domain/teacher_profile_contracts.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/role_scaffold.dart';
import 'package:egitim_ussu_mobile/shared/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// "Öğretmenlerim" (Ö1) — Profil sekmesinden itilir.
///
/// Liste öğretmen–öğrenci **bağından** beslenir ([loadMyTeachers]): davetle bağlanıp
/// henüz dersi olmayan öğretmen de görünür. Tek beyaz kartta kişi satırları (avatar,
/// ad + doğrulama rozeti, "Branş · Ders biçimi", sağda mesaj düğmesi); satıra
/// dokununca tam sayfa ayrıntı (`/student/teacher/:teacherUserId`), alttaki
/// "Öğretmen ekle" satırı tam sayfa davet kodu formunu (`/student/teacher/join`) iter.
/// İki dönüşte de liste kendini yeniler (ux_rules §2 — pop sonucu taşınmaz).
class StudentTeacherPage extends StatefulWidget {
  const StudentTeacherPage({super.key});

  @override
  State<StudentTeacherPage> createState() => _StudentTeacherPageState();
}

class _StudentTeacherPageState extends State<StudentTeacherPage> {
  String? _studentId;
  List<MyTeacher> _teachers = <MyTeacher>[];
  bool _loading = true;
  bool _loadedOnce = false;
  int _generation = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// [reresolve]: öğrenci kimliği oturumdan yeniden çözülür (katılım profili
  /// birleştirebilir). Eski kimlik yeniden çizim için yerinde kalır; aksi halde
  /// yenileme sürerken mesaj düğmeleri kaybolurdu.
  Future<void> _load({bool reresolve = false}) async {
    if (!mounted) return;
    final generation = ++_generation;
    setState(() {
      // Yenilemede mevcut liste yerinde kalır; tam ekran yükleme yalnız ilk açılışta.
      _loading = !_loadedOnce;
      _error = null;
    });
    try {
      final session = context.read<AuthCubit>().state.session;
      final String? known = reresolve ? null : _studentId;
      final studentId =
          known ??
          await StudentScope.resolve(
            userId: session?.userId ?? '',
            fullName: session?.fullName ?? '',
          );
      final teachers = await loadMyTeachers(
        studentId: studentId,
        links: injector<MessagingRepository>(),
        profiles: injector<TeacherRepository>(),
      );
      if (!mounted || generation != _generation) return;
      setState(() {
        _studentId = studentId;
        _teachers = teachers;
        _loading = false;
        _loadedOnce = true;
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

  Future<void> _openDetail(MyTeacher teacher) async {
    await context.push(
      '/student/teacher/${teacher.teacherUserId}?studentId=${_studentId ?? ''}',
      extra: teacher,
    );
    if (!mounted) return;
    await _load(reresolve: true);
  }

  Future<void> _openJoin() async {
    await context.push('/student/teacher/join');
    if (!mounted) return;
    await _load(reresolve: true);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return RoleScaffold(
      semanticTitle: l.study_myTeachers,
      body: _loading
          ? LoadingStateView(message: l.p21_text28)
          : _error != null
          ? ListView(
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                ErrorStateView(message: _error!, onRetry: _load),
              ],
            )
          : _content(l),
    );
  }

  Widget _content(AppLocalizations l) {
    final String studentId = _studentId ?? '';
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          if (_teachers.isEmpty)
            EmptyStateView(title: l.p21_text29, subtitle: l.p21_text30)
          else
            _TeacherListCard(
              teachers: _teachers,
              studentId: studentId,
              onOpen: _openDetail,
            ),
          const SizedBox(height: 12),
          _AddTeacherRow(onTap: _openJoin),
        ],
      ),
    );
  }
}

/// Öğretmen satırlarını taşıyan tek beyaz kart (satırlar arası ince ayraç).
class _TeacherListCard extends StatelessWidget {
  const _TeacherListCard({
    required this.teachers,
    required this.studentId,
    required this.onOpen,
  });

  final List<MyTeacher> teachers;
  final String studentId;
  final ValueChanged<MyTeacher> onOpen;

  @override
  Widget build(BuildContext context) {
    final List<Widget> rows = <Widget>[];
    for (int i = 0; i < teachers.length; i++) {
      if (i > 0) rows.add(const Divider(height: 1, color: AppColors.divider));
      rows.add(
        _TeacherRow(
          teacher: teachers[i],
          studentId: studentId,
          onTap: () => onOpen(teachers[i]),
        ),
      );
    }
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.soft,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: AppColors.surface,
        child: Column(children: rows),
      ),
    );
  }
}

/// Bir öğretmen satırı: avatar · ad + rozet · "Branş · Ders biçimi" · mesaj düğmesi.
class _TeacherRow extends StatelessWidget {
  const _TeacherRow({
    required this.teacher,
    required this.studentId,
    required this.onTap,
  });

  final MyTeacher teacher;
  final String studentId;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final TeacherProfile? profile = teacher.profile;
    final String name = teacher.displayName.isNotEmpty
        ? teacher.displayName
        : l.myTeachers_unknownTeacher;
    final String subtitle = profile == null
        ? l.myTeachers_noProfile
        : <String>[
            if (profile.subject.trim().isNotEmpty) profile.subject.trim(),
            teacherFormatLabel(l, profile.lessonFormat),
          ].join(' · ');
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 72),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: <Widget>[
              TeacherAvatar(
                teacherUserId: teacher.teacherUserId,
                name: name,
                photoUrl: profile?.profilePhotoUrl,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Flexible(
                          child: Text(
                            name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (profile?.isVerified ?? false) ...<Widget>[
                          const SizedBox(width: 4),
                          const TeacherVerifiedBadge(),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      // Büyük yazı ölçeğinde de kırpılmaz; satır uzar.
                      subtitle,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              if (studentId.isNotEmpty) ...<Widget>[
                const SizedBox(width: 8),
                _MessageButton(
                  label: l.myTeachers_messageA11y(name),
                  onTap: () => openConversationAndGo(
                    context,
                    counterpartUserId: teacher.teacherUserId,
                    counterpartRole: kParticipantRoleTeacher,
                    studentId: studentId,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Satırın sağındaki 44×44 mesaj düğmesi.
class _MessageButton extends StatelessWidget {
  const _MessageButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: const SizedBox(
            width: 44,
            height: 44,
            child: Icon(
              Icons.chat_bubble_outline_rounded,
              color: AppColors.primary,
              size: 20,
            ),
          ),
        ),
      ),
    );
  }
}

/// Listenin altındaki "Öğretmen ekle · davet koduyla katıl" satırı.
class _AddTeacherRow extends StatelessWidget {
  const _AddTeacherRow({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: <Widget>[
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.add_rounded,
                    color: AppColors.primary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        l.myTeachers_addTitle,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l.myTeachers_addSubtitle,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.chevron_right_rounded,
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
