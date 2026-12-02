import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/features/messaging/domain/messaging_contracts.dart';
import 'package:egitim_ussu_mobile/features/teacher_profile/domain/teacher_profile_contracts.dart';

/// Öğrencinin bağlı olduğu bir öğretmen: bağdan gelen kimlik/ad + (varsa) profil.
///
/// [profile] `null` ise öğretmen bağlı ama profili henüz yok (profil ucu 404);
/// satır bağdaki adla gösterilir.
class MyTeacher {
  const MyTeacher({
    required this.teacherUserId,
    required this.displayName,
    this.profile,
  });

  final String teacherUserId;

  /// Profildeki ad; yoksa bağdaki görünen ad; o da yoksa boş dize.
  final String displayName;
  final TeacherProfile? profile;
}

/// "Öğretmenlerim" listesi: öğretmen–öğrenci bağlarını okur
/// (`GET /api/students/profiles/{studentId}/teachers`, yaşayan bağlar) ve her
/// öğretmenin profilini paralel çeker. Dersi olmayan bağlı öğretmen de listelenir.
///
/// Profil 404 → satır profilsiz kalır; diğer hatalar çağırana iletilir
/// (ekran tek bir hata görünümü gösterir). Sonuç ada göre sıralıdır.
Future<List<MyTeacher>> loadMyTeachers({
  required String studentId,
  required MessagingRepository links,
  required TeacherRepository profiles,
}) async {
  final List<StudentTeacher> rows = await links.listStudentTeachers(studentId);
  final Set<String> seen = <String>{};
  final List<StudentTeacher> unique = rows
      .where(
        (StudentTeacher row) =>
            row.teacherUserId.isNotEmpty && seen.add(row.teacherUserId),
      )
      .toList();
  final List<MyTeacher> result = await Future.wait(
    unique.map((StudentTeacher link) async {
      TeacherProfile? profile;
      try {
        profile = await profiles.getProfile(link.teacherUserId);
      } on ApiException catch (e) {
        if (e.statusCode != 404) rethrow;
      }
      return MyTeacher(
        teacherUserId: link.teacherUserId,
        displayName: _displayName(profile, link),
        profile: profile,
      );
    }),
  );
  result.sort(
    (MyTeacher a, MyTeacher b) =>
        a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()),
  );
  return result;
}

String _displayName(TeacherProfile? profile, StudentTeacher link) {
  final String fromProfile = profile?.fullName.trim() ?? '';
  if (fromProfile.isNotEmpty) return fromProfile;
  return link.displayName?.trim() ?? '';
}
