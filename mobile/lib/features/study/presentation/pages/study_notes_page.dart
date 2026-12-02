import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/notes/note_autosaver.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/notes/note_list_parts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/notes/notes_logic.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/notes/study_note_editor_page.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/role_scaffold.dart';
import 'package:egitim_ussu_mobile/shared/widgets/state_views.dart';
import 'package:flutter/material.dart';

/// Öğrencinin kendi ders notları — N2 "defter" (2026-11-28).
///
/// Liste: arama + "Yeni not", notlar son düzenlemeye göre Bugün / Bu hafta /
/// Daha önce gruplarında. Not, tam ekran [StudyNoteEditorPage]'de açılır ve
/// yazdıkça kendiliğinden kaydedilir. Her açılışın [NoteAutosaver]'ının sahibi
/// bu sayfadır: not sayfası kapanınca (× ya da sistem geri) bekleyen kaydı
/// burası tamamlar.
class StudyNotesPage extends StatefulWidget {
  const StudyNotesPage({
    super.key,
    required this.studentId,
    this.initialSubject,
    this.openEditor = false,
  });

  final String studentId;

  /// Ders detayından gelişte yeni notun dersi (`?subject=`).
  final String? initialSubject;

  /// `true` ise ilk karede yeni not sayfası açılır (`?new=1`).
  final bool openEditor;

  /// Test dikişi: "şimdi"yi sabitler; varsayılan `DateTime.now`.
  @visibleForTesting
  static DateTime Function()? debugNow;

  @override
  State<StudyNotesPage> createState() => _StudyNotesPageState();
}

class _StudyNotesPageState extends State<StudyNotesPage> {
  final StudyRepository _repo = injector<StudyRepository>();
  final Set<NoteAutosaver> _savers = <NoteAutosaver>{};
  final TextEditingController _query = TextEditingController();

  /// Bu sayfa açıkken kaydedilen / silinen notlar; yükleme yanıtıyla
  /// birleştirilir (yükleme sürerken not sayfası kaydedebilir, §11).
  final Map<String, StudyNote> _saved = <String, StudyNote>{};
  final Set<String> _removed = <String>{};

  /// Not sayfasına bağlı ya da yeniden açılışa devredilmekte olan saver'lar;
  /// kapanış (`_finish`) ve uyarı kapanışı bunlara dokunmaz.
  final Set<NoteAutosaver> _claimed = <NoteAutosaver>{};

  /// Saver başına "Tekrar dene" uyarısı.
  final Map<NoteAutosaver, _RetryBar> _retryBars = <NoteAutosaver, _RetryBar>{};

  /// Bir not sayfası açılırken (ya da açıkken) ikinci açılışı engeller.
  bool _opening = false;

  List<StudyNote> _notes = const <StudyNote>[];
  bool _loading = true;
  Object? _error;
  int _generation = 0;

  DateTime _now() => (StudyNotesPage.debugNow ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    _load();
    if (widget.openEditor) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _open(initialSubject: widget.initialSubject);
      });
    }
  }

  @override
  void dispose() {
    // Uyarılar kök ScaffoldMessenger'da yaşar; liste gidince eylemleri ölü
    // kalmasın. Sırada bekleyen bir uyarı görününce kendini kapatır (stale).
    for (final bar in _retryBars.values) {
      bar.stale = true;
      if (bar.shown && !bar.done) bar.controller.close();
    }
    _retryBars.clear();
    // Bekleyen ya da uçuştaki kayıt (ve onun ardından yazılan metin) yine
    // gönderilir, sonra saver kapanır; `_upsert` bağlı değilken setState
    // yapmaz.
    for (final saver in _savers) {
      saver.flush().whenComplete(saver.close);
    }
    _savers.clear();
    _query.dispose();
    super.dispose();
  }

  /// Tüm notlar bir kerede okunur (§3); not sayfasından dönünce yenilenmez.
  Future<void> _load() async {
    final generation = ++_generation;
    if (!_loading || _error != null) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final loaded = await _repo.listNotes(widget.studentId);
      if (!mounted || generation != _generation) return;
      final byId = <String, StudyNote>{
        for (final n in loaded)
          if (!_removed.contains(n.id)) n.id: n,
      }..addAll(_saved);
      setState(() {
        _notes = sortNotes(byId.values);
        _loading = false;
      });
    } catch (e) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  void _upsert(StudyNote note) {
    if (!mounted || _removed.contains(note.id)) return;
    setState(() {
      _saved[note.id] = note;
      _notes = sortNotes(<StudyNote>[
        for (final n in _notes)
          if (n.id != note.id) n,
        note,
      ]);
    });
  }

  void _remove(String id) {
    _removed.add(id);
    _saved.remove(id);
    if (!mounted) return;
    setState(() {
      _notes = <StudyNote>[
        for (final n in _notes)
          if (n.id != id) n,
      ];
    });
  }

  void _retire(NoteAutosaver saver) {
    saver.close();
    _savers.remove(saver);
  }

  /// Saver'ı kapatır ve varsa "Tekrar dene" uyarısını geçersiz kılar.
  void _release(NoteAutosaver saver) {
    _dropRetryBar(saver);
    _retire(saver);
  }

  /// Bir notun canlı (kapanmamış) saver'ı; aynı not için en çok bir tane olur.
  NoteAutosaver? _liveSaverFor(String id) {
    for (final s in _savers) {
      if (s.noteId == id) return s;
    }
    return null;
  }

  StudyNote? _current(String id) {
    for (final n in _notes) {
      if (n.id == id) return n;
    }
    return null;
  }

  List<String> _knownSubjects() => <String>[
    for (final n in _notes)
      if ((n.subject ?? '').trim().isNotEmpty) n.subject!,
  ];

  /// Notu açar. Çift dokunma tek sayfa açar (`_opening`); aynı notun önceki
  /// saver'ı hâlâ yaşıyorsa önce onun kaydı tamamlanır.
  Future<void> _open({StudyNote? existing, String? initialSubject}) async {
    if (_opening) return;
    _opening = true;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    NoteAutosaver? saver;
    var seed = existing;
    // `_edit` bayrağı not sayfası kapanınca sıfırlar; ona ulaşılamazsa
    // (sayfa kapandı ya da devralma hata verdi) burada sıfırlanır.
    var handedOff = false;
    try {
      if (existing != null) {
        (saver, seed) = await _takeOver(existing);
        if (!mounted) return;
      }
      saver ??= NoteAutosaver(
        repository: _repo,
        studentId: widget.studentId,
        existing: seed,
        genericError: l10n.notes_saveFailed,
        onSaved: existing == null ? _newNoteSaved() : _upsert,
      );
      _savers.add(saver);
      handedOff = true;
    } finally {
      if (!handedOff) _opening = false;
    }
    await _edit(saver, seed, initialSubject, messenger, l10n);
  }

  /// Yeni notun kayıt geri çağrısı: ilk kayıtta etkin arama temizlenir ki
  /// öğrenci dönünce notu Bugün altında görsün.
  void Function(StudyNote) _newNoteSaved() {
    var first = true;
    return (note) {
      if (first && mounted) {
        first = false;
        if (_query.text.isNotEmpty) _query.clear();
      }
      _upsert(note);
    };
  }

  /// Aynı notun canlı saver'ını devralır ya da bırakır.
  ///
  /// Önce bekleyen kayıt tamamlanır (`flush` + `settle`). Kayıt başarısız
  /// kaldıysa saver yeniden kullanılır ve not sayfası kaydedilmemiş taslakla
  /// açılır (saver'ın "son kaydedilen" tabanı sunucu hâli olarak kalır);
  /// değilse saver kapatılır ve güncel liste kaydı açılır.
  Future<(NoteAutosaver?, StudyNote)> _takeOver(StudyNote existing) async {
    final live = _liveSaverFor(existing.id);
    if (live == null) return (null, _current(existing.id) ?? existing);
    // İlk beklemeden önce, eşzamanlı olarak: saver bu açılışa aittir. Uyarısı
    // geçersiz kılınır (zaman aşımı/kaydırma artık onu kapatamaz) ve önceki
    // kapanışın `_finish`'i ona dokunmaz; yoksa beklenen kayıt sürerken
    // kapanan saver `onSaved`'i atlar ve taslak ya da kayıt kaybolur.
    _claimed.add(live);
    _dropRetryBar(live);
    await live.flush();
    await live.settle();
    final latest = _current(existing.id) ?? existing;
    if (live.state.value.status != NoteSaveStatus.failed ||
        !_savers.contains(live)) {
      _claimed.remove(live);
      _release(live);
      return (null, latest);
    }
    // Beklerken önceki kapanış yeni bir uyarı göstermiş olabilir.
    _dropRetryBar(live);
    final d = live.draft;
    if (d == null) return (live, latest);
    return (
      live,
      StudyNote(
        id: latest.id,
        title: d.title,
        body: d.body,
        subject: d.subject,
        topic: d.topic,
        attachmentUrl: latest.attachmentUrl,
        updatedOnUtc: latest.updatedOnUtc,
      ),
    );
  }

  Future<void> _edit(
    NoteAutosaver saver,
    StudyNote? seed,
    String? initialSubject,
    ScaffoldMessengerState messenger,
    AppLocalizations l10n,
  ) async {
    // Silme bir kez işlenir: `onDeleted` (sistem geri silme sürerken de gelir)
    // ve `NoteEditorResult.deleted` aynı silmeyi bildirebilir.
    var deleted = false;
    void handleDeleted(String? id) {
      if (deleted) return;
      deleted = true;
      _release(saver);
      if (id != null) {
        for (final other in _savers.where((s) => s.noteId == id).toList()) {
          _release(other);
        }
        _remove(id);
      }
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text(l10n.notes_deleted)));
      }
    }

    _claimed.add(saver);
    final NoteEditorResult? result;
    try {
      result = await Navigator.of(context).push<NoteEditorResult>(
        MaterialPageRoute<NoteEditorResult>(
          fullscreenDialog: true,
          builder: (_) => StudyNoteEditorPage(
            studentId: widget.studentId,
            autosaver: saver,
            existing: seed,
            initialSubject: initialSubject,
            knownSubjects: _knownSubjects(),
            now: _now,
            onDeleted: handleDeleted,
          ),
        ),
      );
    } finally {
      _claimed.remove(saver);
      _opening = false;
    }
    if (result == NoteEditorResult.deleted) {
      handleDeleted(saver.noteId ?? seed?.id);
    }
    if (deleted || !mounted) return;
    await _finish(saver, messenger, l10n);
  }

  /// Not sayfası kapandıktan sonra bekleyen kaydı tamamlar (§9 "Kapanış").
  Future<void> _finish(
    NoteAutosaver saver,
    ScaffoldMessengerState messenger,
    AppLocalizations l10n,
  ) async {
    await saver.flush();
    // Uçuştaki kayıt kapanıştan sonra başarısız olduysa saver 900 ms'lik bir
    // yeniden deneme kurar; uyarı görünürken kendiliğinden kaydetmesin,
    // yeniden deneme yalnız "Tekrar dene" ile olsun.
    await saver.settle();
    // Sayfa kapandıysa, not bu arada silindiyse ya da saver yeniden açılan
    // not sayfasına devredildiyse burada yapılacak bir şey yok.
    if (!mounted || !_savers.contains(saver) || _claimed.contains(saver)) {
      return;
    }
    if (saver.state.value.status == NoteSaveStatus.failed) {
      _showRetryBar(saver, messenger, l10n);
      return;
    }
    final discarded = saver.noteId == null && saver.hasTypedSomething;
    _retire(saver);
    if (discarded) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.notes_discarded)));
    }
  }

  /// "Son değişiklikler kaydedilemedi." + "Tekrar dene". Uyarı ele alınana
  /// kadar kalır (eylemli SnackBar varsayılanı); taslak bu sürece korunur.
  /// Eylem kaydı yeniden dener (yine başarısızsa yeni uyarı). Öğrenci uyarıyı
  /// kaydırarak kapatırsa kaydedilmemiş değişiklik bırakılır. Not yeniden
  /// açılırsa ya da liste kapanırsa uyarı geçersiz kılınır (`_dropRetryBar`).
  void _showRetryBar(
    NoteAutosaver saver,
    ScaffoldMessengerState messenger,
    AppLocalizations l10n,
  ) {
    _dropRetryBar(saver);
    final bar = _RetryBar();
    _retryBars[saver] = bar;
    bar.controller = messenger.showSnackBar(
      SnackBar(
        content: Text(l10n.notes_unsavedFailed),
        onVisible: () {
          bar.shown = true;
          // Sırada beklerken geçersiz kılındıysa görünür görünmez kapan.
          if (bar.stale && !bar.done) bar.controller.close();
        },
        action: SnackBarAction(
          label: l10n.notes_retry,
          onPressed: () {
            if (bar.stale) return;
            _retryBars.remove(saver);
            _finish(saver, messenger, l10n);
          },
        ),
      ),
    );
    bar.controller.closed.then((reason) {
      bar.done = true;
      if (bar.stale) return;
      if (_retryBars[saver] == bar) _retryBars.remove(saver);
      // Yalnız öğrencinin kendi kapatması (kaydırma ya da erişilebilirlik
      // "kapat") taslağı bırakır. Eylem `_finish`'i yeniden çalıştırır; başka
      // bir kapanışta (gizleme) saver yaşar: yeniden açılış devralır, liste
      // kapanırken son kez gönderilir.
      final byStudent =
          reason == SnackBarClosedReason.swipe ||
          reason == SnackBarClosedReason.dismiss;
      if (byStudent && !_claimed.contains(saver)) _retire(saver);
    });
  }

  void _dropRetryBar(NoteAutosaver saver) {
    final bar = _retryBars.remove(saver);
    if (bar == null) return;
    bar.stale = true;
    // Görünürken o an ScaffoldMessenger'ın ilk uyarısıdır; kapatılabilir.
    if (bar.shown && !bar.done) bar.controller.close();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final Widget body;
    if (_loading) {
      body = LoadingStateView(message: l10n.p19list_loading);
    } else if (_error != null) {
      final e = _error;
      body = Padding(
        padding: const EdgeInsets.all(16),
        child: Align(
          alignment: Alignment.topCenter,
          child: ErrorStateView(
            message: e is ApiException ? e.message : l10n.notes_loadFailed,
            retryLabel: l10n.notes_retry,
            onRetry: _load,
          ),
        ),
      );
    } else {
      body = _list(l10n);
    }
    return RoleScaffold(semanticTitle: l10n.p19list_myNotes, body: body);
  }

  Widget _list(AppLocalizations l10n) {
    final now = _now();
    final query = _query.text.trim();
    final hasNotes = _notes.isNotEmpty;
    final shown = query.isEmpty
        ? _notes
        : _notes.where((n) => noteMatches(n, query)).toList();
    final groups = <NoteGroup, List<StudyNote>>{
      for (final g in NoteGroup.values) g: <StudyNote>[],
    };
    for (final n in shown) {
      groups[noteGroupOf(n.updatedOnUtc.toLocal(), now)]!.add(n);
    }
    String label(NoteGroup g) => switch (g) {
      NoteGroup.today => l10n.notes_groupToday,
      NoteGroup.thisWeek => l10n.notes_groupThisWeek,
      NoteGroup.earlier => l10n.notes_groupEarlier,
    };

    final newButton = NewNoteButton(
      key: const ValueKey<String>('notes-new'),
      onPressed: _open,
    );
    final sections = <Widget>[
      if (hasNotes)
        LayoutBuilder(
          builder: (context, constraints) => Row(
            children: <Widget>[
              Expanded(
                child: NoteSearchField(
                  controller: _query,
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 8),
              // Büyük yazıda düğme aramayı ezmesin; metni `…` ile kısalır.
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: constraints.maxWidth * 0.65,
                ),
                child: newButton,
              ),
            ],
          ),
        )
      else
        SizedBox(width: double.infinity, child: newButton),
      if (!hasNotes) const NoteEmptyBox(),
      if (hasNotes && shown.isEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Semantics(
            liveRegion: true,
            child: Text(
              l10n.notes_noMatch(query),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                height: 20 / 14,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ),
      for (final g in NoteGroup.values)
        if (groups[g]!.isNotEmpty)
          NoteGroupSection(
            key: ValueKey<String>('note-group-${g.name}'),
            label: label(g),
            notes: groups[g]!,
            now: now,
            onOpen: (note) => _open(existing: note),
          ),
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: <Widget>[
        for (var i = 0; i < sections.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(height: 12),
          sections[i],
        ],
      ],
    );
  }
}

/// Bir saver'ın "Tekrar dene" uyarısının durumu.
class _RetryBar {
  late final ScaffoldFeatureController<SnackBar, SnackBarClosedReason>
  controller;

  /// Uyarı ekranda göründü (`onVisible`).
  bool shown = false;

  /// Uyarı kapandı (`closed`).
  bool done = false;

  /// Saver devredildi ya da bırakıldı; uyarının eylemi ve kapanışı yok sayılır.
  bool stale = false;
}
