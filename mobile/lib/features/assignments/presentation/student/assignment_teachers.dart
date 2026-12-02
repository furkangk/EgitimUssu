import 'package:egitim_ussu_mobile/features/messaging/domain/messaging_contracts.dart';
import 'package:egitim_ussu_mobile/features/teacher_profile/domain/teacher_profile_contracts.dart';

/// ÖD2: Ödev satırındaki "Öğretmen adı · branş". Ödevde ders alanı olmadığından
/// branş öğretmen profilinden (`subject`) gelir.
class AssignmentTeacher {
  const AssignmentTeacher({this.name, this.subject});

  final String? name;
  final String? subject;

  /// "Ayşe Kaya · Matematik"; ad yoksa [fallback], branş yoksa yalnız ad.
  String line(String fallback) {
    final n = (name == null || name!.trim().isEmpty) ? fallback : name!.trim();
    final s = subject?.trim();
    return (s == null || s.isEmpty) ? n : '$n · $s';
  }
}

/// Öğrencinin bağlı öğretmenlerinin adını (öğrenci-öğretmen bağı) ve branşını (profil)
/// çözer. Her hata sessizdir: ad/branş yoksa ekran yalnız eldekini gösterir.
Future<Map<String, AssignmentTeacher>> loadAssignmentTeachers({
  required String studentId,
  required Iterable<String> teacherUserIds,
  required MessagingRepository messaging,
  required TeacherRepository teachers,
}) async {
  final ids = teacherUserIds.where((id) => id.isNotEmpty).toSet();
  if (ids.isEmpty) return const <String, AssignmentTeacher>{};
  final names = <String, String?>{};
  try {
    for (final t in await messaging.listStudentTeachers(studentId)) {
      names[t.teacherUserId] = t.displayName;
    }
  } catch (_) {
    // Ad listesi alınamazsa profil adına düşülür.
  }
  final entries = await Future.wait(
    ids.map((id) async {
      TeacherProfile? profile;
      try {
        profile = await teachers.getProfile(id);
      } catch (_) {
        profile = null;
      }
      final name = names[id] ?? profile?.fullName;
      return MapEntry(
        id,
        AssignmentTeacher(name: name, subject: profile?.subject),
      );
    }),
  );
  return Map<String, AssignmentTeacher>.fromEntries(entries);
}
