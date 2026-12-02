// TZ=Europe/Istanbul ile çalıştırılır (UNTIL damgası yerel 23:59'dur).
import 'dart:async';

import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/features/scheduling/domain/scheduling_contracts.dart';
import 'package:egitim_ussu_mobile/features/scheduling/presentation/widgets/study_entry_form_sheet.dart';
import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fake_scheduling_repository.dart';

const List<SubjectCatalog> _catalog = <SubjectCatalog>[
  SubjectCatalog(
    id: 'math',
    studentId: 'student',
    name: 'Matematik',
    topics: <TopicCatalog>[],
  ),
  SubjectCatalog(
    id: 'phys',
    studentId: 'student',
    name: 'Fizik',
    topics: <TopicCatalog>[],
  ),
];

StudyScheduleEntry _entry({
  required DateTime startLocal,
  required DateTime endLocal,
  String subject = 'Fizik',
  String? rule,
  String? notes,
}) => StudyScheduleEntry(
  id: 'entry-1',
  studentId: 'student',
  subject: subject,
  startAtUtc: startLocal.toUtc(),
  endAtUtc: endLocal.toUtc(),
  timeZone: 'Europe/Istanbul',
  recurrenceRule: rule,
  notes: notes,
);

void main() {
  tearDown(injector.reset);

  /// Formu bir ana sayfadaki düğmeyle iter; dönen sonuç [results]'a eklenir.
  Future<_Scheduling> pumpForm(
    WidgetTester tester, {
    StudyScheduleEntry? initial,
    DateTime? initialDate,
    List<CalendarOccurrence> teacher = const <CalendarOccurrence>[],
    List<bool?>? results,
    _Scheduling? scheduling,
    bool catalogFails = false,
  }) async {
    tester.view.physicalSize = const Size(400, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final _Scheduling repo = scheduling ?? _Scheduling();
    injector.registerSingleton<SchedulingRepository>(repo);
    injector.registerSingleton<StudyRepository>(_Study(fails: catalogFails));
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('tr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (BuildContext context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () async {
                  final bool? result = await Navigator.of(context).push<bool>(
                    MaterialPageRoute<bool>(
                      builder: (_) => StudyEntryFormSheet(
                        studentId: 'student',
                        initial: initial,
                        initialDate: initialDate,
                        teacherOccurrences: teacher,
                      ),
                    ),
                  );
                  results?.add(result);
                },
                child: const Text('aç'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('aç'));
    await tester.pumpAndSettle();
    return repo;
  }

  FilledButton saveButton(WidgetTester tester) => tester.widget<FilledButton>(
    find.ancestor(
      of: find.textContaining('kaydet'),
      matching: find.byType(FilledButton),
    ),
  );

  testWidgets('edit recurring prefills days and end date', (tester) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    await pumpForm(
      tester,
      initial: _entry(
        startLocal: DateTime(2026, 12, 1, 17),
        endLocal: DateTime(2026, 12, 1, 18),
        rule: 'FREQ=WEEKLY;BYDAY=TU,TH;UNTIL=20270131T205900Z',
      ),
    );

    expect(find.text('Dersi düzenle'), findsOneWidget);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Salı')),
      isSemantics(isSelected: true, isButton: true, hasTapAction: true),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Perşembe')),
      isSemantics(isSelected: true, isButton: true, hasTapAction: true),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Pazartesi')),
      isSemantics(isSelected: false, isButton: true, hasTapAction: true),
    );
    expect(find.text('31 Ocak 2027'), findsOneWidget);
    expect(find.text('1 Aralık 2026'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('edit recurring keeps rule when only notes change', (
    tester,
  ) async {
    const String rule = 'FREQ=WEEKLY;BYDAY=TU,TH;UNTIL=20270131T205900Z';
    final List<bool?> results = <bool?>[];
    final _Scheduling scheduling = await pumpForm(
      tester,
      results: results,
      initial: _entry(
        startLocal: DateTime(2026, 12, 1, 17),
        endLocal: DateTime(2026, 12, 1, 18),
        rule: rule,
      ),
    );

    await tester.enterText(
      find.widgetWithText(TextField, 'Kısa bir not ekleyebilirsin'),
      'Kitabı getir',
    );
    await tester.pump();
    await tester.tap(find.text('Değişiklikleri kaydet'));
    await tester.pumpAndSettle();

    expect(scheduling.updated, hasLength(1));
    expect(scheduling.updated.single.recurrenceRule, rule);
    expect(scheduling.updated.single.notes, 'Kitabı getir');
    expect(scheduling.updated.single.subject, 'Fizik');
    expect(results, <bool?>[true]);
  });

  testWidgets('edit keeps preserved rule the form cannot express', (
    tester,
  ) async {
    const String rule = 'FREQ=MONTHLY;BYMONTHDAY=1';
    final _Scheduling scheduling = await pumpForm(
      tester,
      initial: _entry(
        startLocal: DateTime(2026, 12, 1, 17),
        endLocal: DateTime(2026, 12, 1, 18),
        rule: rule,
      ),
    );

    expect(saveButton(tester).onPressed, isNotNull);
    await tester.enterText(
      find.widgetWithText(TextField, 'Kısa bir not ekleyebilirsin'),
      'Not',
    );
    await tester.pump();
    await tester.tap(find.text('Değişiklikleri kaydet'));
    await tester.pumpAndSettle();

    expect(scheduling.updated.single.recurrenceRule, rule);
  });

  testWidgets('invalid time disables save', (tester) async {
    await pumpForm(
      tester,
      initial: _entry(
        startLocal: DateTime(2026, 12, 3, 17),
        endLocal: DateTime(2026, 12, 3, 16),
      ),
    );

    expect(find.text('Bitiş saati başlangıçtan sonra olmalı.'), findsOneWidget);
    expect(saveButton(tester).onPressed, isNull);
  });

  testWidgets('delete asks and deletes', (tester) async {
    final List<bool?> results = <bool?>[];
    final _Scheduling scheduling = await pumpForm(
      tester,
      results: results,
      initial: _entry(
        startLocal: DateTime(2026, 12, 3, 17),
        endLocal: DateTime(2026, 12, 3, 18),
      ),
    );

    await tester.tap(find.byTooltip('Dersi sil'));
    await tester.pumpAndSettle();
    expect(find.text('Ders silinsin mi?'), findsOneWidget);
    expect(find.textContaining('takviminden kaldırılacak.'), findsOneWidget);

    await tester.tap(find.text('Dersi sil'));
    await tester.pumpAndSettle();

    expect(scheduling.deleted, <String>['entry-1']);
    expect(results, <bool?>[true]);
  });

  testWidgets('cancel in delete confirmation keeps the form', (tester) async {
    final _Scheduling scheduling = await pumpForm(
      tester,
      initial: _entry(
        startLocal: DateTime(2026, 12, 3, 17),
        endLocal: DateTime(2026, 12, 3, 18),
        rule: 'FREQ=WEEKLY;BYDAY=TH;UNTIL=20270131T205900Z',
      ),
    );

    await tester.tap(find.byTooltip('Dersi sil'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('dersinin tüm tekrarları takviminden kaldırılacak.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Vazgeç'));
    await tester.pumpAndSettle();

    expect(scheduling.deleted, isEmpty);
    expect(find.text('Dersi düzenle'), findsOneWidget);
  });

  testWidgets('conflict info shown', (tester) async {
    final DateTime start = DateTime(2026, 12, 3, 17);
    await pumpForm(
      tester,
      initial: _entry(
        startLocal: DateTime(2026, 12, 3, 17, 30),
        endLocal: DateTime(2026, 12, 3, 18, 30),
      ),
      teacher: <CalendarOccurrence>[
        CalendarOccurrence(
          entryId: 'lesson-1',
          source: 'Teacher',
          subject: 'Matematik',
          startAtUtc: start.toUtc(),
          endAtUtc: start.add(const Duration(hours: 1)).toUtc(),
          isEditable: false,
        ),
      ],
    );

    expect(find.textContaining('Matematik dersinle çakışıyor'), findsOneWidget);
    expect(saveButton(tester).onPressed, isNotNull);
  });

  testWidgets('no duration chips', (tester) async {
    await pumpForm(tester, initialDate: DateTime(2026, 12, 3));

    expect(find.text('Ders ekle'), findsOneWidget);
    expect(find.text('45 dk'), findsNothing);
    expect(find.text('2 sa'), findsNothing);
    // Hatırlatma çipleri eski değer kümesiyle.
    for (final String label in <String>[
      'Kapalı',
      '15 dk',
      '30 dk',
      '1 sa',
      '1 gün',
    ]) {
      expect(find.text(label), findsOneWidget);
    }
  });

  testWidgets('add: catalog chip fills subject and saves single entry', (
    tester,
  ) async {
    final List<bool?> results = <bool?>[];
    final _Scheduling scheduling = await pumpForm(
      tester,
      results: results,
      initialDate: DateTime(2026, 12, 3),
    );

    // Ders adı hatası, ad alanına dokunulmadan kırmızı gösterilmez.
    expect(find.text('Ders adını yaz.'), findsNothing);
    expect(find.text('Süre: 1 sa'), findsOneWidget);
    expect(saveButton(tester).onPressed, isNull);

    await tester.tap(find.text('Matematik'));
    await tester.pump();
    expect(find.text('Süre: 1 sa'), findsOneWidget);
    await tester.tap(find.text('Dersi kaydet'));
    await tester.pumpAndSettle();

    final StudyScheduleEntry created = scheduling.created.single;
    expect(created.subject, 'Matematik');
    expect(created.recurrenceRule, isNull);
    expect(created.startAtUtc, DateTime(2026, 12, 3, 15).toUtc());
    expect(created.endAtUtc, DateTime(2026, 12, 3, 16).toUtc());
    expect(results, <bool?>[true]);
  });

  testWidgets('add: Yeni ders opens free name field', (tester) async {
    final _Scheduling scheduling = await pumpForm(
      tester,
      initialDate: DateTime(2026, 12, 3),
    );

    await tester.tap(find.text('Yeni ders'));
    await tester.pump();
    await tester.enterText(
      find.widgetWithText(TextField, 'Örn. Matematik'),
      'Kimya',
    );
    await tester.pump();
    await tester.tap(find.text('Dersi kaydet'));
    await tester.pumpAndSettle();

    expect(scheduling.created.single.subject, 'Kimya');
  });

  testWidgets('weekly: needs end date, then builds rule', (tester) async {
    final _Scheduling scheduling = await pumpForm(
      tester,
      initialDate: DateTime(2026, 12, 3),
    );

    await tester.tap(find.text('Matematik'));
    await tester.tap(find.text('Her hafta'));
    await tester.pump();

    expect(find.text('Başlangıç tarihi'), findsOneWidget);
    expect(find.text('Bitiş tarihi'), findsOneWidget);
    expect(find.text('Bitiş tarihini seç.'), findsOneWidget);
    expect(saveButton(tester).onPressed, isNull);

    // Bitiş tarihi seçicisi başlangıç + 30 gün (2 Ocak 2027) ile açılır.
    await tester.tap(find.text('Tarih seç'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('15'));
    await tester.tap(find.text('Tamam'));
    await tester.pumpAndSettle();
    expect(find.text('15 Ocak 2027'), findsOneWidget);

    await tester.tap(find.text('Dersi kaydet'));
    await tester.pumpAndSettle();
    expect(
      scheduling.created.single.recurrenceRule,
      'FREQ=WEEKLY;BYDAY=TH;UNTIL=20270115T205900Z',
    );
  });

  testWidgets('time and date fields open pickers', (tester) async {
    await pumpForm(tester, initialDate: DateTime(2026, 12, 3));

    await tester.tap(find.text('15:00'));
    await tester.pumpAndSettle();
    expect(find.byType(TimePickerDialog), findsOneWidget);
    await tester.tap(find.text('İptal'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('3 Aralık 2026'));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
  });

  testWidgets('narrow screen lays out without overflow', (tester) async {
    await pumpForm(
      tester,
      initial: _entry(
        startLocal: DateTime(2026, 12, 1, 17),
        endLocal: DateTime(2026, 12, 1, 18),
        rule: 'FREQ=WEEKLY;BYDAY=TU,TH;UNTIL=20271231T205900Z',
      ),
      teacher: <CalendarOccurrence>[
        CalendarOccurrence(
          entryId: 'lesson-1',
          source: 'Teacher',
          subject: 'Matematik',
          startAtUtc: DateTime(2026, 12, 3, 17).toUtc(),
          endAtUtc: DateTime(2026, 12, 3, 18).toUtc(),
          isEditable: false,
        ),
      ],
    );
    tester.view.physicalSize = const Size(320, 568);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Değişiklikleri kaydet'), findsOneWidget);
  });

  for (final String rule in <String>['FREQ=WEEKLY;BYDAY=MO', 'FREQ=DAILY']) {
    testWidgets('open-ended legacy rule $rule kept on notes-only edit', (
      tester,
    ) async {
      final _Scheduling scheduling = await pumpForm(
        tester,
        initial: _entry(
          startLocal: DateTime(2026, 11, 30, 17),
          endLocal: DateTime(2026, 11, 30, 18),
          rule: rule,
        ),
      );

      expect(saveButton(tester).onPressed, isNotNull);
      await tester.enterText(
        find.widgetWithText(TextField, 'Kısa bir not ekleyebilirsin'),
        'Not',
      );
      await tester.pump();
      await tester.tap(find.text('Değişiklikleri kaydet'));
      await tester.pumpAndSettle();

      expect(scheduling.updated.single.recurrenceRule, rule);
    });
  }

  testWidgets('open-ended legacy rule: touching days requires end date', (
    tester,
  ) async {
    await pumpForm(
      tester,
      initial: _entry(
        startLocal: DateTime(2026, 11, 30, 17),
        endLocal: DateTime(2026, 11, 30, 18),
        rule: 'FREQ=WEEKLY;BYDAY=MO',
      ),
    );

    await tester.tap(find.text('Çar'));
    await tester.pump();

    expect(find.text('Bitiş tarihini seç.'), findsOneWidget);
    expect(saveButton(tester).onPressed, isNull);
  });

  testWidgets('api error shows snack, keeps form and re-enables save', (
    tester,
  ) async {
    final List<bool?> results = <bool?>[];
    final _Scheduling scheduling = await pumpForm(
      tester,
      results: results,
      scheduling: _Scheduling(
        failWith: const ApiException(
          message: 'Bu saatte öğretmen dersin var.',
          statusCode: 409,
        ),
      ),
      initial: _entry(
        startLocal: DateTime(2026, 12, 3, 17),
        endLocal: DateTime(2026, 12, 3, 18),
      ),
    );

    await tester.tap(find.text('Değişiklikleri kaydet'));
    await tester.pumpAndSettle();

    expect(scheduling.updated, hasLength(1));
    expect(find.text('Bu saatte öğretmen dersin var.'), findsOneWidget);
    expect(find.text('Dersi düzenle'), findsOneWidget);
    expect(results, isEmpty);
    expect(saveButton(tester).onPressed, isNotNull);
  });

  testWidgets('catalog failure shows the name field', (tester) async {
    await pumpForm(
      tester,
      catalogFails: true,
      initialDate: DateTime(2026, 12, 3),
    );

    expect(find.text('Yeni ders'), findsNothing);
    expect(find.widgetWithText(TextField, 'Örn. Matematik'), findsOneWidget);
  });

  testWidgets('add: changing the date moves the untouched weekday', (
    tester,
  ) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    await pumpForm(tester, initialDate: DateTime(2026, 12, 3));

    await tester.tap(find.text('3 Aralık 2026'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('4'));
    await tester.tap(find.text('Tamam'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Her hafta'));
    await tester.pump();

    expect(
      tester.getSemantics(find.bySemanticsLabel('Cuma')),
      isSemantics(isSelected: true, isButton: true, hasTapAction: true),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Perşembe')),
      isSemantics(isSelected: false, isButton: true, hasTapAction: true),
    );
    semantics.dispose();
  });

  testWidgets('close returns without result', (tester) async {
    final List<bool?> results = <bool?>[];
    await pumpForm(
      tester,
      results: results,
      initialDate: DateTime(2026, 12, 3),
    );

    await tester.tap(find.byTooltip('Kapat'));
    await tester.pumpAndSettle();

    expect(results, <bool?>[null]);
  });

  testWidgets('add: subject error shows after the name is edited', (
    tester,
  ) async {
    await pumpForm(tester, initialDate: DateTime(2026, 12, 3));

    await tester.tap(find.text('Yeni ders'));
    await tester.pump();
    expect(find.text('Ders adını yaz.'), findsNothing);

    final Finder name = find.widgetWithText(TextField, 'Örn. Matematik');
    await tester.enterText(name, 'K');
    await tester.pump();
    await tester.enterText(name, '');
    await tester.pump();

    expect(find.text('Ders adını yaz.'), findsOneWidget);
    expect(saveButton(tester).onPressed, isNull);
  });

  testWidgets('add: other errors show while the name is untouched', (
    tester,
  ) async {
    await pumpForm(tester, initialDate: DateTime(2026, 12, 3));

    await tester.tap(find.text('Her hafta'));
    await tester.pump();

    expect(find.text('Bitiş tarihini seç.'), findsOneWidget);
    expect(find.text('Ders adını yaz.'), findsNothing);
    expect(saveButton(tester).onPressed, isNull);
  });

  testWidgets('system back closes the form while saving', (tester) async {
    final List<bool?> results = <bool?>[];
    final _Scheduling scheduling = await pumpForm(
      tester,
      results: results,
      scheduling: _Scheduling(hold: Completer<void>()),
      initial: _entry(
        startLocal: DateTime(2026, 12, 3, 17),
        endLocal: DateTime(2026, 12, 3, 18),
      ),
    );

    await tester.tap(find.text('Değişiklikleri kaydet'));
    await tester.pump();
    expect(
      tester
          .widget<IconButton>(
            find.ancestor(
              of: find.byIcon(Icons.close_rounded),
              matching: find.byType(IconButton),
            ),
          )
          .onPressed,
      isNull,
    );

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Dersi düzenle'), findsNothing);
    expect(results, <bool?>[null]);

    scheduling.hold!.complete();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(scheduling.updated, hasLength(1));
  });
}

class _Scheduling extends FakeSchedulingRepository {
  _Scheduling({this.failWith, this.hold});

  /// Doluysa güncelleme çağrıyı kaydedip bu hatayı fırlatır.
  final ApiException? failWith;

  /// Doluysa güncelleme bu tamamlanana dek bekler.
  final Completer<void>? hold;

  final List<StudyScheduleEntry> created = <StudyScheduleEntry>[];
  final List<StudyScheduleEntry> updated = <StudyScheduleEntry>[];
  final List<String> deleted = <String>[];

  @override
  Future<StudyScheduleEntry> createStudyEntry({
    required String studentId,
    required StudyScheduleEntry entry,
  }) async {
    created.add(entry);
    return entry;
  }

  @override
  Future<StudyScheduleEntry> updateStudyEntry(StudyScheduleEntry entry) async {
    updated.add(entry);
    final Completer<void>? gate = hold;
    if (gate != null) await gate.future;
    if (failWith != null) throw failWith!;
    return entry;
  }

  @override
  Future<void> deleteStudyEntry(String entryId) async {
    deleted.add(entryId);
  }
}

class _Study implements StudyRepository {
  _Study({this.fails = false});

  final bool fails;

  @override
  Future<List<SubjectCatalog>> listSubjects(String studentId) async {
    if (fails) throw StateError('catalog');
    return _catalog;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
