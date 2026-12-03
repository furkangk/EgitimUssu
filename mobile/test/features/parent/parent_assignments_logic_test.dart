import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/assignments/parent_assignments_logic.dart';
import 'package:flutter_test/flutter_test.dart';

// Perşembe 26 Kasım 2026, 14:00 (yerel).
final _now = DateTime(2026, 11, 26, 14);

DateTime _due(int days, {int hour = 23, int minute = 0}) =>
    DateTime(_now.year, _now.month, _now.day + days, hour, minute).toUtc();

ChildAssignmentItem _item(
  String id, {
  String status = 'Pending',
  int? dueIn,
  DateTime? created,
  DateTime? submitted,
  DateTime? graded,
  bool isLate = false,
  int? score,
  String title = '',
}) => ChildAssignmentItem(
  id: id,
  title: title.isEmpty ? id : title,
  createdOnUtc: created ?? DateTime.utc(2026, 11, 20),
  status: status,
  dueDateUtc: dueIn == null ? null : _due(dueIn),
  submittedOnUtc: submitted,
  gradedOnUtc: graded,
  isLate: isLate,
  score: score,
);

void main() {
  group('faz', () {
    test('beş durum eşlenir, iptal ve bilinmeyen null', () {
      expect(childAssignmentPhaseOf('Pending'), ChildAssignmentPhase.todo);
      expect(
        childAssignmentPhaseOf('InProgress'),
        ChildAssignmentPhase.withTeacher,
      );
      expect(
        childAssignmentPhaseOf('Completed'),
        ChildAssignmentPhase.withTeacher,
      );
      expect(
        childAssignmentPhaseOf('ReturnedForRevision'),
        ChildAssignmentPhase.revision,
      );
      expect(childAssignmentPhaseOf('Approved'), ChildAssignmentPhase.approved);
      expect(childAssignmentPhaseOf('Cancelled'), isNull);
      expect(childAssignmentPhaseOf('Garip'), isNull);
    });
  });

  group('gün farkı', () {
    test('yerel takvim günüyle sayılır; tarihsiz null', () {
      expect(childDaysUntilDue(_item('a', dueIn: 0), _now), 0);
      expect(childDaysUntilDue(_item('a', dueIn: 3), _now), 3);
      expect(childDaysUntilDue(_item('a', dueIn: -2), _now), -2);
      expect(childDaysUntilDue(_item('a'), _now), isNull);
    });

    test('23:30 son günü ertesi 00:10 itibarıyla 1 gün geçmiştir', () {
      final item = ChildAssignmentItem(
        id: 'x',
        title: 'x',
        createdOnUtc: DateTime.utc(2026, 11, 1),
        status: 'Pending',
        dueDateUtc: DateTime(2026, 11, 26, 23, 30).toUtc(),
      );
      expect(childDaysUntilDue(item, DateTime(2026, 11, 27, 0, 10)), -1);
      expect(childDaysUntilDue(item, DateTime(2026, 11, 26, 23, 50)), 0);
    });
  });

  group('gruplama', () {
    final items = <ChildAssignmentItem>[
      _item('later4', dueIn: 4),
      _item('week3', status: 'ReturnedForRevision', dueIn: 3),
      _item('overdue', dueIn: -1),
      _item('today', dueIn: 0),
      _item('undatedOld', created: DateTime.utc(2026, 11, 10)),
      _item('undatedNew', created: DateTime.utc(2026, 11, 22)),
      _item(
        'teacherOld',
        status: 'InProgress',
        dueIn: 1,
        submitted: DateTime.utc(2026, 11, 23),
      ),
      _item(
        'teacherNew',
        status: 'Completed',
        submitted: DateTime.utc(2026, 11, 25),
      ),
      _item(
        'approvedOld',
        status: 'Approved',
        submitted: DateTime.utc(2026, 11, 18),
      ),
      _item(
        'approvedNew',
        status: 'Approved',
        submitted: DateTime.utc(2026, 11, 10),
        graded: DateTime.utc(2026, 11, 24),
      ),
      _item('overdue2', dueIn: -3),
    ];

    test('sabit sırada boş olmayan gruplar; 3 gün Bu hafta, 4 gün Sonra', () {
      final sections = groupChildAssignments(items, _now);
      final byGroup = <ParentAssignmentGroup, List<String>>{
        for (final e in sections.groups)
          e.key: e.value.map((i) => i.id).toList(),
      };
      expect(byGroup.keys.toList(), <ParentAssignmentGroup>[
        ParentAssignmentGroup.overdue,
        ParentAssignmentGroup.thisWeek,
        ParentAssignmentGroup.later,
        ParentAssignmentGroup.undated,
        ParentAssignmentGroup.withTeacher,
      ]);
      expect(byGroup[ParentAssignmentGroup.overdue], ['overdue2', 'overdue']);
      expect(byGroup[ParentAssignmentGroup.thisWeek], ['today', 'week3']);
      expect(byGroup[ParentAssignmentGroup.later], ['later4']);
      expect(byGroup[ParentAssignmentGroup.undated], [
        'undatedNew',
        'undatedOld',
      ]);
      expect(byGroup[ParentAssignmentGroup.withTeacher], [
        'teacherNew',
        'teacherOld',
      ]);
      // Onaylılar: puanlanma → teslim → veriliş anına göre en yeni önce.
      expect(sections.approved.map((i) => i.id), [
        'approvedNew',
        'approvedOld',
      ]);
      expect(sections.isEmpty, isFalse);
    });

    test('boş liste boş bölümler verir', () {
      final sections = groupChildAssignments(const [], _now);
      expect(sections.groups, isEmpty);
      expect(sections.approved, isEmpty);
      expect(sections.isEmpty, isTrue);
    });

    test('sayılar: gecikti / yapacak / öğretmende / onaylandı', () {
      final c = countChildAssignments(items, _now);
      expect(c.overdue, 2);
      expect(c.todo, 5);
      expect(c.withTeacher, 2);
      expect(c.approved, 2);
      expect(c.total, items.length);
    });
  });

  group('satır göreli metni', () {
    ChildRowRelative rel(ChildAssignmentItem i) => childRowRelative(i, _now);

    test('yapacak ödevlerde son güne göre', () {
      expect(rel(_item('a', dueIn: -2)).kind, ChildRelativeKind.daysPast);
      expect(rel(_item('a', dueIn: -2)).days, 2);
      expect(rel(_item('a', dueIn: 0)).kind, ChildRelativeKind.today);
      expect(rel(_item('a', dueIn: 1)).kind, ChildRelativeKind.tomorrow);
      final weekday = rel(_item('a', dueIn: 3));
      expect(weekday.kind, ChildRelativeKind.weekday);
      expect(weekday.day, DateTime(2026, 11, 29));
      expect(rel(_item('a', dueIn: 6)).kind, ChildRelativeKind.daysLeft);
      expect(rel(_item('a', dueIn: 6)).days, 6);
      expect(rel(_item('a')).kind, ChildRelativeKind.none);
      expect(
        rel(_item('a', status: 'ReturnedForRevision', dueIn: -1)).kind,
        ChildRelativeKind.daysPast,
      );
    });

    test('öğretmendekinde teslim günü, onaylıda yok', () {
      final at = DateTime.utc(2026, 11, 24, 18, 10);
      final r = rel(_item('a', status: 'InProgress', dueIn: 2, submitted: at));
      expect(r.kind, ChildRelativeKind.submittedOn);
      expect(r.day, at);
      expect(rel(_item('a', status: 'Completed')).kind, ChildRelativeKind.none);
      expect(
        rel(_item('a', status: 'Approved', dueIn: -1)).kind,
        ChildRelativeKind.none,
      );
    });
  });

  group('tarih karosu tonu', () {
    test('aciliyet yalnız yapacak ödevlerde', () {
      expect(childDueTone(_item('a', dueIn: -1), _now), ChildDueTone.overdue);
      expect(childDueTone(_item('a', dueIn: 0), _now), ChildDueTone.soon);
      expect(childDueTone(_item('a', dueIn: 1), _now), ChildDueTone.soon);
      expect(childDueTone(_item('a', dueIn: 2), _now), ChildDueTone.upcoming);
      expect(
        childDueTone(_item('a', status: 'InProgress', dueIn: -1), _now),
        ChildDueTone.neutral,
      );
      expect(childDueTone(_item('a'), _now), ChildDueTone.undated);
    });
  });

  group('durum bandı', () {
    ChildStatusBand band(ChildAssignmentItem i) => childStatusBand(i, _now);

    test('yapacak ödevin son güne göre bandı', () {
      expect(band(_item('a')).kind, ChildBandKind.noDue);
      final overdue = band(_item('a', dueIn: -2));
      expect(overdue.kind, ChildBandKind.overdue);
      expect(overdue.days, 2);
      expect(overdue.dueDay, DateTime(2026, 11, 24));
      expect(band(_item('a', dueIn: 0)).kind, ChildBandKind.dueToday);
      expect(band(_item('a', dueIn: 1)).kind, ChildBandKind.dueTomorrow);
      final later = band(_item('a', dueIn: 5));
      expect(later.kind, ChildBandKind.dueLater);
      expect(later.days, 5);
      expect(later.dueDay, DateTime(2026, 12, 1));
    });

    test('düzeltme, öğretmende ve onay bantları', () {
      final revision = band(
        _item('a', status: 'ReturnedForRevision', dueIn: 2),
      );
      expect(revision.kind, ChildBandKind.revision);
      expect(revision.days, 2);
      expect(revision.dueDay, DateTime(2026, 11, 28));
      final at = DateTime.utc(2026, 11, 24, 18);
      final submitted = band(_item('a', status: 'InProgress', submitted: at));
      expect(submitted.kind, ChildBandKind.submitted);
      expect(submitted.at, at);
      expect(
        band(_item('a', status: 'Completed', submitted: at)).kind,
        ChildBandKind.completedNoFile,
      );
      final graded = DateTime.utc(2026, 11, 25);
      final approved = band(
        _item('a', status: 'Approved', graded: graded, score: 85),
      );
      expect(approved.kind, ChildBandKind.approved);
      expect(approved.at, graded);
      expect(band(_item('a', status: 'Approved')).at, isNull);
    });
  });

  group('haplar', () {
    test('düzeltme, dosyasız, onay, puan ve geç teslim', () {
      expect(
        childAssignmentChips(
          _item('a', status: 'ReturnedForRevision', isLate: true),
        ),
        [ChildAssignmentChip.revision],
      );
      expect(childAssignmentChips(_item('a', status: 'Completed')), [
        ChildAssignmentChip.noFile,
      ]);
      expect(
        childAssignmentChips(_item('a', status: 'Completed', isLate: true)),
        [ChildAssignmentChip.noFile, ChildAssignmentChip.late],
      );
      expect(childAssignmentChips(_item('a', status: 'Approved', score: 85)), [
        ChildAssignmentChip.approved,
        ChildAssignmentChip.score,
      ]);
      expect(
        childAssignmentChips(_item('a', status: 'Approved', isLate: true)),
        [ChildAssignmentChip.approved, ChildAssignmentChip.late],
      );
      expect(childAssignmentChips(_item('a', isLate: true)), isEmpty);
    });
  });

  group('Türkçe iyelik eki', () {
    test('ünlü uyumu ve ünlüyle biten ad', () {
      const cases = <String, String>{
        'Elif': 'in',
        'Can': 'ın',
        'Ali': 'nin',
        'Defne': 'nin',
        'Zeynep': 'in',
        'Mert': 'in',
        'Oğuz': 'un',
        'Göktürk': 'ün',
        'Ayşe': 'nin',
        'Umut': 'un',
        'İpek': 'in',
        'Işık': 'ın',
        'Burak': 'ın',
        'Mustafa': 'nın',
        'Yusuf': 'un',
        'Ömür': 'ün',
        'Doruk': 'un',
        'Duru': 'nun',
        'Öykü': 'nün',
        'ELİF': 'in',
      };
      for (final e in cases.entries) {
        expect(turkishGenitiveSuffix(e.key), e.value, reason: e.key);
      }
    });

    test('ünlüsüz adda varsayılan in', () {
      expect(turkishGenitiveSuffix('Brk'), 'in');
    });
  });

  test('yerel büyük harf: Türkçede i → İ', () {
    expect(localeUpper('Nis', 'tr'), 'NİS');
    expect(localeUpper('Eki', 'tr'), 'EKİ');
    expect(localeUpper('Kas', 'tr'), 'KAS');
    expect(localeUpper('Nov', 'en'), 'NOV');
  });

  test('çocuğun ilk adı: boşsa null', () {
    expect(childFirstName('Elif Yılmaz'), 'Elif');
    expect(childFirstName('  Can '), 'Can');
    expect(childFirstName(''), isNull);
    expect(childFirstName(null), isNull);
  });
}
