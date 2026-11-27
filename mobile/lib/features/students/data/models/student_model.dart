import 'package:egitim_ussu_mobile/core/money/money.dart';
import 'package:egitim_ussu_mobile/features/students/domain/student_contracts.dart';

class StudentSubjectTargetModel extends StudentSubjectTarget {
  const StudentSubjectTargetModel({
    required super.subject,
    required super.targetLevel,
    super.id,
  });

  factory StudentSubjectTargetModel.fromJson(Map<String, dynamic> json) {
    return StudentSubjectTargetModel(
      id: json['id']?.toString() ?? '',
      subject: json['subject']?.toString() ?? '',
      targetLevel: json['targetLevel']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{'subject': subject, 'targetLevel': targetLevel};
  }
}

class StudentProfileModel extends StudentProfile {
  const StudentProfileModel({
    required super.id,
    required super.fullName,
    required super.gradeLevel,
    required super.origin,
    required super.subjects,
    super.teacherUserId,
    super.contactEmail,
    super.contactPhone,
    super.goalSummary,
    super.levelNotes,
    super.isActive,
    super.isArchived,
    super.linkStatus,
    super.targetExam,
    super.dateOfBirth,
    super.agreedRateAmount,
    super.currency,
  });

  factory StudentProfileModel.fromJson(Map<String, dynamic> json) {
    return StudentProfileModel(
      id: json['id']?.toString() ?? '',
      fullName: json['fullName']?.toString() ?? '',
      gradeLevel: json['gradeLevel']?.toString() ?? '',
      origin: json['origin']?.toString() ?? 'TeacherManaged',
      teacherUserId: json['createdByTeacherUserId']?.toString(),
      contactEmail: json['contactEmail']?.toString(),
      contactPhone: json['contactPhone']?.toString(),
      goalSummary: json['goalSummary']?.toString(),
      levelNotes: json['levelNotes']?.toString(),
      targetExam: json['targetExam']?.toString() ?? 'None',
      dateOfBirth: DateTime.tryParse(json['dateOfBirth']?.toString() ?? ''),
      isActive: json['isActive'] as bool? ?? true,
      isArchived: json['isArchived'] as bool? ?? false,
      linkStatus: json['linkStatus'] as String?,
      agreedRateAmount: json['agreedRateAmount'] == null
          ? null
          : Money.fromJson(json['agreedRateAmount']).minor,
      currency: json['currency'] as String?,
      subjects: ((json['subjects'] as List<dynamic>? ?? <dynamic>[]))
          .whereType<Map<String, dynamic>>()
          .map(StudentSubjectTargetModel.fromJson)
          .toList(),
    );
  }

  factory StudentProfileModel.fromSummaryJson(Map<String, dynamic> json) {
    return StudentProfileModel(
      id: json['id']?.toString() ?? '',
      fullName: json['fullName']?.toString() ?? '',
      gradeLevel: json['gradeLevel']?.toString() ?? '',
      origin: json['origin']?.toString() ?? 'TeacherManaged',
      isActive: json['isActive'] as bool? ?? true,
      isArchived: json['isArchived'] as bool? ?? false,
      linkStatus: json['linkStatus'] as String?,
      agreedRateAmount: json['agreedRateAmount'] == null
          ? null
          : Money.fromJson(json['agreedRateAmount']).minor,
      currency: json['currency'] as String?,
      subjects: const <StudentSubjectTargetModel>[],
    );
  }

  factory StudentProfileModel.demo({
    required String teacherUserId,
    required String id,
    required String fullName,
    required String gradeLevel,
  }) {
    return StudentProfileModel(
      id: id,
      fullName: fullName,
      gradeLevel: gradeLevel,
      origin: 'TeacherManaged',
      teacherUserId: teacherUserId,
      contactEmail: 'veli@example.com',
      contactPhone: '5554443322',
      goalSummary: 'LGS hazirligi',
      levelNotes: 'Temel guclendirilecek',
      isActive: true,
      subjects: const <StudentSubjectTargetModel>[
        StudentSubjectTargetModel(
          subject: 'Matematik',
          targetLevel: 'LGS 2026',
        ),
      ],
    );
  }

  Map<String, dynamic> toCreatePayload() {
    return <String, dynamic>{
      'userId': null,
      'createdByTeacherUserId': teacherUserId,
      'parentUserId': null,
      'fullName': fullName,
      'gradeLevel': gradeLevel,
      'contactEmail': contactEmail,
      'contactPhone': contactPhone,
      'goalSummary': goalSummary,
      'levelNotes': levelNotes,
      'origin': 1,
      'subjects': subjects
          .map(
            (subject) => StudentSubjectTargetModel(
              subject: subject.subject,
              targetLevel: subject.targetLevel,
            ).toJson(),
          )
          .toList(),
    };
  }

  Map<String, dynamic> toUpdatePayload() {
    return <String, dynamic>{
      'fullName': fullName,
      'gradeLevel': gradeLevel,
      'contactEmail': contactEmail,
      'contactPhone': contactPhone,
      'goalSummary': goalSummary,
      'levelNotes': levelNotes,
      'isActive': isActive,
      'subjects': subjects
          .map(
            (subject) => StudentSubjectTargetModel(
              subject: subject.subject,
              targetLevel: subject.targetLevel,
            ).toJson(),
          )
          .toList(),
    };
  }
}
