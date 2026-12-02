import 'package:egitim_ussu_mobile/features/messaging/domain/messaging_contracts.dart';
import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/teachers/my_teachers.dart';

/// Profil PR2 (2026-12-02) — ekranın saf hesapları. Widget'lar yalnız
/// buradaki sonuçları metne çevirir.

/// Kişi şeridindeki bir kişinin türü.
enum ProfilePersonKind { teacher, parent, pendingParent }

/// Kişi şeridinin bir öğesi: öğretmen ([teacher]) ya da veli bağı ([link]).
class ProfilePerson {
  const ProfilePerson._({
    required this.kind,
    required this.fullName,
    required this.shortName,
    this.teacher,
    this.link,
  });

  final ProfilePersonKind kind;

  /// Görünen tam ad; bilinmiyorsa boş dize (widget yedek metni koyar).
  final String fullName;

  /// "Ayşe K." biçimi; bilinmiyorsa boş dize.
  final String shortName;
  final MyTeacher? teacher;
  final ChildLink? link;
}

/// "Ayşe Kaya" → "Ayşe K."; çok kelimede ilk ad + son kelimenin baş harfi.
String profileShortName(String fullName) {
  final List<String> parts = fullName
      .trim()
      .split(RegExp(r'\s+'))
      .where((String p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '';
  if (parts.length == 1) return parts.first;
  return '${parts.first} ${parts.last.substring(0, 1).toUpperCase()}.';
}

/// Seçili hedef sınav kodu; seçilmemişse (`None`/boş) `null`.
String? profileExamCode(String targetExam) {
  final String code = targetExam.trim();
  if (code.isEmpty || code == 'None') return null;
  return code;
}

/// Hedef kartının metin durumu.
enum ProfileGoalState {
  /// Hedef sınav ve hedef metni var.
  complete,

  /// Sınav seçili, hedef metni yok.
  examOnly,

  /// Hedef metni var, sınav seçilmemiş.
  goalOnly,

  /// İkisi de yok.
  empty,
}

ProfileGoalState profileGoalState({
  required String targetExam,
  required String? goalSummary,
}) {
  final bool hasExam = profileExamCode(targetExam) != null;
  final bool hasGoal = (goalSummary ?? '').trim().isNotEmpty;
  if (hasExam && hasGoal) return ProfileGoalState.complete;
  if (hasExam) return ProfileGoalState.examOnly;
  if (hasGoal) return ProfileGoalState.goalOnly;
  return ProfileGoalState.empty;
}

/// Şerit sırası: öğretmenler (geldiği sırayla — `loadMyTeachers` ada göre
/// sıralar), onaylı veliler (ada göre), bekleyen veli talepleri (en eski önce).
/// Reddedilmiş ve geri çekilmiş bağlar gösterilmez.
List<ProfilePerson> buildProfilePeople({
  required List<MyTeacher> teachers,
  required List<ChildLink> links,
}) {
  String parentName(ChildLink link) => link.parentDisplayName?.trim() ?? '';

  final List<ChildLink> approved =
      links.where((ChildLink l) => l.isApproved).toList()..sort(
        (ChildLink a, ChildLink b) =>
            parentName(a).toLowerCase().compareTo(parentName(b).toLowerCase()),
      );
  final List<ChildLink> pending =
      links.where((ChildLink l) => l.isPending).toList()..sort(
        (ChildLink a, ChildLink b) =>
            a.requestedOnUtc.compareTo(b.requestedOnUtc),
      );

  ProfilePerson parent(ChildLink link, ProfilePersonKind kind) {
    final String name = parentName(link);
    return ProfilePerson._(
      kind: kind,
      fullName: name,
      shortName: profileShortName(name),
      link: link,
    );
  }

  return <ProfilePerson>[
    for (final MyTeacher t in teachers)
      ProfilePerson._(
        kind: ProfilePersonKind.teacher,
        fullName: t.displayName.trim(),
        shortName: profileShortName(t.displayName),
        teacher: t,
      ),
    for (final ChildLink l in approved) parent(l, ProfilePersonKind.parent),
    for (final ChildLink l in pending)
      parent(l, ProfilePersonKind.pendingParent),
  ];
}

/// Gelen kutusundaki okunmamış mesaj toplamı (negatif değerler sayılmaz).
int profileUnreadTotal(List<ConversationSummary> conversations) =>
    conversations.fold<int>(
      0,
      (int sum, ConversationSummary c) =>
          sum + (c.unreadCount > 0 ? c.unreadCount : 0),
    );

/// Rozet çubuğunun doluluk oranı (0..1).
double profileBadgeRatio(int earned, int total) {
  if (total <= 0) return 0;
  return (earned / total).clamp(0.0, 1.0);
}
