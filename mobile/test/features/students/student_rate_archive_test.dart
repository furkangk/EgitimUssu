import 'dart:async';

import 'package:egitim_ussu_mobile/features/payments/domain/payment_contracts.dart';
import 'package:egitim_ussu_mobile/features/scheduling/domain/scheduling_contracts.dart';
import 'package:egitim_ussu_mobile/features/students/data/models/student_model.dart';
import 'package:egitim_ussu_mobile/features/students/domain/student_contracts.dart';
import 'package:egitim_ussu_mobile/features/students/presentation/cubit/student_detail_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  rateFlowTests();
  test(
    'teacher link summary preserves exact rate currency and archived separate from active',
    () {
      final result = StudentProfileModel.fromSummaryJson({
        'id': 's',
        'fullName': 'Student',
        'gradeLevel': '9',
        'origin': 'Manual',
        'isActive': true,
        'isArchived': true,
        'linkStatus': 'Active',
        'agreedRateAmount': 1500.25,
        'currency': 'EUR',
      });
      expect(result.agreedRateAmount, 150025);
      expect(result.currency, 'EUR');
      expect(result.isArchived, true);
      expect(result.isActive, true);
      expect(result.copyWith(isArchived: false).agreedRateAmount, 150025);
    },
  );
}

class RateStudentFake implements StudentRepository {
  StudentProfile profile = const StudentProfile(
    id: 's',
    fullName: 'Student',
    gradeLevel: '9',
    origin: 'Manual',
    subjects: [],
  );
  int writes = 0, reads = 0;
  bool? archiveFilter;
  Completer<void>? pending;
  @override
  Future<StudentProfile> getStudent(String id) async => profile;
  @override
  Future<List<StudentProfile>> listByTeacher(
    String id, {
    bool includeArchived = false,
  }) async {
    reads++;
    archiveFilter = includeArchived;
    return [profile];
  }

  @override
  Future<void> setRate(String s, String t, int amount, String currency) async {
    writes++;
    await pending?.future;
    profile = profile.copyWith(agreedRateAmount: amount, currency: currency);
  }

  @override
  Future<void> archive(String s, String t) async {
    writes++;
    profile = profile.copyWith(isArchived: true);
  }

  @override
  Future<void> unarchive(String s, String t) async {
    writes++;
    profile = profile.copyWith(isArchived: false);
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class EmptySchedule implements SchedulingRepository {
  @override
  Future<List<LessonSchedule>> listTeacherLessons({
    required String teacherUserId,
    DateTime? startAtUtc,
    DateTime? endAtUtc,
  }) async => [];
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class EmptyPayments implements PaymentRepository {
  @override
  Future<List<PaymentRecord>> listTeacherRecords(String id) async => [];
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void rateFlowTests() {
  test(
    'refresh during rate write does not leave the detail saving forever',
    () async {
      final repo = RateStudentFake()..pending = Completer<void>();
      final cubit = StudentDetailCubit(
        studentRepository: repo,
        schedulingRepository: EmptySchedule(),
        paymentRepository: EmptyPayments(),
      );
      addTearDown(cubit.close);
      await cubit.load(studentId: 's', teacherUserId: 't');
      final write = cubit.setRate(150025, 'EUR');
      await cubit.load(studentId: 's', teacherUserId: 't');
      repo.pending!.complete();
      expect(await write, true);
      expect(cubit.state.isSaving, false);
      expect(cubit.state.student!.agreedRateAmount, 150025);
    },
  );
  test(
    'rate single flight rereads link; archive is separate and reversible',
    () async {
      final repo = RateStudentFake();
      final cubit = StudentDetailCubit(
        studentRepository: repo,
        schedulingRepository: EmptySchedule(),
        paymentRepository: EmptyPayments(),
      );
      addTearDown(cubit.close);
      await cubit.load(studentId: 's', teacherUserId: 't');
      expect(repo.archiveFilter, true);
      repo.pending = Completer<void>();
      final first = cubit.setRate(150025, 'EUR');
      expect(await cubit.setRate(100, 'TRY'), false);
      expect(repo.writes, 1);
      repo.pending!.complete();
      expect(await first, true);
      expect(cubit.state.student!.agreedRateAmount, 150025);
      expect(cubit.state.student!.currency, 'EUR');
      expect(repo.reads, 2);
      expect(await cubit.setArchived(true), true);
      expect(cubit.state.student!.isArchived, true);
      expect(cubit.state.student!.isActive, true);
      expect(await cubit.setRate(100, 'TRY'), false);
      expect(await cubit.setArchived(false), true);
      expect(cubit.state.student!.isArchived, false);
    },
  );
}
