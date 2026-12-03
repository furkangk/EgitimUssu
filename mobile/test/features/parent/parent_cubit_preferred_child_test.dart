import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/cubit/parent_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_parent_repository.dart';

ChildLink _link(String studentId, {String status = 'Approved'}) => ChildLink(
  id: 'link-$studentId',
  parentUserId: 'veli-1',
  studentId: studentId,
  status: status,
  isPrimaryContact: false,
  requestedOnUtc: DateTime.utc(2026, 9, 1),
);

/// Ödemeler ÖM5 (2026-12-02): `/parent/<bölüm>?child=<id>` ile gelen çocuk seçilir.
void main() {
  test('istenen onaylı çocuk ilk yüklemede seçilir', () async {
    final repository = FakeParentRepository(
      children: <ChildLink>[_link('ilk'), _link('ikinci')],
    );
    final cubit = ParentCubit(repository);

    await cubit.load('veli-1', preferredStudentId: 'ikinci');

    expect(cubit.state.selectedStudentId, 'ikinci');
    expect(repository.dashboardRequests, <String>['ikinci']);
    await cubit.close();
  });

  test(
    'istenen çocuk onaylı değilse ya da yoksa ilk onaylı çocuk seçilir',
    () async {
      final repository = FakeParentRepository(
        children: <ChildLink>[
          _link('bekleyen', status: 'Pending'),
          _link('onayli'),
        ],
      );
      final cubit = ParentCubit(repository);

      await cubit.load('veli-1', preferredStudentId: 'bekleyen');
      expect(cubit.state.selectedStudentId, 'onayli');

      await cubit.close();
    },
  );

  test('reloadDashboard paneli yükleme durumuna düşürmeden yeniler', () async {
    final repository = FakeParentRepository(
      children: <ChildLink>[_link('ilk')],
    );
    final cubit = ParentCubit(repository);
    await cubit.load('veli-1');
    final states = <Object>[];
    final sub = cubit.stream.listen(states.add);

    await cubit.reloadDashboard();
    await Future<void>.delayed(Duration.zero);

    expect(repository.dashboardRequests, <String>['ilk', 'ilk']);
    expect(cubit.state.dashboard?.studentId, 'ilk');
    expect(
      states.cast<dynamic>().any(
        (s) => s.dashboardLoading == true || s.dashboard == null,
      ),
      isFalse,
    );
    await sub.cancel();
    await cubit.close();
  });

  test('yeniden yüklemede eldeki seçim istenen çocuğun önüne geçer', () async {
    final repository = FakeParentRepository(
      children: <ChildLink>[_link('ilk'), _link('ikinci')],
    );
    final cubit = ParentCubit(repository);

    await cubit.load('veli-1', preferredStudentId: 'ikinci');
    await cubit.selectChild('veli-1', 'ilk');
    await cubit.load('veli-1', preferredStudentId: 'ikinci');

    expect(cubit.state.selectedStudentId, 'ilk');
    await cubit.close();
  });
}
