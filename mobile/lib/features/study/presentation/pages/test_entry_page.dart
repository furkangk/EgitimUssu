import 'dart:math' as math;

import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/students/domain/student_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/domain/exam_catalog.dart';
import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/test_entry/entry_parts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/test_entry/entry_summary_view.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/test_entry/exam_picker.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/test_entry/sections_card.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/test_entry/test_entry_logic.dart';
import 'package:egitim_ussu_mobile/shared/widgets/app_primary_button.dart';
import 'package:egitim_ussu_mobile/shared/widgets/role_scaffold.dart';
import 'package:egitim_ussu_mobile/shared/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

const String kTestTypeTopic = 'Topic';
const String _kTestTypeBranch = 'Branch';

/// Deneme gir (T1): tür segmenti, katalogdan ders/konu, −/+ sayaçlar, canlı
/// net; Genel denemede aranabilir sınav listesi + Diğer; kayıttan sonra özet.
class TestEntryPage extends StatefulWidget {
  const TestEntryPage({
    super.key,
    required this.studentId,
    this.initialSubject,
    this.initialType,
  });

  final String studentId;
  final String? initialSubject;
  final String? initialType;

  @override
  State<TestEntryPage> createState() => _TestEntryPageState();
}

class _TestEntryPageState extends State<TestEntryPage> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _duration = TextEditingController();

  bool _loading = true;
  String? _loadError;
  int _loadGeneration = 0;
  String _targetExam = 'None';
  List<SubjectCatalog> _catalog = const <SubjectCatalog>[];

  late EntryKind _kind = entryKindFromType(widget.initialType);
  String? _subject;

  /// `initialSubject` katalogda yoksa listenin başındaki seçili çip.
  String? _extraSubject;
  String? _topic;
  String _q = '', _d = '', _y = '';
  DateTime _day = _today();

  String _examCode = kOtherExamCode;
  final Map<String, List<EntrySection>> _examSections =
      <String, List<EntrySection>>{};
  List<EntrySection> _otherSections = const <EntrySection>[];
  int? _otherDivisor = 4;

  bool _pickerOpen = false;
  bool _otherAdding = false;
  bool _otherNaming = false;
  bool _subjectNaming = false;
  bool _topicNaming = false;
  bool _catalogBusy = false;

  bool _saving = false;
  String? _saveError;
  EntrySummaryData? _summary;

  static DateTime _today() {
    final DateTime now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _duration.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------- yükleme

  Future<void> _load() async {
    final int generation = ++_loadGeneration;
    setState(() {
      _loading = true;
      _loadError = null;
    });
    final Future<String> target = _loadTargetExam();
    try {
      final List<SubjectCatalog> subjects = await injector<StudyRepository>()
          .listSubjects(widget.studentId);
      final String exam = await target;
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _applyLoaded(subjects, exam);
        _loading = false;
      });
    } catch (error) {
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _loadError = error is ApiException
            ? error.message
            : 'Ders listesi yüklenemedi.';
        _loading = false;
      });
    }
  }

  /// Profil okunamazsa (oturum yok, hata, profil yok) hedef `None` sayılır.
  Future<String> _loadTargetExam() async {
    try {
      final String? userId = context.read<AuthCubit>().state.session?.userId;
      if (userId == null) return 'None';
      final StudentProfile? profile = await injector<StudentRepository>()
          .getByUser(userId);
      return profile?.targetExam ?? 'None';
    } catch (_) {
      return 'None';
    }
  }

  void _applyLoaded(List<SubjectCatalog> subjects, String targetExam) {
    _catalog = subjects.where((SubjectCatalog s) => s.isActive).toList();
    _targetExam = targetExam;
    _examCode = defaultExamCodeFor(targetExam);
    _otherDivisor = divisorForTargetExam(targetExam);
    final String initial = widget.initialSubject?.trim() ?? '';
    if (initial.isEmpty) return;
    final SubjectCatalog? match = _catalogSubjectNamed(initial);
    if (match != null) {
      _subject = match.name;
    } else {
      _extraSubject = initial;
      _subject = initial;
    }
  }

  SubjectCatalog? _catalogSubjectNamed(String? name) {
    if (name == null) return null;
    final String key = foldTr(name.trim());
    for (final SubjectCatalog s in _catalog) {
      if (foldTr(s.name) == key) return s;
    }
    return null;
  }

  // ---------------------------------------------------------------- durum

  void _update(VoidCallback change) => setState(() {
    change();
    _saveError = null;
  });

  int? get _singleDivisor => divisorForTargetExam(_targetExam);
  bool get _isOther => _examCode == kOtherExamCode;
  int? get _generalDivisor =>
      _isOther ? _otherDivisor : examByCode(_examCode)?.divisor;

  List<EntrySection> _sectionsOf(String code) {
    if (code == kOtherExamCode) return _otherSections;
    return _examSections[code] ??
        <EntrySection>[
          for (final ExamSection s
              in examByCode(code)?.sections ?? const <ExamSection>[])
            EntrySection(name: s.name, q: '${s.questions}'),
        ];
  }

  void _setSection(int index, EntrySection value) => _update(() {
    final List<EntrySection> list = <EntrySection>[..._sectionsOf(_examCode)];
    list[index] = value;
    if (_isOther) {
      _otherSections = list;
    } else {
      _examSections[_examCode] = list;
    }
  });

  EntryStatus _status(DateTime now) => _kind == EntryKind.general
      ? generalStatus(
          sections: _sectionsOf(_examCode),
          divisor: _generalDivisor,
          date: _day,
          today: now,
        )
      : singleStatus(
          subject: _subject,
          calc: calcNet(_q, _d, _y, _singleDivisor),
          date: _day,
          today: now,
        );

  // ---------------------------------------------------------------- katalog

  void _pickSubject(String name) => _update(() {
    if (_subject != name) _topic = null;
    _subject = name;
    _subjectNaming = false;
    _topicNaming = false;
  });

  Future<void> _createSubject(String raw) async {
    final String name = raw.trim();
    if (name.isEmpty || _catalogBusy) return;
    final SubjectCatalog? existing = _catalogSubjectNamed(name);
    if (existing != null) return _pickSubject(existing.name);
    setState(() => _catalogBusy = true);
    try {
      final SubjectCatalog created = await injector<StudyRepository>()
          .createSubject(widget.studentId, name: name);
      if (!mounted) return;
      _update(() {
        _catalog = <SubjectCatalog>[..._catalog, created];
        if (_extraSubject != null &&
            foldTr(_extraSubject!) == foldTr(created.name)) {
          _extraSubject = null;
        }
        _subject = created.name;
        _topic = null;
        _subjectNaming = false;
      });
    } on ApiException catch (e) {
      _snack(e.message);
    } finally {
      if (mounted) setState(() => _catalogBusy = false);
    }
  }

  Future<void> _createTopic(String raw) async {
    final SubjectCatalog? subject = _catalogSubjectNamed(_subject);
    final String name = raw.trim();
    if (subject == null || name.isEmpty || _catalogBusy) return;
    for (final TopicCatalog t in subject.topics) {
      if (t.isActive && foldTr(t.name) == foldTr(name)) {
        return _update(() {
          _topic = t.name;
          _topicNaming = false;
        });
      }
    }
    setState(() => _catalogBusy = true);
    try {
      final TopicCatalog created = await injector<StudyRepository>().addTopic(
        subject.id,
        name: name,
      );
      if (!mounted) return;
      _update(() {
        _catalog = <SubjectCatalog>[
          for (final SubjectCatalog s in _catalog)
            s.id == subject.id
                ? SubjectCatalog(
                    id: s.id,
                    studentId: s.studentId,
                    name: s.name,
                    colorHex: s.colorHex,
                    isActive: s.isActive,
                    topics: <TopicCatalog>[...s.topics, created],
                  )
                : s,
        ];
        _topic = created.name;
        _topicNaming = false;
      });
    } on ApiException catch (e) {
      _snack(e.message);
    } finally {
      if (mounted) setState(() => _catalogBusy = false);
    }
  }

  // ---------------------------------------------------------------- Diğer

  bool _otherHas(String name) {
    final String key = foldTr(name.trim());
    return _otherSections.any((EntrySection s) => foldTr(s.name) == key);
  }

  void _addOther(String raw) {
    final String name = raw.trim();
    if (name.isEmpty || _otherHas(name)) return;
    _update(() {
      _otherSections = <EntrySection>[
        ..._otherSections,
        EntrySection(name: name),
      ];
      _otherAdding = true;
      _otherNaming = false;
    });
  }

  // ---------------------------------------------------------------- kayıt

  Future<void> _save() async {
    if (_saving) return;
    final DateTime now = DateTime.now();
    if (!_status(now).ok) return;
    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      final EntrySummaryData summary = _kind == EntryKind.general
          ? await _saveGeneral(now)
          : await _saveSingle(now);
      if (!mounted) return;
      setState(() {
        _summary = summary;
        _pickerOpen = false;
        _otherAdding = false;
        _otherNaming = false;
        _subjectNaming = false;
        _topicNaming = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _saveError = e.message);
      _snack(e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<EntrySummaryData> _saveSingle(DateTime now) async {
    final bool isTopic = _kind == EntryKind.topic;
    final String subject = _subject!;
    final String? topic = isTopic ? _topic : null;
    final String name = _name.text.trim();
    final String? testName = !isTopic && name.isNotEmpty ? name : null;
    final int minutes = parseCount(_duration.text);
    final NetCalc calc = calcNet(_q, _d, _y, _singleDivisor);
    final String type = isTopic ? kTestTypeTopic : _kTestTypeBranch;
    final StudyRepository repo = injector<StudyRepository>();
    final TestResult result = await repo.recordTest(
      widget.studentId,
      subject: subject,
      topic: topic,
      testType: type,
      testName: testName,
      totalQuestions: calc.q,
      correct: calc.d,
      wrong: calc.y,
      blank: calc.b,
      penaltyDivisor: _singleDivisor ?? kNoPenaltyDivisor,
      durationMinutes: minutes > 0 ? minutes : null,
      takenOnUtc: takenOnUtcFor(_day, now),
    );
    double? previous;
    try {
      final List<TestResult> recent = await repo.listRecentTests(
        widget.studentId,
        subject: subject,
        topic: topic,
      );
      for (final TestResult t in recent) {
        if (t.id == result.id || t.testType != type) continue;
        if (foldTr(t.subject) != foldTr(subject)) continue;
        if (isTopic && foldTr(t.topic ?? '') != foldTr(topic ?? '')) continue;
        previous = t.net;
        break;
      }
    } catch (_) {
      previous = null;
    }
    return EntrySummaryData(
      title: isTopic ? 'Test kaydedildi' : 'Deneme kaydedildi',
      subtitle: <String?>[
        subject,
        isTopic ? topic : testName,
        isTopic ? 'Konu testi' : 'Branş denemesi',
      ].whereType<String>().where((String s) => s.isNotEmpty).join(' · '),
      net: result.net,
      comparison: comparisonOf(result.net, previous),
      rows: <(String, String)>[
        ('Doğru', '${calc.d}'),
        ('Yanlış', '${calc.y}'),
        ('Boş', '${calc.b}'),
        ('Tarih', trDayLabel(_day, now)),
        ('Süre', minutes > 0 ? '$minutes dk' : '—'),
      ],
    );
  }

  Future<EntrySummaryData> _saveGeneral(DateTime now) async {
    final String code = _examCode;
    final bool other = code == kOtherExamCode;
    final List<EntrySection> sections = _sectionsOf(code);
    final int? divisor = _generalDivisor;
    final String name = _name.text.trim();
    final List<NetCalc> calcs = <NetCalc>[
      for (final EntrySection s in sections) calcNet(s.q, s.d, s.y, divisor),
    ];
    final StudyRepository repo = injector<StudyRepository>();
    final MockExamResult result = await repo.createMockExam(
      widget.studentId,
      examType: code,
      takenOnUtc: takenOnUtcFor(_day, now),
      sections: <MockExamSectionInput>[
        for (final (int i, EntrySection s) in sections.indexed)
          MockExamSectionInput(
            subject: s.name,
            testName: name.isEmpty ? null : name,
            totalQuestions: calcs[i].q,
            correct: calcs[i].d,
            wrong: calcs[i].y,
            blank: calcs[i].b,
            penaltyDivisor: divisor ?? kNoPenaltyDivisor,
          ),
      ],
    );
    double? previous;
    if (!other) {
      try {
        final List<MockExamSummary> exams = await repo.listMockExams(
          widget.studentId,
          examType: code,
        );
        for (final MockExamSummary e in exams) {
          if (e.id == result.id) continue;
          previous = e.totalNet;
          break;
        }
      } catch (_) {
        previous = null;
      }
    }
    return EntrySummaryData(
      title: 'Deneme kaydedildi',
      subtitle: other
          ? '${name.isEmpty ? 'Diğer sınav' : name} · Genel deneme'
          : <String>[
              examByCode(code)!.label,
              if (name.isNotEmpty) name,
              'Genel deneme',
            ].join(' · '),
      net: result.totalNet,
      comparison: comparisonOf(result.totalNet, previous),
      rows: <(String, String)>[
        for (final (int i, EntrySection s) in sections.indexed)
          (s.name, '${formatNet(calcs[i].net)} net'),
        ('Tarih', trDayLabel(_day, now)),
      ],
    );
  }

  /// Yeni sonuç: tür, ders, sınav, Diğer bölüm adları/soru sayıları ve ceza
  /// korunur; doğru/yanlış, konu, ad, süre boşalır, gün bugüne döner.
  void _again() => setState(() {
    _summary = null;
    _saveError = null;
    _q = '';
    _d = '';
    _y = '';
    _topic = null;
    _name.clear();
    _duration.clear();
    _day = _today();
    _examSections.updateAll(
      (String _, List<EntrySection> list) => <EntrySection>[
        for (final EntrySection s in list) EntrySection(name: s.name, q: s.q),
      ],
    );
    _otherSections = <EntrySection>[
      for (final EntrySection s in _otherSections)
        EntrySection(name: s.name, q: s.q),
    ];
  });

  Future<void> _pickDay() async {
    final DateTime today = _today();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _day.isAfter(today) ? today : _day,
      firstDate: DateTime(2000),
      lastDate: today,
    );
    if (picked != null && mounted) {
      _update(() => _day = DateTime(picked.year, picked.month, picked.day));
    }
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.error),
    );
  }

  // ---------------------------------------------------------------- görünüm

  @override
  Widget build(BuildContext context) {
    final EntrySummaryData? summary = _summary;
    final String? loadError = _loadError;
    return RoleScaffold(
      semanticTitle: 'Deneme Gir',
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : loadError != null
          ? ListView(
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                ErrorStateView(message: loadError, onRetry: _load),
              ],
            )
          : summary != null
          ? EntrySummaryView(
              data: summary,
              onAgain: _again,
              onDone: () => Navigator.of(context).maybePop(true),
            )
          : _form(),
    );
  }

  Widget _form() {
    final DateTime now = DateTime.now();
    final EntryStatus status = _status(now);
    final String? error = _saveError;
    final bool red = error != null || status.isError;
    final double bottom = MediaQuery.paddingOf(context).bottom;
    return Column(
      children: <Widget>[
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                EntrySegment<EntryKind>(
                  options: const <EntrySegmentOption<EntryKind>>[
                    EntrySegmentOption<EntryKind>(
                      EntryKind.topic,
                      'Konu testi',
                      key: ValueKey<String>('kind-topic'),
                    ),
                    EntrySegmentOption<EntryKind>(
                      EntryKind.branch,
                      'Branş denemesi',
                      key: ValueKey<String>('kind-branch'),
                    ),
                    EntrySegmentOption<EntryKind>(
                      EntryKind.general,
                      'Genel deneme',
                      key: ValueKey<String>('kind-general'),
                    ),
                  ],
                  selected: _kind,
                  onChanged: (EntryKind k) => _update(() {
                    _kind = k;
                    _subjectNaming = false;
                    _topicNaming = false;
                  }),
                ),
                const SizedBox(height: 12),
                if (_kind == EntryKind.general)
                  ..._generalCards()
                else
                  ..._singleCards(),
                const SizedBox(height: 12),
                _detailsCard(now),
              ],
            ),
          ),
        ),
        Container(
          padding: EdgeInsets.fromLTRB(16, 10, 16, math.max(24, bottom + 8)),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(top: BorderSide(color: AppColors.navBorder)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Semantics(
                liveRegion: true,
                child: Text(
                  error ?? status.message,
                  key: const ValueKey<String>('entry-status'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    height: 18 / 13,
                    fontWeight: red ? FontWeight.w600 : FontWeight.w500,
                    color: red ? AppColors.error : AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              AppPrimaryButton(
                label: 'Kaydet',
                isLoading: _saving,
                onPressed: status.ok ? _save : null,
              ),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _singleCards() {
    final SubjectCatalog? catalogSubject = _catalogSubjectNamed(_subject);
    final List<TopicCatalog> topics =
        (catalogSubject?.topics ?? const <TopicCatalog>[])
            .where((TopicCatalog t) => t.isActive)
            .toList()
          ..sort(
            (TopicCatalog a, TopicCatalog b) =>
                a.orderIndex.compareTo(b.orderIndex),
          );
    final NetCalc calc = calcNet(_q, _d, _y, _singleDivisor);
    final String? extra = _extraSubject;
    return <Widget>[
      EntryCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const EntryLabel('Ders'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final String name in <String>[
                  ?extra,
                  for (final SubjectCatalog s in _catalog) s.name,
                ])
                  EntryChip(
                    label: name,
                    selected: name == _subject,
                    onTap: () => _pickSubject(name),
                  ),
                if (!_subjectNaming)
                  EntryChip(
                    label: 'Yeni ders',
                    style: EntryChipStyle.dashed,
                    onTap: () => _update(() => _subjectNaming = true),
                  ),
              ],
            ),
            if (_subjectNaming) ...<Widget>[
              const SizedBox(height: 8),
              InlineNameField(
                fieldKey: const ValueKey<String>('new-subject-field'),
                hintText: 'Ders adı',
                semanticLabel: 'Yeni dersin adı',
                busy: _catalogBusy,
                onAdd: _createSubject,
              ),
            ],
            if (_kind == EntryKind.topic && catalogSubject != null) ...<Widget>[
              const SizedBox(height: 16),
              const EntryLabel('Konu', suffix: 'isteğe bağlı'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  for (final TopicCatalog t in topics)
                    EntryChip(
                      label: t.name,
                      selected: t.name == _topic,
                      onTap: () => _update(
                        () => _topic = _topic == t.name ? null : t.name,
                      ),
                    ),
                  if (!_topicNaming)
                    EntryChip(
                      label: 'Yeni konu',
                      style: EntryChipStyle.dashed,
                      onTap: () => _update(() => _topicNaming = true),
                    ),
                ],
              ),
              if (_topicNaming) ...<Widget>[
                const SizedBox(height: 8),
                InlineNameField(
                  fieldKey: const ValueKey<String>('new-topic-field'),
                  hintText: 'Konu adı',
                  semanticLabel: 'Yeni konunun adı',
                  busy: _catalogBusy,
                  onAdd: _createTopic,
                ),
              ],
            ],
            if (_kind == EntryKind.branch) ...<Widget>[
              const SizedBox(height: 16),
              const EntryLabel('Deneme adı', suffix: 'isteğe bağlı'),
              const SizedBox(height: 8),
              EntryTextField(
                key: const ValueKey<String>('entry-name'),
                controller: _name,
                hintText: 'Örn. Matematik Branş 4',
                maxLength: 200,
              ),
            ],
          ],
        ),
      ),
      const SizedBox(height: 12),
      EntryCard(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            CountStepperRow(
              id: 'q',
              label: 'Soru sayısı',
              dotColor: Colors.transparent,
              value: _q,
              divider: false,
              onChanged: (String v) => _update(() => _q = v),
            ),
            CountStepperRow(
              id: 'd',
              label: 'Doğru',
              dotColor: AppColors.successText,
              value: _d,
              error: calc.over,
              onChanged: (String v) => _update(() => _d = v),
            ),
            CountStepperRow(
              id: 'y',
              label: 'Yanlış',
              dotColor: kEntryWrongColor,
              value: _y,
              error: calc.over,
              onChanged: (String v) => _update(() => _y = v),
            ),
            _blankRow(calc),
            Container(
              margin: const EdgeInsets.only(top: 4),
              padding: const EdgeInsets.only(top: 14),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppColors.divider)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _ResultBar(calc: calc),
                  const SizedBox(height: 12),
                  NetTotalRow(
                    title: 'Net',
                    subtitle: ruleText(_singleDivisor),
                    net: formatNet(calc.net),
                    netKey: const ValueKey<String>('entry-net'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ];
  }

  Widget _blankRow(NetCalc calc) {
    return Container(
      constraints: const BoxConstraints(minHeight: 60),
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.divider)),
      ),
      child: Row(
        children: <Widget>[
          const ExcludeSemantics(
            child: CircleAvatar(radius: 5, backgroundColor: kEntryBlankColor),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Boş',
                  style: TextStyle(
                    fontSize: 15,
                    height: 20 / 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                SizedBox(height: 1),
                Text(
                  'Kendiliğinden hesaplanır',
                  style: TextStyle(
                    fontSize: 12,
                    height: 16 / 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 160,
            child: Text(
              calc.over ? '—' : '${calc.b}',
              key: const ValueKey<String>('count-b'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.textBody,
                fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _generalCards() {
    final List<EntrySection> sections = _sectionsOf(_examCode);
    final ExamDef? exam = examByCode(_examCode);
    final int totalQ = sections.fold<int>(
      0,
      (int a, EntrySection s) => a + parseCount(s.q),
    );
    final String subtitle = _isOther
        ? (sections.isEmpty
              ? 'Dersleri ve soru sayılarını sen belirle'
              : '${sections.length} ders · $totalQ soru')
        : '${sections.length} bölüm · $totalQ soru';
    final List<String> addChips = <String>[
      for (final SubjectCatalog s in _catalog)
        if (!_otherHas(s.name)) s.name,
    ];
    final bool showAdd = _isOther && (_otherAdding || sections.isEmpty);
    return <Widget>[
      EntryCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const EntryLabel('Sınav'),
            const SizedBox(height: 8),
            ExamPicker(
              selectedCode: _examCode,
              label: exam?.label ?? 'Diğer',
              subtitle: subtitle,
              open: _pickerOpen,
              onToggle: () => _update(() => _pickerOpen = !_pickerOpen),
              onSelect: (String code) => _update(() {
                _examCode = code;
                _pickerOpen = false;
                _otherAdding = false;
                _otherNaming = false;
              }),
            ),
            if (_isOther) ...<Widget>[
              const SizedBox(height: 16),
              const EntryLabel('Kaç yanlış 1 doğruyu götürür?'),
              const SizedBox(height: 8),
              EntrySegment<int?>(
                options: const <EntrySegmentOption<int?>>[
                  EntrySegmentOption<int?>(null, 'Götürmez'),
                  EntrySegmentOption<int?>(3, '3 yanlış'),
                  EntrySegmentOption<int?>(4, '4 yanlış'),
                ],
                selected: _otherDivisor,
                onChanged: (int? v) => _update(() => _otherDivisor = v),
              ),
            ],
            const SizedBox(height: 16),
            const EntryLabel('Deneme adı', suffix: 'isteğe bağlı'),
            const SizedBox(height: 8),
            EntryTextField(
              key: const ValueKey<String>('entry-name'),
              controller: _name,
              hintText: _isOther
                  ? 'Örn. Okul denemesi 2'
                  : 'Örn. ${exam?.short ?? ''} Deneme 5',
              maxLength: 200,
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      SectionsCard(
        keyPrefix: _examCode,
        sections: sections,
        divisor: _generalDivisor,
        removable: _isOther,
        onChanged: _setSection,
        onRemove: (int i) => _update(() {
          _otherSections = <EntrySection>[..._otherSections]..removeAt(i);
        }),
        footer: !_isOther
            ? null
            : showAdd
            ? OtherAddArea(
                hasSections: sections.isNotEmpty,
                chips: addChips,
                naming: _otherNaming,
                onPick: _addOther,
                onOpenNaming: () => _update(() {
                  _otherNaming = true;
                  _otherAdding = true;
                }),
                onAddNew: _addOther,
                canAddNew: (String n) => !_otherHas(n),
                onDone: () => _update(() {
                  _otherAdding = false;
                  _otherNaming = false;
                }),
              )
            : AddSectionButton(onTap: () => _update(() => _otherAdding = true)),
      ),
    ];
  }

  Widget _detailsCard(DateTime now) {
    final bool future = _day.isAfter(DateTime(now.year, now.month, now.day));
    String two(int n) => n.toString().padLeft(2, '0');
    final String dayText = '${two(_day.day)}.${two(_day.month)}.${_day.year}';
    final Widget date = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const EntryLabel('Çözdüğün gün'),
        const SizedBox(height: 8),
        Semantics(
          button: true,
          label: 'Çözdüğün gün, ${trDayLabel(_day, now)}',
          onTap: _pickDay,
          excludeSemantics: true,
          child: Material(
            color: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                color: future ? AppColors.error : kEntryControlBorder,
              ),
            ),
            child: InkWell(
              key: const ValueKey<String>('entry-day'),
              borderRadius: BorderRadius.circular(12),
              onTap: _pickDay,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          dayText,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.calendar_today_rounded,
                        size: 18,
                        color: AppColors.textBody,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
    if (_kind == EntryKind.general) return EntryCard(child: date);
    return EntryCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(child: date),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const EntryLabel('Süre (dk)'),
                const SizedBox(height: 8),
                EntryTextField(
                  key: const ValueKey<String>('entry-duration'),
                  controller: _duration,
                  hintText: 'İsteğe bağlı',
                  numeric: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// D/Y/B oranlı yatay çubuk (yeşil · kırmızı · gri).
class _ResultBar extends StatelessWidget {
  const _ResultBar({required this.calc});

  final NetCalc calc;

  @override
  Widget build(BuildContext context) {
    final int den = <int>[
      calc.q,
      calc.d + calc.y,
      1,
    ].reduce((int a, int b) => a > b ? a : b);
    final int blank = calc.over ? 0 : calc.b;
    return Semantics(
      label: 'Doğru ${calc.d}, yanlış ${calc.y}, boş $blank',
      image: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: Container(
          height: 10,
          color: AppColors.tabBackground,
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints c) => Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (final (int n, Color color) in <(int, Color)>[
                  (calc.d, AppColors.successText),
                  (calc.y, kEntryWrongColor),
                  (blank, kEntryBlankColor),
                ])
                  SizedBox(
                    width: c.maxWidth * n / den,
                    child: ColoredBox(color: color),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
