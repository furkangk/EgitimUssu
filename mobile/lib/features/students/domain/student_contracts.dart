class StudentSubjectTarget {
  const StudentSubjectTarget({
    required this.subject,
    required this.targetLevel,
    this.id = '',
  });

  /// Sunucudaki branş kimliği (M03-2). Silme ucu **kimlikle** çalışır; henüz
  /// kaydedilmemiş (yerel) branşlarda boştur.
  final String id;
  final String subject;
  final String targetLevel;
}

class StudentProfile {
  const StudentProfile({
    required this.id,
    required this.fullName,
    required this.gradeLevel,
    required this.origin,
    required this.subjects,
    this.teacherUserId,
    this.contactEmail,
    this.contactPhone,
    this.goalSummary,
    this.levelNotes,
    this.isActive = true,
    this.isArchived = false,
    this.linkStatus,
    this.targetExam = 'None',
    this.dateOfBirth,
    this.agreedRateAmount,
    this.currency,
  });

  final String id;
  final String fullName;
  final String gradeLevel;
  final String origin;
  final String? teacherUserId;
  final String? contactEmail;
  final String? contactPhone;
  final String? goalSummary;
  final String? levelNotes;
  final List<StudentSubjectTarget> subjects;
  final bool isActive;
  final bool isArchived;
  final String? linkStatus;
  final String targetExam;
  final DateTime? dateOfBirth;
  final int? agreedRateAmount;
  final String? currency;

  StudentProfile copyWith({
    List<StudentSubjectTarget>? subjects,
    bool? isActive,
    bool? isArchived,
    String? linkStatus,
    int? agreedRateAmount,
    String? currency,
  }) {
    return StudentProfile(
      id: id,
      fullName: fullName,
      gradeLevel: gradeLevel,
      origin: origin,
      subjects: subjects ?? this.subjects,
      teacherUserId: teacherUserId,
      contactEmail: contactEmail,
      contactPhone: contactPhone,
      goalSummary: goalSummary,
      levelNotes: levelNotes,
      isActive: isActive ?? this.isActive,
      isArchived: isArchived ?? this.isArchived,
      linkStatus: linkStatus ?? this.linkStatus,
      targetExam: targetExam,
      dateOfBirth: dateOfBirth,
      agreedRateAmount: agreedRateAmount ?? this.agreedRateAmount,
      currency: currency ?? this.currency,
    );
  }
}

abstract interface class StudentRepository {
  Future<void> setRate(
    String studentId,
    String teacherUserId,
    int amountMinor,
    String currency,
  );
  Future<void> archive(String studentId, String teacherUserId);
  Future<void> unarchive(String studentId, String teacherUserId);

  Future<StudentProfile> updateOwnProfile(StudentProfile profile);
  Future<StudentProfile> createStudent(StudentProfile studentProfile);
  Future<StudentProfile> updateStudent(StudentProfile studentProfile);
  Future<StudentProfile> getStudent(String studentId);
  Future<List<StudentProfile>> listByTeacher(
    String teacherUserId, {
    bool includeArchived = false,
  });

  /// Oturum açan kullanıcıya bağlı öğrenci profilini getirir; yoksa `null`.
  Future<StudentProfile?> getByUser(String userId);

  /// Öğrencinin kendi kaydı (SelfRegistered) — profili yoksa oluşturur.
  Future<StudentProfile> createSelfProfile({
    required String userId,
    required String fullName,
    required String gradeLevel,
  });

  /// M03-2: Profili baştan güncellemeden tek branş ekler; sunucunun verdiği kimlikle döner.
  Future<StudentSubjectTarget> addSubject({
    required String studentId,
    required String subject,
    String? targetLevel,
  });

  /// M03-2: Tek branşı kimliğiyle siler.
  Future<void> removeSubject({
    required String studentId,
    required String subjectId,
  });

  /// M03-1: Kayıtlı bir veli kullanıcısını öğrenciye bağlama talebi açar.
  /// Bağ **onay bekler** (`Pending`); profil velisi ancak onaydan sonra dolar.
  Future<void> linkParent({
    required String studentId,
    required String parentUserId,
  });
}
