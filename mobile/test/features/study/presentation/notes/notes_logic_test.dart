import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/notes/notes_logic.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

StudyNote n(String id, DateTime u, {String title = 't', String body = 'b'}) =>
    StudyNote(id: id, title: title, body: body, updatedOnUtc: u);

void main() {
  late AppLocalizations l10n;
  final now = DateTime(2026, 11, 26, 15, 40);

  setUpAll(() async {
    await initializeDateFormatting('tr');
    l10n = lookupAppLocalizations(const Locale('tr'));
  });

  test('groupBoundaries', () {
    expect(noteGroupOf(DateTime(2026, 11, 26), now), NoteGroup.today);
    expect(
      noteGroupOf(DateTime(2026, 11, 25, 23, 59), now),
      NoteGroup.thisWeek,
    );
    expect(noteGroupOf(DateTime(2026, 11, 23, 8), now), NoteGroup.thisWeek);
    expect(noteGroupOf(DateTime(2026, 11, 22, 23), now), NoteGroup.earlier);
    expect(noteGroupOf(DateTime(2026, 11, 27, 10), now), NoteGroup.today);
    expect(
      noteGroupOf(DateTime(2026, 11, 22), DateTime(2026, 11, 23, 9)),
      NoteGroup.earlier,
    );
  });

  test('rowLabels', () {
    expect(noteRowLabel(DateTime(2026, 11, 26, 14, 20), now, l10n), '14:20');
    expect(noteRowLabel(DateTime(2026, 11, 25), now, l10n), 'Dün');
    expect(noteRowLabel(DateTime(2026, 11, 24), now, l10n), 'Salı');
    expect(noteRowLabel(DateTime(2026, 11, 21), now, l10n), '21 Kas');
    expect(noteRowLabel(DateTime(2025, 1, 3), now, l10n), '3 Oca 2025');
    expect(
      noteRowLabel(DateTime(2026, 11, 22), DateTime(2026, 11, 23, 9), l10n),
      'Dün',
    );
  });

  test('stampLabels', () {
    expect(
      noteStampLabel(DateTime(2026, 11, 26, 14, 20), now, l10n),
      'bugün 14:20',
    );
    expect(
      noteStampLabel(DateTime(2026, 11, 25, 21, 5), now, l10n),
      'dün 21:05',
    );
    expect(
      noteStampLabel(DateTime(2026, 11, 24, 20, 40), now, l10n),
      '24 Kas 20:40',
    );
  });

  test('foldAndSearch', () {
    expect(foldTr('İSTANBUL'), 'istanbul');
    expect(foldTr('ŞEKER Işık'), 'seker isik');
    expect(
      noteMatches(
        n('1', DateTime.utc(2026), body: 'Sürtünmeli yüzey'),
        'surtun',
      ),
      isTrue,
    );
    expect(noteMatches(n('1', DateTime.utc(2026)), '  '), isTrue);
    expect(noteMatches(n('1', DateTime.utc(2026)), 'zzz'), isFalse);
  });

  test('abbrevAndPalette', () {
    expect(subjectAbbrev('Matematik'), 'Ma');
    expect(subjectAbbrev('türkçe'), 'Tü');
    expect(subjectAbbrev('ilahiyat'), 'İl');
    expect(
      subjectPaletteIndex('Matematik'),
      subjectPaletteIndex(' matematik '),
    );
    for (final s in ['Matematik', 'Fizik', 'Kimya', 'Tarih', 'x', 'Ç']) {
      expect(subjectPaletteIndex(s), inInclusiveRange(0, 5));
    }
  });

  test('subjectOptionsOrder', () {
    expect(
      noteSubjectOptions(
        catalog: ['Matematik', 'Fizik'],
        noteSubjects: ['fizik', 'Kimya', null, ''],
        extras: ['Tarih'],
      ),
      ['Matematik', 'Fizik', 'Kimya', 'Tarih'],
    );
  });

  test('firstLineSkipsBlank', () {
    expect(noteFirstLine('\n\n  Çarpım kuralı \nikinci'), 'Çarpım kuralı');
    expect(noteFirstLine('  \n '), '');
  });

  test('sortByUpdatedThenId', () {
    final a = n('a', DateTime.utc(2026, 1, 1));
    final b = n('b', DateTime.utc(2026, 1, 2));
    final c = n('c', DateTime.utc(2026, 1, 2));
    expect(sortNotes([a, b, c]).map((e) => e.id), ['c', 'b', 'a']);
  });
}
