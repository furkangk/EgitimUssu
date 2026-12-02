import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/membership/presentation/cubit/membership_cubit.dart';
import 'package:egitim_ussu_mobile/features/messaging/domain/messaging_contracts.dart';
import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';
import 'package:egitim_ussu_mobile/features/students/domain/student_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/profile/profile_logic.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/profile/profile_sheets.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/profile/profile_widgets.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/student_scope.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/teachers/my_teachers.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/widgets/student_bottom_nav.dart';
import 'package:egitim_ussu_mobile/features/teacher_profile/domain/teacher_profile_contracts.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/role_scaffold.dart';
import 'package:egitim_ussu_mobile/shared/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Öğrenci Profil sekmesi — PR2 (2026-12-02): hedef kartı, öğretmen/veli
/// şeridi + Mesajlar, 2×2 ayar karoları ve Çıkış.
///
/// Profil, seri ve rozetler zorunludur (okunamazsa hata görünümü). Öğretmenler,
/// veli bağları ve okunmamış mesaj sayısı en iyi çabadır: okunamazsa o parça
/// gizlenir, sayfa yine açılır.
class StudentProfilePage extends StatefulWidget {
  const StudentProfilePage({super.key});

  @override
  State<StudentProfilePage> createState() => _StudentProfilePageState();
}

class _StudentProfilePageState extends State<StudentProfilePage> {
  StudyRepository get _study => injector<StudyRepository>();
  StudentRepository get _students => injector<StudentRepository>();

  String? _studentId;
  StudentProfile? _profile;
  StudyStreak? _streak;
  List<StudyAchievement> _achievements = const <StudyAchievement>[];
  List<MyTeacher>? _teachers;
  List<ChildLink>? _links;
  int _unread = 0;
  bool _loading = true;
  bool _responding = false;
  String? _error;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// En iyi çaba: hata (kayıtsız bağımlılık dahil) `null` döner.
  static Future<T?> _optional<T>(Future<T> Function() read) async {
    try {
      return await read();
    } catch (_) {
      return null;
    }
  }

  /// [reresolve]: öğrenci kimliği oturumdan yeniden çözülür — öğretmen
  /// koduyla katılım profili birleştirebilir (Ö1 listesiyle aynı kural).
  Future<void> _load({bool silent = false, bool reresolve = false}) async {
    final int generation = ++_generation;
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final session = context.read<AuthCubit>().state.session;
      final String userId = session?.userId ?? '';
      final String? known = reresolve ? null : _studentId;
      final String studentId =
          known ??
          await StudentScope.resolve(
            userId: userId,
            fullName: session?.fullName ?? '',
          );

      final Future<List<MyTeacher>?> teachers = _optional(
        () => loadMyTeachers(
          studentId: studentId,
          links: injector<MessagingRepository>(),
          profiles: injector<TeacherRepository>(),
        ),
      );
      final Future<List<ChildLink>?> links = _optional(
        () => injector<ParentRepository>().listStudentLinks(studentId),
      );
      final Future<List<ConversationSummary>?> inbox = _optional(
        () => injector<MessagingRepository>().conversations(skip: 0, take: 50),
      );
      final List<Object?> core = await Future.wait<Object?>(<Future<Object?>>[
        _students.getByUser(userId),
        _study.getStreak(studentId),
        _study.getAchievements(studentId),
      ]);
      final List<MyTeacher>? teacherList = await teachers;
      final List<ChildLink>? linkList = await links;
      final List<ConversationSummary>? conversations = await inbox;
      if (!mounted || generation != _generation) return;
      setState(() {
        _studentId = studentId;
        _profile = core[0] as StudentProfile?;
        _streak = core[1]! as StudyStreak;
        _achievements = core[2]! as List<StudyAchievement>;
        _teachers = teacherList;
        _links = linkList;
        _unread = conversations == null ? 0 : profileUnreadTotal(conversations);
        _loading = false;
        _error = null;
      });
    } on ApiException catch (e) {
      if (!mounted || generation != _generation) return;
      if (silent && _streak != null) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _pushThenReload(
    String location, {
    Object? extra,
    bool reresolve = false,
  }) async {
    await context.push(location, extra: extra);
    if (mounted) await _load(silent: true, reresolve: reresolve);
  }

  Future<void> _openPerson(ProfilePerson person) async {
    switch (person.kind) {
      case ProfilePersonKind.teacher:
        final MyTeacher teacher = person.teacher!;
        await _pushThenReload(
          '/student/teacher/${teacher.teacherUserId}?studentId=${_studentId ?? ''}',
          extra: teacher,
          reresolve: true,
        );
      case ProfilePersonKind.parent:
        await _pushThenReload('/student/parents');
      case ProfilePersonKind.pendingParent:
        await _answerParentRequest(person);
    }
  }

  Future<void> _answerParentRequest(ProfilePerson person) async {
    final AppLocalizations l = AppLocalizations.of(context);
    final ChildLink link = person.link!;
    final String name = person.fullName.isEmpty
        ? l.profile_parentFallback
        : person.fullName;
    final ParentRequestAnswer? answer = await showParentRequestSheet(
      context,
      name: name,
      initials: profileInitials(person.fullName),
    );
    if (answer == null || !mounted || _responding) return;
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final ParentRepository parents = injector<ParentRepository>();
    setState(() => _responding = true);
    try {
      if (answer == ParentRequestAnswer.approve) {
        await parents.approveLink(link.id);
      } else {
        await parents.rejectLink(link.id);
      }
      await _reloadLinks();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            answer == ParentRequestAnswer.approve
                ? l.profile_parentApproved(name)
                : l.profile_parentRejected,
          ),
        ),
      );
    } on ApiException catch (e) {
      // Çakışma (talep başka yerden yanıtlanmış) ya da ağ hatası: güncel
      // bağlar yeniden okunur, mesaj gösterilir.
      await _reloadLinks();
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _responding = false);
    }
  }

  Future<void> _reloadLinks() async {
    final String? studentId = _studentId;
    if (studentId == null) return;
    final List<ChildLink>? links = await _optional(
      () => injector<ParentRepository>().listStudentLinks(studentId),
    );
    if (mounted && links != null) setState(() => _links = links);
  }

  Future<void> _openAdd() async {
    final ProfileAddChoice? choice = await showProfileAddSheet(context);
    if (choice == null || !mounted) return;
    await _pushThenReload(switch (choice) {
      ProfileAddChoice.teacher => '/student/teacher/join',
      ProfileAddChoice.parent => '/student/parents',
    }, reresolve: choice == ProfileAddChoice.teacher);
  }

  Future<void> _confirmLogout() async {
    final bool confirmed = await showLogoutConfirm(context);
    if (!confirmed || !mounted) return;
    await context.read<AuthCubit>().logout();
  }

  /// Üyelik yüklendiyse Plus mu; sağlayıcı yoksa ya da yüklenmediyse `null`.
  bool? _isPlus(BuildContext context) {
    try {
      return context.select<MembershipCubit, bool?>(
        (MembershipCubit c) => c.state.status == MembershipStatus.loaded
            ? c.state.isPremium
            : null,
      );
    } on ProviderNotFoundException {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    return RoleScaffold(
      semanticTitle: l.study_profile,
      body: SafeArea(
        top: false,
        bottom: false,
        child: _loading
            ? LoadingStateView(message: l.study_loadingYourProfile)
            : _error != null
            ? ErrorStateView(message: _error!, onRetry: _load)
            : _content(context, l),
      ),
      bottomNavigationBar: const StudentBottomNav(
        current: StudentNavTab.profile,
      ),
    );
  }

  Widget _content(BuildContext context, AppLocalizations l) {
    final StudentProfile? profile = _profile;
    final String targetExam = profile?.targetExam ?? '';
    final String? examCode = profileExamCode(targetExam);
    final String? examLabel = switch (examCode) {
      null => null,
      'School' => l.profile_examSchool,
      'Other' => l.profile_examOther,
      final String code => code,
    };
    final List<MyTeacher>? teachers = _teachers;
    final List<ChildLink>? links = _links;
    final List<ProfilePerson>? people = (teachers == null || links == null)
        ? null
        : buildProfilePeople(teachers: teachers, links: links);
    final int earned = _achievements
        .where((StudyAchievement a) => a.earned)
        .length;

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => _load(silent: true),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: <Widget>[
          ProfileGoalCard(
            examLabel: examLabel,
            goalState: profileGoalState(
              targetExam: targetExam,
              goalSummary: profile?.goalSummary,
            ),
            goal: profile?.goalSummary,
            streak: _streak!,
            badgesEarned: earned,
            badgesTotal: _achievements.length,
            onEdit: () => _pushThenReload('/student/profile/edit'),
            onBadges: () => _pushThenReload(
              '/study/achievements?studentId=${_studentId ?? ''}',
            ),
          ),
          const SizedBox(height: 12),
          ProfilePeopleCard(
            people: people,
            unread: _unread,
            onPerson: _openPerson,
            onAdd: _openAdd,
            onAddTeacher: () =>
                _pushThenReload('/student/teacher/join', reresolve: true),
            onInviteParent: () => _pushThenReload('/student/parents'),
            onMessages: () => _pushThenReload('/messages'),
          ),
          const SizedBox(height: 12),
          ProfileSettingsGrid(
            isPlus: _isPlus(context),
            onMembership: () => _pushThenReload('/membership'),
            onNotifications: () => _pushThenReload('/settings/notifications'),
            onPrivacy: () => _pushThenReload('/settings/privacy'),
            onAccount: () => context.push('/account-info'),
          ),
          const SizedBox(height: 12),
          ProfileLogoutRow(onTap: _confirmLogout),
        ],
      ),
    );
  }
}
