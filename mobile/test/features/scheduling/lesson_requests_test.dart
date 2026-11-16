import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/features/scheduling/domain/scheduling_contracts.dart';
import 'package:egitim_ussu_mobile/features/scheduling/presentation/cubit/lesson_requests_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_scheduling_repository.dart';

class Requests extends FakeSchedulingRepository {
  int reads = 0, writes = 0;
  bool fail = false;
  @override
  Future<List<LessonChangeRequest>> listTeacherChangeRequests(
    String teacher, {
    bool onlyPending = true,
  }) async {
    reads++;
    return [
      const LessonChangeRequest(
        id: 'r',
        lessonScheduleId: 'l',
        studentId: 's',
        reason: 'Reason',
        status: 'Pending',
      ),
    ];
  }

  @override
  Future<void> acceptChangeRequest(String id) async {
    writes++;
    if (fail) throw const ApiException(message: 'Changed', statusCode: 409);
  }

  @override
  Future<void> rejectChangeRequest(String id) => acceptChangeRequest(id);
}

void main() {
  test(
    'request resolution is single flight, reloads list and does not hide 409',
    () async {
      final repo = Requests();
      final cubit = LessonRequestsCubit(repo);
      await cubit.load('t');
      expect(cubit.state.items.single.id, 'r');
      final first = cubit.resolve('t', 'r', accept: true);
      await cubit.resolve('t', 'r', accept: false);
      expect(await first, true);
      expect(repo.writes, 1);
      expect(repo.reads, 2);
      repo.fail = true;
      expect(await cubit.resolve('t', 'r', accept: false), false);
      expect(repo.reads, 3);
      expect(cubit.state.error, 'Changed');
      await cubit.close();
    },
  );
}
