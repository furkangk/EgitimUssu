import 'dart:async';

import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/theme/app_theme.dart';
import 'package:egitim_ussu_mobile/features/scheduling/domain/scheduling_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/cubit/study_timer_cubit.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/pages/study_timer_page.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/timer/timer_prep_view.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/timer/timer_records_view.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fake_scheduling_repository.dart';

StudySession _session(
  String subject, {
  String? topic,
  String status = 'Completed',
  String source = 'Stopwatch',
  Duration ago = const Duration(hours: 3),
}) => StudySession(
  id: '$subject-$topic-$status',
  studentId: 'student',
  subject: subject,
  topic: topic,
  status: status,
  source: source,
  effectiveMinutes: 25,
  breakMinutes: 0,
  startedAtUtc: DateTime.now().toUtc().subtract(ago),
);

CalendarOccurrence _occurrence(
  String id,
  String subject, {
  String source = 'Teacher',
  String? topic,
  Duration inFuture = const Duration(hours: 2),
}) {
  final DateTime start = DateTime.now().toUtc().add(inFuture);
  return CalendarOccurrence(
    entryId: id,
    source: source,
    subject: subject,
    topic: topic,
    startAtUtc: start,
    endAtUtc: start.add(const Duration(hours: 1)),
    isEditable: source == 'Self',
  );
}

const List<SubjectCatalog> _catalog = <SubjectCatalog>[
  SubjectCatalog(
    id: 'math',
    studentId: 'student',
    name: 'Matematik',
    topics: <TopicCatalog>[
      TopicCatalog(id: 't1', subjectId: 'math', name: 'Türev', orderIndex: 0),
      TopicCatalog(
        id: 't2',
        subjectId: 'math',
        name: 'İntegral',
        orderIndex: 1,
      ),
    ],
  ),
];

void main() {
  tearDown(injector.reset);

  Future<_Study> pumpPrep(
    WidgetTester tester, {
    List<StudySession> sessions = const <StudySession>[],
    List<CalendarOccurrence> calendar = const <CalendarOccurrence>[],
    String? initialSubject,
    String? initialTopic,
    String? initialLessonId,
    SchedulingRepository? scheduling,
  }) async {
    tester.view.physicalSize = const Size(400, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final _Study study = _Study(sessions: sessions);
    injector.registerSingleton<StudyRepository>(study);
    injector.registerSingleton<SchedulingRepository>(
      scheduling ?? FakeSchedulingRepository(studentCalendar: calendar),
    );
    final StudyTimerCubit cubit = StudyTimerCubit(studyRepository: study);
    study.timerCubit = cubit;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('tr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: BlocProvider<StudyTimerCubit>.value(
            value: cubit,
            child: TimerPrepView(
              studentId: 'student',
              initialSubject: initialSubject,
              initialTopic: initialTopic,
              initialLessonId: initialLessonId,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return study;
  }

  /// Başlatma sonrası cubit'in saniye sayacını durdurur (bekleyen zamanlayıcı kalmasın).
  Future<void> stop(WidgetTester tester, _Study study) async {
    await tester.pumpWidget(const SizedBox());
    await study.timerCubit!.close();
  }

  testWidgets('son seans yoksa "Kaldığın yerden devam et" görünmez', (
    tester,
  ) async {
    await pumpPrep(tester);
    expect(find.text('Kaldığın yerden devam et'), findsNothing);
  });

  testWidgets('son seans varsa bant görünür; dokununca o ders/konuyla başlar', (
    tester,
  ) async {
    final _Study study = await pumpPrep(
      tester,
      sessions: <StudySession>[
        _session('Fizik', topic: 'Hareket', ago: const Duration(days: 2)),
        _session('Matematik', topic: 'Türev', ago: const Duration(hours: 1)),
      ],
    );
    expect(find.text('Kaldığın yerden devam et'), findsOneWidget);
    expect(find.text('Matematik · Türev'), findsOneWidget);

    await tester.tap(find.text('Kaldığın yerden devam et'));
    await tester.pump();

    expect(study.started.single.subject, 'Matematik');
    expect(study.started.single.topic, 'Türev');
    expect(study.started.single.subjectId, 'math');
    expect(study.started.single.topicId, 't1');
    await stop(tester, study);
  });

  testWidgets(
    'bant yalnız tamamlanmış en yeni seanstan; iptal edilen atlanır',
    (tester) async {
      final _Study study = await pumpPrep(
        tester,
        sessions: <StudySession>[
          _session(
            'Kimya',
            topic: 'Mol',
            status: 'Discarded',
            ago: const Duration(minutes: 5),
          ),
          _session('Fizik', topic: 'Hareket', ago: const Duration(days: 1)),
        ],
      );
      expect(find.text('Kaldığın yerden devam et'), findsOneWidget);
      expect(find.text('Kimya · Mol'), findsNothing);
      expect(find.text('Fizik · Hareket'), findsOneWidget);

      await tester.tap(find.text('Kaldığın yerden devam et'));
      await tester.pump();
      expect(study.started.single.subject, 'Fizik');
      expect(study.started.single.topic, 'Hareket');
      await stop(tester, study);
    },
  );

  testWidgets('yalnız devam eden / iptal edilen seans varsa bant görünmez', (
    tester,
  ) async {
    await pumpPrep(
      tester,
      sessions: <StudySession>[
        _session('Kimya', status: 'Discarded'),
        _session('Fizik', status: 'Running', ago: const Duration(days: 1)),
        _session('Biyoloji', status: 'Paused', ago: const Duration(days: 2)),
      ],
    );
    expect(find.text('Kaldığın yerden devam et'), findsNothing);
  });

  testWidgets('Elle gir\'e yazıldıktan sonra geç gelen takvim seçimi ezmez', (
    tester,
  ) async {
    final _LateScheduling late = _LateScheduling();
    final _Study study = await pumpPrep(
      tester,
      initialSubject: 'Matematik',
      scheduling: late,
    );
    final Finder subject = find.byKey(const Key('krono-manual-subject'));
    expect(subject, findsOneWidget);
    await tester.enterText(subject, 'Geometri');
    await tester.pump();

    late.complete(<CalendarOccurrence>[_occurrence('m', 'Matematik')]);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('krono-manual-subject')), findsOneWidget);
    expect(find.text('Geometri'), findsOneWidget);
    await tester.tap(find.text('Çalışmayı başlat'));
    await tester.pump();
    expect(study.started.single.subject, 'Geometri');
    await stop(tester, study);
  });

  testWidgets(
    'program kartları: en yakın 3 gelecek ders, Özel ders / Kendi planın',
    (tester) async {
      await pumpPrep(
        tester,
        calendar: <CalendarOccurrence>[
          _occurrence('past', 'Tarih', inFuture: const Duration(hours: -3)),
          _occurrence(
            'k',
            'Kimya',
            source: 'Self',
            inFuture: const Duration(days: 3),
          ),
          _occurrence('m', 'Matematik', inFuture: const Duration(hours: 1)),
          _occurrence(
            'f',
            'Fizik',
            source: 'Self',
            inFuture: const Duration(days: 1),
          ),
          _occurrence('b', 'Biyoloji', inFuture: const Duration(days: 5)),
        ],
      );
      expect(find.text('Matematik'), findsOneWidget);
      expect(find.text('Fizik'), findsOneWidget);
      expect(find.text('Kimya'), findsOneWidget);
      expect(find.text('Biyoloji'), findsNothing);
      expect(find.text('Tarih'), findsNothing);
      expect(find.text('Özel ders'), findsOneWidget);
      expect(find.text('Kendi planın'), findsNWidgets(2));
      // İlk kart seçili, konuları çip olarak gelir.
      expect(find.text('Matematik konuları'), findsOneWidget);
    },
  );

  testWidgets('dakikalar önce başlamış (henüz bitmemiş) ders listede kalır', (
    tester,
  ) async {
    final _Study study = await pumpPrep(
      tester,
      calendar: <CalendarOccurrence>[
        _occurrence('bitti', 'Tarih', inFuture: const Duration(hours: -2)),
        _occurrence(
          'suruyor',
          'Matematik',
          inFuture: const Duration(minutes: -10),
        ),
        _occurrence('f', 'Fizik', inFuture: const Duration(hours: 3)),
      ],
    );
    expect(find.text('Tarih'), findsNothing);
    expect(find.text('Matematik'), findsOneWidget);
    expect(find.text('Fizik'), findsOneWidget);
    // Süren ders en önde ve seçili: başlatınca ona bağlanır.
    await tester.tap(find.text('Çalışmayı başlat'));
    await tester.pump();
    expect(study.started.single.lessonId, 'suruyor');
    await stop(tester, study);
  });

  testWidgets('konu çipleri çoklu seçilir ve tek topic olarak gönderilir', (
    tester,
  ) async {
    final _Study study = await pumpPrep(
      tester,
      calendar: <CalendarOccurrence>[_occurrence('occ-1', 'Matematik')],
    );
    await tester.tap(find.text('Türev'));
    await tester.pump();
    await tester.tap(find.text('İntegral'));
    await tester.pump();
    await tester.tap(find.text('Çalışmayı başlat'));
    await tester.pump();

    final _Start call = study.started.single;
    expect(call.subject, 'Matematik');
    expect(call.topic, 'Türev, İntegral');
    expect(call.lessonId, 'occ-1');
    expect(call.subjectId, 'math');
    expect(call.topicId, 't1');
    await stop(tester, study);
  });

  testWidgets('Serbest sekmesinde konu çipleri yok; serbest çalışma başlar', (
    tester,
  ) async {
    final _Study study = await pumpPrep(
      tester,
      calendar: <CalendarOccurrence>[_occurrence('occ-1', 'Matematik')],
    );
    expect(find.text('Türev'), findsOneWidget);

    await tester.tap(find.text('Serbest'));
    await tester.pumpAndSettle();

    expect(find.text('Türev'), findsNothing);
    expect(
      find.text('Ders ve konu seçmeden başla. Süre genel çalışmana eklenir.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Çalışmayı başlat'));
    await tester.pump();
    expect(study.started.single.subject, 'Serbest çalışma');
    expect(study.started.single.topic, isNull);
    expect(study.started.single.lessonId, isNull);
    await stop(tester, study);
  });

  testWidgets('hedef: varsayılan 45 dk, − 5\'te durur, + 180\'de durur', (
    tester,
  ) async {
    await pumpPrep(tester);
    expect(find.text('45 dk'), findsOneWidget);
    final Finder minus = find.byKey(const Key('krono-target-minus'));
    final Finder plus = find.byKey(const Key('krono-target-plus'));
    for (int i = 0; i < 12; i++) {
      await tester.tap(minus);
      await tester.pump();
    }
    expect(find.text('5 dk'), findsOneWidget);
    for (int i = 0; i < 40; i++) {
      await tester.tap(plus);
      await tester.pump();
    }
    expect(find.text('180 dk'), findsOneWidget);
  });

  testWidgets(
    'program dersi yoksa Elle gir açılır; boş ders serbest çalışmadır',
    (tester) async {
      final _Study study = await pumpPrep(tester);
      expect(find.byKey(const Key('krono-manual-subject')), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('krono-manual-subject')),
        'Kimya',
      );
      await tester.enterText(
        find.byKey(const Key('krono-manual-topic')),
        'Mol',
      );
      await tester.tap(find.text('Çalışmayı başlat'));
      await tester.pump();
      expect(study.started.single.subject, 'Kimya');
      expect(study.started.single.topic, 'Mol');
      expect(study.timerCubit!.state.targetMinutes, 45);
      await stop(tester, study);
    },
  );

  testWidgets(
    'başlangıç dersi programda varsa kart seçilir ve konu işaretlenir',
    (tester) async {
      final _Study study = await pumpPrep(
        tester,
        initialSubject: 'Matematik',
        initialTopic: 'İntegral',
        calendar: <CalendarOccurrence>[
          _occurrence('f', 'Fizik', inFuture: const Duration(hours: 1)),
          _occurrence('m', 'Matematik', inFuture: const Duration(hours: 2)),
        ],
      );
      await tester.tap(find.text('Çalışmayı başlat'));
      await tester.pump();
      expect(study.started.single.subject, 'Matematik');
      expect(study.started.single.topic, 'İntegral');
      expect(study.started.single.lessonId, 'm');
      await stop(tester, study);
    },
  );

  testWidgets('başlangıç dersi programda yoksa Elle gir ön-doldurulur', (
    tester,
  ) async {
    await pumpPrep(
      tester,
      initialSubject: 'Felsefe',
      initialTopic: 'Mantık',
      calendar: <CalendarOccurrence>[_occurrence('m', 'Matematik')],
    );
    expect(find.text('Felsefe'), findsOneWidget);
    expect(find.text('Mantık'), findsOneWidget);
  });

  testWidgets(
    'initialLessonId ders adından önce gelir (aynı dersin diğer oluşumu değil)',
    (tester) async {
      final _Study study = await pumpPrep(
        tester,
        initialSubject: 'Matematik',
        initialLessonId: 'm2',
        calendar: <CalendarOccurrence>[
          _occurrence('m1', 'Matematik', inFuture: const Duration(hours: 1)),
          _occurrence('m2', 'Matematik', inFuture: const Duration(days: 1)),
        ],
      );
      await tester.tap(find.text('Çalışmayı başlat'));
      await tester.pump();
      expect(study.started.single.lessonId, 'm2');
      await stop(tester, study);
    },
  );

  testWidgets(
    'initialLessonId programda yoksa başka oluşuma bağlanmaz, Elle gir id\'yi korur',
    (tester) async {
      final _Study study = await pumpPrep(
        tester,
        initialSubject: 'Matematik',
        initialTopic: 'Türev',
        initialLessonId: 'gone',
        calendar: <CalendarOccurrence>[_occurrence('m1', 'Matematik')],
      );
      expect(find.byKey(const Key('krono-manual-subject')), findsOneWidget);
      await tester.tap(find.text('Çalışmayı başlat'));
      await tester.pump();
      expect(study.started.single.subject, 'Matematik');
      expect(study.started.single.topic, 'Türev');
      expect(study.started.single.lessonId, 'gone');
      await stop(tester, study);
    },
  );

  testWidgets('yalnız initialLessonId gelirse o kart seçilir', (tester) async {
    final _Study study = await pumpPrep(
      tester,
      initialLessonId: 'f',
      calendar: <CalendarOccurrence>[
        _occurrence('m', 'Matematik', inFuture: const Duration(hours: 1)),
        _occurrence('f', 'Fizik', inFuture: const Duration(hours: 3)),
      ],
    );
    await tester.tap(find.text('Çalışmayı başlat'));
    await tester.pump();
    expect(study.started.single.subject, 'Fizik');
    expect(study.started.single.lessonId, 'f');
    await stop(tester, study);
  });

  group('StudyTimerPage', () {
    Future<_Study> pumpPage(
      WidgetTester tester, {
      List<StudySession> sessions = const <StudySession>[],
      List<CalendarOccurrence> calendar = const <CalendarOccurrence>[],
      Size size = const Size(400, 2000),
      double scale = 1,
      String locale = 'tr',
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final _Study study = _Study(sessions: sessions);
      injector.registerSingleton<StudyRepository>(study);
      injector.registerSingleton<SchedulingRepository>(
        FakeSchedulingRepository(studentCalendar: calendar),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          locale: Locale(locale),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: const StudyTimerPage(studentId: 'student'),
        ),
      );
      await tester.pumpAndSettle();
      return study;
    }

    testWidgets(
      'Kronometre / Kayıtlarım sekmeleri; AppBar ve geri düğmesi yok',
      (tester) async {
        await pumpPage(tester);
        expect(find.byType(AppBar), findsNothing);
        expect(find.byType(BackButton), findsNothing);
        expect(find.text('Kronometre'), findsOneWidget);
        expect(find.text('Kayıtlarım'), findsOneWidget);
        expect(find.text('Çalışmayı başlat'), findsOneWidget);

        await tester.tap(find.text('Kayıtlarım'));
        await tester.pumpAndSettle();
        expect(find.text('Çalışmayı başlat'), findsNothing);
        expect(find.text('Unuttuğun bir çalışmayı ekle'), findsOneWidget);
        expect(find.text('Tüm geçmişi gör'), findsOneWidget);
      },
    );

    testWidgets('Kayıtlarım: son kayıtlar kaynağıyla listelenir', (
      tester,
    ) async {
      await pumpPage(
        tester,
        sessions: <StudySession>[
          _session(
            'Matematik',
            topic: 'Türev',
            ago: const Duration(minutes: 5),
          ),
          _session('Türkçe', source: 'Manual', ago: const Duration(days: 3)),
          _session('Fizik', status: 'Discarded', ago: Duration.zero),
        ],
      );
      await tester.tap(find.text('Kayıtlarım'));
      await tester.pumpAndSettle();
      expect(find.text('Matematik · Türev'), findsOneWidget);
      expect(find.text('Türkçe'), findsOneWidget);
      expect(find.textContaining('Elle eklendi'), findsOneWidget);
      expect(find.text('25 dk'), findsNWidgets(2));
    });

    testWidgets('Kayıtlarım formu Ekle ile manuel seans ekler', (tester) async {
      final _Study study = await pumpPage(tester);
      await tester.tap(find.text('Kayıtlarım'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Unuttuğun bir çalışmayı ekle'));
      await tester.pumpAndSettle();
      expect(find.text('Geçmişe süre ekle'), findsOneWidget);
      expect(find.text('30 dk'), findsOneWidget);

      // Ders boşken Ekle → uyarı, kayıt yok.
      await tester.tap(find.text('Ekle'));
      await tester.pumpAndSettle();
      expect(study.manual, isEmpty);
      expect(find.text('Ders adını yaz.'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('krono-add-subject')),
        'Geometri',
      );
      await tester.tap(find.byKey(const Key('krono-add-plus')));
      await tester.pump();
      await tester.tap(find.text('Ekle'));
      await tester.pumpAndSettle();

      expect(study.manual.single.subject, 'Geometri');
      expect(study.manual.single.effectiveMinutes, 35);
      expect(
        study.manual.single.studiedOnUtc.isAfter(DateTime.now().toUtc()),
        isFalse,
      );
      // Form kapanır, düğme geri gelir.
      expect(find.text('Geçmişe süre ekle'), findsNothing);
      expect(find.text('Unuttuğun bir çalışmayı ekle'), findsOneWidget);
    });

    group('küçük ekran 320×568 @1.5', () {
      setUpAll(() async {
        for (final MapEntry<String, String> font in <String, String>{
          'Inter': 'assets/fonts/inter/Inter.ttf',
          'MaterialIcons': 'fonts/MaterialIcons-Regular.otf',
        }.entries) {
          await (FontLoader(
            font.key,
          )..addFont(rootBundle.load(font.value))).load();
        }
      });

      for (final String locale in <String>['tr', 'en']) {
        testWidgets('$locale: her segment ve açık form taşmaz', (tester) async {
          // Taşma (RenderFlex overflow) hataları testi kendiliğinden düşürür.
          await pumpPage(
            tester,
            size: const Size(320, 568),
            scale: 1.5,
            locale: locale,
            sessions: <StudySession>[
              _session(
                'Matematik ve Geometri',
                topic: 'Üçgenlerde benzerlik ve kenar oranları',
              ),
            ],
            calendar: <CalendarOccurrence>[
              _occurrence(
                'm',
                'Matematik',
                topic:
                    'Üçgenlerde benzerlik ve kenar oranlarının karşılaştırılması',
                inFuture: const Duration(minutes: 30),
              ),
              _occurrence(
                'f',
                'Fizik',
                source: 'Self',
                inFuture: const Duration(days: 9),
              ),
              _occurrence('k', 'Kimya', inFuture: const Duration(days: 3)),
            ],
          );
          final AppLocalizations l10n = lookupAppLocalizations(Locale(locale));
          // Listeler tembel kurulur: hedef kurulup görünene kadar kaydır.
          Type page = TimerPrepView;
          Future<void> reveal(Finder f, {double delta = 80}) =>
              tester.scrollUntilVisible(
                f,
                delta,
                scrollable: find
                    .descendant(
                      of: find.byType(page),
                      matching: find.byType(Scrollable),
                    )
                    .first,
              );
          Future<void> tapVisible(Finder f, {double delta = 80}) async {
            await reveal(f, delta: delta);
            await tester.pumpAndSettle();
            await tester.tap(f);
            await tester.pumpAndSettle();
          }

          // Programdan: uzun konu çipi + seçili + hedef en geniş değer (180).
          final Finder longTopic = find.text(
            'Üçgenlerde benzerlik ve kenar oranlarının karşılaştırılması',
          );
          await tapVisible(longTopic);
          expect(find.text('İntegral'), findsOneWidget);
          final Finder targetPlus = find.byKey(const Key('krono-target-plus'));
          await reveal(targetPlus);
          for (int i = 0; i < 30; i++) {
            await tester.tap(targetPlus);
            await tester.pump();
          }
          expect(find.text(l10n.krono_minutes(180)), findsOneWidget);
          await reveal(find.text(l10n.krono_start));

          // Segment yukarıda kaldı: geri kaydır.
          await tapVisible(find.text(l10n.krono_srcFree), delta: -80);
          expect(find.text(l10n.krono_freeHint), findsOneWidget);
          await tapVisible(find.text(l10n.krono_srcManual));
          expect(find.byKey(const Key('krono-manual-subject')), findsOneWidget);
          await reveal(find.text(l10n.krono_start));

          await tester.tap(find.text(l10n.krono_tabRecords));
          await tester.pumpAndSettle();
          page = TimerRecordsView;
          await tapVisible(find.text(l10n.krono_addForgotten));
          expect(find.text(l10n.krono_addTitle), findsOneWidget);
          final Finder addPlus = find.byKey(const Key('krono-add-plus'));
          await reveal(addPlus);
          for (int i = 0; i < 60; i++) {
            await tester.tap(addPlus);
            await tester.pump();
          }
          expect(find.text(l10n.krono_minutes(300)), findsOneWidget);
          await reveal(find.text(l10n.krono_allHistory));
          expect(tester.takeException(), isNull);
        });
      }
    });
  });
}

class _Start {
  const _Start({
    required this.subject,
    required this.topic,
    required this.lessonId,
    required this.subjectId,
    required this.topicId,
  });

  final String subject;
  final String? topic;
  final String? lessonId;
  final String? subjectId;
  final String? topicId;
}

/// Takvim yanıtını test elle tamamlayana kadar bekletir (geç gelen yanıt).
class _LateScheduling extends FakeSchedulingRepository {
  final Completer<List<CalendarOccurrence>> _calendar =
      Completer<List<CalendarOccurrence>>();

  void complete(List<CalendarOccurrence> items) => _calendar.complete(items);

  @override
  Future<List<CalendarOccurrence>> getStudentCalendar({
    required String studentId,
    required DateTime startAtUtc,
    required DateTime endAtUtc,
  }) => _calendar.future;
}

class _Manual {
  const _Manual(this.subject, this.effectiveMinutes, this.studiedOnUtc);
  final String subject;
  final int effectiveMinutes;
  final DateTime studiedOnUtc;
}

class _Study implements StudyRepository {
  _Study({required this.sessions});

  final List<StudySession> sessions;
  StudyTimerCubit? timerCubit;
  final List<_Start> started = <_Start>[];
  final List<_Manual> manual = <_Manual>[];

  @override
  Future<List<StudySession>> listSessions(String studentId) async => sessions;

  @override
  Future<List<SubjectCatalog>> listSubjects(String studentId) async => _catalog;

  @override
  Future<StudySession> startSession(
    String studentId, {
    required String subject,
    String? topic,
    String? lessonId,
    String? subjectId,
    String? topicId,
  }) async {
    started.add(
      _Start(
        subject: subject,
        topic: topic,
        lessonId: lessonId,
        subjectId: subjectId,
        topicId: topicId,
      ),
    );
    return StudySession(
      id: 'new',
      studentId: studentId,
      subject: subject,
      topic: topic,
      status: 'Running',
      source: 'Stopwatch',
      effectiveMinutes: 0,
      breakMinutes: 0,
      startedAtUtc: DateTime.now().toUtc(),
    );
  }

  @override
  Future<StudySession> createManualSession(
    String studentId, {
    required String subject,
    String? topic,
    required int effectiveMinutes,
    required DateTime studiedOnUtc,
    String? personalNote,
  }) async {
    manual.add(_Manual(subject, effectiveMinutes, studiedOnUtc));
    return StudySession(
      id: 'manual',
      studentId: studentId,
      subject: subject,
      topic: topic,
      status: 'Completed',
      source: 'Manual',
      effectiveMinutes: effectiveMinutes,
      breakMinutes: 0,
      startedAtUtc: studiedOnUtc,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
