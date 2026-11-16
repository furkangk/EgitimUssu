import 'dart:async';

import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/cubit/parent_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_parent_repository.dart';

ChildLink child(String id, [String status = 'Approved']) => ChildLink(
  id: 'link-$id',
  parentUserId: 'parent',
  studentId: id,
  status: status,
  isPrimaryContact: false,
  requestedOnUtc: DateTime.utc(2026),
);

class RacingParents extends FakeParentRepository {
  RacingParents() : super(children: [child('a'), child('b')]);
  final lateA = Completer<ChildDashboard>();
  ApiException? dashboardError;
  bool delayA = false;
  @override
  Future<ChildDashboard> getChildDashboard({
    required String parentUserId,
    required String studentId,
  }) async {
    if (dashboardError != null) throw dashboardError!;
    if (studentId == 'a' && delayA) return lateA.future;
    return super.getChildDashboard(
      parentUserId: parentUserId,
      studentId: studentId,
    );
  }

  Future<ChildDashboard> data(String id) =>
      super.getChildDashboard(parentUserId: 'parent', studentId: id);
}

void main() {
  test('late previous child response never replaces new selection', () async {
    final repo = RacingParents()..delayA = true;
    final cubit = ParentCubit(repo);
    final loading = cubit.load('parent', fullName: 'Parent');
    await Future<void>.delayed(Duration.zero);
    await cubit.selectChild('parent', 'b');
    expect(cubit.state.dashboard?.studentId, 'b');
    repo.lateA.complete(await repo.data('a'));
    await loading;
    expect(cubit.state.selectedStudentId, 'b');
    expect(cubit.state.dashboard?.studentId, 'b');
    await cubit.close();
  });
  test(
    'revocation clears selection and late dashboard; pending focus does not fetch',
    () async {
      final repo = RacingParents()..delayA = true;
      final cubit = ParentCubit(repo);
      final first = cubit.load('parent');
      await Future<void>.delayed(Duration.zero);
      repo.children
        ..clear()
        ..add(child('a', 'Revoked'));
      await cubit.load('parent');
      repo.lateA.complete(await repo.data('a'));
      await first;
      expect(cubit.state.selectedStudentId, isNull);
      expect(cubit.state.dashboard, isNull);
      repo.delayA = false;
      repo.children
        ..clear()
        ..add(child('pending', 'Pending'));
      final count = repo.dashboardRequests.length;
      await cubit.focusChild('parent', 'pending');
      expect(cubit.state.dashboard, isNull);
      expect(repo.dashboardRequests.length, count);
      await cubit.close();
    },
  );
  test(
    '403 is access denied, server errors stay visible and retry recovers',
    () async {
      final repo = RacingParents()
        ..dashboardError = const ApiException(
          message: 'Unavailable',
          statusCode: 500,
        );
      final cubit = ParentCubit(repo);
      await cubit.load('parent');
      expect(cubit.state.errorMessage, 'Unavailable');
      expect(cubit.state.accessDenied, false);
      repo.dashboardError = const ApiException(
        message: 'Forbidden',
        statusCode: 403,
      );
      await cubit.load('parent');
      expect(cubit.state.accessDenied, true);
      expect(cubit.state.dashboard, isNull);
      repo.dashboardError = null;
      await cubit.load('parent');
      expect(cubit.state.dashboard?.studentId, 'a');
      expect(cubit.state.errorMessage, isNull);
      await cubit.close();
    },
  );
}
