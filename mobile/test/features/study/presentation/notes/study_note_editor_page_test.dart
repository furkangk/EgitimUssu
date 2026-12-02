import 'dart:async';

import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/core/theme/app_theme.dart';
import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/notes/note_autosaver.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/notes/notes_logic.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/notes/study_note_editor_page.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Call {
  _Call(this.kind, this.title, this.body, this.subject)
    : completer = Completer<StudyNote>();
  final String kind;
  final String title, body;
  final String? subject;
  final Completer<StudyNote> completer;
}

class _Repo implements StudyRepository {
  final calls = <_Call>[];
  final deleted = <String>[];
  bool manual = false;
  Object? deleteError;
  Completer<void>? deleteGate;
  Object? saveError;
  List<SubjectCatalog> catalog = const [
    SubjectCatalog(id: 's1', studentId: 'st', name: 'Matematik', topics: []),
    SubjectCatalog(id: 's2', studentId: 'st', name: 'Kimya', topics: []),
    SubjectCatalog(
      id: 's3',
      studentId: 'st',
      name: 'Pasif',
      topics: [],
      isActive: false,
    ),
  ];

  StudyNote _note(String id, String t, String b, String? s) => StudyNote(
    id: id,
    title: t,
    body: b,
    subject: s,
    updatedOnUtc: DateTime.now().toUtc(),
  );

  @override
  Future<List<SubjectCatalog>> listSubjects(String studentId) async => catalog;

  @override
  Future<StudyNote> createNote(
    String studentId, {
    required String title,
    required String body,
    String? subject,
    String? topic,
  }) {
    final c = _Call('create', title, body, subject);
    calls.add(c);
    if (saveError != null) return Future.error(saveError!);
    if (!manual) c.completer.complete(_note('n1', title, body, subject));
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
    final c = _Call('update', title, body, subject);
    calls.add(c);
    if (saveError != null) return Future.error(saveError!);
    if (!manual) c.completer.complete(_note(noteId, title, body, subject));
    return c.completer.future;
  }

  @override
  Future<void> deleteNote(String noteId) async {
    deleted.add(noteId);
    if (deleteGate != null) await deleteGate!.future;
    if (deleteError != null) throw deleteError!;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

StudyNote _existing({String subject = 'Matematik'}) => StudyNote(
  id: 'e1',
  title: 'Başlık',
  body: 'Gövde',
  subject: subject,
  updatedOnUtc: DateTime.now().toUtc(),
);

void main() {
  late _Repo repo;
  late NoteAutosaver saver;
  Object? result;

  setUp(() async {
    await injector.reset();
    repo = _Repo();
    injector.registerSingleton<StudyRepository>(repo);
    result = null;
  });
  tearDown(() => saver.close());

  Future<void> open(
    WidgetTester tester, {
    StudyNote? existing,
    String? initialSubject,
    List<String> known = const [],
    Size size = const Size(400, 800),
    double scale = 1,
    double keyboard = 0,
    double topInset = 0,
    void Function(String)? onDeleted,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    saver = NoteAutosaver(
      repository: repo,
      studentId: 'st',
      existing: existing,
      onSaved: (_) {},
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        locale: const Locale('tr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, c) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(scale),
            viewInsets: EdgeInsets.only(bottom: keyboard),
            padding: EdgeInsets.only(top: topInset),
          ),
          child: c!,
        ),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await Navigator.of(context).push<Object>(
                  MaterialPageRoute<Object>(
                    fullscreenDialog: true,
                    builder: (_) => StudyNoteEditorPage(
                      studentId: 'st',
                      autosaver: saver,
                      existing: existing,
                      initialSubject: initialSubject,
                      knownSubjects: known,
                      onDeleted: onDeleted,
                    ),
                  ),
                );
              },
              child: const Text('host'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('host'));
    await tester.pumpAndSettle();
  }

  Finder byHint(String hint) => find.byWidgetPredicate(
    (w) => w is TextField && w.decoration?.hintText == hint,
  );
  TextField tf(WidgetTester t, String hint) => t.widget<TextField>(
    find.byWidgetPredicate(
      (w) => w is TextField && w.decoration?.hintText == hint,
    ),
  );

  testWidgets('newNoteShowsHintAndFocusesTitle', (tester) async {
    await open(tester);
    expect(
      find.text('Başlık ve not yazınca kendiliğinden kaydedilir.'),
      findsOneWidget,
    );
    expect(find.byTooltip('Notu sil'), findsNothing);
    expect(find.byTooltip('Notu kapat'), findsOneWidget);
    expect(tf(tester, 'Başlık').autofocus, isTrue);
    expect(
      tester
          .widget<EditableText>(
            find.descendant(
              of: byHint('Başlık'),
              matching: find.byType(EditableText),
            ),
          )
          .focusNode
          .hasFocus,
      isTrue,
    );
    expect(find.text('Ders seç'), findsOneWidget);
  });

  testWidgets('typingSavesAfter900ms', (tester) async {
    await open(tester);
    await tester.enterText(byHint('Başlık'), 'Başlık');
    await tester.enterText(byHint('Notunu yaz…'), 'Gövde');
    await tester.pump(const Duration(milliseconds: 899));
    expect(repo.calls, isEmpty);
    await tester.pump(const Duration(milliseconds: 2));
    await tester.pump();
    expect(repo.calls.length, 1);
    expect(repo.calls.single.kind, 'create');
    expect(find.textContaining('Kaydedildi · bugün'), findsOneWidget);
    expect(find.byTooltip('Notu sil'), findsOneWidget);
    expect(find.byTooltip('Notu kapat'), findsOneWidget);
  });

  testWidgets('existingNoteShowsLastEdit', (tester) async {
    final n = _existing();
    await open(tester, existing: n);
    final stamp = noteStampLabel(
      n.updatedOnUtc.toLocal(),
      DateTime.now(),
      AppLocalizations.of(tester.element(find.byType(StudyNoteEditorPage))),
    );
    expect(find.text('Son düzenleme: $stamp'), findsOneWidget);
    expect(find.byTooltip('Notu sil'), findsOneWidget);
    expect(tf(tester, 'Başlık').controller!.text, 'Başlık');
    expect(tf(tester, 'Notunu yaz…').controller!.text, 'Gövde');
  });

  testWidgets('subjectPillOpensChipsInPlace', (tester) async {
    await open(tester, known: ['Tarih', 'kimya']);
    expect(find.text('Kimya'), findsNothing);
    await tester.tap(find.text('Ders seç'));
    await tester.pumpAndSettle();
    expect(find.text('Matematik'), findsOneWidget);
    expect(find.text('Kimya'), findsOneWidget);
    expect(find.text('Tarih'), findsOneWidget);
    expect(find.text('kimya'), findsNothing);
    expect(find.text('Pasif'), findsNothing);
    expect(find.text('Ders yok'), findsOneWidget);
    await tester.enterText(byHint('Başlık'), 'T');
    await tester.enterText(byHint('Notunu yaz…'), 'G');
    await tester.tap(find.text('Kimya'));
    await tester.pumpAndSettle();
    expect(find.text('Ders yok'), findsNothing);
    expect(find.text('Kimya'), findsOneWidget); // pill
    expect(find.text('Ders seç'), findsNothing);
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pump();
    expect(repo.calls.single.subject, 'Kimya');
  });

  testWidgets('controllersNotOverwrittenBySave', (tester) async {
    await open(tester);
    await tester.enterText(byHint('Başlık'), '  Başlık  ');
    await tester.enterText(byHint('Notunu yaz…'), ' Gövde\n');
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pump();
    expect(repo.calls.single.title, 'Başlık');
    expect(tf(tester, 'Başlık').controller!.text, '  Başlık  ');
    expect(tf(tester, 'Notunu yaz…').controller!.text, ' Gövde\n');
  });

  testWidgets('deleteConfirmThenPopsDeleted', (tester) async {
    await open(tester, existing: _existing());
    await tester.tap(find.byTooltip('Notu sil'));
    await tester.pumpAndSettle();
    expect(find.text('Not silinsin mi?'), findsOneWidget);
    expect(find.text('“Başlık” kalıcı olarak silinir.'), findsOneWidget);
    await tester.tap(find.text('Vazgeç'));
    await tester.pumpAndSettle();
    expect(find.byType(StudyNoteEditorPage), findsOneWidget);
    expect(repo.deleted, isEmpty);
    await tester.tap(find.byTooltip('Notu sil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sil'));
    await tester.pumpAndSettle();
    expect(repo.deleted, ['e1']);
    expect(result, NoteEditorResult.deleted);
    expect(find.byType(StudyNoteEditorPage), findsNothing);
  });

  testWidgets('deleteAfterSlowPutDoesNotResurrect', (tester) async {
    repo.manual = true;
    await open(tester, existing: _existing());
    await tester.enterText(byHint('Notunu yaz…'), 'Yeni gövde');
    await tester.pump(const Duration(milliseconds: 900));
    expect(repo.calls.length, 1);
    await tester.tap(find.byTooltip('Notu sil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sil'));
    await tester.pump();
    expect(repo.deleted, isEmpty); // settle bekliyor
    repo.calls.first.completer.complete(
      StudyNote(
        id: 'e1',
        title: 'Başlık',
        body: 'Yeni gövde',
        updatedOnUtc: DateTime.now().toUtc(),
      ),
    );
    await tester.pumpAndSettle();
    expect(repo.deleted, ['e1']);
    expect(repo.calls.length, 1);
    expect(result, NoteEditorResult.deleted);
  });

  testWidgets('deleteFailureKeepsPage', (tester) async {
    repo.deleteError = const ApiException(message: 'Silinemedi x');
    await open(tester, existing: _existing());
    await tester.tap(find.byTooltip('Notu sil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sil'));
    await tester.pumpAndSettle();
    expect(find.text('Silinemedi x'), findsOneWidget);
    expect(find.byType(StudyNoteEditorPage), findsOneWidget);
    expect(result, isNull);
    // §10.4: kayıt çalışmayı sürdürür.
    await tester.enterText(byHint('Notunu yaz…'), 'Düzenlendi');
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pump();
    expect(repo.calls.single.kind, 'update');
    expect(repo.calls.single.body, 'Düzenlendi');
  });

  testWidgets('saveFailureShowsRetry', (tester) async {
    repo.saveError = const ApiException(message: 'Ağ yok');
    await open(tester);
    await tester.enterText(byHint('Başlık'), 'T');
    await tester.enterText(byHint('Notunu yaz…'), 'G');
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pump();
    expect(find.text('Kaydedilemedi: Ağ yok'), findsOneWidget);
    repo.saveError = null;
    await tester.tap(find.text('Tekrar dene'));
    await tester.pump();
    await tester.pump();
    expect(repo.calls.length, 2);
    expect(find.textContaining('Kaydedildi'), findsOneWidget);
  });

  testWidgets('layoutNarrowLargeText', (tester) async {
    await open(
      tester,
      existing: _existing(subject: 'Türk Dili ve Edebiyatı'),
      size: const Size(320, 640),
      scale: 2,
      keyboard: 300,
    );
    await tester.enterText(
      byHint('Notunu yaz…'),
      List.generate(30, (i) => 'satır $i').join('\n'),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    final pill = tester.widget<Text>(find.text('Türk Dili ve Edebiyatı'));
    expect(pill.overflow, TextOverflow.ellipsis);
    await tester.tap(find.text('Türk Dili ve Edebiyatı'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pump();
    expect(find.textContaining('Kaydedildi'), findsOneWidget);
    expect(tester.takeException(), isNull);
    // Bekleyen kayıt zamanlayıcısı kalmasın.
    saver.close();
  });

  testWidgets('chipsYieldToBodyWithTopInset', (tester) async {
    await open(
      tester,
      existing: _existing(subject: 'Türk Dili ve Edebiyatı'),
      known: ['Tarih', 'Coğrafya', 'Fizik', 'Biyoloji', 'Felsefe'],
      size: const Size(320, 640),
      scale: 2,
      keyboard: 300,
      topInset: 47,
    );
    await tester.tap(find.text('Türk Dili ve Edebiyatı'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final body = tester.getSize(find.byType(SingleChildScrollView).last);
    expect(body.height, greaterThan(0));
    saver.close();
  });

  testWidgets('systemBackDuringDeleteKeepsHostRoute', (tester) async {
    repo.deleteGate = Completer<void>();
    final deletedIds = <String>[];
    await open(tester, existing: _existing(), onDeleted: deletedIds.add);
    await tester.tap(find.byTooltip('Notu sil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sil'));
    await tester.pump();
    expect(repo.deleted, ['e1']);
    // Silme sürerken sistem geri.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(StudyNoteEditorPage), findsNothing);
    repo.deleteGate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('host'), findsOneWidget);
    expect(deletedIds, ['e1']);
  });

  testWidgets('controlsDisabledWhileDeleting', (tester) async {
    repo.deleteGate = Completer<void>();
    await open(tester, existing: _existing());
    await tester.tap(find.text('Matematik'));
    await tester.pumpAndSettle();
    expect(find.text('Ders yok'), findsOneWidget);
    await tester.tap(find.byTooltip('Notu sil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sil'));
    await tester.pump();
    expect(find.text('Ders yok'), findsNothing); // çipler kapandı
    expect(
      tester
          .widget<IconButton>(
            find.widgetWithIcon(IconButton, Icons.delete_outline_rounded),
          )
          .onPressed,
      isNull,
    );
    expect(
      tester
          .widget<IconButton>(
            find.widgetWithIcon(IconButton, Icons.close_rounded),
          )
          .onPressed,
      isNull,
    );
    repo.deleteGate!.complete();
    await tester.pumpAndSettle();
    expect(result, NoteEditorResult.deleted);
  });
}
