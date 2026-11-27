import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/scheduling/domain/scheduling_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/cubit/study_timer_cubit.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/timer/timer_form_parts.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

/// Kronometre hazırlığında dersin nereden seçildiği (K6 gri segment).
enum PrepSource { program, free, manual }

// l10n-ignore-start
/// Serbest çalışmada (ve ders yazılmadan başlatılan "Elle gir"de) sunucuya
/// giden sabit ders adı — görünen metin değil, kayıtlı veri değeri; dil
/// değişse de aynı kalmalı (eski hazırlık formuyla aynı değer).
const String kFreeStudySubject = 'Serbest çalışma';
// l10n-ignore-end

/// Hedef süre adımlayıcısı: 5'er dk, 5–180, varsayılan 45.
const int _targetStep = 5;
const int _targetMin = 5;
const int _targetMax = 180;
const int _targetDefault = 45;

/// Kronometre sekmesi (K6 hazırlık): "Kaldığın yerden devam et" bandı,
/// Programdan · Serbest · Elle gir segmenti, hedef süre ve "Çalışmayı başlat".
/// Seansı sayfanın sağladığı [StudyTimerCubit] ile başlatır.
class TimerPrepView extends StatefulWidget {
  const TimerPrepView({
    super.key,
    required this.studentId,
    this.initialSubject,
    this.initialTopic,
    this.initialLessonId,
  });

  final String studentId;

  /// "Devam Et" gibi akışlardan gelen ön-doldurulmuş ders/konu; programda
  /// eşleşen ders varsa o kart seçilir, yoksa "Elle gir" doldurulur.
  final String? initialSubject;
  final String? initialTopic;

  /// Ç-06: takvimden başlatıldığında bağlı plan (occurrence entryId).
  final String? initialLessonId;

  @override
  State<TimerPrepView> createState() => _TimerPrepViewState();
}

class _TimerPrepViewState extends State<TimerPrepView> {
  late final TextEditingController _subjectController = TextEditingController(
    text: _initialSubject ?? '',
  );
  late final TextEditingController _topicController = TextEditingController(
    text: _hasInitialSubject ? widget.initialTopic?.trim() ?? '' : '',
  );

  late PrepSource _source = _hasInitialSubject
      ? PrepSource.manual
      : PrepSource.program;

  /// Kullanıcı segmente dokunduysa geç gelen takvim yanıtı seçimi ezmez.
  bool _sourceTouched = false;

  /// Yaklaşan en fazla 3 program dersi (öğretmen dersi + kendi planı).
  List<CalendarOccurrence> _lessons = const <CalendarOccurrence>[];
  bool _lessonsLoaded = false;
  int? _selectedLesson;

  /// Seçili program dersinin işaretli konuları (ekleme sırası korunur).
  final Set<String> _topics = <String>{};

  int _target = _targetDefault;

  /// Öğrencinin ders kataloğu (konu çipleri + subjectId/topicId çözümü).
  List<SubjectCatalog> _catalog = const <SubjectCatalog>[];

  /// En yeniden eskiye benzersiz ders/konu (en fazla 5); ilki "Kaldığın
  /// yerden devam et" bandında gösterilir.
  List<StudySession> _recentSessions = const <StudySession>[];

  String? get _initialSubject {
    final String? s = widget.initialSubject?.trim();
    return s == null || s.isEmpty ? null : s;
  }

  bool get _hasInitialSubject => _initialSubject != null;

  @override
  void initState() {
    super.initState();
    _loadScheduledLessons();
    _loadCatalog();
    _loadRecentSessions();
  }

  @override
  void dispose() {
    _subjectController.dispose();
    _topicController.dispose();
    super.dispose();
  }

  /// Öğrencinin **tamamlanmış** seanslarından benzersiz ders/konu
  /// kombinasyonlarını, en yeniden eskiye doğru türetir. Devam eden
  /// (Running/Paused) ve iptal edilen (Discarded) seanslar bantta önerilmez.
  Future<void> _loadRecentSessions() async {
    try {
      final List<StudySession> sessions = await injector<StudyRepository>()
          .listSessions(widget.studentId);
      final List<StudySession> sorted =
          sessions.where((s) => s.status == 'Completed').toList()
            ..sort((a, b) => b.startedAtUtc.compareTo(a.startedAtUtc));
      final Set<String> seen = <String>{};
      final List<StudySession> recent = <StudySession>[];
      for (final StudySession s in sorted) {
        final String key =
            '${s.subject.trim().toLowerCase()}|${(s.topic ?? '').trim().toLowerCase()}';
        if (!seen.add(key)) continue;
        recent.add(s);
        if (recent.length >= 5) break;
      }
      if (!mounted) return;
      setState(() => _recentSessions = recent);
    } catch (_) {
      // Geçmiş alınamazsa "Kaldığın yerden" bandı sessizce gizli kalır.
    }
  }

  Future<void> _loadCatalog() async {
    try {
      final List<SubjectCatalog> subjects = await injector<StudyRepository>()
          .listSubjects(widget.studentId);
      if (!mounted) return;
      setState(() => _catalog = subjects);
    } catch (_) {
      // Katalog alınamazsa konu çipleri yalnız program konusundan gelir.
    }
  }

  /// Girilen ders/konu adını katalogla eşleştirip id çözer (bulunamazsa null).
  ({String? subjectId, String? topicId}) _resolveCatalogIds(
    String subject,
    String? topic,
  ) {
    for (final SubjectCatalog s in _catalog) {
      if (s.name.trim().toLowerCase() != subject.trim().toLowerCase()) continue;
      String? topicId;
      if (topic != null && topic.trim().isNotEmpty) {
        for (final TopicCatalog t in s.topics) {
          if (t.name.trim().toLowerCase() == topic.trim().toLowerCase()) {
            topicId = t.id;
            break;
          }
        }
      }
      return (subjectId: s.id, topicId: topicId);
    }
    return (subjectId: null, topicId: null);
  }

  /// Takvimdeki (kendi programı + öğretmen dersleri) en yakın 3 ders: henüz
  /// bitmemiş olanlar (dakikalar önce başlamış plan da dahil).
  Future<void> _loadScheduledLessons() async {
    List<CalendarOccurrence> upcoming = const <CalendarOccurrence>[];
    try {
      final DateTime now = DateTime.now().toUtc();
      final List<CalendarOccurrence> occurrences =
          await injector<SchedulingRepository>().getStudentCalendar(
            studentId: widget.studentId,
            startAtUtc: now.subtract(const Duration(days: 1)),
            endAtUtc: now.add(const Duration(days: 14)),
          );
      upcoming =
          occurrences
              .where(
                (o) => o.endAtUtc.isAfter(now) && o.subject.trim().isNotEmpty,
              )
              .toList()
            ..sort((a, b) => a.startAtUtc.compareTo(b.startAtUtc));
      if (upcoming.length > 3) upcoming = upcoming.sublist(0, 3);
    } catch (_) {
      // Program alınamazsa "Elle gir" ve "Serbest" her zaman mümkün.
    }
    if (!mounted) return;
    setState(() {
      _lessons = upcoming;
      _lessonsLoaded = true;
      if (_sourceTouched) {
        if (_lessons.isNotEmpty) _selectedLesson ??= 0;
        return;
      }
      final int match = _matchInitialLesson();
      if (match >= 0) {
        _source = PrepSource.program;
        _selectedLesson = match;
        final String? topic = widget.initialTopic?.trim();
        if (topic != null && topic.isNotEmpty) _topics.add(topic);
        return;
      }
      // Ön-doldurulmuş ders programda yoksa "Elle gir"de kalır (plan bağı orada korunur).
      if (_hasInitialSubject) return;
      if (_lessons.isEmpty) {
        _source = PrepSource.manual;
      } else {
        _selectedLesson = 0;
      }
    });
  }

  /// Takvimden gelen plan: `initialLessonId` verildiyse yalnız o oluşum
  /// (aynı dersin başka bir oluşumuna bağlanmaz); verilmediyse ders adı.
  int _matchInitialLesson() {
    final String? lessonId = widget.initialLessonId?.trim();
    if (lessonId != null && lessonId.isNotEmpty) {
      return _lessons.indexWhere((o) => o.entryId == lessonId);
    }
    final String? subject = _initialSubject?.toLowerCase();
    if (subject == null) return -1;
    return _lessons.indexWhere(
      (o) => o.subject.trim().toLowerCase() == subject,
    );
  }

  /// Seçili dersin konu çipleri: program konusu + katalog konuları (+ işaretli
  /// ama listede olmayanlar), büyük/küçük harf duyarsız tekil.
  List<String> _topicChipsFor(CalendarOccurrence lesson) {
    final List<String> result = <String>[];
    final Set<String> seen = <String>{};
    void add(String? name) {
      final String n = (name ?? '').trim();
      if (n.isNotEmpty && seen.add(n.toLowerCase())) result.add(n);
    }

    add(lesson.topic);
    final String subject = lesson.subject.trim().toLowerCase();
    for (final SubjectCatalog s in _catalog) {
      if (s.name.trim().toLowerCase() != subject) continue;
      final List<TopicCatalog> topics =
          s.topics.where((t) => t.isActive).toList()
            ..sort((a, b) => a.orderIndex.compareTo(b.orderIndex));
      for (final TopicCatalog t in topics) {
        add(t.name);
      }
    }
    _topics.forEach(add);
    return result;
  }

  void _pickSource(PrepSource source) {
    setState(() {
      _sourceTouched = true;
      _source = source;
      if (source == PrepSource.program && _lessons.isNotEmpty) {
        _selectedLesson ??= 0;
      }
    });
  }

  void _pickLesson(int index) {
    if (_selectedLesson == index) return;
    setState(() {
      _sourceTouched = true;
      _selectedLesson = index;
      _topics.clear();
    });
  }

  void _toggleTopic(String topic) {
    setState(() {
      if (!_topics.remove(topic)) _topics.add(topic);
    });
  }

  bool get _canStart => switch (_source) {
    PrepSource.program => _selectedLesson != null && _lessons.isNotEmpty,
    PrepSource.free || PrepSource.manual => true,
  };

  void _start() {
    final StudyTimerCubit cubit = context.read<StudyTimerCubit>();
    switch (_source) {
      case PrepSource.program:
        final int? index = _selectedLesson;
        if (index == null || index >= _lessons.length) return;
        final CalendarOccurrence lesson = _lessons[index];
        final String subject = lesson.subject.trim();
        final List<String> topics = _topics.toList();
        final ids = _resolveCatalogIds(
          subject,
          topics.isEmpty ? null : topics.first,
        );
        cubit.start(
          widget.studentId,
          subject,
          topics.isEmpty ? null : topics.join(', '),
          lessonId: lesson.entryId,
          subjectId: ids.subjectId,
          topicId: ids.topicId,
          targetMinutes: _target,
        );
      case PrepSource.free:
        cubit.start(
          widget.studentId,
          kFreeStudySubject,
          null,
          targetMinutes: _target,
        );
      case PrepSource.manual:
        // Ders yazılmadan başlatılırsa serbest çalışma olarak kaydedilir.
        final String raw = _subjectController.text.trim();
        final bool free = raw.isEmpty;
        final String subject = free ? kFreeStudySubject : raw;
        final String topicText = _topicController.text.trim();
        final String? topic = free || topicText.isEmpty ? null : topicText;
        final ids = free
            ? (subjectId: null, topicId: null)
            : _resolveCatalogIds(subject, topic);
        // Takvimden gelen plan bağı yalnız ders adı değişmediyse korunur.
        final String? lessonId =
            !free && raw.toLowerCase() == _initialSubject?.toLowerCase()
            ? widget.initialLessonId
            : null;
        cubit.start(
          widget.studentId,
          subject,
          topic,
          lessonId: lessonId,
          subjectId: ids.subjectId,
          topicId: ids.topicId,
          targetMinutes: _target,
        );
    }
  }

  void _resume(StudySession last) {
    final String? topic = last.topic?.trim().isEmpty ?? true
        ? null
        : last.topic!.trim();
    final ids = _resolveCatalogIds(last.subject, topic?.split(',').first);
    context.read<StudyTimerCubit>().start(
      widget.studentId,
      last.subject,
      topic,
      subjectId: ids.subjectId,
      topicId: ids.topicId,
      targetMinutes: _target,
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool busy = context.select<StudyTimerCubit, bool>(
      (StudyTimerCubit c) => c.state.isBusy,
    );
    final StudySession? last = _recentSessions.isEmpty
        ? null
        : _recentSessions.first;
    final List<Widget> sections = <Widget>[
      if (last != null)
        _ResumeBand(
          title: l10n.krono_resume,
          subject: _sessionTitle(last),
          onTap: busy ? null : () => _resume(last),
        ),
      _SourceSegment(
        source: _source,
        labels: <PrepSource, String>{
          PrepSource.program: l10n.krono_srcProgram,
          PrepSource.free: l10n.krono_srcFree,
          PrepSource.manual: l10n.krono_srcManual,
        },
        onChanged: _pickSource,
      ),
      ...switch (_source) {
        PrepSource.program => _programSection(l10n),
        PrepSource.free => <Widget>[
          _FreeCard(title: l10n.krono_freeTitle, hint: l10n.krono_freeHint),
        ],
        PrepSource.manual => <Widget>[
          _ManualCard(
            subjectController: _subjectController,
            topicController: _topicController,
            // Yazılan metni geç gelen takvim yanıtı "Programdan"a geçip ezmesin.
            onEdited: () => _sourceTouched = true,
          ),
        ],
      },
      _TargetCard(
        minutes: _target,
        onDecrease: _target > _targetMin
            ? () => setState(
                () => _target = (_target - _targetStep).clamp(
                  _targetMin,
                  _targetMax,
                ),
              )
            : null,
        onIncrease: _target < _targetMax
            ? () => setState(
                () => _target = (_target + _targetStep).clamp(
                  _targetMin,
                  _targetMax,
                ),
              )
            : null,
      ),
      TimerPrimaryButton(
        label: l10n.krono_start,
        icon: Icons.play_arrow_rounded,
        busy: busy,
        onPressed: _canStart ? _start : null,
      ),
    ];
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      itemCount: sections.length,
      separatorBuilder: (_, _) => const SizedBox(height: 20),
      itemBuilder: (_, int i) => sections[i],
    );
  }

  List<Widget> _programSection(AppLocalizations l10n) {
    if (!_lessonsLoaded) return const <Widget>[];
    if (_lessons.isEmpty) {
      return <Widget>[
        Text(
          l10n.krono_noProgram,
          style: const TextStyle(
            fontSize: 13,
            height: 1.4,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
      ];
    }
    final int selected = (_selectedLesson ?? 0).clamp(0, _lessons.length - 1);
    final CalendarOccurrence lesson = _lessons[selected];
    final List<String> chips = _topicChipsFor(lesson);
    return <Widget>[
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (int i = 0; i < _lessons.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(height: 8),
            _LessonCard(
              lesson: _lessons[i],
              selected: i == _selectedLesson,
              onTap: () => _pickLesson(i),
            ),
          ],
        ],
      ),
      if (chips.isNotEmpty)
        _TopicChips(
          title: l10n.krono_topicsOf(lesson.subject.trim()),
          topics: chips,
          selected: _topics,
          onToggle: _toggleTopic,
        ),
    ];
  }

  static String _sessionTitle(StudySession s) {
    final String topic = (s.topic ?? '').trim();
    return topic.isEmpty ? s.subject : '${s.subject} · $topic';
  }
}

class _ResumeBand extends StatelessWidget {
  const _ResumeBand({
    required this.title,
    required this.subject,
    required this.onTap,
  });

  final String title;
  final String subject;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: Material(
        color: AppColors.primaryLight,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.skyBorder),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: <Widget>[
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.history_rounded,
                    size: 20,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 12,
                          height: 16 / 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textBody,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subject,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          height: 20 / 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                const Icon(
                  Icons.play_arrow_rounded,
                  size: 24,
                  color: AppColors.primary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Gri segment (zemin `tabBackground`): Programdan · Serbest · Elle gir.
/// Her hücrenin dokunma alanı şeridin tam yüksekliğidir (48).
class _SourceSegment extends StatelessWidget {
  const _SourceSegment({
    required this.source,
    required this.labels,
    required this.onChanged,
  });

  final PrepSource source;
  final Map<PrepSource, String> labels;
  final ValueChanged<PrepSource> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      decoration: BoxDecoration(
        color: AppColors.tabBackground,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: <Widget>[
          for (final PrepSource s in PrepSource.values)
            Expanded(
              child: Semantics(
                button: true,
                selected: s == source,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(s),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 2,
                      vertical: 4,
                    ),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      constraints: const BoxConstraints(minHeight: 40),
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      decoration: BoxDecoration(
                        color: s == source
                            ? AppColors.surface
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          labels[s]!,
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: s == source
                                ? FontWeight.w800
                                : FontWeight.w600,
                            color: s == source
                                ? AppColors.primary
                                : AppColors.textBody,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Programdaki tek ders: solda saat/gün kutusu, ortada ad + kaynak, sağda
/// radyo göstergesi. Seçiliyken 2px lacivert kenar + dolu onay.
class _LessonCard extends StatelessWidget {
  const _LessonCard({
    required this.lesson,
    required this.selected,
    required this.onTap,
  });

  final CalendarOccurrence lesson;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String locale = Localizations.localeOf(context).toString();
    final DateTime start = lesson.startAtUtc.toLocal();
    final String meta = lesson.source == 'Teacher'
        ? l10n.krono_privateLesson
        : l10n.krono_ownPlan;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: true,
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: selected ? 13 : 14,
              vertical: selected ? 11 : 12,
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 52,
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: BoxDecoration(
                    color: selected
                        ? AppColors.primary
                        : AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          DateFormat('HH:mm', locale).format(start),
                          style: TextStyle(
                            fontSize: 13,
                            height: 16 / 13,
                            fontWeight: FontWeight.w800,
                            color: selected
                                ? AppColors.surface
                                : AppColors.primary,
                            fontFeatures: const <FontFeature>[
                              FontFeature.tabularFigures(),
                            ],
                          ),
                        ),
                        Text(
                          _dayLabel(l10n, locale, start),
                          style: TextStyle(
                            fontSize: 11,
                            height: 14 / 11,
                            fontWeight: FontWeight.w600,
                            color: selected
                                ? AppColors.surface
                                : AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        lesson.subject.trim(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          height: 20 / 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        meta,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          height: 16 / 12,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                _RadioDot(selected: selected),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// "Bugün" / "Yarın" / hafta içi gün adı / "29 Kas".
  static String _dayLabel(AppLocalizations l10n, String locale, DateTime d) {
    final DateTime now = DateTime.now();
    // UTC takvim günleri: yaz saati geçişinde 23 saatlik gün farkı şaşmasın.
    final int diff = DateTime.utc(
      d.year,
      d.month,
      d.day,
    ).difference(DateTime.utc(now.year, now.month, now.day)).inDays;
    if (diff == 0) return l10n.krono_today;
    if (diff == 1) return l10n.krono_tomorrow;
    if (diff > 1 && diff < 7) return DateFormat('EEEE', locale).format(d);
    return DateFormat('d MMM', locale).format(d);
  }
}

class _RadioDot extends StatelessWidget {
  const _RadioDot({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? AppColors.primary : null,
        border: selected
            ? null
            : Border.all(color: AppColors.dashedBorder, width: 2),
      ),
      child: selected
          ? const Icon(Icons.check_rounded, size: 14, color: AppColors.surface)
          : null,
    );
  }
}

/// "{ders} konuları" + çoklu seçimli konu çipleri (seçili: teal kenar,
/// `tealSurface`, `tealText`, onay ikonu).
class _TopicChips extends StatelessWidget {
  const _TopicChips({
    required this.title,
    required this.topics,
    required this.selected,
    required this.onToggle,
  });

  final String title;
  final List<String> topics;
  final Set<String> selected;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          title,
          style: const TextStyle(
            fontSize: 13,
            height: 18 / 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: <Widget>[
            for (final String t in topics)
              _TopicChip(
                label: t,
                selected: selected.contains(t),
                onTap: () => onToggle(t),
              ),
          ],
        ),
      ],
    );
  }
}

class _TopicChip extends StatelessWidget {
  const _TopicChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color fg = selected ? AppColors.tealText : AppColors.textPrimary;
    // Görsel yükseklik 40; dikey 2px boşlukla dokunma alanı 44.
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Container(
            constraints: const BoxConstraints(minHeight: 40),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: selected ? AppColors.tealSurface : AppColors.surface,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: selected ? AppColors.accentTeal : AppColors.border,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (selected) ...<Widget>[
                  Icon(Icons.check_rounded, size: 15, color: fg),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                      color: fg,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FreeCard extends StatelessWidget {
  const _FreeCard({required this.title, required this.hint});

  final String title;
  final String hint;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.purpleSurface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.all_inclusive_rounded,
              size: 22,
              color: AppColors.purpleText,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    height: 20 / 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  hint,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 18 / 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ManualCard extends StatelessWidget {
  const _ManualCard({
    required this.subjectController,
    required this.topicController,
    required this.onEdited,
  });

  final TextEditingController subjectController;
  final TextEditingController topicController;
  final VoidCallback onEdited;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          TimerFieldLabel(text: l10n.krono_subject),
          const SizedBox(height: 6),
          TimerTextField(
            key: const Key('krono-manual-subject'),
            controller: subjectController,
            hintText: l10n.krono_subjectHint,
            semanticLabel: l10n.krono_subject,
            onChanged: (_) => onEdited(),
          ),
          const SizedBox(height: 14),
          TimerFieldLabel(text: l10n.krono_topic, suffix: l10n.krono_optional),
          const SizedBox(height: 6),
          TimerTextField(
            key: const Key('krono-manual-topic'),
            controller: topicController,
            hintText: l10n.krono_topicHint,
            semanticLabel: l10n.krono_topic,
            onChanged: (_) => onEdited(),
          ),
        ],
      ),
    );
  }
}

class _TargetCard extends StatelessWidget {
  const _TargetCard({
    required this.minutes,
    required this.onDecrease,
    required this.onIncrease,
  });

  final int minutes;
  final VoidCallback? onDecrease;
  final VoidCallback? onIncrease;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: TimerStepper(
        label: l10n.krono_target,
        valueText: l10n.krono_minutes(minutes),
        decreaseLabel: l10n.krono_decrease,
        increaseLabel: l10n.krono_increase,
        decreaseKey: const Key('krono-target-minus'),
        increaseKey: const Key('krono-target-plus'),
        onDecrease: onDecrease,
        onIncrease: onIncrease,
      ),
    );
  }
}
