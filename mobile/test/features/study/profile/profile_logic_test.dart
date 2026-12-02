import 'package:egitim_ussu_mobile/features/messaging/domain/messaging_contracts.dart';
import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/profile/profile_logic.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/teachers/my_teachers.dart';
import 'package:flutter_test/flutter_test.dart';

ChildLink _link(
  String id,
  String status, {
  String? name,
  DateTime? requested,
}) => ChildLink(
  id: id,
  parentUserId: 'p-$id',
  studentId: 'student',
  status: status,
  isPrimaryContact: false,
  requestedOnUtc: requested ?? DateTime.utc(2026, 11, 1),
  parentDisplayName: name,
);

ConversationSummary _conversation(String id, int unread) => ConversationSummary(
  id: id,
  counterpartUserId: 't-$id',
  counterpartRole: 'Teacher',
  studentId: 'student',
  lastMessageOnUtc: DateTime.utc(2026, 12, 1),
  lastMessagePreview: '',
  unreadCount: unread,
  isBlocked: false,
);

void main() {
  group('profileShortName', () {
    test('ad + soyadın baş harfi', () {
      expect(profileShortName('Ayşe Kaya'), 'Ayşe K.');
      expect(profileShortName('  Mehmet   Ali Öztürk '), 'Mehmet Ö.');
    });
    test('tek kelime ve boş ad olduğu gibi kalır', () {
      expect(profileShortName('Zeynep'), 'Zeynep');
      expect(profileShortName('   '), '');
    });
  });

  group('profileExamCode', () {
    test('seçilmemiş sınav null döner', () {
      expect(profileExamCode('None'), isNull);
      expect(profileExamCode(''), isNull);
      expect(profileExamCode('  '), isNull);
    });
    test('seçili sınav kodu korunur', () {
      expect(profileExamCode('AYT'), 'AYT');
      expect(profileExamCode('School'), 'School');
    });
  });

  group('profileGoalState', () {
    test('dört durum', () {
      expect(
        profileGoalState(targetExam: 'AYT', goalSummary: 'İlk 10.000'),
        ProfileGoalState.complete,
      );
      expect(
        profileGoalState(targetExam: 'TYT', goalSummary: '  '),
        ProfileGoalState.examOnly,
      );
      expect(
        profileGoalState(targetExam: 'None', goalSummary: 'Tıp'),
        ProfileGoalState.goalOnly,
      );
      expect(
        profileGoalState(targetExam: 'None', goalSummary: null),
        ProfileGoalState.empty,
      );
    });
  });

  group('buildProfilePeople', () {
    test('öğretmenler, onaylı veliler, sonra bekleyen talepler', () {
      final people = buildProfilePeople(
        teachers: const [
          MyTeacher(teacherUserId: 't1', displayName: 'Ayşe Kaya'),
          MyTeacher(teacherUserId: 't2', displayName: 'Mehmet Öztürk'),
        ],
        links: [
          _link('l3', 'Pending', name: 'Murat Yılmaz'),
          _link('l1', 'Approved', name: 'Ayşe Yılmaz'),
          _link('l2', 'Rejected', name: 'Eski Veli'),
          _link('l4', 'Revoked', name: 'Başka Veli'),
        ],
      );
      expect(people.map((p) => p.kind), [
        ProfilePersonKind.teacher,
        ProfilePersonKind.teacher,
        ProfilePersonKind.parent,
        ProfilePersonKind.pendingParent,
      ]);
      expect(people.map((p) => p.fullName), [
        'Ayşe Kaya',
        'Mehmet Öztürk',
        'Ayşe Yılmaz',
        'Murat Yılmaz',
      ]);
      expect(people[0].teacher?.teacherUserId, 't1');
      expect(people[3].link?.id, 'l3');
      expect(people[3].shortName, 'Murat Y.');
    });

    test('bekleyen talepler en eski önce', () {
      final people = buildProfilePeople(
        teachers: const [],
        links: [
          _link('yeni', 'Pending', requested: DateTime.utc(2026, 12, 2)),
          _link('eski', 'Pending', requested: DateTime.utc(2026, 11, 2)),
        ],
      );
      expect(people.map((p) => p.link?.id), ['eski', 'yeni']);
      expect(people.first.fullName, '');
    });

    test('kimse yoksa boş liste', () {
      expect(buildProfilePeople(teachers: const [], links: const []), isEmpty);
    });
  });

  test('profileUnreadTotal negatifleri saymaz', () {
    expect(
      profileUnreadTotal([
        _conversation('a', 2),
        _conversation('b', 0),
        _conversation('c', 1),
        _conversation('d', -3),
      ]),
      3,
    );
    expect(profileUnreadTotal(const []), 0);
  });

  test('profileBadgeRatio 0..1 arasında kalır', () {
    expect(profileBadgeRatio(6, 10), closeTo(0.6, 1e-9));
    expect(profileBadgeRatio(0, 0), 0);
    expect(profileBadgeRatio(12, 10), 1);
  });
}
