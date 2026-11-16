import 'package:egitim_ussu_mobile/core/config/app_config.dart';
import 'package:egitim_ussu_mobile/core/money/money.dart';
import 'package:egitim_ussu_mobile/core/network/api_client.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/core/storage/cache_store.dart';
import 'package:egitim_ussu_mobile/core/storage/local_cache.dart';
import 'package:egitim_ussu_mobile/features/students/data/models/student_model.dart';
import 'package:egitim_ussu_mobile/features/students/domain/student_contracts.dart';

class StudentRepositoryImpl implements StudentRepository {
  @override
  Future<void> setRate(
    String studentId,
    String teacherUserId,
    int amountMinor,
    String currency,
  ) async {
    await _apiClient.put(
      '/api/students/teachers/$teacherUserId/students/$studentId/rate',
      idempotent: true,
      data: {
        'agreedRateAmount': Money(amountMinor, currency).toJsonAmount(),
        'currency': currency,
      },
    );
  }

  @override
  Future<void> archive(String studentId, String teacherUserId) async {
    await _apiClient.post(
      '/api/students/teachers/$teacherUserId/students/$studentId/archive',
      idempotent: true,
    );
  }

  @override
  Future<void> unarchive(String studentId, String teacherUserId) async {
    await _apiClient.post(
      '/api/students/teachers/$teacherUserId/students/$studentId/unarchive',
      idempotent: true,
    );
  }

  @override
  Future<StudentProfile> updateOwnProfile(StudentProfile profile) async =>
      StudentProfileModel.fromJson(
        await _apiClient.patch(
          '/api/students/profiles/${profile.id}/self',
          idempotent: true,
          data: {
            'fullName': profile.fullName,
            'gradeLevel': profile.gradeLevel,
            'contactEmail': profile.contactEmail,
            'contactPhone': profile.contactPhone,
            'goalSummary': profile.goalSummary,
            'targetExam': [
              'None',
              'LGS',
              'TYT',
              'AYT',
              'YDS',
              'School',
              'Other',
            ].indexOf(profile.targetExam),
            'dateOfBirth': profile.dateOfBirth
                ?.toIso8601String()
                .split('T')
                .first,
          },
        ),
      );
  StudentRepositoryImpl({
    required ApiClient apiClient,
    required AppConfig config,
    required LocalCache localCache,
    CacheStore? cacheStore,
  }) : _apiClient = apiClient,
       _config = config,
       _cacheStore = cacheStore ?? CacheStore(localCache);

  final ApiClient _apiClient;
  final AppConfig _config;
  final CacheStore _cacheStore;

  @override
  Future<StudentProfile> createStudent(StudentProfile studentProfile) async {
    final model = StudentProfileModel(
      id: studentProfile.id,
      fullName: studentProfile.fullName,
      gradeLevel: studentProfile.gradeLevel,
      origin: studentProfile.origin,
      teacherUserId: studentProfile.teacherUserId,
      contactEmail: studentProfile.contactEmail,
      contactPhone: studentProfile.contactPhone,
      goalSummary: studentProfile.goalSummary,
      levelNotes: studentProfile.levelNotes,
      subjects: studentProfile.subjects,
    );
    try {
      final response = await _apiClient.post(
        '/api/students/profiles',
        data: model.toCreatePayload(),
      );
      return StudentProfileModel.fromJson(response);
    } on ApiException {
      if (_config.isMockFallbackEnabled('students')) {
        return StudentProfileModel.demo(
          teacherUserId: studentProfile.teacherUserId ?? 'mock-teacher-user',
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          fullName: studentProfile.fullName,
          gradeLevel: studentProfile.gradeLevel,
        );
      }
      rethrow;
    }
  }

  @override
  Future<StudentProfile> updateStudent(StudentProfile studentProfile) async {
    final model = StudentProfileModel(
      id: studentProfile.id,
      fullName: studentProfile.fullName,
      gradeLevel: studentProfile.gradeLevel,
      origin: studentProfile.origin,
      teacherUserId: studentProfile.teacherUserId,
      contactEmail: studentProfile.contactEmail,
      contactPhone: studentProfile.contactPhone,
      goalSummary: studentProfile.goalSummary,
      levelNotes: studentProfile.levelNotes,
      isActive: studentProfile.isActive,
      subjects: studentProfile.subjects,
    );
    try {
      final response = await _apiClient.put(
        '/api/students/profiles/${studentProfile.id}',
        data: model.toUpdatePayload(),
      );
      return StudentProfileModel.fromJson(response);
    } on ApiException {
      if (_config.isMockFallbackEnabled('students')) {
        return studentProfile;
      }
      rethrow;
    }
  }

  @override
  Future<StudentProfile> getStudent(String studentId) async {
    if (_config.isMockFallbackEnabled('students')) {
      return _mockStudents('mock-teacher-user').firstWhere(
        (s) => s.id == studentId,
        orElse: () => StudentProfileModel.demo(
          teacherUserId: 'mock-teacher-user',
          id: studentId,
          fullName: 'Mehmet Demir',
          gradeLevel: '8. Sınıf',
        ),
      );
    }
    try {
      final response = await _apiClient.get(
        '/api/students/profiles/$studentId',
      );
      return StudentProfileModel.fromJson(response);
    } on ApiException {
      rethrow;
    }
  }

  @override
  Future<StudentProfile?> getByUser(String userId) async {
    // Mock modda henüz profil yokmuş gibi davran → çağıran taraf
    // createSelfProfile ile taze bir mock profil oluşturur.
    if (_config.isMockFallbackEnabled('students')) {
      return null;
    }
    try {
      final response = await _apiClient.get(
        '/api/students/profiles/by-user/$userId',
      );
      return StudentProfileModel.fromJson(response);
    } on ApiException catch (error) {
      if (error.statusCode == 404) {
        return null;
      }
      rethrow;
    }
  }

  @override
  Future<StudentProfile> createSelfProfile({
    required String userId,
    required String fullName,
    required String gradeLevel,
  }) async {
    if (_config.isMockFallbackEnabled('students')) {
      return StudentProfileModel.demo(
        teacherUserId: 'mock-teacher-user',
        id: 'mock-student',
        fullName: fullName,
        gradeLevel: gradeLevel,
      );
    }
    final response = await _apiClient.post(
      '/api/students/profiles',
      data: <String, dynamic>{
        'userId': userId,
        'createdByTeacherUserId': null,
        'parentUserId': null,
        'fullName': fullName,
        'gradeLevel': gradeLevel,
        'contactEmail': null,
        'contactPhone': null,
        'goalSummary': null,
        'levelNotes': null,
        'origin': 2, // SelfRegistered
        'subjects': <dynamic>[],
      },
    );
    return StudentProfileModel.fromJson(response);
  }

  /// M03-2: Tek branş ekler. **Mock fallback yok** — sahte bir başarı, gerçek
  /// hatayı gizler (A-05 ilkesi).
  @override
  Future<StudentSubjectTarget> addSubject({
    required String studentId,
    required String subject,
    String? targetLevel,
  }) async {
    final response = await _apiClient.post(
      '/api/students/profiles/$studentId/subjects',
      data: <String, dynamic>{'subject': subject, 'targetLevel': targetLevel},
    );
    return StudentSubjectTargetModel.fromJson(response);
  }

  /// M03-2: Branşı kimliğiyle siler.
  @override
  Future<void> removeSubject({
    required String studentId,
    required String subjectId,
  }) async {
    await _apiClient.delete(
      '/api/students/profiles/$studentId/subjects/$subjectId',
    );
  }

  /// M03-1: Kayıtlı veli kullanıcısını öğrenciye bağlama talebi açar (onay bekler).
  @override
  Future<void> linkParent({
    required String studentId,
    required String parentUserId,
  }) async {
    await _apiClient.post(
      '/api/students/profiles/$studentId/link-parent',
      data: <String, dynamic>{'parentUserId': parentUserId},
    );
  }

  @override
  Future<List<StudentProfile>> listByTeacher(
    String teacherUserId, {
    bool includeArchived = false,
  }) async {
    if (_config.isMockFallbackEnabled('students')) {
      return _mockStudents(teacherUserId);
    }
    return (await _cacheStore.load<List<StudentProfile>>(
      feature: 'students',
      key: 'byTeacher.$teacherUserId.$includeArchived',
      fetch: () => _apiClient.getList(
        '/api/students/profiles/by-teacher/$teacherUserId',
        queryParameters: {'includeArchived': includeArchived},
      ),
      decode: (raw) => (raw as List)
          .cast<Map<String, dynamic>>()
          .map(StudentProfileModel.fromSummaryJson)
          .toList(),
    )).value;
  }

  List<StudentProfile> _mockStudents(String teacherUserId) => [
    StudentProfileModel.demo(
      teacherUserId: teacherUserId,
      id: 'student-1',
      fullName: 'Mehmet Demir',
      gradeLevel: '8. Sınıf',
    ),
    StudentProfileModel.demo(
      teacherUserId: teacherUserId,
      id: 'student-2',
      fullName: 'Ece Ak',
      gradeLevel: '11. Sınıf',
    ),
    StudentProfileModel.demo(
      teacherUserId: teacherUserId,
      id: 'student-3',
      fullName: 'Ali Kaya',
      gradeLevel: '10. Sınıf',
    ),
    StudentProfileModel.demo(
      teacherUserId: teacherUserId,
      id: 'student-4',
      fullName: 'Zeynep Yılmaz',
      gradeLevel: '9. Sınıf',
    ),
    StudentProfileModel.demo(
      teacherUserId: teacherUserId,
      id: 'student-5',
      fullName: 'Berk Çelik',
      gradeLevel: '12. Sınıf',
    ),
  ];
}
