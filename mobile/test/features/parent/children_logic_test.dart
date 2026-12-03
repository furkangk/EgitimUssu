import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/children/children_logic.dart';
import 'package:flutter_test/flutter_test.dart';

ChildLink _link(String id, String status) => ChildLink(
  id: id,
  parentUserId: 'veli-1',
  studentId: 's-$id',
  status: status,
  isPrimaryContact: false,
  requestedOnUtc: DateTime.utc(2026, 11, 20, 12),
);

void main() {
  test('groupChildLinks splits by status and keeps order', () {
    final groups = groupChildLinks(<ChildLink>[
      _link('a', 'Approved'),
      _link('r', 'Rejected'),
      _link('p', 'Pending'),
      _link('b', 'Approved'),
      _link('v', 'Revoked'),
    ]);
    expect(groups.linked.map((c) => c.id), <String>['a', 'b']);
    expect(groups.pending.map((c) => c.id), <String>['p']);
    expect(groups.history.map((c) => c.id), <String>['r', 'v']);
    expect(groups.isEmpty, isFalse);
  });

  test('isEmpty ignores history links', () {
    final groups = groupChildLinks(<ChildLink>[_link('v', 'Revoked')]);
    expect(groups.isEmpty, isTrue);
    expect(groups.history, hasLength(1));
  });

  test('splitMinutes', () {
    expect(splitMinutes(245), (hours: 4, minutes: 5));
    expect(splitMinutes(120), (hours: 2, minutes: 0));
    expect(splitMinutes(45), (hours: 0, minutes: 45));
    expect(splitMinutes(-3), (hours: 0, minutes: 0));
  });
}
