import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/lessons/parent_lessons_view.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

ChildDashboard _dashboard({
  List<ChildUpcomingLesson> upcoming = const [],
  ChildLastLesson? last,
  List<ChildTeacherNote> notes = const [],
}) => ChildDashboard(
  studentId: 's',
  linkStatus: 'Approved',
  study: const StudySummary(
    weeklyStudyMinutes: 0,
    streakDays: 0,
    hasData: false,
  ),
  lessons: const LessonSummary(completedLessonCount: 12, plannedLessonCount: 0),
  assignments: const AssignmentSummary(
    totalCount: 0,
    openCount: 0,
    completedCount: 0,
  ),
  payments: PaymentSummary(
    currency: 'TRY',
    expectedTotal: 0,
    collectedTotal: 0,
    outstandingTotal: 0,
  ),
  upcomingLessons: upcoming,
  lastLesson: last,
  teacherNotes: notes,
);

Future<void> _pump(WidgetTester tester, ChildDashboard dashboard) {
  return tester.pumpWidget(
    MaterialApp(
      locale: const Locale('tr'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ParentLessonsView(
              dashboard: dashboard,
              now: DateTime(2026, 11, 26, 14),
            ),
          ],
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('sıradaki dersi geri sayım, gün ve saatle öne çıkarır', (
    tester,
  ) async {
    await _pump(
      tester,
      _dashboard(
        upcoming: [
          ChildUpcomingLesson(
            id: 'a',
            subject: 'Matematik',
            startAtUtc: DateTime(2026, 11, 26, 17).toUtc(),
            endAtUtc: DateTime(2026, 11, 26, 18).toUtc(),
          ),
          ChildUpcomingLesson(
            id: 'b',
            subject: 'Fizik',
            startAtUtc: DateTime(2026, 11, 28, 10).toUtc(),
            endAtUtc: DateTime(2026, 11, 28, 11, 30).toUtc(),
          ),
        ],
        last: ChildLastLesson(
          id: 'l',
          topicTitle: 'Türev: zincir kuralı',
          completedOnUtc: DateTime(2026, 11, 24, 18).toUtc(),
        ),
        notes: [
          ChildTeacherNote(
            id: 'n',
            content: 'Ödevleri düzenli yapıyor.',
            createdOnUtc: DateTime(2026, 11, 24, 19).toUtc(),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('SIRADAKİ DERS'), findsOneWidget);
    expect(find.text('3 saat sonra'), findsOneWidget);
    expect(find.text('Matematik'), findsOneWidget);
    expect(find.text('Bugün, Perşembe 26 Kasım'), findsOneWidget);
    expect(find.text('17:00 – 18:00'), findsOneWidget);
    expect(find.text('1 saat'), findsOneWidget);
    expect(find.text('Sonraki dersler'), findsOneWidget);
    expect(find.text('Cumartesi 28 Kasım · 10:00 – 11:30'), findsOneWidget);
    expect(find.text('Son ders · Salı, 24 Kasım'), findsOneWidget);
    expect(find.text('Türev: zincir kuralı'), findsOneWidget);
    expect(find.text('Bugüne kadar 12 ders tamamlandı'), findsOneWidget);
    expect(find.text('Öğretmen notları'), findsOneWidget);
    expect(find.text('Ödevleri düzenli yapıyor.'), findsOneWidget);
    expect(find.text('Planlanmış ders yok'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ders yoksa boş durumu gösterir, notları yine gösterir', (
    tester,
  ) async {
    await _pump(
      tester,
      _dashboard(
        notes: [
          ChildTeacherNote(
            id: 'n',
            content: 'Konu tekrarı iyi gidiyor.',
            createdOnUtc: DateTime(2026, 11, 20, 12).toUtc(),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Planlanmış ders yok'), findsOneWidget);
    expect(find.text('SIRADAKİ DERS'), findsNothing);
    expect(find.text('Sonraki dersler'), findsNothing);
    expect(find.text('Konu tekrarı iyi gidiyor.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dar ekranda ve 2x yazıda taşmaz', (tester) async {
    tester.view.physicalSize = const Size(320, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('tr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 1600),
            textScaler: TextScaler.linear(2),
          ),
          child: Scaffold(
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                ParentLessonsView(
                  now: DateTime(2026, 11, 26, 14),
                  dashboard: _dashboard(
                    upcoming: [
                      ChildUpcomingLesson(
                        id: 'a',
                        subject: 'Matematik',
                        startAtUtc: DateTime(2026, 11, 26, 17).toUtc(),
                        endAtUtc: DateTime(2026, 11, 26, 18, 30).toUtc(),
                      ),
                      ChildUpcomingLesson(
                        id: 'b',
                        subject: 'İngilizce',
                        startAtUtc: DateTime(2026, 11, 28, 10).toUtc(),
                        endAtUtc: DateTime(2026, 11, 28, 11).toUtc(),
                      ),
                    ],
                    last: ChildLastLesson(
                      id: 'l',
                      topicTitle: 'Türev: zincir kuralı',
                      completedOnUtc: DateTime(2026, 11, 24, 18).toUtc(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
