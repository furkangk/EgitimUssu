import 'dart:async';

import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/core/theme/app_theme.dart';
import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/notes/study_note_editor_page.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/pages/study_notes_page.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

/// Perşembe 26 Kasım 2026 15:40 (yerel); hafta pazartesi 23 Kasım başlar.
final DateTime _now = DateTime(2026, 11, 26, 15, 40);

DateTime _at(int day, int hour, int minute) =>
    DateTime(2026, 11, day, hour, minute).toUtc();

StudyNote _note(
  String id,
  String title,
  DateTime updatedUtc, {
  String? subject,
  String? topic,
  required String body,
}) => StudyNote(
  id: id,
  title: title,
  body: body,
  subject: subject,
  topic: topic,
  updatedOnUtc: updatedUtc,
);

/// Tuvaldeki örnek: 6 not.
List<StudyNote> _seed() => <StudyNote>[
  _note(
    'n1',
    'Türev kuralları özeti',
    _at(26, 14, 20),
    subject: 'Matematik',
    topic: 'Türev',
    body:
        'Çarpım: (f·g)′ = f′·g + f·g′\nBölüm: (f/g)′ = (f′·g − f·g′) / g²\n\n'
        'Trigonometrik türevler: sin → cos.',
  ),
  _note(
    'n2',
    'Limit: sık yaptığım hatalar',
    _at(25, 21, 5),
    subject: 'Matematik',
    topic: 'Limit',
    body:
        '0/0 belirsizliğinde önce çarpanlara ayır. Sağdan ve soldan limiti '
        'ayrı kontrol et.',
  ),
  _note(
    'n3',
    "Newton'un 2. yasası",
    _at(24, 20, 40),
    subject: 'Fizik',
    topic: 'Newton yasaları',
    body:
        'F = m · a. Sürtünmeli yüzey sorularında önce serbest cisim '
        'diyagramını çiz.',
  ),
  _note(
    'n4',
    'Mol hesaplama adımları',
    _at(21, 17, 15),
    subject: 'Kimya',
    topic: 'Mol kavramı',
    body: 'Kütle → mol → tanecik sayısı.',
  ),
  _note(
    'n5',
    'Paragrafta ana düşünce',
    _at(18, 19, 30),
    subject: 'Türkçe',
    topic: 'Paragraf',
    body: 'Ana düşünce çoğu zaman ilk ya da son cümlededir.',
  ),
  _note(
    'n6',
    'Haftalık hedeflerim',
    _at(16, 10, 5),
    body: 'Her gün en az 40 soru çöz.',
  ),
];

class _Call {
  _Call(this.id, this.title, this.body, this.subject, this.topic);
  final String? id;
  final String title, body;
  final String? subject, topic;
  final Completer<StudyNote> completer = Completer<StudyNote>();
}

class _Repo implements StudyRepository {
  _Repo(this.notes);

  List<StudyNote> notes;
  final creates = <_Call>[];
  final updates = <_Call>[];
  final deleted = <String>[];
  int okUpdates = 0;
  int listCalls = 0;
  bool slowCreate = false;
  Object? saveError;
  Object? listError;
  Completer<List<StudyNote>>? slowList;
  Completer<void>? slowDelete;
  bool slowUpdate = false;

  StudyNote stamp(String id, _Call c) => StudyNote(
    id: id,
    title: c.title,
    body: c.body,
    subject: c.subject,
    topic: c.topic,
    updatedOnUtc: _now.toUtc(),
  );

  @override
  Future<List<StudyNote>> listNotes(String studentId) {
    listCalls++;
    final slow = slowList;
    if (slow != null) return slow.future;
    final error = listError;
    if (error != null) return Future<List<StudyNote>>.error(error);
    return Future<List<StudyNote>>.value(List<StudyNote>.of(notes));
  }

  @override
  Future<List<SubjectCatalog>> listSubjects(String studentId) async =>
      const <SubjectCatalog>[];

  @override
  Future<StudyNote> createNote(
    String studentId, {
    required String title,
    required String body,
    String? subject,
    String? topic,
  }) {
    final c = _Call(null, title, body, subject, topic);
    creates.add(c);
    if (saveError != null) return Future<StudyNote>.error(saveError!);
    if (!slowCreate) c.completer.complete(stamp('new1', c));
    return c.completer.future;
  }

  @override
  Future<StudyNote> updateNote(
    String noteId, {
    required String title,
    required String body,
    String? subject,
    String? topic,
  }) {
    final c = _Call(noteId, title, body, subject, topic);
    updates.add(c);
    if (saveError != null) return Future<StudyNote>.error(saveError!);
    okUpdates++;
    if (!slowUpdate) c.completer.complete(stamp(noteId, c));
    return c.completer.future;
  }

  @override
  Future<void> deleteNote(String noteId) {
    deleted.add(noteId);
    return slowDelete?.future ?? Future<void>.value();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

void main() {
  late _Repo repo;

  setUp(() async {
    await injector.reset();
    repo = _Repo(_seed());
    injector.registerSingleton<StudyRepository>(repo);
    StudyNotesPage.debugNow = () => _now;
  });
  tearDown(() => StudyNotesPage.debugNow = null);

  Widget app({
    double scale = 1,
    String? initialSubject,
    bool openEditor = false,
  }) => MaterialApp(
    theme: AppTheme.lightTheme,
    locale: const Locale('tr'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    builder: (context, c) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(scale)),
      child: c!,
    ),
    home: StudyNotesPage(
      studentId: 'student',
      initialSubject: initialSubject,
      openEditor: openEditor,
    ),
  );

  Future<void> pumpList(
    WidgetTester tester, {
    Size size = const Size(400, 1000),
    double scale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app(scale: scale));
    await tester.pumpAndSettle();
  }

  Finder row(String id) => find.byKey(ValueKey<String>('note-row-$id'));

  /// Liste gerçek bir rota olarak itilir; geri ile ya da `go` ile kapanabilir.
  Future<GoRouter> pumpRouted(WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: '/home',
      routes: <RouteBase>[
        GoRoute(
          path: '/home',
          builder: (c, s) => const Scaffold(body: Center(child: Text('HOME'))),
        ),
        GoRoute(
          path: '/profile',
          builder: (c, s) =>
              const Scaffold(body: Center(child: Text('PROFILE'))),
        ),
        GoRoute(
          path: '/notes',
          builder: (c, s) => const StudyNotesPage(studentId: 'student'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
        theme: AppTheme.lightTheme,
        locale: const Locale('tr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    );
    await tester.pumpAndSettle();
    router.push('/notes');
    await tester.pumpAndSettle();
    return router;
  }

  Finder group(String name) => find.byKey(ValueKey<String>('note-group-$name'));
  Finder inRow(String id, Finder m) =>
      find.descendant(of: row(id), matching: m);
  Finder anyRow() => find.byWidgetPredicate(
    (w) =>
        w.key is ValueKey<String> &&
        (w.key! as ValueKey<String>).value.startsWith('note-row-'),
  );
  Finder field(String hint) => find.byWidgetPredicate(
    (w) => w is TextField && w.decoration?.hintText == hint,
  );
  TextEditingController controllerOf(WidgetTester t, String hint) =>
      t.widget<TextField>(field(hint)).controller!;
  double top(WidgetTester t, Finder f) => t.getTopLeft(f).dy;

  testWidgets('groupsAndLabels', (tester) async {
    await pumpList(tester);

    expect(repo.listCalls, 1);
    final today = top(tester, find.text('Bugün'));
    final week = top(tester, find.text('Bu hafta'));
    final earlier = top(tester, find.text('Daha önce'));
    expect(today < week && week < earlier, isTrue);

    expect(inRow('n1', find.text('14:20')), findsOneWidget);
    expect(
      inRow('n1', find.text('Türev · Çarpım: (f·g)′ = f′·g + f·g′')),
      findsOneWidget,
    );
    expect(inRow('n1', find.text('Ma')), findsOneWidget);
    expect(inRow('n2', find.text('Dün')), findsOneWidget);
    expect(inRow('n3', find.text('Salı')), findsOneWidget);
    expect(inRow('n4', find.text('21 Kas')), findsOneWidget);
    expect(inRow('n6', find.text('16 Kas')), findsOneWidget);

    // Dersi olmayan not: not ikonlu gri karo, ikinci satır yalnız gövde.
    expect(
      inRow('n6', find.byIcon(Icons.description_outlined)),
      findsOneWidget,
    );
    expect(
      inRow('n6', find.text('Her gün en az 40 soru çöz.')),
      findsOneWidget,
    );

    expect(
      find.descendant(of: group('today'), matching: row('n1')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: group('thisWeek'), matching: row('n2')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: group('earlier'), matching: row('n6')),
      findsOneWidget,
    );
    expect(top(tester, row('n2')) < top(tester, row('n3')), isTrue);
    expect(top(tester, row('n4')) < top(tester, row('n5')), isTrue);
    expect(top(tester, row('n5')) < top(tester, row('n6')), isTrue);
    expect(find.byType(FloatingActionButton), findsNothing);
  });

  testWidgets('searchFiltersAndNoMatch', (tester) async {
    await pumpList(tester);
    final search = field('Ara');
    expect(search, findsOneWidget);

    await tester.enterText(search, 'limit');
    await tester.pump();
    expect(anyRow(), findsOneWidget);
    expect(row('n2'), findsOneWidget);
    expect(find.text('Bugün'), findsNothing);
    expect(find.text('Daha önce'), findsNothing);

    await tester.enterText(search, 'zzz');
    await tester.pump();
    expect(anyRow(), findsNothing);
    expect(find.text('“zzz” geçen not bulunamadı.'), findsOneWidget);

    await tester.enterText(search, 'SÜRTÜN');
    await tester.pump();
    expect(anyRow(), findsOneWidget);
    expect(row('n3'), findsOneWidget);

    await tester.enterText(search, '');
    await tester.pump();
    expect(anyRow(), findsNWidgets(6));
  });

  testWidgets('rowOpensEditor', (tester) async {
    await pumpList(tester);
    await tester.tap(row('n1'));
    await tester.pumpAndSettle();
    expect(find.byType(StudyNoteEditorPage), findsOneWidget);
    expect(controllerOf(tester, 'Başlık').text, 'Türev kuralları özeti');
    await tester.tap(find.byTooltip('Notu kapat'));
    await tester.pumpAndSettle();
    expect(find.byType(StudyNoteEditorPage), findsNothing);
  });

  testWidgets('newNoteCreatesOnceAndAppearsToday', (tester) async {
    repo.slowCreate = true;
    await pumpList(tester);
    await tester.tap(find.text('Yeni not'));
    await tester.pumpAndSettle();
    expect(find.byType(StudyNoteEditorPage), findsOneWidget);

    await tester.enterText(field('Başlık'), 'Fonksiyon tanımı');
    await tester.enterText(field('Notunu yaz…'), 'Her girdiye tek çıktı');
    await tester.pump(const Duration(milliseconds: 900));
    expect(repo.creates.length, 1);

    // POST sürerken yazmaya devam: ikinci not oluşmamalı.
    await tester.enterText(
      field('Notunu yaz…'),
      'Her girdiye tek çıktı\nDikey çizgi testi',
    );
    await tester.pump(const Duration(milliseconds: 900));
    expect(repo.creates.length, 1);
    expect(repo.updates, isEmpty);

    final post = repo.creates.single;
    post.completer.complete(repo.stamp('new1', post));
    await tester.pump();
    await tester.pump();
    expect(repo.creates.length, 1);
    expect(repo.updates.length, 1);
    expect(repo.updates.single.id, 'new1');
    expect(
      repo.updates.single.body,
      'Her girdiye tek çıktı\nDikey çizgi testi',
    );

    await tester.tap(find.byTooltip('Notu kapat'));
    await tester.pumpAndSettle();
    expect(find.byType(StudyNoteEditorPage), findsNothing);
    expect(repo.creates.length, 1);
    expect(repo.updates.length, 1);
    expect(
      find.descendant(of: group('today'), matching: row('new1')),
      findsOneWidget,
    );
    expect(top(tester, row('new1')) < top(tester, row('n1')), isTrue);
    expect(inRow('new1', find.text('15:40')), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    expect(repo.listCalls, 1);
  });

  testWidgets('systemBackFlushesPendingSave', (tester) async {
    await pumpList(tester);
    await tester.tap(row('n4'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Notunu yaz…'), 'Yeni gövde\nikinci satır');
    await tester.pump(const Duration(milliseconds: 300));
    expect(repo.updates, isEmpty);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(StudyNoteEditorPage), findsNothing);
    expect(repo.updates.length, 1);
    expect(repo.updates.single.id, 'n4');
    expect(repo.updates.single.body, 'Yeni gövde\nikinci satır');
    expect(inRow('n4', find.text('Mol kavramı · Yeni gövde')), findsOneWidget);
    expect(
      find.descendant(of: group('today'), matching: row('n4')),
      findsOneWidget,
    );
    expect(repo.listCalls, 1);
  });

  testWidgets('openCloseKeepsOrder', (tester) async {
    await pumpList(tester);
    await tester.tap(row('n4'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Notu kapat'));
    await tester.pumpAndSettle();

    expect(repo.creates, isEmpty);
    expect(repo.updates, isEmpty);
    expect(repo.deleted, isEmpty);
    expect(repo.listCalls, 1);
    expect(
      find.descendant(of: group('earlier'), matching: row('n4')),
      findsOneWidget,
    );
    expect(top(tester, row('n4')) < top(tester, row('n5')), isTrue);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('discardedToast', (tester) async {
    await pumpList(tester);

    // Hiç yazılmadan kapanan yeni not: istek de bildirim de yok.
    await tester.tap(find.text('Yeni not'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Notu kapat'));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);

    await tester.tap(find.text('Yeni not'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Başlık'), 'Sadece başlık');
    await tester.tap(find.byTooltip('Notu kapat'));
    await tester.pumpAndSettle();

    expect(find.byType(StudyNoteEditorPage), findsNothing);
    expect(
      find.text('Başlık ya da not boş olduğu için kaydedilmedi.'),
      findsOneWidget,
    );
    expect(repo.creates, isEmpty);
    expect(anyRow(), findsNWidgets(6));
  });

  testWidgets('failedFlushOffersRetry', (tester) async {
    repo.saveError = const ApiException(message: 'Ağ yok');
    await pumpList(tester);
    await tester.tap(row('n4'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Notunu yaz…'), 'Değişen gövde');
    await tester.tap(find.byTooltip('Notu kapat'));
    await tester.pumpAndSettle();

    expect(find.byType(StudyNoteEditorPage), findsNothing);
    expect(find.text('Son değişiklikler kaydedilemedi.'), findsOneWidget);
    expect(repo.okUpdates, 0);
    expect(
      inRow('n4', find.text('Mol kavramı · Kütle → mol → tanecik sayısı.')),
      findsOneWidget,
    );

    // Yeniden deneme yavaş dönsün: SnackBar kapanması (eylem) saver'ı
    // kapatmamalı, yoksa dönen kayıt listeye işlenmez.
    repo.saveError = null;
    repo.slowUpdate = true;
    await tester.tap(find.text('Tekrar dene'));
    await tester.pumpAndSettle();
    expect(find.text('Son değişiklikler kaydedilemedi.'), findsNothing);
    final put = repo.updates.last;
    put.completer.complete(repo.stamp('n4', put));
    await tester.pumpAndSettle();

    expect(repo.okUpdates, 1);
    expect(repo.updates.last.body, 'Değişen gövde');
    expect(
      inRow('n4', find.text('Mol kavramı · Değişen gövde')),
      findsOneWidget,
    );
    expect(find.text('Son değişiklikler kaydedilemedi.'), findsNothing);
  });

  testWidgets('inFlightFailureAtCloseRetriesOnlyOnTap', (tester) async {
    repo.slowUpdate = true;
    await pumpList(tester);
    await tester.tap(row('n4'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Notunu yaz…'), 'Uçuştaki gövde');
    await tester.pump(const Duration(milliseconds: 900));
    expect(repo.updates.length, 1);

    // Kayıt uçuştayken kapat; istek sonra başarısız olsun.
    await tester.tap(find.byTooltip('Notu kapat'));
    await tester.pumpAndSettle();
    repo.updates.single.completer.completeError(
      const ApiException(message: 'Ağ yok'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Son değişiklikler kaydedilemedi.'), findsOneWidget);

    // Uyarı görünürken kendiliğinden yeniden deneme olmaz.
    await tester.pump(const Duration(seconds: 2));
    expect(repo.updates.length, 1);

    repo.slowUpdate = false;
    await tester.tap(find.text('Tekrar dene'));
    await tester.pumpAndSettle();
    expect(repo.updates.length, 2);
    expect(
      inRow('n4', find.text('Mol kavramı · Uçuştaki gövde')),
      findsOneWidget,
    );
    expect(find.text('Son değişiklikler kaydedilemedi.'), findsNothing);
  });

  testWidgets('reopenDuringSlowPutShowsSavedBody', (tester) async {
    repo.slowUpdate = true;
    await pumpList(tester);
    await tester.tap(row('n4'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Notunu yaz…'), 'Birinci düzenleme');
    await tester.tap(find.byTooltip('Notu kapat'));
    await tester.pumpAndSettle();
    expect(repo.updates.length, 1); // kapanışta uçuşta

    // Kayıt sürerken aynı notu yeniden aç: önce kayıt tamamlanır.
    await tester.tap(row('n4'));
    await tester.pumpAndSettle();
    expect(find.byType(StudyNoteEditorPage, skipOffstage: false), findsNothing);
    final put = repo.updates.single;
    put.completer.complete(repo.stamp('n4', put));
    await tester.pumpAndSettle();
    expect(
      find.byType(StudyNoteEditorPage, skipOffstage: false),
      findsOneWidget,
    );
    expect(controllerOf(tester, 'Notunu yaz…').text, 'Birinci düzenleme');

    repo.slowUpdate = false;
    await tester.enterText(
      field('Notunu yaz…'),
      'Birinci düzenleme\nİkinci düzenleme',
    );
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pump();
    expect(repo.updates.length, 2);
    expect(repo.updates.last.body, 'Birinci düzenleme\nİkinci düzenleme');

    await tester.tap(find.byTooltip('Notu kapat'));
    await tester.pumpAndSettle();
    expect(repo.updates.length, 2);
    expect(
      inRow('n4', find.text('Mol kavramı · Birinci düzenleme')),
      findsOneWidget,
    );
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('reopenWithRetryBarShowsDraftAndSavesOnce', (tester) async {
    repo.saveError = const ApiException(message: 'Ağ yok');
    await pumpList(tester);
    await tester.tap(row('n4'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Notunu yaz…'), 'Kaydedilmemiş taslak');
    await tester.tap(find.byTooltip('Notu kapat'));
    await tester.pumpAndSettle();
    expect(find.text('Son değişiklikler kaydedilemedi.'), findsOneWidget);

    // Uyarı görünürken notu yeniden aç: taslak görünür, uyarı kalkar.
    await tester.tap(row('n4'));
    await tester.pumpAndSettle();
    expect(
      find.byType(StudyNoteEditorPage, skipOffstage: false),
      findsOneWidget,
    );
    expect(controllerOf(tester, 'Notunu yaz…').text, 'Kaydedilmemiş taslak');
    expect(controllerOf(tester, 'Başlık').text, 'Mol hesaplama adımları');
    expect(find.text('Son değişiklikler kaydedilemedi.'), findsNothing);
    expect(repo.okUpdates, 0);

    repo.saveError = null;
    await tester.tap(find.byTooltip('Notu kapat'));
    await tester.pumpAndSettle();
    expect(repo.okUpdates, 1);
    expect(repo.updates.last.body, 'Kaydedilmemiş taslak');
    expect(
      inRow('n4', find.text('Mol kavramı · Kaydedilmemiş taslak')),
      findsOneWidget,
    );

    // Eski uyarının eylemi ya da kapanışı başka kayıt başlatmaz.
    final sent = repo.updates.length;
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    expect(repo.updates.length, sent);
    expect(repo.okUpdates, 1);
    expect(find.byType(SnackBar), findsNothing);
  });

  // Uyarı açıkken yeniden aç ve açılışın beklediği kayıt uçuştayken uyarıyı
  // kaydırarak kapat. Saver açılışa devredildiği için kapanmamalı.
  Future<_Call> reopenWhileBarSwiped(WidgetTester tester) async {
    repo.saveError = const ApiException(message: 'Ağ yok');
    await pumpList(tester);
    await tester.tap(row('n4'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Notunu yaz…'), 'Taslak A');
    await tester.tap(find.byTooltip('Notu kapat'));
    await tester.pumpAndSettle();
    expect(find.text('Son değişiklikler kaydedilemedi.'), findsOneWidget);

    repo.saveError = null;
    repo.slowUpdate = true;
    final barAt = tester.getCenter(
      find.text('Son değişiklikler kaydedilemedi.'),
    );
    await tester.tap(row('n4'));
    await tester.pump();
    final put = repo.updates.last;
    expect(put.body, 'Taslak A');
    // Kayıt uçuştayken öğrenci uyarıyı aşağı kaydırır (hâlâ oradaysa).
    await tester.dragFrom(barAt, const Offset(0, 300));
    await tester.pumpAndSettle();
    expect(find.text('Son değişiklikler kaydedilemedi.'), findsNothing);
    expect(find.byType(StudyNoteEditorPage, skipOffstage: false), findsNothing);
    return put;
  }

  testWidgets('barSwipedDuringReopenSaveKeepsSavedBody', (tester) async {
    final put = await reopenWhileBarSwiped(tester);
    put.completer.complete(repo.stamp('n4', put));
    await tester.pumpAndSettle();

    expect(
      find.byType(StudyNoteEditorPage, skipOffstage: false),
      findsOneWidget,
    );
    expect(controllerOf(tester, 'Notunu yaz…').text, 'Taslak A');

    // Yalnız başlık değişir: gövde kaydedilen taslak olarak gider.
    repo.slowUpdate = false;
    await tester.enterText(field('Başlık'), 'Mol hesaplama adımları!');
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pump();
    expect(repo.updates.last.title, 'Mol hesaplama adımları!');
    expect(repo.updates.last.body, 'Taslak A');

    await tester.tap(find.byTooltip('Notu kapat'));
    await tester.pumpAndSettle();
    expect(inRow('n4', find.text('Mol kavramı · Taslak A')), findsOneWidget);
    expect(inRow('n4', find.text('Mol hesaplama adımları!')), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('barSwipedDuringReopenFailureReusesDraft', (tester) async {
    final put = await reopenWhileBarSwiped(tester);
    put.completer.completeError(const ApiException(message: 'Ağ yok'));
    await tester.pumpAndSettle();

    expect(
      find.byType(StudyNoteEditorPage, skipOffstage: false),
      findsOneWidget,
    );
    expect(controllerOf(tester, 'Notunu yaz…').text, 'Taslak A');
    // Aynı saver: durum satırı onun hatasını gösterir.
    expect(find.text('Kaydedilemedi: Ağ yok'), findsOneWidget);

    repo.slowUpdate = false;
    final before = repo.updates.length;
    await tester.tap(find.byTooltip('Notu kapat'));
    await tester.pumpAndSettle();
    expect(repo.updates.length, before + 1);
    expect(repo.updates.last.body, 'Taslak A');
    expect(inRow('n4', find.text('Mol kavramı · Taslak A')), findsOneWidget);

    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    expect(repo.updates.length, before + 1);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('retryBarPersistsUntilHandled', (tester) async {
    repo.saveError = const ApiException(message: 'Ağ yok');
    await pumpList(tester);
    await tester.tap(row('n4'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Notunu yaz…'), 'Çevrimdışı taslak');
    await tester.tap(find.byTooltip('Notu kapat'));
    await tester.pumpAndSettle();
    expect(find.text('Son değişiklikler kaydedilemedi.'), findsOneWidget);

    await tester.pump(const Duration(seconds: 30));
    await tester.pumpAndSettle();
    expect(find.text('Son değişiklikler kaydedilemedi.'), findsOneWidget);
    expect(repo.okUpdates, 0);

    repo.saveError = null;
    await tester.tap(find.text('Tekrar dene'));
    await tester.pumpAndSettle();
    expect(repo.okUpdates, 1);
    expect(repo.updates.last.body, 'Çevrimdışı taslak');
    expect(
      inRow('n4', find.text('Mol kavramı · Çevrimdışı taslak')),
      findsOneWidget,
    );
    expect(find.text('Son değişiklikler kaydedilemedi.'), findsNothing);
  });

  testWidgets('swipingRetryBarDiscardsDraft', (tester) async {
    repo.saveError = const ApiException(message: 'Ağ yok');
    final router = await pumpRouted(tester);
    await tester.tap(row('n4'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Notunu yaz…'), 'Bırakılan taslak');
    await tester.tap(find.byTooltip('Notu kapat'));
    await tester.pumpAndSettle();
    repo.saveError = null;
    final sent = repo.updates.length;

    await tester.drag(
      find.text('Son değişiklikler kaydedilemedi.'),
      const Offset(0, 300),
    );
    await tester.pumpAndSettle();
    expect(find.text('Son değişiklikler kaydedilemedi.'), findsNothing);

    // Kaydırma taslağı bırakır: yeniden açınca sunucu hâli görünür ve
    // listeden çıkınca da gönderilmez.
    await tester.tap(row('n4'));
    await tester.pumpAndSettle();
    expect(
      controllerOf(tester, 'Notunu yaz…').text,
      'Kütle → mol → tanecik sayısı.',
    );
    await tester.tap(find.byTooltip('Notu kapat'));
    await tester.pumpAndSettle();
    router.go('/profile');
    await tester.pumpAndSettle();
    expect(repo.updates.length, sent);
  });

  testWidgets('leavingListWithInFlightPutSendsNewestText', (tester) async {
    repo.slowUpdate = true;
    await pumpRouted(tester);
    await tester.tap(row('n4'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Notunu yaz…'), 'A');
    await tester.pump(const Duration(milliseconds: 900));
    expect(repo.updates.length, 1);
    await tester.enterText(field('Notunu yaz…'), 'AB');
    await tester.pump(const Duration(milliseconds: 100));

    await tester.binding.handlePopRoute(); // not sayfası kapanır
    await tester.pump(const Duration(milliseconds: 150));
    await tester.binding.handlePopRoute(); // liste kapanır
    await tester.pumpAndSettle();
    expect(find.text('HOME'), findsOneWidget);
    expect(find.byType(StudyNotesPage, skipOffstage: false), findsNothing);

    final first = repo.updates.first;
    first.completer.complete(repo.stamp('n4', first));
    await tester.pumpAndSettle();
    expect(repo.updates.length, 2);
    expect(repo.updates.last.body, 'AB');
    final second = repo.updates.last;
    second.completer.complete(repo.stamp('n4', second));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 3));
    expect(repo.updates.length, 2);
  });

  testWidgets('leavingListWithPendingDebounceSaves', (tester) async {
    final router = await pumpRouted(tester);
    await tester.tap(row('n4'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Notunu yaz…'), 'Bekleyen gövde');
    await tester.pump(const Duration(milliseconds: 300));
    expect(repo.updates, isEmpty);

    // Başlıktaki avatar gibi `go`: liste ve not sayfası birlikte kapanır.
    router.go('/profile');
    await tester.pumpAndSettle();
    expect(find.text('PROFILE'), findsOneWidget);
    expect(find.byType(StudyNotesPage, skipOffstage: false), findsNothing);
    expect(repo.updates.length, 1);
    expect(repo.updates.single.body, 'Bekleyen gövde');
    await tester.pump(const Duration(seconds: 3));
    expect(repo.updates.length, 1);
  });

  testWidgets('disposingListWithPendingDebounceSaves', (tester) async {
    await pumpList(tester);
    await tester.tap(row('n4'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Notunu yaz…'), 'Ağaç kapanırken');
    await tester.pump(const Duration(milliseconds: 300));
    expect(repo.updates, isEmpty);

    // Not sayfası açıkken tüm ağaç kaldırılır: kapanış (`_finish`) hiç
    // çalışmaz, bekleyen kaydı listenin `dispose`'u gönderir.
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(repo.updates.length, 1);
    expect(repo.updates.single.body, 'Ağaç kapanırken');
    await tester.pump(const Duration(seconds: 3));
    expect(repo.updates.length, 1);
  });

  testWidgets('leavingListDismissesRetryBarAndFlushesOnce', (tester) async {
    repo.saveError = const ApiException(message: 'Ağ yok');
    await pumpRouted(tester);
    await tester.tap(row('n4'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Notunu yaz…'), 'Taslak');
    await tester.tap(find.byTooltip('Notu kapat'));
    await tester.pumpAndSettle();
    expect(find.text('Son değişiklikler kaydedilemedi.'), findsOneWidget);
    final sent = repo.updates.length;

    await tester.binding.handlePopRoute(); // listeden çık
    await tester.pumpAndSettle();
    expect(find.text('HOME'), findsOneWidget);
    expect(find.text('Son değişiklikler kaydedilemedi.'), findsNothing);
    expect(find.text('Tekrar dene'), findsNothing);
    expect(repo.updates.length, sent + 1); // son bir deneme
    expect(repo.updates.last.body, 'Taslak');

    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    expect(repo.updates.length, sent + 1);
  });

  testWidgets('newNoteClearsActiveSearch', (tester) async {
    await pumpList(tester);
    await tester.enterText(field('Ara'), 'limit');
    await tester.pump();
    expect(anyRow(), findsOneWidget);

    await tester.tap(find.text('Yeni not'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Başlık'), 'Fonksiyon');
    await tester.enterText(field('Notunu yaz…'), 'Tanım');
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pump();
    await tester.tap(find.byTooltip('Notu kapat'));
    await tester.pumpAndSettle();

    expect(repo.creates.length, 1);
    expect(controllerOf(tester, 'Ara').text, isEmpty);
    expect(
      find.descendant(of: group('today'), matching: row('new1')),
      findsOneWidget,
    );
    expect(anyRow(), findsNWidgets(7));
  });

  testWidgets('doubleTapOpensOneEditor', (tester) async {
    await pumpList(tester);
    // Aynı karede iki dokunma.
    await tester.tap(row('n1'));
    await tester.tap(row('n1'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(
      find.byType(StudyNoteEditorPage, skipOffstage: false),
      findsOneWidget,
    );
    await tester.enterText(field('Notunu yaz…'), 'Yavaş kayıt');
    repo.slowUpdate = true;
    await tester.tap(find.byTooltip('Notu kapat'));
    await tester.pumpAndSettle();

    // Önceki kayıt uçuştayken açılış bekler; bu sırada liste görünür ve
    // ikinci dokunma ikinci bir not sayfası açmamalı.
    await tester.tap(row('n1'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(row('n1'));
    await tester.pump();
    final put = repo.updates.single;
    put.completer.complete(repo.stamp('n1', put));
    await tester.pumpAndSettle();
    expect(
      find.byType(StudyNoteEditorPage, skipOffstage: false),
      findsOneWidget,
    );
    expect(controllerOf(tester, 'Notunu yaz…').text, 'Yavaş kayıt');
    await tester.tap(find.byTooltip('Notu kapat'));
    await tester.pumpAndSettle();
    expect(find.byType(StudyNoteEditorPage, skipOffstage: false), findsNothing);
    expect(repo.updates.length, 1);
  });

  testWidgets('deleteRemovesAndToasts', (tester) async {
    await pumpList(tester);
    await tester.tap(row('n4'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Notu sil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sil'));
    await tester.pumpAndSettle();

    expect(find.byType(StudyNoteEditorPage), findsNothing);
    expect(repo.deleted, <String>['n4']);
    expect(repo.updates, isEmpty);
    expect(row('n4'), findsNothing);
    expect(find.text('Mol hesaplama adımları'), findsNothing);
    expect(find.text('Not silindi'), findsOneWidget);
    expect(anyRow(), findsNWidgets(5));

    // `onDeleted` ve `deleted` sonucu aynı silmeyi bildirir: tek bildirim.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('backDuringDeleteStillRemovesOnce', (tester) async {
    repo.slowDelete = Completer<void>();
    await pumpList(tester);
    await tester.tap(row('n4'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Notu sil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sil'));
    await tester.pump();
    expect(repo.deleted, <String>['n4']);

    // Silme sürerken sistem geri: sayfa kapanır, kayıt isteği gitmez.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(StudyNoteEditorPage), findsNothing);
    expect(repo.updates, isEmpty);
    expect(row('n4'), findsOneWidget);

    repo.slowDelete!.complete();
    await tester.pumpAndSettle();
    expect(row('n4'), findsNothing);
    expect(find.text('Not silindi'), findsOneWidget);
    expect(find.byType(SnackBar), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
    expect(repo.updates, isEmpty);
    expect(repo.creates, isEmpty);
  });

  testWidgets('openEditorFromLesson', (tester) async {
    tester.view.physicalSize = const Size(400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app(initialSubject: 'Matematik', openEditor: true));
    expect(find.byType(StudyNotesPage), findsOneWidget);
    // İlk karenin sonunda itilen rota bir sonraki iki karede kurulur;
    // kullanıcı etkileşimi gerekmez.
    await tester.pump();
    await tester.pump();
    expect(find.byType(StudyNoteEditorPage), findsOneWidget);
    await tester.pumpAndSettle();

    final editor = find.byType(StudyNoteEditorPage);
    expect(
      find.descendant(of: editor, matching: find.text('Matematik')),
      findsOneWidget,
    );
    expect(controllerOf(tester, 'Başlık').text, isEmpty);

    await tester.tap(find.byTooltip('Notu kapat'));
    await tester.pumpAndSettle();
    expect(find.byType(StudyNoteEditorPage), findsNothing);
    expect(anyRow(), findsNWidgets(6));
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('saveDuringSlowLoadSurvivesLoad', (tester) async {
    repo.slowList = Completer<List<StudyNote>>();
    tester.view.physicalSize = const Size(400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app(initialSubject: 'Matematik', openEditor: true));
    await tester.pumpAndSettle();
    await tester.enterText(field('Başlık'), 'Ders içi not');
    await tester.enterText(field('Notunu yaz…'), 'Parçalı fonksiyon');
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pump();
    expect(repo.creates.length, 1);

    repo.slowList!.complete(_seed());
    await tester.pump();
    await tester.tap(find.byTooltip('Notu kapat'));
    await tester.pumpAndSettle();

    expect(anyRow(), findsNWidgets(7));
    expect(
      find.descendant(of: group('today'), matching: row('new1')),
      findsOneWidget,
    );
    expect(inRow('new1', find.text('Ma')), findsOneWidget);
  });

  testWidgets('loadErrorRetries', (tester) async {
    repo.listError = const ApiException(message: 'Sunucuya ulaşılamadı');
    await pumpList(tester);
    expect(find.text('Sunucuya ulaşılamadı'), findsOneWidget);
    repo.listError = null;
    await tester.tap(find.text('Tekrar dene'));
    await tester.pumpAndSettle();
    expect(anyRow(), findsNWidgets(6));
    expect(repo.listCalls, 2);
  });

  testWidgets('emptyState', (tester) async {
    repo.notes = <StudyNote>[];
    await pumpList(tester, size: const Size(400, 800));
    expect(find.text('Henüz not yok'), findsOneWidget);
    expect(
      find.text(
        '“Yeni not” ile bir sayfa aç; yazdıkça kendiliğinden kaydedilir.',
      ),
      findsOneWidget,
    );
    expect(find.byType(TextField), findsNothing);
    expect(
      tester.getSize(find.byKey(const ValueKey<String>('notes-new'))).width,
      400 - 32,
    );
    expect(anyRow(), findsNothing);
  });

  testWidgets('layoutNarrowLargeText', (tester) async {
    // Cuma: çarşamba gün adıyla, geçen yıl tam tarihle etiketlenir (en geniş).
    StudyNotesPage.debugNow = () => DateTime(2026, 11, 27, 15, 40);
    repo.notes = <StudyNote>[
      _note(
        'w1',
        'Çarşamba günü yazılan uzun başlıklı bir not',
        DateTime(2026, 11, 25, 9, 0).toUtc(),
        subject: 'Türk Dili ve Edebiyatı',
        topic: 'Divan',
        body: 'Gazel.',
      ),
      _note(
        'w2',
        'Geçen yıldan kalan uzun başlıklı bir not',
        DateTime(2025, 11, 24, 9, 0).toUtc(),
        subject: 'Matematik',
        body: 'Eski.',
      ),
      _note(
        'n7',
        'Divan edebiyatında nazım biçimleri ve beyit yapısının ayrıntılı özeti',
        _at(26, 15, 0),
        subject: 'Türk Dili ve Edebiyatı',
        topic: 'Divan edebiyatında nazım biçimleri',
        body: 'Gazel, kaside, mesnevi ve rubai arasındaki farklar.',
      ),
      ..._seed(),
    ];
    await pumpList(tester, size: const Size(320, 640), scale: 2);
    expect(tester.takeException(), isNull);
    expect(row('n7'), findsOneWidget);
    expect(inRow('w1', find.text('Çarşamba')), findsOneWidget);
    await tester.scrollUntilVisible(
      row('w2'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(inRow('w2', find.text('24 Kas 2025')), findsOneWidget);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(Scrollable).first, const Offset(0, -3000));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
    await tester.pumpAndSettle();

    await tester.enterText(field('Ara'), 'hiç bulunmayan çok uzun bir arama');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('layoutNarrowLargeTextEmpty', (tester) async {
    repo.notes = <StudyNote>[];
    await pumpList(tester, size: const Size(320, 640), scale: 2);
    expect(tester.takeException(), isNull);
    expect(find.text('Henüz not yok'), findsOneWidget);
  });
}
