import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

/// Notların liste gruplaması (§4).
enum NoteGroup { today, thisWeek, earlier }

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

/// Hafta pazartesi başlar; gelecekteki zamanlar bugün sayılır.
NoteGroup noteGroupOf(DateTime updatedLocal, DateTime nowLocal) {
  final today = _day(nowLocal);
  if (!updatedLocal.isBefore(today)) return NoteGroup.today;
  final weekStart = DateTime(
    today.year,
    today.month,
    today.day - (today.weekday - 1),
  );
  if (!updatedLocal.isBefore(weekStart)) return NoteGroup.thisWeek;
  return NoteGroup.earlier;
}

bool _isToday(DateTime u, DateTime now) => !u.isBefore(_day(now));

bool _isYesterday(DateTime u, DateTime now) {
  final today = _day(now);
  final yesterday = DateTime(today.year, today.month, today.day - 1);
  return !u.isBefore(yesterday) && u.isBefore(today);
}

String _hm(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

String _date(DateTime u, DateTime now, AppLocalizations l10n) {
  final pattern = u.year == now.year ? 'd MMM' : 'd MMM y';
  return DateFormat(pattern, l10n.localeName).format(u);
}

/// Liste satırının sağındaki etiket (§4).
String noteRowLabel(
  DateTime updatedLocal,
  DateTime nowLocal,
  AppLocalizations l10n,
) {
  if (_isToday(updatedLocal, nowLocal)) return _hm(updatedLocal);
  if (_isYesterday(updatedLocal, nowLocal)) return l10n.notes_yesterdayCap;
  if (noteGroupOf(updatedLocal, nowLocal) == NoteGroup.thisWeek) {
    return DateFormat('EEEE', l10n.localeName).format(updatedLocal);
  }
  return _date(updatedLocal, nowLocal, l10n);
}

/// Durum satırındaki zaman damgası (§4).
String noteStampLabel(
  DateTime updatedLocal,
  DateTime nowLocal,
  AppLocalizations l10n,
) {
  if (_isToday(updatedLocal, nowLocal)) {
    return '${l10n.notes_today} ${_hm(updatedLocal)}';
  }
  if (_isYesterday(updatedLocal, nowLocal)) {
    return '${l10n.notes_yesterday} ${_hm(updatedLocal)}';
  }
  return '${_date(updatedLocal, nowLocal, l10n)} ${_hm(updatedLocal)}';
}

const _foldMap = <String, String>{
  'ı': 'i',
  'ş': 's',
  'ğ': 'g',
  'ü': 'u',
  'ö': 'o',
  'ç': 'c',
  'â': 'a',
  'î': 'i',
  'û': 'u',
};

/// Türkçe harfleri katlayan arama normalleştirmesi (§5).
String foldTr(String s) {
  final lowered = s.replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase();
  final buf = StringBuffer();
  for (final c in lowered.replaceAll('\u0307', '').characters) {
    buf.write(_foldMap[c] ?? c);
  }
  return buf.toString();
}

bool noteMatches(StudyNote note, String query) {
  final q = foldTr(query.trim());
  if (q.isEmpty) return true;
  return foldTr(note.title).contains(q) ||
      foldTr(note.body).contains(q) ||
      foldTr(note.subject ?? '').contains(q) ||
      foldTr(note.topic ?? '').contains(q);
}

List<StudyNote> sortNotes(Iterable<StudyNote> notes) {
  final list = notes.toList();
  list.sort((a, b) {
    final c = b.updatedOnUtc.compareTo(a.updatedOnUtc);
    return c != 0 ? c : b.id.compareTo(a.id);
  });
  return list;
}

String noteFirstLine(String body) {
  for (final line in body.split('\n')) {
    final t = line.trim();
    if (t.isNotEmpty) return t;
  }
  return '';
}

String _upperTr(String c) => switch (c) {
  'i' => 'İ',
  'ı' => 'I',
  _ => c.toUpperCase(),
};

/// Kırpılmış ders adının ilk iki harfi; ilk harf Türkçe kuralla büyük (§6).
String subjectAbbrev(String subject) {
  final chars = subject.trim().characters.take(2).toList();
  if (chars.isEmpty) return '';
  return _upperTr(chars.first) + chars.skip(1).join();
}

/// Ders adından kararlı 0..5 palet indeksi (§6).
int subjectPaletteIndex(String subject) {
  var sum = 0;
  for (final u in foldTr(subject.trim()).codeUnits) {
    sum += u;
  }
  return sum % 6;
}

/// Ders seçenekleri (§8, 1–3). "Ders yok" arayüzde eklenir.
List<String> noteSubjectOptions({
  required List<String> catalog,
  required Iterable<String?> noteSubjects,
  Iterable<String?> extras = const [],
}) {
  final seen = <String>{};
  final result = <String>[];

  bool add(String? raw) {
    final t = raw?.trim() ?? '';
    if (t.isEmpty || !seen.add(foldTr(t))) return false;
    result.add(t);
    return true;
  }

  catalog.forEach(add);
  final fromNotes = <String>[];
  for (final raw in noteSubjects) {
    final t = raw?.trim() ?? '';
    if (t.isEmpty || !seen.add(foldTr(t))) continue;
    fromNotes.add(t);
  }
  fromNotes.sort((a, b) => foldTr(a).compareTo(foldTr(b)));
  result.addAll(fromNotes);
  extras.forEach(add);
  return result;
}
