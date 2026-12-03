import 'dart:typed_data';

import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/cursor_page.dart';
import 'package:egitim_ussu_mobile/features/assignments/domain/assignment_contracts.dart';
import 'package:egitim_ussu_mobile/features/auth/domain/repositories/auth_repository.dart';
import 'package:egitim_ussu_mobile/features/dashboard/domain/dashboard_contracts.dart';
import 'package:egitim_ussu_mobile/features/lesson_sessions/domain/lesson_session_contracts.dart';
import 'package:egitim_ussu_mobile/features/membership/domain/membership_contracts.dart';
import 'package:egitim_ussu_mobile/features/messaging/domain/messaging_contracts.dart';
import 'package:egitim_ussu_mobile/features/more/domain/account_contracts.dart';
import 'package:egitim_ussu_mobile/features/more/domain/device_session_contracts.dart';
import 'package:egitim_ussu_mobile/features/notifications/domain/notification_contracts.dart';
import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart'
    hide PaymentSummary;
import 'package:egitim_ussu_mobile/features/payments/domain/payment_contracts.dart';
import 'package:egitim_ussu_mobile/features/progress/domain/progress_contracts.dart';
import 'package:egitim_ussu_mobile/features/reporting/domain/reporting_contracts.dart';
import 'package:egitim_ussu_mobile/features/scheduling/domain/scheduling_contracts.dart';
import 'package:egitim_ussu_mobile/features/settings/domain/settings_contracts.dart';
import 'package:egitim_ussu_mobile/features/students/domain/student_contracts.dart';
import 'package:egitim_ussu_mobile/features/students/domain/student_invitation_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/teacher_profile/domain/teacher_profile_contracts.dart';

import 'fake_auth_repository.dart';
import 'fake_membership_repository.dart';
import 'fake_messaging_repository.dart';
import 'fake_notification_repository.dart';
import 'fake_parent_repository.dart';
import 'fake_progress_repository.dart';
import 'fake_reporting_repository.dart';
import 'fake_scheduling_repository.dart';

const auditName = 'Zeynep Deniz Yılmaz';
const auditSubject = 'Matematik ve Geometri';
final auditDate = DateTime.now().toUtc();
final auditLesson = LessonSchedule(
  id: 'lesson',
  teacherUserId: 'test-user',
  studentId: 'student',
  subject: auditSubject,
  lessonFormat: 'Online',
  startAtUtc: auditDate.subtract(const Duration(hours: 2)),
  endAtUtc: auditDate.subtract(const Duration(hours: 1)),
  timeZone: 'Europe/Istanbul',
  status: 'Completed',
);
const auditStudent = StudentProfile(
  id: 'student',
  fullName: auditName,
  gradeLevel: '12. Sınıf',
  origin: 'Manual',
  teacherUserId: 'test-user',
  subjects: [
    StudentSubjectTarget(
      id: 'subject',
      subject: auditSubject,
      targetLevel: 'Üniversite sınavına hazırlık',
    ),
  ],
);
final auditPayment = PaymentRecord(
  id: 'payment',
  teacherUserId: 'test-user',
  studentId: 'student',
  relatedLessonSessionId: 'session',
  description: 'Kasım ayı matematik dersleri',
  currency: 'TRY',
  expectedAmount: 125000,
  collectedAmount: 25000,
  outstandingAmount: 100000,
  status: 'PartiallyCollected',
  dueDateUtc: auditDate,
  isOverdue: true,
);
final auditSession = LessonSession(
  id: 'session',
  lessonScheduleId: 'lesson',
  teacherUserId: 'test-user',
  studentId: 'student',
  subject: auditSubject,
  status: 'Completed',
  plannedStartAtUtc: auditLesson.startAtUtc,
  durationMinutes: 60,
);
final auditAssignments = [
  AssignmentItem(
    id: 'assignment',
    studentId: 'student',
    title: 'Geometri: Üçgenler ve benzerlik',
    description:
        'Kitabın 42–45. sayfalarındaki soruları çöz ve çözüm adımlarını not et.',
    status: 'Pending',
    dueDateUtc: auditDate.add(const Duration(days: 1)),
  ),
];
final auditStudies = [
  StudySession(
    id: 'study',
    studentId: 'student',
    subject: auditSubject,
    topic: 'Üçgenler ve benzerlik',
    status: 'Completed',
    source: 'Manual',
    effectiveMinutes: 45,
    breakMinutes: 5,
    startedAtUtc: auditDate.subtract(const Duration(hours: 2)),
  ),
];
final auditTests = [
  TestResult(
    id: 'test',
    subject: auditSubject,
    testType: 'Practice',
    totalQuestions: 40,
    correct: 25,
    wrong: 10,
    blank: 5,
    net: 22.5,
    takenOnUtc: auditDate,
    testName: 'Haftalık değerlendirme',
  ),
];
final auditNotes = [
  StudyNote(
    id: 'note',
    title: 'Üçgenlerde benzerlik kuralları',
    body: 'Kenar oranlarını karşılaştır ve benzer açıları işaretle.',
    updatedOnUtc: auditDate,
    subject: auditSubject,
  ),
];
const auditSubjects = [
  SubjectCatalog(
    id: 'subject',
    studentId: 'student',
    name: auditSubject,
    topics: [
      TopicCatalog(
        id: 'topic',
        subjectId: 'subject',
        name: 'Üçgenler ve benzerlik',
        orderIndex: 0,
      ),
    ],
  ),
];
final auditAchievements = [
  StudyAchievement(
    code: 'study-1',
    title: 'İlk çalışma tamamlandı',
    description: 'İlk çalışma seansını tamamla.',
    category: 'Study',
    threshold: 1,
    earned: true,
    currentValue: 1,
    earnedOnUtc: auditDate,
  ),
];

FakeAuthRepository registerAuditRepositories(
  String role, {
  AssignmentRepository? assignments,
  LessonSessionRepository? sessions,
}) {
  final auth = FakeAuthRepository(
    session: role == 'Guest'
        ? null
        : FakeAuthRepository.defaultSession(fullName: auditName, roles: [role]),
  );
  injector.registerSingleton<AuthRepository>(auth);
  injector.registerSingleton<StudentInvitationRepository>(_Invitations());
  injector.registerSingleton<StudentRepository>(_Students());
  injector.registerSingleton<TeacherRepository>(_Teachers());
  injector.registerSingleton<StudyRepository>(_Study());
  injector.registerSingleton<AssignmentRepository>(
    assignments ?? _Assignments(),
  );
  injector.registerSingleton<PaymentRepository>(_Payments());
  injector.registerSingleton<DashboardRepository>(_Dashboard());
  injector.registerSingleton<SettingsRepository>(_Settings());
  injector.registerSingleton<AccountRepository>(_Account(role));
  injector.registerSingleton<DeviceSessionRepository>(_Devices());
  injector.registerSingleton<LessonSessionRepository>(sessions ?? _Sessions());
  injector.registerSingleton<SchedulingRepository>(_Scheduling());
  injector.registerSingleton<ProgressRepository>(FakeProgressRepository());
  injector.registerSingleton<ReportingRepository>(FakeReportingRepository());
  injector.registerSingleton<ReportFileOpener>(FakeReportFileOpener());
  injector.registerSingleton<MembershipRepository>(FakeMembershipRepository());
  injector.registerSingleton<NotificationRepository>(
    FakeNotificationRepository(),
  );
  // Öğrencinin Öğretmenlerim listesi öğretmen–öğrenci bağından beslenir.
  injector.registerSingleton<MessagingRepository>(
    role == 'Student'
        ? (FakeMessagingRepository()
            ..teachers = const [StudentTeacher('teacher', 'Ayşe Kaya')])
        : FakeMessagingRepository(),
  );
  injector.registerSingleton<ParentRepository>(
    FakeParentRepository(
      children: [
        ChildLink(
          id: 'link',
          parentUserId: 'test-user',
          studentId: 'student',
          status: 'Approved',
          isPrimaryContact: true,
          requestedOnUtc: auditDate,
          childDisplayName: auditName,
        ),
      ],
      // Veli Ödevler VÖ1: yerleşim denetimi dolu satırlarla çizilir.
      assignmentItems: _auditChildAssignments(),
    ),
  );
  return auth;
}

List<ChildAssignmentItem> _auditChildAssignments() {
  DateTime day(int offset) => auditDate.add(Duration(days: offset));
  return <ChildAssignmentItem>[
    ChildAssignmentItem(
      id: 'audit-overdue',
      title: 'Kelime listesi – Unit 4 özeti ve örnek cümleler',
      description: "Unit 4'teki 30 kelimeyi birer cümle içinde kullanarak yaz.",
      teacherName: 'Zeynep Arslan',
      subject: 'İngilizce',
      createdOnUtc: day(-6),
      dueDateUtc: day(-1),
      status: 'Pending',
    ),
    ChildAssignmentItem(
      id: 'audit-revision',
      title: 'Limit konu tekrarı',
      teacherName: 'Ayşe Kaya',
      subject: 'Matematik',
      createdOnUtc: day(-5),
      dueDateUtc: day(2),
      status: 'ReturnedForRevision',
      submittedOnUtc: day(-2),
      teacherFeedback: '3. ve 7. soruların çözüm adımlarını da ekler misin?',
    ),
    ChildAssignmentItem(
      id: 'audit-later',
      title: 'Newton yasaları çalışma kâğıdı',
      teacherName: 'Mehmet Öztürk',
      subject: 'Fizik',
      createdOnUtc: day(-2),
      dueDateUtc: day(6),
      status: 'Pending',
    ),
    ChildAssignmentItem(
      id: 'audit-teacher',
      title: 'Kuvvet ve hareket – tekrar videosu',
      teacherName: 'Mehmet Öztürk',
      subject: 'Fizik',
      createdOnUtc: day(-6),
      dueDateUtc: day(-2),
      status: 'Completed',
      submittedOnUtc: day(-3),
      isLate: true,
    ),
    ChildAssignmentItem(
      id: 'audit-approved',
      title: 'Fonksiyonlar deneme seti',
      teacherName: 'Ayşe Kaya',
      subject: 'Matematik',
      createdOnUtc: day(-12),
      dueDateUtc: day(-6),
      status: 'Approved',
      submittedOnUtc: day(-7),
      score: 85,
      gradedOnUtc: day(-6),
    ),
  ];
}

class _Students implements StudentRepository {
  @override
  Future<void> setRate(
    String studentId,
    String teacherUserId,
    int amountMinor,
    String currency,
  ) async => throw UnimplementedError();
  @override
  Future<void> archive(String studentId, String teacherUserId) async =>
      throw UnimplementedError();
  @override
  Future<void> unarchive(String studentId, String teacherUserId) async =>
      throw UnimplementedError();

  @override
  Future<StudentProfile> updateOwnProfile(StudentProfile profile) async =>
      profile;
  @override
  Future<StudentProfile> getStudent(String id) async => auditStudent;
  @override
  Future<StudentProfile?> getByUser(String id) async => auditStudent;
  @override
  Future<List<StudentProfile>> listByTeacher(
    String id, {
    bool includeArchived = false,
  }) async => [auditStudent];
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Teachers implements TeacherRepository {
  @override
  Future<TeacherProfile> getProfile(String id) async => TeacherProfile(
    id: 'teacher',
    userId: id,
    fullName: auditName,
    subject: auditSubject,
    city: 'İstanbul',
    district: 'Kadıköy',
    lessonFormat: 'Online',
    experienceYears: 7,
    educationLevel: 'Lisans',
    hourlyRateAmount: 1250,
    currency: 'TRY',
    availabilitySlots: [],
    biography: 'Öğrencilerle düzenli ve planlı sınav hazırlığı çalışmaları.',
  );
  @override
  Future<Uint8List?> downloadProfilePhoto(String id) async => null;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Scheduling extends FakeSchedulingRepository {
  _Scheduling()
    : super(
        teacherLessons: [auditLesson],
        studentLessons: [auditLesson],
        timeOffBlocks: [
          TimeOffBlock(
            id: 'off',
            title: 'Öğretmen müsait değil',
            startAtUtc: auditDate,
            endAtUtc: auditDate.add(const Duration(days: 2)),
            isAllDay: true,
          ),
        ],
      );
  @override
  Future<List<LessonChangeRequest>> listTeacherChangeRequests(
    String teacherUserId, {
    bool onlyPending = true,
  }) async => [
    LessonChangeRequest(
      id: 'request',
      lessonScheduleId: 'lesson',
      studentId: 'student',
      reason: 'Okuldaki sınav nedeniyle ders saatini değiştirmek istiyorum.',
      status: 'Pending',
      occurrenceStartAtUtc: auditDate,
      proposedStartAtUtc: auditDate.add(const Duration(days: 1)),
    ),
  ];
  @override
  Future<LessonSchedule> getLesson(String id) async => auditLesson;
}

class _Payments implements PaymentRepository {
  @override
  Future<PaymentDeclaration> declarePaid(
    String recordId,
    int amount, {
    String? note,
  }) async => throw UnimplementedError();
  @override
  Future<PaymentDeclaration?> getMyDeclaration(String recordId) async => null;
  @override
  Future<List<PaymentDeclaration>> listTeacherDeclarations(
    String teacherUserId, {
    bool onlyPending = true,
  }) async => [
    PaymentDeclaration(
      id: 'declaration',
      paymentRecordId: auditPayment.id,
      status: 'Declared',
      amount: 100000,
      note: 'Banka hesabınıza havale yaptım; kontrol etmenizi rica ederim.',
    ),
  ];
  @override
  Future<void> confirmDeclaration(String id) async =>
      throw UnimplementedError();
  @override
  Future<void> rejectDeclaration(String id) async => throw UnimplementedError();

  @override
  Future<List<PaymentRecord>> listTeacherRecords(String id) async => [
    auditPayment,
  ];
  @override
  Future<PaymentPage> searchRecords(
    String id, {
    required PaymentFilters filters,
    required int skip,
    required int take,
  }) async =>
      PaymentPage(items: skip == 0 ? [auditPayment] : [], totalCount: 1);
  @override
  Future<PaymentSummary> getSummary(String id) async => const PaymentSummary(
    totalRecords: 1,
    currencySummaries: [
      PaymentCurrencySummary(
        currency: 'TRY',
        pendingCount: 0,
        partialCount: 1,
        paidCount: 0,
        overdueCount: 1,
        cancelledCount: 0,
        expectedAmountTotal: 125000,
        collectedAmountTotal: 25000,
        outstandingAmountTotal: 100000,
        overdueAmountTotal: 100000,
      ),
    ],
  );
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Sessions implements LessonSessionRepository {
  @override
  Future<List<LessonSession>> listStudentSessions(
    String studentId, {
    required DateTime dateFromUtc,
    required DateTime dateToUtc,
  }) async => [];
  @override
  Future<List<LessonSession>> listTeacherSessions(String id) async => [
    auditSession,
  ];
  @override
  Future<LessonSession> getSession(String id) async => auditSession;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Assignments implements AssignmentRepository {
  @override
  Future<List<AssignmentItem>> listByTeacher(String id) async =>
      auditAssignments;
  @override
  Future<List<AssignmentItem>> listByStudent(String id) async =>
      auditAssignments;
  @override
  Future<CursorPage<AssignmentItem>> listPage({
    String? teacherUserId,
    String? studentId,
    String? after,
    int limit = 50,
  }) async => CursorPage(items: auditAssignments);
  @override
  Future<FollowUpAssignment> getFollowUp(String id) async => FollowUpAssignment(
    lessonSessionId: id,
    summary: 'Üçgenlerde benzerlik çalışıldı.',
    coveredTopics: 'Benzerlik oranları',
    recommendations: 'Soruları tekrar et.',
    assignments: auditAssignments,
  );
  @override
  Future<List<LessonResource>> listLessonResources({
    String? teacherUserId,
    String? lessonSessionId,
    String? studentId,
  }) async => [];
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Dashboard implements DashboardRepository {
  @override
  Future<TeacherDashboardSummary> getSummary(String id) async =>
      TeacherDashboardSummary(
        todayLessons: [
          DashboardTodayLesson(
            id: 'lesson',
            studentId: 'student',
            subject: auditSubject,
            lessonFormat: 'Online',
            startAtUtc: auditLesson.startAtUtc,
            endAtUtc: auditLesson.endAtUtc,
            lesson: auditLesson,
          ),
        ],
        pendingAssignmentsCount: 1,
        pendingAssignments: [
          DashboardPendingAssignment(
            id: 'assignment',
            studentId: 'student',
            title: auditAssignments.first.title,
            dueDateUtc: auditDate,
          ),
        ],
        overduePaymentsCount: 1,
        overduePaymentsCurrency: 'TRY',
        overduePaymentsTotal: 1000,
        overduePayments: [],
      );
}

class _Devices implements DeviceSessionRepository {
  @override
  Future<List<DeviceSession>> list() async => [
    DeviceSession(
      sessionId: 'device',
      createdOnUtc: auditDate,
      lastUsedOnUtc: auditDate,
      isCurrent: true,
      deviceName: 'Samsung Galaxy A54',
    ),
  ];
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Settings implements SettingsRepository {
  @override
  Future<void> setStudySharing(
    String userId, {
    required StudySharingChoice choice,
    required String consentVersion,
  }) async {}

  @override
  Future<UserSettings> load(String id) async => UserSettings(
    userId: id,
    pushNotificationsEnabled: true,
    emailNotificationsEnabled: true,
    upcomingLessonReminderEnabled: true,
    homeworkReminderEnabled: true,
    paymentReminderEnabled: true,
    weeklySummaryEnabled: true,
    sharing: StudySharingChoice(
      studyTeacher: true,
      testsTeacher: true,
      studyParent: true,
      testsParent: true,
    ),
    sessionTerminationPolicy: SessionTerminationPolicy.keepLatest,
  );
  @override
  Future<UserSettings> save(String id, UserSettings settings) async => settings;
}

class _Study implements StudyRepository {
  @override
  Future<StudyDashboard> getDashboard(String id) async => StudyDashboard(
    studentId: id,
    todayEffectiveMinutes: 45,
    todayGoalMinutes: 60,
    todayGoalMet: false,
    weekEffectiveMinutes: 180,
    currentStreakDays: 3,
    longestStreakDays: 7,
    recentSessions: auditStudies,
    recentAchievements: auditAchievements,
    activeGoal: await getGoals(id),
    lastTest: auditTests.first,
  );
  @override
  Future<StudyGoal?> getGoals(String id) async => const StudyGoal(
    dailyGoalMinutes: 60,
    weeklyGoalMinutes: 420,
    targetNet: 70,
  );
  @override
  Future<List<StudySession>> listSessions(String id) async => auditStudies;
  @override
  Future<List<TestResult>> listTests(String id) async => auditTests;
  @override
  Future<List<StudyNote>> listNotes(String id) async => auditNotes;
  @override
  Future<List<SubjectCatalog>> listSubjects(String id) async => auditSubjects;
  @override
  Future<List<StudyAchievement>> getAchievements(String id) async =>
      auditAchievements;
  @override
  Future<CursorPage<StudySession>> listSessionsPage(
    String id, {
    String? after,
    int limit = 50,
  }) async => CursorPage(items: auditStudies);
  @override
  Future<CursorPage<TestResult>> listTestsPage(
    String id, {
    String? after,
    int limit = 50,
  }) async => CursorPage(items: auditTests);
  @override
  Future<CursorPage<StudyNote>> listNotesPage(
    String id, {
    String? after,
    int limit = 50,
  }) async => CursorPage(items: auditNotes);
  @override
  Future<StudyStreak> getStreak(String id) async => const StudyStreak(
    currentStreakDays: 3,
    longestStreakDays: 7,
    totalStudyDays: 15,
    studiedToday: true,
    todayEffectiveMinutes: 45,
  );
  @override
  Future<WeeklySummary> getWeeklySummary(String id) async => WeeklySummary(
    weekStartDate: auditDate,
    totalEffectiveMinutes: 180,
    totalBreakMinutes: 20,
    sessionCount: 4,
    perSubject: const [
      SubjectMinutes(
        subject: auditSubject,
        effectiveMinutes: 180,
        sessionCount: 4,
      ),
    ],
    perDay: [
      DayMinutes(date: auditDate, effectiveMinutes: 45, sessionCount: 1),
    ],
  );
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Invitations implements StudentInvitationRepository {
  @override
  Future<StudentInvitation> createSelfParentInvite(String studentId) async =>
      StudentInvitation(
        id: 'invite',
        studentId: studentId,
        kind: 'Parent',
        status: 'Pending',
        code: 'ABCD2345',
        expiresOnUtc: DateTime.utc(2026, 12),
      );
  @override
  Future<List<StudentInvitation>> listInvitations(String id) async => [];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Account implements AccountRepository {
  _Account(this.role);
  final String role;
  AccountDeletion deletion = const AccountDeletion();
  @override
  Future<AccountInfo> getAccount() async => AccountInfo(
    userId: 'test-user',
    fullName: auditName,
    email: 'audit@example.com',
    roles: [role],
    status: 'Active',
    emailConfirmed: true,
    createdOnUtc: DateTime.utc(2026, 7, 1),
  );
  @override
  Future<AccountDeletion> getDeletion() async => deletion;
  @override
  Future<AccountDeletion> requestDeletion() async {
    deletion = AccountDeletion(
      pending: true,
      requestedOnUtc: DateTime.now().toUtc(),
      scheduledForUtc: DateTime.now().toUtc().add(const Duration(days: 30)),
    );
    return deletion;
  }

  @override
  Future<void> cancelDeletion() async {
    deletion = const AccountDeletion();
  }
}
