import 'dart:ui' show PathMetric;

import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/scheduling/domain/scheduling_contracts.dart';
import 'package:egitim_ussu_mobile/features/scheduling/presentation/scheduling_format.dart';
import 'package:egitim_ussu_mobile/features/scheduling/presentation/study_entry_form_logic.dart';
import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/shared/widgets/role_scaffold.dart';
import 'package:flutter/material.dart';

/// Öğrencinin kendi ders programı girdisini (StudyScheduleEntry) ekleme/düzenleme sayfası (form v2).
///
/// Kendi [RoleScaffold]'u olan tam sayfadır (alt menü yok, Kaydet şeridi altta sabit). Ders
/// (katalog çipleri + "Yeni ders"), Zaman (Tek sefer / Her hafta, tarih + saat seçicileri),
/// Hatırlatma ve Not kartlarından oluşur. Hazır süre çipi ya da kısayol yoktur; tarih
/// `showDatePicker`, saat `showTimePicker` ile serbest seçilir.
///
/// Düzenlemede tekrar kuralı [parseRecurrence] ile ön-doldurulur; kullanıcı tekrar alanına
/// (segment, günler, bitiş tarihi) dokunmadıysa formun ifade edemediği kural
/// (`preservedRule`) aynen gönderilir. Öğretmen dersleriyle saat çakışması yalnız bilgi
/// kutusudur, kaydı engellemez (backend 409'u snack olarak gösterilir).
///
/// "Ders adını yaz." hatası, kullanıcı ders adını değiştirene dek kırmızı gösterilmez (Zaman
/// satırında "Süre: …" kalır; Kaydet yine pasif). Diğer hatalar hemen görünür.
///
/// Kayıt/silme başarısında `Navigator.pop(true)`; × ile `pop()`. Kayıt sürerken × pasiftir;
/// sistem geri hiçbir zaman engellenmez (yanıt gelince `mounted` denetlenir).
class StudyEntryFormSheet extends StatefulWidget {
  const StudyEntryFormSheet({
    super.key,
    required this.studentId,
    this.initial,
    this.initialDate,
    this.teacherOccurrences = const <CalendarOccurrence>[],
  });

  final String studentId;
  final StudyScheduleEntry? initial;
  final DateTime? initialDate;

  /// Çakışma bilgisi için öğretmen dersleri (somut oluşumlar).
  final List<CalendarOccurrence> teacherOccurrences;

  @override
  State<StudyEntryFormSheet> createState() => _StudyEntryFormSheetState();
}

/// Silme onayı (alttan sayfa). Onaylanırsa `true` döner.
///
/// [recurring] ise "… dersinin tüm tekrarları takviminden kaldırılacak.", değilse
/// "… takviminden kaldırılacak." açıklaması gösterilir.
Future<bool> confirmDeleteStudyEntry(
  BuildContext context, {
  required String title,
  required bool recurring,
}) async {
  final bool? result = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (BuildContext sheetContext) {
      final String text = recurring
          ? '$title dersinin tüm tekrarları takviminden kaldırılacak.'
          : '$title takviminden kaldırılacak.';
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 22, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Semantics(
                header: true,
                child: const Text(
                  'Ders silinsin mi?',
                  style: TextStyle(
                    fontSize: 18,
                    height: 24 / 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                text,
                style: const TextStyle(
                  fontSize: 14,
                  height: 20 / 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textBody,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: <Widget>[
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.of(sheetContext).pop(false),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.surface,
                        minimumSize: const Size.fromHeight(52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      child: const Text('Vazgeç'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(sheetContext).pop(true),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: AppColors.surface,
                        foregroundColor: AppColors.error,
                        minimumSize: const Size.fromHeight(52),
                        side: const BorderSide(
                          color: AppColors.error,
                          width: 1.5,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      child: const Text('Dersi sil'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
  return result ?? false;
}

/// Hatırlatma seçenekleri (dk) — 0 = kapalı. Eski değer kümesi korunur.
const List<int> _reminderOptions = <int>[0, 15, 30, 60, 1440];

String _reminderLabel(int minutes) => switch (minutes) {
  0 => 'Kapalı',
  60 => '1 sa',
  1440 => '1 gün',
  _ => '$minutes dk',
};

const List<String> _dayShort = <String>[
  'Pzt',
  'Sal',
  'Çar',
  'Per',
  'Cum',
  'Cmt',
  'Paz',
];

/// "31 Ocak 2027" (yerel; gün adı yok).
String _dateText(DateTime d) => '${d.day} ${SchedulingFormat.monthYear(d)}';

String _hm(TimeOfDay t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

const TextStyle _labelStyle = TextStyle(
  fontSize: 13,
  height: 18 / 13,
  fontWeight: FontWeight.w600,
  color: AppColors.textBody,
);

class _StudyEntryFormSheetState extends State<StudyEntryFormSheet> {
  final TextEditingController _subjectController = TextEditingController();
  final TextEditingController _topicController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  /// Ç-06: öğrencinin ders kataloğu (çipler). Alınamazsa ad alanı doğrudan gösterilir.
  List<SubjectCatalog> _catalog = const <SubjectCatalog>[];

  /// "Yeni ders" seçildi ya da girilen ad katalogda yok → serbest ad alanı.
  bool _customSubject = false;

  late DateTime _date;
  late TimeOfDay _start;
  late TimeOfDay _end;
  late bool _weekly;
  late Set<int> _weekdays;
  DateTime? _until;
  String? _preservedRule;

  /// Kullanıcı tekrar segmentine, günlere ya da bitiş tarihine dokundu mu?
  bool _recurrenceTouched = false;

  /// Kullanıcı gün düğmelerine dokundu mu? (Eklemede tarih değişince gün izler.)
  bool _weekdaysTouched = false;
  int _reminderMinutes = 0;
  bool _saving = false;

  /// Kullanıcı ders adını değiştirdi mi (çip, "Yeni ders" sonrası yazma)?
  bool _subjectTouched = false;

  bool get _isEdit => widget.initial != null;

  /// Gönderilecek kural formun ifade edemediği, korunan kural mı?
  bool get _keepsPreservedRule => _preservedRule != null && !_recurrenceTouched;

  int get _startMinutes => _start.hour * 60 + _start.minute;
  int get _endMinutes => _end.hour * 60 + _end.minute;

  String? get _error => _errorFor(_subjectController.text);

  /// Zaman satırında gösterilecek hata: ad alanına dokunulmadıysa ad hatası gizlenir,
  /// diğer hatalar yine görünür.
  String? get _visibleError => _subjectTouched
      ? _error
      : _errorFor(_subjectController.text, ignoreSubject: true);

  String? _errorFor(String subject, {bool ignoreSubject = false}) => formError(
    subject: ignoreSubject && subject.trim().isEmpty ? '-' : subject,
    startMinutes: _startMinutes,
    endMinutes: _endMinutes,
    // Korunan kural aynen gidecekse gün/bitiş tarihi denetimi uygulanmaz.
    weekly: _weekly && !_keepsPreservedRule,
    weekdays: _weekdays,
    startDate: _date,
    endDate: _weekly ? _until : null,
  );

  List<CalendarOccurrence> get _conflicts => teacherConflicts(
    widget.teacherOccurrences,
    weekly: _weekly,
    date: _date,
    weekdays: _weekdays,
    until: _until,
    startMinutes: _startMinutes,
    endMinutes: _endMinutes,
  );

  @override
  void initState() {
    super.initState();
    final StudyScheduleEntry? edit = widget.initial;
    if (edit != null) {
      final DateTime start = edit.startAtUtc.toLocal();
      final DateTime end = edit.endAtUtc.toLocal();
      _date = DateTime(start.year, start.month, start.day);
      _start = TimeOfDay(hour: start.hour, minute: start.minute);
      _end = TimeOfDay(hour: end.hour, minute: end.minute);
      _subjectController.text = edit.subject;
      _topicController.text = edit.topic ?? '';
      _notesController.text = edit.notes ?? '';
      _reminderMinutes = edit.reminderOffsetMinutes ?? 0;
      final RecurrenceDraft draft = parseRecurrence(
        edit.recurrenceRule,
        anchor: start,
      );
      _weekly = draft.weekly;
      _weekdays = <int>{...draft.weekdays};
      _until = draft.until;
      _preservedRule = draft.preservedRule;
      // Bitişi olmayan eski tekrar (ör. FREQ=WEEKLY;BYDAY=MO): tekrar alanına
      // dokunulmadıkça aynen korunur; dokunulursa bitiş tarihi zorunlu olur.
      if (draft.weekly && draft.until == null) {
        _preservedRule ??= edit.recurrenceRule;
      }
    } else {
      final DateTime d = widget.initialDate ?? DateTime.now();
      _date = DateTime(d.year, d.month, d.day);
      _start = const TimeOfDay(hour: 15, minute: 0);
      _end = const TimeOfDay(hour: 16, minute: 0);
      _weekly = false;
      _weekdays = <int>{_date.weekday};
    }
    _loadCatalog();
  }

  Future<void> _loadCatalog() async {
    try {
      final List<SubjectCatalog> subjects = await injector<StudyRepository>()
          .listSubjects(widget.studentId);
      if (!mounted) return;
      setState(() {
        _catalog = subjects;
        final String name = _subjectController.text.trim();
        if (name.isNotEmpty && !_inCatalog(name)) _customSubject = true;
      });
    } catch (_) {
      // Katalog alınamazsa serbest ad alanı her zaman mümkün.
    }
  }

  bool _inCatalog(String name) {
    final String key = name.trim().toLowerCase();
    return _catalog.any(
      (SubjectCatalog s) => s.name.trim().toLowerCase() == key,
    );
  }

  @override
  void dispose() {
    _subjectController.dispose();
    _topicController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String? error = _error;
    final List<CalendarOccurrence> conflicts = _conflicts;
    return _page(error, conflicts);
  }

  Widget _page(String? error, List<CalendarOccurrence> conflicts) {
    return RoleScaffold(
      semanticTitle: _isEdit ? 'Dersi düzenle' : 'Ders ekle',
      body: Column(
        children: <Widget>[
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                _titleRow(),
                if (conflicts.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 12),
                  _ConflictBox(text: conflictText(conflicts)),
                ],
                const SizedBox(height: 12),
                _subjectCard(),
                const SizedBox(height: 12),
                _timeCard(_visibleError, conflict: conflicts.isNotEmpty),
                const SizedBox(height: 12),
                _reminderCard(),
                const SizedBox(height: 12),
                _notesCard(),
              ],
            ),
          ),
          _saveBar(error),
        ],
      ),
    );
  }

  Widget _titleRow() {
    return Row(
      children: <Widget>[
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              _isEdit ? 'Dersi düzenle' : 'Ders ekle',
              style: const TextStyle(
                fontSize: 20,
                height: 28 / 20,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ),
        if (_isEdit) ...<Widget>[
          _SquareIconButton(
            icon: Icons.delete_outline_rounded,
            tooltip: 'Dersi sil',
            color: AppColors.error,
            onPressed: _saving ? null : _delete,
          ),
          const SizedBox(width: 8),
        ],
        _SquareIconButton(
          icon: Icons.close_rounded,
          tooltip: 'Kapat',
          color: AppColors.textPrimary,
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
        ),
      ],
    );
  }

  Widget _subjectCard() {
    final bool showNameField = _catalog.isEmpty || _customSubject;
    final String current = _subjectController.text.trim().toLowerCase();
    return _Card(
      label: 'Ders',
      children: <Widget>[
        if (_catalog.isNotEmpty)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final SubjectCatalog s in _catalog)
                _SubjectChip(
                  label: s.name,
                  selected:
                      !_customSubject && s.name.trim().toLowerCase() == current,
                  onTap: () => setState(() {
                    _customSubject = false;
                    _subjectTouched = true;
                    _subjectController.text = s.name;
                  }),
                ),
              _NewSubjectChip(
                selected: _customSubject,
                onTap: () => setState(() {
                  if (_customSubject) return;
                  _customSubject = true;
                  _subjectController.clear();
                }),
              ),
            ],
          ),
        if (showNameField) ...<Widget>[
          const SizedBox(height: 8),
          const Text('Ders adı', style: _labelStyle),
          const SizedBox(height: 8),
          TextField(
            controller: _subjectController,
            textCapitalization: TextCapitalization.sentences,
            maxLength: 80,
            decoration: _inputDecoration('Örn. Matematik'),
            onChanged: (_) => setState(() => _subjectTouched = true),
          ),
        ],
        const SizedBox(height: 8),
        const Text('Konu', style: _labelStyle),
        const SizedBox(height: 8),
        TextField(
          controller: _topicController,
          decoration: _inputDecoration('Örn. Türev'),
        ),
      ],
    );
  }

  Widget _timeCard(String? error, {required bool conflict}) {
    final bool timeInvalid = _endMinutes <= _startMinutes;
    final DateTime? until = _until;
    final bool untilInvalid = until != null && until.isBefore(_date);
    return _Card(
      children: <Widget>[
        _RepeatSegment(
          weekly: _weekly,
          onChanged: (bool weekly) => setState(() {
            if (_weekly == weekly) return;
            _weekly = weekly;
            _recurrenceTouched = true;
          }),
        ),
        const SizedBox(height: 16),
        if (!_weekly) ...<Widget>[
          _LabeledPicker(
            label: 'Tarih',
            value: _dateText(_date),
            onTap: _pickDate,
          ),
        ] else ...<Widget>[
          const Text('Hangi günler', style: _labelStyle),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              for (int day = 1; day <= 7; day++) ...<Widget>[
                if (day > 1) const SizedBox(width: 3),
                Expanded(
                  child: _DayButton(
                    day: day,
                    selected: _weekdays.contains(day),
                    onTap: () => setState(() {
                      _recurrenceTouched = true;
                      _weekdaysTouched = true;
                      if (!_weekdays.remove(day)) _weekdays.add(day);
                    }),
                  ),
                ),
              ],
            ],
          ),
          if (_keepsPreservedRule) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              'Mevcut tekrar korunuyor: '
              '${SchedulingFormat.recurrenceSummary(_preservedRule)}',
              style: const TextStyle(
                fontSize: 13,
                height: 18 / 13,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: _LabeledPicker(
                  label: 'Başlangıç tarihi',
                  value: _dateText(_date),
                  onTap: _pickDate,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _LabeledPicker(
                  label: 'Bitiş tarihi',
                  value: until == null ? 'Tarih seç' : _dateText(until),
                  placeholder: until == null,
                  invalid: untilInvalid,
                  onTap: _pickUntil,
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: _LabeledPicker(
                label: 'Başlangıç saati',
                value: _hm(_start),
                large: true,
                warning: conflict,
                onTap: () => _pickTime(isStart: true),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _LabeledPicker(
                label: 'Bitiş saati',
                value: _hm(_end),
                large: true,
                invalid: timeInvalid,
                warning: conflict,
                onTap: () => _pickTime(isStart: false),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Semantics(
          liveRegion: true,
          child: Text(
            error ?? 'Süre: ${durationLabel(_endMinutes - _startMinutes)}',
            style: TextStyle(
              fontSize: 13,
              height: 18 / 13,
              fontWeight: error != null ? FontWeight.w600 : FontWeight.w500,
              color: error != null ? AppColors.error : AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _reminderCard() {
    return _Card(
      label: 'Hatırlatma',
      children: <Widget>[
        Row(
          children: <Widget>[
            for (int i = 0; i < _reminderOptions.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(width: 6),
              Expanded(
                child: _ReminderButton(
                  label: _reminderLabel(_reminderOptions[i]),
                  selected: _reminderMinutes == _reminderOptions[i],
                  onTap: () =>
                      setState(() => _reminderMinutes = _reminderOptions[i]),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _notesCard() {
    return _Card(
      label: 'Not',
      children: <Widget>[
        TextField(
          controller: _notesController,
          minLines: 3,
          maxLines: 3,
          maxLength: 180,
          textCapitalization: TextCapitalization.sentences,
          decoration: _inputDecoration('Kısa bir not ekleyebilirsin'),
        ),
      ],
    );
  }

  Widget _saveBar(String? error) {
    final bool enabled = error == null && !_saving;
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.navBorder)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: SafeArea(
        top: false,
        child: FilledButton(
          onPressed: enabled ? _submit : null,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.surface,
            disabledBackgroundColor: AppColors.border,
            disabledForegroundColor: AppColors.textSecondary,
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            textStyle: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          child: _saving
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.surface,
                  ),
                )
              : Text(_isEdit ? 'Değişiklikleri kaydet' : 'Dersi kaydet'),
        ),
      ),
    );
  }

  String? _recurrenceRule() {
    if (_keepsPreservedRule) return _preservedRule;
    return buildRecurrence(weekly: _weekly, weekdays: _weekdays, until: _until);
  }

  Future<void> _submit() async {
    if (_error != null || _saving) {
      // Kaydetme denemesi: ad hatası artık gizlenmez.
      if (!_subjectTouched) setState(() => _subjectTouched = true);
      return;
    }
    final DateTime startLocal = DateTime(
      _date.year,
      _date.month,
      _date.day,
      _start.hour,
      _start.minute,
    );
    final DateTime endLocal = DateTime(
      _date.year,
      _date.month,
      _date.day,
      _end.hour,
      _end.minute,
    );
    final String topic = _topicController.text.trim();
    final String notes = _notesController.text.trim();
    final StudyScheduleEntry? initial = widget.initial;
    final StudyScheduleEntry entry = StudyScheduleEntry(
      id: initial?.id ?? '',
      studentId: widget.studentId,
      subject: _subjectController.text.trim(),
      topic: topic.isEmpty ? null : topic,
      startAtUtc: startLocal.toUtc(),
      endAtUtc: endLocal.toUtc(),
      timeZone: initial?.timeZone ?? 'Europe/Istanbul',
      recurrenceRule: _recurrenceRule(),
      reminderOffsetMinutes: _reminderMinutes,
      colorHex: initial?.colorHex,
      notes: notes.isEmpty ? null : notes,
      status: initial?.status ?? 'Active',
    );

    setState(() => _saving = true);
    try {
      final SchedulingRepository repo = injector<SchedulingRepository>();
      if (_isEdit) {
        await repo.updateStudyEntry(entry);
      } else {
        await repo.createStudyEntry(studentId: widget.studentId, entry: entry);
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      _failed(e.message);
    } catch (_) {
      _failed('Ders kaydedilemedi. Tekrar dene.');
    }
  }

  Future<void> _delete() async {
    final StudyScheduleEntry? initial = widget.initial;
    if (initial == null) return;
    final bool recurring = (initial.recurrenceRule ?? '').trim().isNotEmpty;
    final String topic = (initial.topic ?? '').trim();
    final String name = topic.isEmpty
        ? initial.subject
        : '${initial.subject} · $topic';
    // Tek seferlikte "Fizik · Newton (26 Kasım, 17:30)".
    final DateTime start = initial.startAtUtc.toLocal();
    final String month = SchedulingFormat.monthYear(start).split(' ').first;
    final String title = recurring
        ? name
        : '$name (${start.day} $month, '
              '${SchedulingFormat.hm(initial.startAtUtc)})';
    final bool confirmed = await confirmDeleteStudyEntry(
      context,
      title: title,
      recurring: recurring,
    );
    if (!confirmed || !mounted) return;
    setState(() => _saving = true);
    try {
      await injector<SchedulingRepository>().deleteStudyEntry(initial.id);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      _failed(e.message);
    } catch (_) {
      _failed('Ders silinemedi. Tekrar dene.');
    }
  }

  void _failed(String message) {
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  /// Seçici aralığı: başlangıç değeri her zaman içinde kalır (eski kayıtlar, uzak bitişler).
  ({DateTime first, DateTime last}) _range(DateTime around) {
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime base = around.isBefore(today) ? around : today;
    final DateTime top = around.isAfter(today) ? around : today;
    return (
      first: DateTime(base.year - 1, base.month, base.day),
      last: DateTime(top.year + 3, top.month, top.day),
    );
  }

  Future<void> _pickDate() async {
    final ({DateTime first, DateTime last}) r = _range(_date);
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: r.first,
      lastDate: r.last,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _date = DateTime(picked.year, picked.month, picked.day);
      if (!_isEdit && !_weekdaysTouched) _weekdays = <int>{_date.weekday};
    });
  }

  Future<void> _pickUntil() async {
    final DateTime? current = _until;
    final DateTime initial = current == null
        ? _date.add(const Duration(days: 30))
        : (current.isBefore(_date) ? _date : current);
    final ({DateTime first, DateTime last}) r = _range(initial);
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: _date,
      lastDate: r.last,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _until = DateTime(picked.year, picked.month, picked.day);
      _recurrenceTouched = true;
    });
  }

  Future<void> _pickTime({required bool isStart}) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: isStart ? _start : _end,
      builder: (BuildContext context, Widget? child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child ?? const SizedBox.shrink(),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isStart) {
        _start = picked;
      } else {
        _end = picked;
      }
    });
  }
}

InputDecoration _inputDecoration(String hint) {
  OutlineInputBorder border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: color),
  );
  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: AppColors.textSecondary),
    filled: true,
    fillColor: AppColors.surface,
    isDense: true,
    counterText: '',
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    enabledBorder: border(AppColors.border),
    focusedBorder: border(AppColors.primary),
    border: border(AppColors.border),
  );
}

/// Beyaz kart: r16, `border` kenarlık, iç boşluk 16; isteğe bağlı üst etiket.
class _Card extends StatelessWidget {
  const _Card({this.label, required this.children});

  final String? label;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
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
          if (label != null) ...<Widget>[
            Text(label!, style: _labelStyle),
            const SizedBox(height: 8),
          ],
          ...children,
        ],
      ),
    );
  }
}

class _SquareIconButton extends StatelessWidget {
  const _SquareIconButton({
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final Color color;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, size: 20),
      style: IconButton.styleFrom(
        fixedSize: const Size(44, 44),
        minimumSize: const Size(44, 44),
        backgroundColor: AppColors.surface,
        foregroundColor: color,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
    );
  }
}

class _ConflictBox extends StatelessWidget {
  const _ConflictBox({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.warningSurfaceStrong,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Padding(
              padding: EdgeInsets.only(top: 1),
              child: Icon(
                Icons.warning_amber_rounded,
                size: 18,
                color: AppColors.warningText,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: const TextStyle(
                  fontSize: 13,
                  height: 18 / 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.warningText,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SubjectChip extends StatelessWidget {
  const _SubjectChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      labelPadding: EdgeInsets.zero,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      backgroundColor: AppColors.surface,
      selectedColor: AppColors.primary,
      labelStyle: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: selected ? AppColors.surface : AppColors.textPrimary,
      ),
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.border,
        ),
      ),
    );
  }
}

/// "Yeni ders" — kesik çizgili çip; serbest ad alanını açar.
class _NewSubjectChip extends StatelessWidget {
  const _NewSubjectChip({required this.selected, required this.onTap});

  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.primaryLight : Colors.transparent,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: CustomPaint(
            painter: const _DashedStadiumPainter(color: AppColors.dashedBorder),
            child: const SizedBox(
              height: 44,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(Icons.add_rounded, size: 16, color: AppColors.primary),
                    SizedBox(width: 6),
                    Text(
                      'Yeni ders',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedStadiumPainter extends CustomPainter {
  const _DashedStadiumPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final Rect rect = (Offset.zero & size).deflate(0.75);
    final Path path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(rect.height / 2)),
      );
    const double dash = 5;
    const double gap = 4;
    for (final PathMetric metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + dash), paint);
        distance += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedStadiumPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Tek sefer / Her hafta segmenti.
class _RepeatSegment extends StatelessWidget {
  const _RepeatSegment({required this.weekly, required this.onChanged});

  final bool weekly;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget option(String label, bool value) {
      final bool on = weekly == value;
      return Expanded(
        child: Semantics(
          button: true,
          selected: on,
          child: Material(
            color: on ? AppColors.surface : Colors.transparent,
            elevation: on ? 1 : 0,
            shadowColor: AppColors.primary.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(9),
            child: InkWell(
              borderRadius: BorderRadius.circular(9),
              onTap: () => onChanged(value),
              child: SizedBox(
                height: 44,
                child: Center(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: on ? FontWeight.w800 : FontWeight.w600,
                      color: on ? AppColors.primary : AppColors.textBody,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.tabBackground,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: <Widget>[
          option('Tek sefer', false),
          option('Her hafta', true),
        ],
      ),
    );
  }
}

class _DayButton extends StatelessWidget {
  const _DayButton({
    required this.day,
    required this.selected,
    required this.onTap,
  });

  /// 1=Pzt … 7=Paz.
  final int day;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final DateTime sample = DateTime(2024, 1, day); // 1 Ocak 2024 Pazartesi
    return Semantics(
      button: true,
      selected: selected,
      label: SchedulingFormat.weekdayLong(sample),
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: selected ? AppColors.primary : AppColors.surface,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: SizedBox(
            height: 44,
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  _dayShort[day - 1],
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: selected ? AppColors.surface : AppColors.textPrimary,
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

class _ReminderButton extends StatelessWidget {
  const _ReminderButton({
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
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: SizedBox(
            height: 44,
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: selected
                          ? AppColors.surface
                          : AppColors.textPrimary,
                    ),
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

class _LabeledPicker extends StatelessWidget {
  const _LabeledPicker({
    required this.label,
    required this.value,
    required this.onTap,
    this.large = false,
    this.invalid = false,
    this.warning = false,
    this.placeholder = false,
  });

  final String label;
  final String value;
  final VoidCallback onTap;
  final bool large;

  /// Hata (kırmızı) kenarlığı; [warning]'den önceliklidir.
  final bool invalid;

  /// Çakışma (amber) kenarlığı.
  final bool warning;
  final bool placeholder;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // Alan kendi Semantics etiketini taşır; görünür etiket iki kez okunmasın.
        ExcludeSemantics(
          child: Text(
            label,
            style: _labelStyle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(height: 8),
        _PickerField(
          label: label,
          value: value,
          onTap: onTap,
          large: large,
          invalid: invalid,
          warning: warning,
          placeholder: placeholder,
        ),
      ],
    );
  }
}

/// Dokunulunca tarih/saat seçici açan alan.
class _PickerField extends StatelessWidget {
  const _PickerField({
    required this.label,
    required this.value,
    required this.onTap,
    this.large = false,
    this.invalid = false,
    this.warning = false,
    this.placeholder = false,
  });

  final String label;
  final String value;
  final VoidCallback onTap;
  final bool large;

  /// Hata (kırmızı) kenarlığı; [warning]'den önceliklidir.
  final bool invalid;

  /// Çakışma (amber) kenarlığı.
  final bool warning;
  final bool placeholder;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      value: value,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: invalid
                ? AppColors.error
                : (warning ? AppColors.amber : AppColors.border),
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: SizedBox(
            height: large ? 52 : 48,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: large ? 18 : 15,
                    fontWeight: large ? FontWeight.w700 : FontWeight.w600,
                    color: placeholder
                        ? AppColors.textSecondary
                        : AppColors.textPrimary,
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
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
