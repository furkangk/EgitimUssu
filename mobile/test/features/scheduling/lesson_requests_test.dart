import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/scheduling/domain/scheduling_contracts.dart';
import 'package:egitim_ussu_mobile/features/scheduling/presentation/cubit/lesson_requests_cubit.dart';
import 'package:egitim_ussu_mobile/features/scheduling/presentation/pages/lesson_requests_page.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_scheduling_repository.dart';
import '../../helpers/screen_audit_fixture.dart';

class Requests extends FakeSchedulingRepository {
  int reads = 0, writes = 0;
  bool fail = false;
  bool charged = false;
  @override
  Future<List<LessonChangeRequest>> listTeacherChangeRequests(
    String teacher, {
    bool onlyPending = true,
  }) async {
    reads++;
    return [
      const LessonChangeRequest(
        id: 'r',
        kind: LessonChangeRequestKind.cancel,
        lessonScheduleId: 'l',
        studentId: 's',
        reason: 'Reason',
        status: 'Pending',
      ),
    ];
  }

  @override
  Future<void> acceptChangeRequest(
    String id, {
    bool isChargeable = false,
  }) async {
    writes++;
    charged = isChargeable;
    if (fail) throw const ApiException(message: 'Changed', statusCode: 409);
  }

  @override
  Future<void> rejectChangeRequest(String id) => acceptChangeRequest(id);
}

void main() {
  for (final charge in [false, true]) {
    testWidgets(
      'teacher cancellation requires confirmation and explicit charge $charge',
      (tester) async {
        final authRepo = registerAuditRepositories('Teacher');
        addTearDown(injector.reset);
        final repo = Requests();
        await injector.unregister<SchedulingRepository>();
        injector.registerSingleton<SchedulingRepository>(repo);
        final auth = AuthCubit(authRepo);
        await auth.restoreSession();
        addTearDown(auth.close);
        await tester.pumpWidget(
          BlocProvider.value(
            value: auth,
            child: MaterialApp(
              locale: const Locale('tr'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const LessonRequestsPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byType(FilledButton));
        await tester.pumpAndSettle();
        expect(repo.writes, 0);
        expect(
          tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value,
          false,
        );
        if (charge) {
          await tester.tap(find.byType(CheckboxListTile));
          await tester.pumpAndSettle();
        }
        await tester.tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(FilledButton),
          ),
        );
        await tester.pumpAndSettle();
        expect(repo.writes, 1);
        expect(repo.charged, charge);
        expect(tester.takeException(), isNull);
      },
    );
  }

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
