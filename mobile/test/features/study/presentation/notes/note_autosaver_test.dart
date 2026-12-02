import 'dart:async';

import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/notes/note_autosaver.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

class _Call {
  _Call(this.kind, this.id, this.title, this.body, this.subject, this.topic)
    : completer = Completer<StudyNote>();
  final String kind;
  final String? id;
  final String title, body;
  final String? subject, topic;
  final Completer<StudyNote> completer;
}

class _FakeRepo implements StudyRepository {
  final calls = <_Call>[];
  @override
  Future<StudyNote> createNote(
    String studentId, {
    required String title,
    required String body,
    String? subject,
    String? topic,
  }) {
    final c = _Call('create', null, title, body, subject, topic);
    calls.add(c);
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
    final c = _Call('update', noteId, title, body, subject, topic);
    calls.add(c);
    return c.completer.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

StudyNote _note(
  String id,
  String title,
  String body, {
  String? subject,
  String? topic,
}) => StudyNote(
  id: id,
  title: title,
  body: body,
  subject: subject,
  topic: topic,
  updatedOnUtc: DateTime.utc(2026, 11, 26, 12),
);

NoteAutosaver _make(
  _FakeRepo r, {
  StudyNote? existing,
  List<StudyNote>? saved,
}) => NoteAutosaver(
  repository: r,
  studentId: 's1',
  existing: existing,
  onSaved: (n) => saved?.add(n),
);

void main() {
  test('invalidDraftSendsNothing', () {
    fakeAsync((fa) {
      final r = _FakeRepo();
      final a = _make(r);
      a.update(const NoteDraft(title: 'Başlık', body: '  '));
      fa.elapse(const Duration(seconds: 2));
      expect(r.calls, isEmpty);
      expect(a.state.value.status, NoteSaveStatus.invalid);
      expect(a.hasTypedSomething, isTrue);
      a.close();
    });
  });

  test('debounce900', () {
    fakeAsync((fa) {
      final r = _FakeRepo();
      final a = _make(r);
      a.update(const NoteDraft(title: 'A', body: 'B'));
      expect(a.state.value.status, NoteSaveStatus.pending);
      fa.elapse(const Duration(milliseconds: 899));
      expect(r.calls, isEmpty);
      fa.elapse(const Duration(milliseconds: 1));
      expect(r.calls.length, 1);
      expect(a.state.value.status, NoteSaveStatus.saving);
      r.calls[0].completer.complete(_note('n1', 'A', 'B'));
      fa.flushMicrotasks();
      expect(a.state.value.status, NoteSaveStatus.saved);
      a.close();
    });
  });

  test('createsOnlyOnceWhileTyping', () {
    fakeAsync((fa) {
      final r = _FakeRepo();
      final a = _make(r);
      a.update(const NoteDraft(title: 'A', body: 'B'));
      fa.elapse(const Duration(milliseconds: 900));
      a.update(const NoteDraft(title: 'A2', body: 'B'));
      a.update(const NoteDraft(title: 'A3', body: 'B'));
      fa.elapse(const Duration(seconds: 2));
      expect(r.calls.length, 1);
      r.calls[0].completer.complete(_note('n1', 'A', 'B'));
      fa.flushMicrotasks();
      expect(r.calls.length, 2);
      expect(r.calls[1].kind, 'update');
      expect(r.calls[1].id, 'n1');
      expect(r.calls[1].title, 'A3');
      r.calls[1].completer.complete(_note('n1', 'A3', 'B'));
      fa.flushMicrotasks();
      expect(r.calls.length, 2);
      expect(a.noteId, 'n1');
      a.close();
    });
  });

  test('untouchedFlushSendsNothing', () {
    fakeAsync((fa) {
      final r = _FakeRepo();
      final a = _make(r, existing: _note('n1', 'A', 'B'));
      a.update(const NoteDraft(title: 'A', body: 'B'));
      a.update(const NoteDraft(title: ' A ', body: 'B\n'));
      a.flush();
      fa.flushMicrotasks();
      expect(r.calls, isEmpty);
      a.close();
    });
  });

  test('failureThenRetry', () {
    fakeAsync((fa) {
      final r = _FakeRepo();
      final a = _make(r);
      a.update(const NoteDraft(title: 'A', body: 'B'));
      fa.elapse(const Duration(milliseconds: 900));
      r.calls[0].completer.completeError(
        const ApiException(message: 'Sunucu hatası'),
      );
      fa.flushMicrotasks();
      expect(a.state.value.status, NoteSaveStatus.failed);
      expect(a.state.value.error, 'Sunucu hatası');
      a.retry();
      fa.flushMicrotasks();
      expect(r.calls.length, 2);
      r.calls[1].completer.complete(_note('n1', 'A', 'B'));
      fa.flushMicrotasks();
      expect(a.state.value.status, NoteSaveStatus.saved);
      a.close();
    });
  });

  test('genericErrorForNonApiException', () {
    fakeAsync((fa) {
      final r = _FakeRepo();
      final a = _make(r);
      a.update(const NoteDraft(title: 'A', body: 'B'));
      fa.elapse(const Duration(milliseconds: 900));
      r.calls[0].completer.completeError(StateError('x'));
      fa.flushMicrotasks();
      expect(a.state.value.error, 'Not kaydedilemedi.');
      a.close();
    });
  });

  test('closeStopsFollowUpSave', () {
    fakeAsync((fa) {
      final r = _FakeRepo();
      final a = _make(r, existing: _note('n1', 'A', 'B'));
      a.update(const NoteDraft(title: 'A1', body: 'B'));
      fa.elapse(const Duration(milliseconds: 900));
      expect(r.calls.length, 1);
      a.update(const NoteDraft(title: 'A2', body: 'B'));
      a.close();
      r.calls[0].completer.complete(_note('n1', 'A1', 'B'));
      fa.flushMicrotasks();
      fa.elapse(const Duration(seconds: 3));
      expect(r.calls.length, 1);
    });
  });

  test('settleWaitsInFlightAndStartsNothing', () {
    fakeAsync((fa) {
      final r = _FakeRepo();
      final a = _make(r, existing: _note('n1', 'A', 'B'));
      a.update(const NoteDraft(title: 'A1', body: 'B'));
      fa.elapse(const Duration(milliseconds: 900));
      a.update(const NoteDraft(title: 'A2', body: 'B'));
      var done = false;
      a.settle().then((_) => done = true);
      fa.flushMicrotasks();
      expect(done, isFalse);
      r.calls[0].completer.complete(_note('n1', 'A1', 'B'));
      fa.flushMicrotasks();
      expect(done, isTrue);
      fa.elapse(const Duration(seconds: 3));
      expect(r.calls.length, 1);
      a.close();
    });
  });

  test('onSavedCalledWithServerNote', () {
    fakeAsync((fa) {
      final r = _FakeRepo();
      final saved = <StudyNote>[];
      final a = _make(r, saved: saved);
      a.update(const NoteDraft(title: 'A', body: 'B'));
      fa.elapse(const Duration(milliseconds: 900));
      final server = _note('n9', 'A', 'B');
      r.calls[0].completer.complete(server);
      fa.flushMicrotasks();
      expect(saved, [server]);
      expect(a.state.value.saved, server);
      a.close();
    });
  });

  test('trimsAndNullsSubjectTopic', () {
    fakeAsync((fa) {
      final r = _FakeRepo();
      final a = _make(r);
      a.update(
        const NoteDraft(
          title: ' A ',
          body: ' B ',
          subject: '  Fizik ',
          topic: '   ',
        ),
      );
      fa.elapse(const Duration(milliseconds: 900));
      expect(r.calls[0].title, 'A');
      expect(r.calls[0].body, 'B');
      expect(r.calls[0].subject, 'Fizik');
      expect(r.calls[0].topic, isNull);
      r.calls[0].completer.complete(_note('n1', 'A', 'B', subject: 'Fizik'));
      fa.flushMicrotasks();
      a.close();
    });
  });

  test('invalidDraftDuringFlightStaysInvalidAfterSave', () {
    fakeAsync((fa) {
      final r = _FakeRepo();
      final saved = <StudyNote>[];
      final a = _make(r, existing: _note('n1', 'A', 'B'), saved: saved);
      a.update(const NoteDraft(title: 'A1', body: 'B'));
      fa.elapse(const Duration(milliseconds: 900));
      expect(r.calls.length, 1);
      a.update(const NoteDraft(title: 'A1', body: ''));
      final server = _note('n1', 'A1', 'B');
      r.calls[0].completer.complete(server);
      fa.flushMicrotasks();
      expect(a.state.value.status, NoteSaveStatus.invalid);
      expect(a.state.value.saved, server);
      expect(saved.length, 1);
      fa.elapse(const Duration(seconds: 2));
      expect(r.calls.length, 1);
      a.close();
    });
  });
}
