import 'package:egitim_ussu_mobile/features/assignments/domain/assignment_contracts.dart';
import 'package:egitim_ussu_mobile/features/assignments/presentation/student/assignment_logic.dart';
import 'package:flutter_test/flutter_test.dart';

/// Bugün: Perşembe 26 Kasım 2026, 15:40 (yerel).
final DateTime now = DateTime(2026, 11, 26, 15, 40);

DateTime dueOn(int day, {int month = 11}) =>
    DateTime(2026, month, day, 23, 59).toUtc();

AssignmentItem item(
  String id, {
  String status = 'Pending',
  DateTime? due,
  List<AssignmentSubmissionVersion> versions =
      const <AssignmentSubmissionVersion>[],
  String? feedback,
  int? score,
  DateTime? submittedOn,
  DateTime? created,
  bool isLate = false,
}) => AssignmentItem(
  id: id,
  title: id,
  description: '',
  status: status,
  dueDateUtc: due,
  submissionVersions: versions,
  teacherFeedback: feedback,
  score: score,
  submittedOnUtc: submittedOn,
  createdOnUtc: created,
  isLate: isLate,
);

AssignmentSubmissionVersion version(
  int n,
  DateTime at, {
  String? file,
  String? feedback,
  bool late = false,
}) => AssignmentSubmissionVersion(
  number: n,
  submittedOnUtc: at,
  fileName: file,
  attachmentUrl: file == null ? null : '/api/assignments/x/attachment',
  teacherFeedback: feedback,
  isLate: late,
);

void main() {
  group('assignmentPhase', () {
    test('durumları sıra kimde fazına çevirir', () {
      expect(assignmentPhase('Pending'), AssignmentPhase.todo);
      expect(assignmentPhase('ReturnedForRevision'), AssignmentPhase.todo);
      expect(assignmentPhase(null), AssignmentPhase.todo);
      expect(assignmentPhase('InProgress'), AssignmentPhase.withTeacher);
      expect(assignmentPhase('Completed'), AssignmentPhase.withTeacher);
      expect(assignmentPhase('Approved'), AssignmentPhase.done);
      expect(assignmentPhase('Cancelled'), AssignmentPhase.done);
    });
  });

  group('groupAssignments', () {
    test('son güne göre gruplar, boş grubu atlar, bitenleri ayırır', () {
      final s = groupAssignments(<AssignmentItem>[
        item('newton', due: dueOn(2, month: 12)),
        item('turev', due: dueOn(27)),
        item('kelime', due: dueOn(25)),
        item('limit', status: 'ReturnedForRevision', due: dueOn(28)),
        item('okuma'),
        item(
          'polinom',
          status: 'InProgress',
          due: dueOn(25),
          versions: <AssignmentSubmissionVersion>[
            version(1, DateTime.utc(2026, 11, 25, 19, 40), file: 'p.jpg'),
          ],
        ),
        item(
          'kuvvet',
          status: 'Completed',
          due: dueOn(24),
          versions: <AssignmentSubmissionVersion>[
            version(1, DateTime.utc(2026, 11, 23, 16, 5)),
          ],
        ),
        item('fonksiyon', status: 'Approved', score: 85),
        item('iptal', status: 'Cancelled'),
      ], now);

      expect(s.groups.map((e) => e.key), <AssignmentGroup>[
        AssignmentGroup.overdue,
        AssignmentGroup.thisWeek,
        AssignmentGroup.later,
        AssignmentGroup.undated,
        AssignmentGroup.withTeacher,
      ]);
      List<String> ids(AssignmentGroup g) => s.groups
          .firstWhere((e) => e.key == g)
          .value
          .map((x) => x.id!)
          .toList();
      expect(ids(AssignmentGroup.overdue), <String>['kelime']);
      expect(ids(AssignmentGroup.thisWeek), <String>['turev', 'limit']);
      expect(ids(AssignmentGroup.later), <String>['newton']);
      expect(ids(AssignmentGroup.undated), <String>['okuma']);
      expect(ids(AssignmentGroup.withTeacher), <String>['polinom', 'kuvvet']);
      expect(
        s.done.map((x) => x.id),
        containsAll(<String>['fonksiyon', 'iptal']),
      );
    });

    test(
      'Pazar günü "Bu hafta" yalnız bugündür; Pazartesi "Sonra"ya düşer',
      () {
        final sunday = DateTime(2026, 11, 29, 10);
        final s = groupAssignments(<AssignmentItem>[
          item('bugun', due: dueOn(29)),
          item('pzt', due: dueOn(30)),
        ], sunday);
        expect(s.groups.first.key, AssignmentGroup.thisWeek);
        expect(s.groups.first.value.single.id, 'bugun');
        expect(s.groups.last.key, AssignmentGroup.later);
      },
    );

    test('hiç ödev yoksa boştur', () {
      expect(groupAssignments(const <AssignmentItem>[], now).isEmpty, isTrue);
    });
  });

  group('relativeDue ve karo tonu', () {
    test('yapılacak ödevde göreli gün', () {
      expect(
        relativeDue(item('a', due: dueOn(25)), now).kind,
        RelativeDueKind.daysPast,
      );
      expect(relativeDue(item('a', due: dueOn(25)), now).days, 1);
      expect(
        relativeDue(item('a', due: dueOn(26)), now).kind,
        RelativeDueKind.today,
      );
      expect(
        relativeDue(item('a', due: dueOn(27)), now).kind,
        RelativeDueKind.tomorrow,
      );
      final sat = relativeDue(item('a', due: dueOn(28)), now);
      expect(sat.kind, RelativeDueKind.weekday);
      expect(sat.day!.weekday, DateTime.saturday);
      final later = relativeDue(item('a', due: dueOn(2, month: 12)), now);
      expect(later.kind, RelativeDueKind.daysLeft);
      expect(later.days, 6);
      expect(relativeDue(item('a'), now).kind, RelativeDueKind.none);
    });

    test('öğretmendeki ödevde son teslim günü', () {
      final r = relativeDue(
        item(
          'p',
          status: 'InProgress',
          submittedOn: DateTime.utc(2026, 11, 25, 19),
        ),
        now,
      );
      expect(r.kind, RelativeDueKind.submittedOn);
      expect(r.day, DateTime.utc(2026, 11, 25, 19));
    });

    test('karo tonu', () {
      expect(dueTileTone(item('a', due: dueOn(25)), now), DueTileTone.overdue);
      expect(dueTileTone(item('a', due: dueOn(27)), now), DueTileTone.soon);
      expect(dueTileTone(item('a', due: dueOn(28)), now), DueTileTone.upcoming);
      expect(dueTileTone(item('a'), now), DueTileTone.undated);
      expect(
        dueTileTone(item('a', status: 'InProgress', due: dueOn(25)), now),
        DueTileTone.neutral,
      );
    });
  });

  group('assignmentChips', () {
    test('düzeltme, dosyasız, onay + puan, geç teslim, iptal', () {
      expect(
        assignmentChips(item('a', status: 'ReturnedForRevision')),
        <AssignmentChip>[AssignmentChip.revision],
      );
      expect(assignmentChips(item('a', status: 'Completed')), <AssignmentChip>[
        AssignmentChip.noFile,
      ]);
      expect(
        assignmentChips(
          item(
            'a',
            status: 'Approved',
            score: 85,
            versions: <AssignmentSubmissionVersion>[
              version(1, DateTime.utc(2026, 11, 22), file: 'd.jpg', late: true),
            ],
          ),
        ),
        <AssignmentChip>[
          AssignmentChip.approved,
          AssignmentChip.score,
          AssignmentChip.late,
        ],
      );
      expect(assignmentChips(item('a', status: 'Cancelled')), <AssignmentChip>[
        AssignmentChip.cancelled,
      ]);
      expect(assignmentChips(item('a', due: dueOn(25))), isEmpty);
    });
  });

  group('statusBand', () {
    test('bekleyen ödevde son güne göre', () {
      expect(statusBand(item('a'), now).kind, StatusBandKind.noDue);
      final over = statusBand(item('a', due: dueOn(25)), now);
      expect(over.kind, StatusBandKind.overdue);
      expect(over.days, 1);
      expect(
        statusBand(item('a', due: dueOn(26)), now).kind,
        StatusBandKind.dueToday,
      );
      expect(
        statusBand(item('a', due: dueOn(27)), now).kind,
        StatusBandKind.dueTomorrow,
      );
      final later = statusBand(item('a', due: dueOn(2, month: 12)), now);
      expect(later.kind, StatusBandKind.dueLater);
      expect(later.days, 6);
      expect(later.dueDay, DateTime(2026, 12, 2));
    });

    test('diğer durumlar', () {
      expect(
        statusBand(
          item('a', status: 'ReturnedForRevision', due: dueOn(28)),
          now,
        ).kind,
        StatusBandKind.revision,
      );
      expect(
        statusBand(item('a', status: 'InProgress'), now).kind,
        StatusBandKind.submitted,
      );
      expect(
        statusBand(item('a', status: 'Completed'), now).kind,
        StatusBandKind.completedNoFile,
      );
      expect(
        statusBand(item('a', status: 'Approved'), now).kind,
        StatusBandKind.approved,
      );
      expect(
        statusBand(item('a', status: 'Cancelled'), now).kind,
        StatusBandKind.cancelled,
      );
    });
  });

  group('assignmentSteps', () {
    const cur = AssignmentStepState.current;
    const up = AssignmentStepState.upcoming;
    const done = AssignmentStepState.done;

    test('bekleyen ödev: ilk adım şimdi, son güne göre ton', () {
      final later = assignmentSteps(item('a', due: dueOn(2, month: 12)), now)!;
      expect(later.states, <AssignmentStepState>[cur, up, up]);
      expect(later.tone, AssignmentStepTone.primary);
      expect(later.firstIsRevision, isFalse);
      expect(
        assignmentSteps(item('a', due: dueOn(27)), now)!.tone,
        AssignmentStepTone.urgent,
      );
      expect(
        assignmentSteps(item('a', due: dueOn(25)), now)!.tone,
        AssignmentStepTone.urgent,
      );
      expect(
        assignmentSteps(item('a'), now)!.tone,
        AssignmentStepTone.primary,
        reason: 'tarihsiz ödev acil değil',
      );
    });

    test('düzeltme istenen ödev: ilk adım Düzeltme tonunda', () {
      final t = assignmentSteps(
        item('a', status: 'ReturnedForRevision', due: dueOn(27)),
        now,
      )!;
      expect(t.states, <AssignmentStepState>[cur, up, up]);
      expect(t.tone, AssignmentStepTone.revision);
      expect(t.firstIsRevision, isTrue);
    });

    test('öğretmende: ikinci adım şimdi', () {
      for (final s in <String>['InProgress', 'Completed']) {
        final t = assignmentSteps(item('a', status: s), now)!;
        expect(t.states, <AssignmentStepState>[done, cur, up], reason: s);
        expect(t.tone, AssignmentStepTone.reviewing, reason: s);
      }
    });

    test('onaylı: üç adım bitti; iptalde yol yok', () {
      final t = assignmentSteps(item('a', status: 'Approved'), now)!;
      expect(t.states, <AssignmentStepState>[done, done, done]);
      expect(t.tone, AssignmentStepTone.approved);
      expect(assignmentSteps(item('a', status: 'Cancelled'), now), isNull);
    });
  });

  group('teacherNote', () {
    test('düzeltmede ödevin notu, yoksa son sürümün notu', () {
      final a = teacherNote(
        item('a', status: 'ReturnedForRevision', feedback: ' Ekle. '),
      )!;
      expect(a.kind, TeacherNoteKind.revision);
      expect(a.text, 'Ekle.');

      final b = teacherNote(
        item(
          'a',
          status: 'ReturnedForRevision',
          versions: <AssignmentSubmissionVersion>[
            version(1, DateTime.utc(2026, 11, 24), feedback: 'Sürüm notu'),
          ],
        ),
      )!;
      expect(b.kind, TeacherNoteKind.revision);
      expect(b.text, 'Sürüm notu');
    });

    test('onayda yalnız not varsa; diğer durumlarda yok', () {
      final a = teacherNote(
        item('a', status: 'Approved', feedback: 'Çok iyi.'),
      )!;
      expect(a.kind, TeacherNoteKind.approved);
      expect(a.text, 'Çok iyi.');
      expect(teacherNote(item('a', status: 'Approved')), isNull);
      expect(teacherNote(item('a', feedback: 'eski not')), isNull);
      expect(
        teacherNote(item('a', status: 'InProgress', feedback: 'x')),
        isNull,
      );
    });
  });

  group('versionFeedback', () {
    test('yalnız son olmayan sürümün notu', () {
      final versions = <AssignmentSubmissionVersion>[
        version(1, DateTime.utc(2026, 11, 24), feedback: 'Düzelt'),
        version(2, DateTime.utc(2026, 11, 25), feedback: 'x'),
        version(3, DateTime.utc(2026, 11, 26), feedback: '  '),
      ];
      expect(versionFeedback(versions, 0), 'Düzelt');
      expect(versionFeedback(versions, 1), 'x');
      expect(versionFeedback(versions, 2), isNull, reason: 'son sürüm');
      expect(
        versionFeedback(<AssignmentSubmissionVersion>[
          version(1, DateTime.utc(2026, 11, 24), feedback: '  '),
          version(2, DateTime.utc(2026, 11, 25)),
        ], 0),
        isNull,
        reason: 'boş not',
      );
    });
  });

  test('sürümsüz eski kayıtta teslim anından tek dosyasız sürüm türetilir', () {
    final versions = effectiveVersions(
      item(
        'eski',
        status: 'Completed',
        submittedOn: DateTime.utc(2026, 11, 23, 16),
      ),
    );
    expect(versions, hasLength(1));
    expect(versions.first.number, 1);
    expect(versions.first.hasFile, isFalse);
  });

  group('assignmentActions', () {
    test('backend geçiş tablosuyla uyumlu işlemler', () {
      final pending = assignmentActions(item('a'));
      expect(pending.canUpload && pending.canComplete, isTrue);
      expect(pending.isRevisionUpload, isFalse);

      final returned = assignmentActions(
        item('a', status: 'ReturnedForRevision'),
      );
      expect(returned.canUpload, isTrue);
      expect(returned.isRevisionUpload, isTrue);
      expect(
        returned.canComplete,
        isFalse,
        reason: 'dosyasız tamamlama reddedilir',
      );

      for (final s in <String>['InProgress', 'Completed']) {
        final a = assignmentActions(item('a', status: s));
        expect(a.canUpload || a.canComplete, isFalse);
        expect(a.canResend, isTrue);
      }
      for (final s in <String>['Approved', 'Cancelled']) {
        final a = assignmentActions(item('a', status: s));
        expect(a.canUpload || a.canComplete || a.canResend, isFalse);
      }
      expect(
        assignmentActions(item('a', status: 'Completed')).resendAddsFile,
        isTrue,
      );
      expect(
        assignmentActions(item('a', status: 'InProgress')).resendAddsFile,
        isFalse,
      );
    });

    test('geç teslim uyarısı yalnız son gün geçmişse', () {
      expect(uploadWillBeLate(item('a', due: dueOn(25)), now), isTrue);
      expect(
        uploadWillBeLate(item('a', status: 'InProgress', due: dueOn(25)), now),
        isTrue,
      );
      expect(uploadWillBeLate(item('a', due: dueOn(26)), now), isFalse);
      expect(uploadWillBeLate(item('a'), now), isFalse);
    });
  });

  test('formatFileSize', () {
    expect(formatFileSize(2516582), '2,4 MB');
    expect(formatFileSize(880640), '860 KB');
    expect(kMaxSubmissionBytes, 10485760);
  });
}
