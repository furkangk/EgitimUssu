import 'dart:async';

import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:flutter/foundation.dart';

class NoteDraft {
  const NoteDraft({
    required this.title,
    required this.body,
    this.subject,
    this.topic,
  });

  final String title;
  final String body;
  final String? subject;
  final String? topic;
}

enum NoteSaveStatus { idle, invalid, pending, saving, saved, failed }

class NoteSaveState {
  const NoteSaveState(this.status, {this.saved, this.error});

  final NoteSaveStatus status;
  final StudyNote? saved;
  final String? error;
}

typedef _Payload = (String title, String body, String? subject, String? topic);

String? _nullIfBlank(String? s) {
  final t = s?.trim() ?? '';
  return t.isEmpty ? null : t;
}

/// Kendiliğinden not kaydı (§9). Arayüzden bağımsızdır.
class NoteAutosaver {
  NoteAutosaver({
    required StudyRepository repository,
    required String studentId,
    StudyNote? existing,
    required void Function(StudyNote) onSaved,
    Duration delay = const Duration(milliseconds: 900),
    String genericError = 'Not kaydedilemedi.',
  }) : _repository = repository,
       _studentId = studentId,
       _onSaved = onSaved,
       _delay = delay,
       _genericError = genericError,
       _noteId = existing?.id,
       _lastSaved = existing == null
           ? null
           : (
               existing.title.trim(),
               existing.body.trim(),
               _nullIfBlank(existing.subject),
               _nullIfBlank(existing.topic),
             );

  final StudyRepository _repository;
  final String _studentId;
  final void Function(StudyNote) _onSaved;
  final Duration _delay;
  final String _genericError;

  final ValueNotifier<NoteSaveState> _state = ValueNotifier(
    const NoteSaveState(NoteSaveStatus.idle),
  );
  Timer? _timer;
  Future<void>? _inFlight;
  bool _again = false;
  bool _closed = false;
  bool _typed = false;
  String? _noteId;
  NoteDraft? _draft;
  _Payload? _lastSaved;

  ValueListenable<NoteSaveState> get state => _state;
  String? get noteId => _noteId;
  bool get hasTypedSomething => _typed;

  /// Son verilen taslak (salt okunur); hiç `update` gelmediyse `null`.
  NoteDraft? get draft => _draft;

  _Payload? get _payload {
    final d = _draft;
    if (d == null) return null;
    final title = d.title.trim();
    final body = d.body.trim();
    if (title.isEmpty || body.isEmpty) return null;
    return (title, body, _nullIfBlank(d.subject), _nullIfBlank(d.topic));
  }

  void update(NoteDraft draft) {
    if (_closed) return;
    _draft = draft;
    if (draft.title.trim().isNotEmpty || draft.body.trim().isNotEmpty) {
      _typed = true;
    }
    final payload = _payload;
    if (payload == null) {
      _timer?.cancel();
      _timer = null;
      _again = false;
      _state.value = const NoteSaveState(NoteSaveStatus.invalid);
      return;
    }
    if (_inFlight != null) {
      _again = true;
      return;
    }
    if (payload == _lastSaved) {
      _timer?.cancel();
      _timer = null;
      final prev = _state.value;
      _state.value = prev.saved != null
          ? NoteSaveState(NoteSaveStatus.saved, saved: prev.saved)
          : const NoteSaveState(NoteSaveStatus.idle);
      return;
    }
    _state.value = NoteSaveState(
      NoteSaveStatus.pending,
      saved: _state.value.saved,
    );
    _timer?.cancel();
    _timer = Timer(_delay, () {
      _timer = null;
      _start();
    });
  }

  Future<void> flush() async {
    _timer?.cancel();
    _timer = null;
    if (_closed) return;
    if (_inFlight != null) {
      _again = true;
    } else {
      _start();
    }
    await _inFlight;
  }

  Future<void> retry() => flush();

  Future<void> settle() async {
    _timer?.cancel();
    _timer = null;
    _again = false;
    await _inFlight;
  }

  void close() {
    _closed = true;
    _again = false;
    _timer?.cancel();
    _timer = null;
  }

  void _start() {
    if (_closed || _inFlight != null) return;
    final payload = _payload;
    if (payload == null || payload == _lastSaved) return;
    _inFlight = _save(payload);
  }

  Future<void> _save(_Payload p) async {
    final prev = _state.value.saved;
    _state.value = NoteSaveState(NoteSaveStatus.saving, saved: prev);
    var failed = false;
    try {
      final id = _noteId;
      final note = id == null
          ? await _repository.createNote(
              _studentId,
              title: p.$1,
              body: p.$2,
              subject: p.$3,
              topic: p.$4,
            )
          : await _repository.updateNote(
              id,
              title: p.$1,
              body: p.$2,
              subject: p.$3,
              topic: p.$4,
            );
      _noteId = note.id;
      _lastSaved = p;
      if (!_closed) {
        _onSaved(note);
        _state.value = NoteSaveState(
          _payload == null ? NoteSaveStatus.invalid : NoteSaveStatus.saved,
          saved: note,
        );
      }
    } catch (e) {
      failed = true;
      if (!_closed) {
        _state.value = NoteSaveState(
          NoteSaveStatus.failed,
          saved: prev,
          error: e is ApiException ? e.message : _genericError,
        );
      }
    }
    _inFlight = null;
    final again = _again;
    _again = false;
    if (_closed || !again) return;
    if (failed) {
      // Uçuş sırasında gelen değişiklik: zamanlayıcıyla yeniden dene.
      if (_payload != null) {
        _timer?.cancel();
        _timer = Timer(_delay, () {
          _timer = null;
          _start();
        });
      }
      return;
    }
    _start();
    await _inFlight;
  }
}
