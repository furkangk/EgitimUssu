import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/core/routing/app_router.dart';
import 'package:egitim_ussu_mobile/core/theme/app_theme.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/membership/presentation/cubit/membership_cubit.dart';
import 'package:egitim_ussu_mobile/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:egitim_ussu_mobile/features/payments/domain/payment_contracts.dart';
import 'package:egitim_ussu_mobile/features/scheduling/domain/scheduling_contracts.dart';
import 'package:egitim_ussu_mobile/features/students/domain/student_contracts.dart';
import 'package:egitim_ussu_mobile/features/teacher_profile/domain/teacher_profile_contracts.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/app_bottom_nav.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syncfusion_flutter_calendar/calendar.dart';

import '../helpers/fake_auth_repository.dart';
import '../helpers/fake_membership_repository.dart';
import '../helpers/fake_notification_repository.dart';
import '../helpers/fake_scheduling_repository.dart';

const capture = bool.fromEnvironment('DESIGN_CAPTURE');
final captureKey = GlobalKey();

void main() {
  if (capture) _DesignCaptureBinding();
  tearDown(injector.reset);
  for (final locale in ['tr', 'en']) {
    testWidgets('Program keeps calendar and lesson state in $locale', (
      tester,
    ) async {
      final app = await pumpApp(
        tester,
        '/scheduling',
        locale: locale,
        scheduling: _ReloadingScheduling(),
      );
      await saveCapture(tester, 'program-month-$locale');
      await tester.tap(find.text(locale == 'tr' ? 'Haftalık' : 'Weekly'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<SfCalendar>(find.byType(SfCalendar)).view,
        CalendarView.week,
      );
      final calendarState = tester.state(find.byType(SfCalendar));
      await saveCapture(tester, 'program-calendar-$locale');
      await tester.tap(find.text(locale == 'tr' ? 'Dersler' : 'Lessons'));
      await tester.pumpAndSettle();
      expect(
        app.router.routeInformationProvider.value.uri.path,
        '/lesson-sessions',
      );
      await tester.tap(find.text(locale == 'tr' ? 'Geçmiş' : 'Past'));
      await tester.pumpAndSettle();
      await saveCapture(tester, 'program-lessons-$locale');
      final listState = tester.state(find.byType(Scrollable).first);
      await tester.tap(find.text(locale == 'tr' ? 'Takvim' : 'Calendar'));
      await tester.pumpAndSettle();
      expect(tester.state(find.byType(SfCalendar)), same(calendarState));
      expect(
        tester.widget<SfCalendar>(find.byType(SfCalendar)).view,
        CalendarView.week,
      );
      await tester.tap(find.text(locale == 'tr' ? 'Dersler' : 'Lessons'));
      await tester.pumpAndSettle();
      expect(tester.state(find.byType(Scrollable).first), same(listState));
      expect(find.byType(AppBottomNav), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('an empty lesson filter explains why the list is blank', (
    tester,
  ) async {
    await pumpApp(tester, '/lesson-sessions');
    expect(find.text('Ders bulunmuyor'), findsOneWidget);
    expect(find.text('Bu filtrede gösterilecek ders yok.'), findsOneWidget);
  });
  testWidgets('lesson load error is distinct from empty and can be retried', (
    tester,
  ) async {
    await pumpApp(
      tester,
      '/lesson-sessions',
      scheduling: _FailingScheduling(),
      locale: 'en',
    );
    expect(find.text('Try again'), findsOneWidget);
    expect(
      find.text('There are no lessons matching this filter.'),
      findsNothing,
    );
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(
      find.text('There are no lessons matching this filter.'),
      findsOneWidget,
    );
  });

  testWidgets('legacy lesson create link still opens the real form', (
    tester,
  ) async {
    await pumpApp(tester, '/lesson-sessions?create=1');
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  for (final size in [const Size(390, 844), const Size(320, 568)]) {
    testWidgets('student actions remain above tabs at ${size.width}', (
      tester,
    ) async {
      await pumpApp(tester, '/students/student', size: size);
      final actions = ['Yeni Ders', 'Ödeme Ekle', 'Mesaj Gönder'];
      for (final label in actions) {
        expect(find.text(label).hitTestable(), findsOneWidget);
        expect(
          tester.getTopLeft(find.text(label)).dy,
          lessThan(tester.getTopLeft(find.text('Genel')).dy),
        );
      }
      await saveCapture(tester, 'student-${size.width.toInt()}');
      await tester.tap(find.text('Dersler'));
      await tester.pumpAndSettle();
      expect(find.text('Mesaj Gönder').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Yeni Ders').first);
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('Program refresh keeps the lesson list scroll position', (
    tester,
  ) async {
    final repository = _ReloadingScheduling();
    await pumpApp(tester, '/lesson-sessions', scheduling: repository);
    await tester.tap(find.text('Geçmiş'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -450));
    await tester.pumpAndSettle();
    final offset = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position
        .pixels;
    expect(offset, greaterThan(0));
    await tester.tap(find.text('Takvim'));
    await tester.pumpAndSettle();
    final calls = repository.calls;
    repository.pending = Completer<List<LessonSchedule>>();
    await tester.tap(find.text('Dersler'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(repository.calls, calls + 1);
    expect(
      tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .pixels,
      offset,
    );
    repository.pending!.complete(repository.teacherLessons);
    await tester.pumpAndSettle();
    expect(
      tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .pixels,
      offset,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Program controls remain reachable with enlarged text on a narrow phone',
    (tester) async {
      await pumpApp(
        tester,
        '/scheduling',
        size: const Size(320, 568),
        textScale: 2,
      );
      expect(find.text('Dersler').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Dersler'));
      await tester.pumpAndSettle();
      expect(find.text('Takvim').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
      await saveCapture(tester, 'program-320-large-text');
      await tester.ensureVisible(find.text('İptal Edilen'));
      await tester.pumpAndSettle();
      expect(find.text('İptal Edilen').hitTestable(), findsOneWidget);
      await tester.tap(find.text('İptal Edilen'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('More has the existing assignments route', (tester) async {
    final app = await pumpApp(tester, '/more');
    expect(find.text('Ödevler').hitTestable(), findsOneWidget);
    await saveCapture(tester, 'more');
    await tester.tap(find.text('Ödevler'));
    // Verify navigation before the target asks for its own repositories.
    expect(app.router.routeInformationProvider.value.uri.path, '/assignments');
    await tester.pumpWidget(const SizedBox());
  });
}

Future<AppRouter> pumpApp(
  WidgetTester tester,
  String path, {
  String locale = 'tr',
  SchedulingRepository? scheduling,
  double textScale = 1,
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  injector.registerSingleton<StudentRepository>(_Students());
  injector.registerSingleton<SchedulingRepository>(
    scheduling ?? FakeSchedulingRepository(),
  );
  injector.registerSingleton<PaymentRepository>(_Payments());
  injector.registerSingleton<TeacherRepository>(_Teachers());
  final auth = AuthCubit(
    FakeAuthRepository(
      session: FakeAuthRepository.defaultSession(fullName: 'Deniz Yılmaz'),
    ),
  );
  await auth.restoreSession();
  final notifications = NotificationsCubit(FakeNotificationRepository());
  final membership = MembershipCubit(FakeMembershipRepository());
  final app = AppRouter(authCubit: auth, initialLocation: path);
  addTearDown(app.dispose);
  addTearDown(auth.close);
  addTearDown(notifications.close);
  addTearDown(membership.close);
  if (capture) {
    for (final entry in {
      'Inter': 'assets/fonts/inter/Inter.ttf',
      'MaterialIcons': 'fonts/MaterialIcons-Regular.otf',
    }.entries) {
      await (FontLoader(
        entry.key,
      )..addFont(rootBundle.load(entry.value))).load();
    }
  }
  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider.value(value: auth),
        BlocProvider.value(value: notifications),
        BlocProvider.value(value: membership),
      ],
      child: RepaintBoundary(
        key: captureKey,
        child: MaterialApp.router(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          locale: Locale(locale),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: app.router,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return app;
}

Future<void> saveCapture(WidgetTester tester, String name) async {
  if (!capture) return;
  await tester.runAsync(() async {
    final boundary =
        captureKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 2);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('../output/design-review/$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(data!.buffer.asUint8List());
    image.dispose();
  });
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
  Future<StudentProfile> updateOwnProfile(StudentProfile profile) =>
      throw UnimplementedError();
  static const profile = StudentProfile(
    id: 'student',
    fullName: 'Ece Yılmaz',
    gradeLevel: '8. Sınıf',
    origin: 'Manual',
    subjects: [],
  );
  @override
  Future<StudentProfile> getStudent(String studentId) async => profile;
  @override
  Future<List<StudentProfile>> listByTeacher(
    String teacherUserId, {
    bool includeArchived = false,
  }) async => [profile];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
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
  }) async => [];
  @override
  Future<void> confirmDeclaration(String id) async =>
      throw UnimplementedError();
  @override
  Future<void> rejectDeclaration(String id) async => throw UnimplementedError();

  @override
  Future<List<PaymentRecord>> listTeacherRecords(String teacherUserId) async =>
      [];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Teachers implements TeacherRepository {
  @override
  Future<TeacherProfile> getProfile(String userId) async => TeacherProfile(
    id: 'teacher',
    userId: userId,
    fullName: 'Deniz Yılmaz',
    subject: 'Matematik',
    city: 'İstanbul',
    district: 'Kadıköy',
    lessonFormat: 'Online',
    experienceYears: 3,
    educationLevel: 'Lisans',
    hourlyRateAmount: 0,
    currency: 'TRY',
    availabilitySlots: [],
  );
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ReloadingScheduling extends FakeSchedulingRepository {
  _ReloadingScheduling()
    : super(
        teacherLessons: List.generate(
          15,
          (i) => LessonSchedule(
            id: 'lesson-$i',
            teacherUserId: 'test-user',
            studentId: 'student',
            subject: 'Matematik $i',
            lessonFormat: 'Online',
            startAtUtc: DateTime.now().toUtc().subtract(Duration(days: i + 1)),
            endAtUtc: DateTime.now()
                .toUtc()
                .subtract(Duration(days: i + 1))
                .add(const Duration(hours: 1)),
            timeZone: 'Europe/Istanbul',
            status: 'Completed',
          ),
        ),
      );
  int calls = 0;
  Completer<List<LessonSchedule>>? pending;
  @override
  Future<List<LessonSchedule>> listTeacherLessons({
    required String teacherUserId,
    DateTime? startAtUtc,
    DateTime? endAtUtc,
  }) async {
    calls++;
    return pending == null ? teacherLessons : pending!.future;
  }
}

class _FailingScheduling extends FakeSchedulingRepository {
  int calls = 0;
  @override
  Future<List<LessonSchedule>> listTeacherLessons({
    required String teacherUserId,
    DateTime? startAtUtc,
    DateTime? endAtUtc,
  }) async {
    if (calls++ == 0) throw const ApiException(message: 'Bağlantı kurulamadı.');
    return [];
  }
}

class _DesignCaptureBinding extends AutomatedTestWidgetsFlutterBinding {
  @override
  bool get disableShadows => false;
}
