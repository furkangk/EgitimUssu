import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/features/students/domain/student_contracts.dart';

/// Öğrenci sekmeleri bottom nav'dan `studentId` almadan açıldığı için, oturum
/// açan kullanıcının StudentId'sini çözen ortak yardımcı. Profil yoksa
/// self-register profili oluşturur (StudyHomeCubit ile aynı davranış).
class StudentScope {
  const StudentScope._();

  /// Oturumdaki kullanıcının **var olan** öğrenci profil kimliği; profil yoksa
  /// `null`. Profil oluşturmaz — öğrenci olmayan roller de (Gizlilik ekranı)
  /// güvenle çağırabilir.
  static Future<String?> existing(String userId) async =>
      (await injector<StudentRepository>().getByUser(userId))?.id;

  static Future<String> resolve({
    required String userId,
    required String fullName,
  }) async {
    final String? existingId = await existing(userId);
    if (existingId != null) return existingId;
    final created = await injector<StudentRepository>().createSelfProfile(
      userId: userId,
      fullName: fullName.trim().isEmpty ? 'Öğrenci' : fullName.trim(),
      gradeLevel: 'Belirtilmedi',
    );
    return created.id;
  }
}
