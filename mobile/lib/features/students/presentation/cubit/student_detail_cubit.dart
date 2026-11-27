import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/features/payments/domain/payment_contracts.dart';
import 'package:egitim_ussu_mobile/features/scheduling/domain/scheduling_contracts.dart';
import 'package:egitim_ussu_mobile/features/students/domain/student_contracts.dart';
import 'package:egitim_ussu_mobile/features/students/presentation/cubit/student_detail_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class StudentDetailCubit extends Cubit<StudentDetailState> {
  StudentDetailCubit({
    required StudentRepository studentRepository,
    required SchedulingRepository schedulingRepository,
    required PaymentRepository paymentRepository,
  }) : _studentRepository = studentRepository,
       _schedulingRepository = schedulingRepository,
       _paymentRepository = paymentRepository,
       super(const StudentDetailState());

  int _generation = 0;
  String? _teacher;
  String? _studentId;
  int _identityEpoch = 0;
  final StudentRepository _studentRepository;
  final SchedulingRepository _schedulingRepository;
  final PaymentRepository _paymentRepository;

  factory StudentDetailCubit.create() {
    return StudentDetailCubit(
      studentRepository: injector<StudentRepository>(),
      schedulingRepository: injector<SchedulingRepository>(),
      paymentRepository: injector<PaymentRepository>(),
    );
  }

  Future<void> load({
    required String studentId,
    required String teacherUserId,
  }) async {
    if (isClosed) return;
    final generation = ++_generation;
    final same = _teacher == teacherUserId && _studentId == studentId;
    if (!same) _identityEpoch++;
    _teacher = teacherUserId;
    _studentId = studentId;
    emit(
      state.copyWith(
        isLoading: true,
        isSaving: same && state.isSaving,
        clearError: true,
      ),
    );
    try {
      final student = await _studentRepository.getStudent(studentId);
      if (isClosed || generation != _generation) return;
      final links = await _studentRepository.listByTeacher(
        teacherUserId,
        includeArchived: true,
      );
      if (isClosed || generation != _generation) return;
      final summary = links.where((s) => s.id == studentId).firstOrNull;
      final scopedStudent = student.copyWith(
        isArchived: summary == null || summary.isArchived,
        linkStatus: summary?.linkStatus,
        agreedRateAmount: summary?.agreedRateAmount,
        currency: summary?.currency,
      );
      final lessons = await _schedulingRepository.listTeacherLessons(
        teacherUserId: teacherUserId,
      );
      if (isClosed || generation != _generation) return;
      final payments = await _paymentRepository.listTeacherRecords(
        teacherUserId,
      );
      if (isClosed || generation != _generation) return;
      emit(
        state.copyWith(
          isLoading: false,
          student: scopedStudent,
          lessons: lessons
              .where((lesson) => lesson.studentId == studentId)
              .toList(),
          payments: payments
              .where((payment) => payment.studentId == studentId)
              .toList(),
          clearError: true,
        ),
      );
    } on ApiException catch (error) {
      if (isClosed || generation != _generation) return;
      emit(state.copyWith(isLoading: false, errorMessage: error.message));
    }
  }

  Future<bool> setRate(int amountMinor, String currency) async {
    final student = state.student;
    if (student == null || student.isArchived) return false;
    return _writeLink(
      (teacher) => _studentRepository.setRate(
        student.id,
        teacher,
        amountMinor,
        currency,
      ),
    );
  }

  Future<bool> setArchived(bool archived) async {
    final student = state.student;
    if (student == null) return false;
    return _writeLink(
      (teacher) => archived
          ? _studentRepository.archive(student.id, teacher)
          : _studentRepository.unarchive(student.id, teacher),
    );
  }

  Future<bool> _writeLink(Future<void> Function(String) write) async {
    final teacher = _teacher;
    final student = state.student;
    final epoch = _identityEpoch;
    if (isClosed ||
        state.isSaving ||
        state.isLoading ||
        teacher == null ||
        student == null) {
      return false;
    }
    emit(state.copyWith(isSaving: true, clearMessages: true));
    try {
      await write(teacher);
      if (isClosed || epoch != _identityEpoch) return false;
      await load(studentId: student.id, teacherUserId: teacher);
      if (isClosed || epoch != _identityEpoch) {
        return false;
      }
      emit(state.copyWith(isSaving: false));
      return state.errorMessage == null;
    } on ApiException catch (e) {
      if (isClosed || epoch != _identityEpoch) return false;
      if (e.isConflict) {
        await load(studentId: student.id, teacherUserId: teacher);
      }
      if (!isClosed && epoch == _identityEpoch) {
        emit(state.copyWith(isSaving: false, errorMessage: e.message));
      }
      return false;
    }
  }

  Future<void> updateStudent(StudentProfile updated) async {
    if (isClosed) return;
    emit(state.copyWith(isSaving: true, clearMessages: true));
    try {
      final saved = await _studentRepository.updateStudent(updated);
      if (isClosed) return;
      emit(
        state.copyWith(
          isSaving: false,
          student: saved.copyWith(
            isArchived: state.student?.isArchived ?? true,
            linkStatus: state.student?.linkStatus,
            agreedRateAmount: state.student?.agreedRateAmount,
            currency: state.student?.currency,
          ),
          successMessage: 'studentDetail_studentUpdated',
          clearMessages: true,
        ),
      );
    } on ApiException catch (error) {
      if (isClosed) return;
      emit(state.copyWith(isSaving: false, errorMessage: error.message));
    }
  }

  /// M03-2: Profili baştan güncellemeden tek branş ekler. Sunucu aynı branşı
  /// ikinci kez kabul etmez (`students.duplicate_subject`) — hata kullanıcıya gösterilir.
  Future<void> addSubject({
    required String subject,
    String? targetLevel,
  }) async {
    final current = state.student;
    if (isClosed || current == null) return;
    emit(state.copyWith(isSaving: true, clearMessages: true));
    try {
      final added = await _studentRepository.addSubject(
        studentId: current.id,
        subject: subject,
        targetLevel: targetLevel,
      );
      if (isClosed) return;
      emit(
        state.copyWith(
          isSaving: false,
          student: current.copyWith(
            subjects: <StudentSubjectTarget>[...current.subjects, added],
          ),
          successMessage: 'studentDetail_subjectAdded',
        ),
      );
    } on ApiException catch (error) {
      if (isClosed) return;
      emit(state.copyWith(isSaving: false, errorMessage: error.message));
    }
  }

  /// M03-2: Branşı kimliğiyle siler.
  Future<void> removeSubject(String subjectId) async {
    final current = state.student;
    if (isClosed || current == null) return;
    emit(state.copyWith(isSaving: true, clearMessages: true));
    try {
      await _studentRepository.removeSubject(
        studentId: current.id,
        subjectId: subjectId,
      );
      if (isClosed) return;
      emit(
        state.copyWith(
          isSaving: false,
          student: current.copyWith(
            subjects: current.subjects
                .where((subject) => subject.id != subjectId)
                .toList(),
          ),
          successMessage: 'studentDetail_subjectRemoved',
        ),
      );
    } on ApiException catch (error) {
      if (isClosed) return;
      emit(state.copyWith(isSaving: false, errorMessage: error.message));
    }
  }

  /// M03-1: Kayıtlı veli kullanıcısını öğrenciye bağlama talebi açar.
  /// Bağ **onay bekler**; bu yüzden profil hemen değişmez, yalnız bilgi mesajı verilir.
  Future<void> linkParent(String parentUserId) async {
    final current = state.student;
    if (isClosed || current == null || current.isArchived || state.isSaving) {
      return;
    }
    emit(state.copyWith(isSaving: true, clearMessages: true));
    try {
      await _studentRepository.linkParent(
        studentId: current.id,
        parentUserId: parentUserId,
      );
      if (isClosed) return;
      emit(
        state.copyWith(
          isSaving: false,
          successMessage: 'studentDetail_parentLinkPending',
        ),
      );
    } on ApiException catch (error) {
      if (isClosed) return;
      emit(state.copyWith(isSaving: false, errorMessage: error.message));
    }
  }

  Future<void> setIsActive({required bool isActive}) async {
    final current = state.student;
    if (current == null) return;
    await updateStudent(current.copyWith(isActive: isActive));
  }
}
