import 'dart:ui' show PathMetric;

import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/scheduling/domain/scheduling_contracts.dart';
import 'package:egitim_ussu_mobile/features/scheduling/presentation/scheduling_format.dart';
import 'package:egitim_ussu_mobile/features/scheduling/presentation/widgets/study_entry_form_sheet.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/lessons/lesson_ownership.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/lessons/lesson_timeline_card.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/lessons/lessons_calendar_logic.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/lessons/lessons_month_grid.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/student_scope.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/widgets/student_bottom_nav.dart';
import 'package:egitim_ussu_mobile/shared/widgets/role_scaffold.dart';
import 'package:egitim_ussu_mobile/shared/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// "Derslerim" sekmesi (D3-A) — öğrencinin birleşik ders programı.
///
/// Sıra: filtre çipleri (Tümü/Kendi/Öğretmen) + Takvim/Liste ikon düğmesi → ay satırı
/// (‹ ay › Bugün) → **Takvim:** kompakt noktalı ay ([LessonsMonthGrid], "Yalnız bu haftayı
/// göster" daraltmalı) + seçili günün zaman çizelgesi ([LessonTimelineCard]) + tam genişlik
/// "Perşembe'ye ders ekle" → **Liste:** gün gün (içinde bulunulan ayda bugünden
/// `max(ay sonu, bugün + 13 gün)`'e, diğer aylarda 1'inden ay sonuna) → başlıksız 2'li
/// karo (Dersler ve konular · Ödevlerim). "Bugün" görünüm modunu korur.
///
/// Öğretmen dersi → Ders Detayı. Kendi dersi yerinde açılır: Başla (Kronometre) · Düzenle
/// (form v2) · Sil (onaylı). Yüzen düğme, açılır menü ve alttan seçenek sayfası yoktur.
class StudentCalendarPage extends StatefulWidget {
  const StudentCalendarPage({super.key, this.clock = DateTime.now});

  /// "Şimdi" kaynağı; testler sabit tarih verir.
  @visibleForTesting
  final DateTime Function() clock;

  @override
  State<StudentCalendarPage> createState() => _StudentCalendarPageState();
}

/// `CalendarOccurrence`'ta gerçek bir `teacherUserId` alanı yok (yalnızca `source`:
/// 'Teacher'/'Self'). `filterLessons`'ın beklediği "boş dize = kendi" sözleşimine uyan
/// sentetik dize (gerçek öğretmen kimliği değildir).
String _occurrenceTeacherId(CalendarOccurrence occ) =>
    occ.isTeacher ? 'teacher' : '';

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// "Perşembe, 26 Kasım".
String _dayTitle(DateTime d) =>
    '${SchedulingFormat.weekdayLong(d)}, ${d.day} '
    '${SchedulingFormat.monthYear(d).split(' ').first}';

class _StudentCalendarPageState extends State<StudentCalendarPage> {
  String? _studentId;
  List<CalendarOccurrence> _occurrences = const <CalendarOccurrence>[];
  bool _loading = true;
  String? _error;
  int? _loadedMonthKey;

  /// Uçuştaki yüklemenin ayı; hızlı ay geçişinde eski yanıtın kabul edilmemesi için.
  int? _requestedMonthKey;
  int _loadSeq = 0;

  LessonFilter _filter = LessonFilter.all;
  bool _listMode = false;
  bool _compact = false;

  /// Görünen ayın 1'i.
  late DateTime _month;

  /// Seçili yerel gün (saatsiz); her zaman görünen aydadır.
  late DateTime _selected;

  /// Açık kendi ders kartı (oluşum anahtarı).
  String? _expandedKey;

  /// Düzenle akışı sürüyor (seri okunuyor ya da form açık); ikinci dokunuş yok sayılır.
  bool _editing = false;

  /// Düzenle için seri okunuyor; ince ilerleme çubuğu gösterilir.
  bool _fetchingLesson = false;

  DateTime get _today => _dateOnly(widget.clock());

  @override
  void initState() {
    super.initState();
    _selected = _today;
    _month = DateTime(_selected.year, _selected.month);
    _load();
  }

  int _monthKey(DateTime d) => d.year * 12 + d.month;

  Future<void> _load() async {
    final int seq = ++_loadSeq;
    final DateTime month = _month;
    _requestedMonthKey = _monthKey(month);
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final session = context.read<AuthCubit>().state.session;
      final String studentId =
          _studentId ??
          await StudentScope.resolve(
            userId: session?.userId ?? '',
            fullName: session?.fullName ?? '',
          );
      // Görünen ayın ızgarası + tampon (haftanın ay sınırını aşması için).
      final DateTime start = DateTime(
        month.year,
        month.month,
      ).subtract(const Duration(days: 14));
      final DateTime end = DateTime(
        month.year,
        month.month + 1,
      ).add(const Duration(days: 14));
      final List<CalendarOccurrence> occurrences =
          await injector<SchedulingRepository>().getStudentCalendar(
            studentId: studentId,
            startAtUtc: start.toUtc(),
            endAtUtc: end.toUtc(),
          );
      if (!mounted || seq != _loadSeq) return;
      setState(() {
        _studentId = studentId;
        _occurrences = occurrences;
        _loadedMonthKey = _monthKey(month);
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted || seq != _loadSeq) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  List<CalendarOccurrence> get _filtered =>
      filterLessons(_occurrences, _filter, _occurrenceTeacherId);

  List<CalendarOccurrence> get _teacherOccurrences =>
      _occurrences.where((o) => o.isTeacher).toList();

  LessonStatus _statusOf(CalendarOccurrence occ) =>
      lessonStatusOf(occ, widget.clock().toUtc());

  String _occKey(CalendarOccurrence occ) =>
      '${occ.entryId}@${occ.occurrenceKeyUtc.toUtc().toIso8601String()}';

  Map<DateTime, List<Color>> _dots(List<CalendarOccurrence> list) {
    final List<CalendarOccurrence> sorted = List<CalendarOccurrence>.from(list)
      ..sort((a, b) => a.startAtUtc.compareTo(b.startAtUtc));
    final Map<DateTime, List<Color>> map = <DateTime, List<Color>>{};
    for (final CalendarOccurrence o in sorted) {
      map
          .putIfAbsent(_dateOnly(o.startAtUtc.toLocal()), () => <Color>[])
          .add(lessonDotColor(o, _statusOf(o)));
    }
    return map;
  }

  /// Görünen ay değiştiyse ve veri o aya ait değilse yeniden yükler.
  void _showMonth(DateTime month, DateTime selected) {
    setState(() {
      _month = DateTime(month.year, month.month);
      _selected = _dateOnly(selected);
    });
    final int? current = _loading ? _requestedMonthKey : _loadedMonthKey;
    if (current != _monthKey(_month)) _load();
  }

  void _selectDay(DateTime day) => _showMonth(day, day);

  void _shiftMonth(int direction) {
    final DateTime next = DateTime(_month.year, _month.month + direction);
    final DateTime today = _today;
    final bool isCurrent = next.year == today.year && next.month == today.month;
    _showMonth(next, isCurrent ? today : next);
  }

  /// Görünüm modunu korur (Liste'de kalır); bugünün ayına/gününe döner.
  void _goToday() {
    final DateTime today = _today;
    _showMonth(today, today);
  }

  /// Ç-06: `CalendarOccurrence.entryId` = birleşik `LessonSchedule.Id` (iki kaynak için de).
  void _openLessonDetail(CalendarOccurrence occ) {
    if (occ.entryId.isEmpty) return;
    context.push(
      Uri(
        path: '/student/lessons/${occ.entryId}',
        queryParameters: {
          'occurrenceStartAtUtc': occ.occurrenceKeyUtc
              .toUtc()
              .toIso8601String(),
          'startAtUtc': occ.startAtUtc.toUtc().toIso8601String(),
        },
      ).toString(),
    );
  }

  Future<void> _startStudy(CalendarOccurrence occ) async {
    final String? studentId = _studentId;
    if (studentId == null) return;
    final String topic = (occ.topic ?? '').trim();
    await context.push(
      Uri(
        path: '/study/timer',
        queryParameters: <String, String>{
          'studentId': studentId,
          'subject': occ.subject,
          if (topic.isNotEmpty) 'topic': topic,
          'lessonId': occ.entryId,
        },
      ).toString(),
    );
    if (mounted) await _load();
  }

  Future<void> _addEntry() async {
    final String? studentId = _studentId;
    if (studentId == null) return;
    final bool? saved = await _openForm(
      StudyEntryFormSheet(
        studentId: studentId,
        initialDate: _selected,
        teacherOccurrences: _teacherOccurrences,
      ),
    );
    if (saved == true && mounted) await _load();
  }

  /// Düzenleme serinin gerçeğiyle açılır (başlangıç, kural, hatırlatma). `getLesson`
  /// başarısızsa tek seferlik ders oluşumdan türetilir; tekrarlı derste oluşum seriyi
  /// temsil etmediğinden form açılmaz, hata bildirilir. Akış sürerken ikinci dokunuş yok
  /// sayılır.
  Future<void> _editEntry(CalendarOccurrence occ) async {
    final String? studentId = _studentId;
    if (studentId == null || _editing) return;
    _editing = true;
    try {
      await _openEdit(occ, studentId);
    } finally {
      _editing = false;
      if (mounted && _fetchingLesson) setState(() => _fetchingLesson = false);
    }
  }

  Future<void> _openEdit(CalendarOccurrence occ, String studentId) async {
    setState(() => _fetchingLesson = true);
    StudyScheduleEntry entry;
    try {
      final LessonSchedule lesson = await injector<SchedulingRepository>()
          .getLesson(occ.entryId);
      entry = StudyScheduleEntry(
        id: lesson.id,
        studentId: studentId,
        subject: lesson.subject,
        topic: occ.topic,
        startAtUtc: lesson.startAtUtc,
        endAtUtc: lesson.endAtUtc,
        timeZone: lesson.timeZone,
        recurrenceRule: lesson.recurrenceRule,
        reminderOffsetMinutes: lesson.reminderOffsetMinutes,
        colorHex: occ.colorHex,
        notes: lesson.notes,
      );
    } on Object {
      if (occ.isRecurring) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ders bilgisi alınamadı. Tekrar dene.'),
            backgroundColor: AppColors.error,
          ),
        );
        return;
      }
      entry = _toEntry(occ, studentId);
    }
    if (!mounted) return;
    setState(() => _fetchingLesson = false);
    final bool? saved = await _openForm(
      StudyEntryFormSheet(
        studentId: studentId,
        initial: entry,
        teacherOccurrences: _teacherOccurrences,
      ),
    );
    if (saved == true && mounted) await _load();
  }

  Future<bool?> _openForm(Widget form) {
    // Form kendi RoleScaffold'unu taşır; doğrudan itilir.
    return Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute<bool>(builder: (_) => form));
  }

  StudyScheduleEntry _toEntry(CalendarOccurrence occ, String studentId) {
    return StudyScheduleEntry(
      id: occ.entryId,
      studentId: studentId,
      subject: occ.subject,
      topic: occ.topic,
      startAtUtc: occ.startAtUtc,
      endAtUtc: occ.endAtUtc,
      timeZone: 'Europe/Istanbul',
      recurrenceRule: occ.recurrenceRule,
      colorHex: occ.colorHex,
      notes: occ.notes,
    );
  }

  Future<void> _deleteEntry(CalendarOccurrence occ) async {
    final String topic = (occ.topic ?? '').trim();
    final String name = topic.isEmpty ? occ.subject : '${occ.subject} · $topic';
    final DateTime start = occ.startAtUtc.toLocal();
    final String month = SchedulingFormat.monthYear(start).split(' ').first;
    final String title = occ.isRecurring
        ? name
        : '$name (${start.day} $month, ${SchedulingFormat.hm(occ.startAtUtc)})';
    final bool confirmed = await confirmDeleteStudyEntry(
      context,
      title: title,
      recurring: occ.isRecurring,
    );
    if (!confirmed || !mounted) return;
    try {
      await injector<SchedulingRepository>().deleteStudyEntry(occ.entryId);
      if (!mounted) return;
      setState(() => _expandedKey = null);
      await _load();
    } on ApiException catch (e) {
      _deleteFailed(e.message);
    } catch (_) {
      _deleteFailed('Ders silinemedi. Tekrar dene.');
    }
  }

  void _deleteFailed(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.error),
    );
  }

  @override
  Widget build(BuildContext context) {
    return RoleScaffold(
      semanticTitle: 'Derslerim',
      body: SafeArea(
        top: false,
        bottom: false,
        child: _loading && _loadedMonthKey == null
            ? const LoadingStateView(message: 'Takvimin yükleniyor...')
            : _error != null
            ? ErrorStateView(message: _error!, onRetry: _load)
            : _content(),
      ),
      bottomNavigationBar: const StudentBottomNav(
        current: StudentNavTab.lessons,
      ),
    );
  }

  Widget _content() {
    final List<CalendarOccurrence> filtered = _filtered;
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: <Widget>[
          _toolbar(),
          const SizedBox(height: 12),
          _monthRow(),
          if (_loading || _fetchingLesson)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: LinearProgressIndicator(
                minHeight: 2,
                color: AppColors.primary,
                backgroundColor: AppColors.divider,
              ),
            ),
          const SizedBox(height: 12),
          if (_listMode) _agenda(filtered) else ..._calendar(filtered),
          const SizedBox(height: 16),
          _tools(),
        ],
      ),
    );
  }

  Widget _toolbar() {
    String label(LessonFilter f) => switch (f) {
      LessonFilter.all => 'Tümü',
      LessonFilter.own => 'Kendi',
      LessonFilter.teacher => 'Öğretmen',
    };
    return Row(
      children: <Widget>[
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: <Widget>[
                for (final LessonFilter f in LessonFilter.values) ...<Widget>[
                  if (f != LessonFilter.values.first) const SizedBox(width: 6),
                  _FilterPill(
                    label: label(f),
                    selected: f == _filter,
                    onTap: () => setState(() => _filter = f),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(width: 6),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              _ViewButton(
                icon: Icons.calendar_month_outlined,
                tooltip: 'Takvim görünümü',
                selected: !_listMode,
                onTap: () => setState(() => _listMode = false),
              ),
              _ViewButton(
                icon: Icons.format_list_bulleted_rounded,
                tooltip: 'Liste görünümü',
                selected: _listMode,
                onTap: () => setState(() => _listMode = true),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _monthRow() {
    return Row(
      children: <Widget>[
        _OutlineIconButton(
          icon: Icons.chevron_left_rounded,
          tooltip: 'Önceki ay',
          onTap: () => _shiftMonth(-1),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            SchedulingFormat.monthYear(_month),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        const SizedBox(width: 8),
        _OutlineIconButton(
          icon: Icons.chevron_right_rounded,
          tooltip: 'Sonraki ay',
          onTap: () => _shiftMonth(1),
        ),
        const SizedBox(width: 8),
        OutlinedButton(
          onPressed: _goToday,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(44, 44),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            backgroundColor: AppColors.surface,
            foregroundColor: AppColors.primary,
            side: const BorderSide(color: AppColors.border),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            textStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          child: const Text('Bugün'),
        ),
      ],
    );
  }

  List<Widget> _calendar(List<CalendarOccurrence> filtered) {
    final DateTime today = _today;
    final List<CalendarOccurrence> items = occurrencesOn(filtered, _selected);
    return <Widget>[
      LessonsMonthGrid(
        weeks: monthGrid(_month),
        month: _month,
        selected: _selected,
        today: today,
        dots: _dots(filtered),
        compact: _compact,
        onSelect: _selectDay,
        onToggleCompact: () => setState(() => _compact = !_compact),
      ),
      const SizedBox(height: 16),
      _DayHeader(
        label:
            '${_sameDay(_selected, today) ? 'Bugün · ' : ''}${_dayTitle(_selected)}',
        count: items.isEmpty ? 'Ders yok' : '${items.length} ders',
        highlight: false,
        fontSize: 15,
      ),
      const SizedBox(height: 12),
      if (items.isEmpty)
        const _DashedBox(text: 'Bu güne ders eklenmemiş.')
      else
        ..._cards(items),
      const SizedBox(height: 12),
      FilledButton.icon(
        onPressed: _addEntry,
        icon: const Icon(Icons.add_rounded, size: 20),
        label: Text('${weekdayDative(_selected)} ders ekle'),
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.surface,
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
    ];
  }

  Widget _agenda(List<CalendarOccurrence> filtered) {
    final DateTime today = _today;
    final DateTime tomorrow = DateTime(today.year, today.month, today.day + 1);
    final bool isCurrentMonth =
        _month.year == today.year && _month.month == today.month;
    final DateTime monthEnd = DateTime(_month.year, _month.month + 1, 0);
    DateTime until = monthEnd;
    if (isCurrentMonth) {
      // Ay sonunda liste kısalmasın: en az iki hafta; yüklenen pencereyi (ay sonu + 14)
      // aşmaz.
      final DateTime twoWeeks = DateTime(
        today.year,
        today.month,
        today.day + 13,
      );
      final DateTime loadedEnd = DateTime(
        monthEnd.year,
        monthEnd.month,
        monthEnd.day + 14,
      );
      if (twoWeeks.isAfter(until)) until = twoWeeks;
      if (until.isAfter(loadedEnd)) until = loadedEnd;
    }
    final List<AgendaDay> days = agendaDays(
      filtered,
      from: isCurrentMonth ? today : _month,
      until: until,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (var i = 0; i < days.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(height: 16),
          Semantics(
            container: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _DayHeader(
                  label: _sameDay(days[i].day, today)
                      ? 'Bugün · ${_dayTitle(days[i].day)}'
                      : _sameDay(days[i].day, tomorrow)
                      ? 'Yarın · ${_dayTitle(days[i].day)}'
                      : _dayTitle(days[i].day),
                  count: days[i].items.isEmpty
                      ? ''
                      : '${days[i].items.length} ders',
                  highlight: _sameDay(days[i].day, today),
                  fontSize: 14,
                ),
                const SizedBox(height: 8),
                if (days[i].items.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 2),
                    child: Text(
                      'Ders yok',
                      style: TextStyle(
                        fontSize: 13,
                        height: 18 / 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  )
                else
                  ..._cards(days[i].items),
              ],
            ),
          ),
        ],
      ],
    );
  }

  List<Widget> _cards(List<CalendarOccurrence> items) {
    return <Widget>[
      for (var i = 0; i < items.length; i++)
        _card(items[i], isLast: i == items.length - 1),
    ];
  }

  Widget _card(CalendarOccurrence occ, {required bool isLast}) {
    final String key = _occKey(occ);
    return LessonTimelineCard(
      key: ValueKey<String>('lesson-$key'),
      occ: occ,
      status: _statusOf(occ),
      expanded: _expandedKey == key,
      isLast: isLast,
      onTap: occ.isTeacher
          ? () => _openLessonDetail(occ)
          : () =>
                setState(() => _expandedKey = _expandedKey == key ? null : key),
      onStart: () => _startStudy(occ),
      onEdit: () => _editEntry(occ),
      onDelete: () => _deleteEntry(occ),
    );
  }

  Widget _tools() {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(
            child: _ToolTile(
              icon: Icons.menu_book_outlined,
              bg: AppColors.tealSurface,
              fg: AppColors.tealText,
              label: 'Dersler ve konular',
              onTap: () {
                final String id = _studentId ?? '';
                if (id.isNotEmpty) context.push('/study/catalog?studentId=$id');
              },
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _ToolTile(
              icon: Icons.assignment_outlined,
              bg: AppColors.purpleSurface,
              fg: AppColors.purpleText,
              label: 'Ödevlerim',
              onTap: () => context.push('/student/assignments'),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.primary : AppColors.surface,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Center(
                widthFactor: 1,
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: selected ? AppColors.surface : AppColors.textBody,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ViewButton extends StatelessWidget {
  const _ViewButton({
    required this.icon,
    required this.tooltip,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      child: IconButton(
        onPressed: onTap,
        tooltip: tooltip,
        icon: Icon(icon, size: 20),
        style: IconButton.styleFrom(
          backgroundColor: selected ? AppColors.primary : AppColors.surface,
          foregroundColor: selected ? AppColors.surface : AppColors.textBody,
          fixedSize: const Size(44, 44),
          minimumSize: const Size(44, 44),
          shape: const RoundedRectangleBorder(),
        ),
      ),
    );
  }
}

class _OutlineIconButton extends StatelessWidget {
  const _OutlineIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onTap,
      tooltip: tooltip,
      icon: Icon(icon, size: 22),
      style: IconButton.styleFrom(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        fixedSize: const Size(44, 44),
        minimumSize: const Size(44, 44),
        side: const BorderSide(color: AppColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({
    required this.label,
    required this.count,
    required this.highlight,
    required this.fontSize,
  });

  final String label;
  final String count;
  final bool highlight;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: <Widget>[
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                label,
                style: TextStyle(
                  fontSize: fontSize,
                  height: 20 / fontSize,
                  fontWeight: FontWeight.w700,
                  color: highlight ? AppColors.primary : AppColors.textPrimary,
                ),
              ),
            ),
          ),
          if (count.isNotEmpty) ...<Widget>[
            const SizedBox(width: 8),
            Text(
              count,
              style: const TextStyle(
                fontSize: 13,
                height: 18 / 13,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DashedBox extends StatelessWidget {
  const _DashedBox({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: const _DashedRRectPainter(color: AppColors.dashedBorder),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 14,
            height: 20 / 14,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _DashedRRectPainter extends CustomPainter {
  const _DashedRRectPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final Path path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(16)),
      );
    for (final PathMetric metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + 5), paint);
        distance += 9;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedRRectPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _ToolTile extends StatelessWidget {
  const _ToolTile({
    required this.icon,
    required this.bg,
    required this.fg,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final Color bg;
  final Color fg;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: <Widget>[
                ExcludeSemantics(
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, size: 18, color: fg),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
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
