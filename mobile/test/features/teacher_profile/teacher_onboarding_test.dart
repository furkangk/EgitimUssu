import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/teacher_profile/domain/teacher_profile_contracts.dart';
import 'package:egitim_ussu_mobile/features/teacher_profile/presentation/cubit/teacher_profile_cubit.dart';
import 'package:egitim_ussu_mobile/features/teacher_profile/presentation/pages/teacher_profile_page.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_repository.dart';

class MissingTeacher implements TeacherRepository {
  MissingTeacher(this.error);
  final ApiException error;
  @override
  Future<TeacherProfile> getProfile(String id) async => throw error;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  tearDown(injector.reset);
  testWidgets(
    'new teacher sees empty required form and no fabricated profile',
    (tester) async {
      injector.registerSingleton<TeacherRepository>(
        MissingTeacher(
          const ApiException(
            message: 'Missing',
            statusCode: 404,
            code: 'teachers.profile_not_found',
          ),
        ),
      );
      final auth = AuthCubit(
        FakeAuthRepository(session: FakeAuthRepository.defaultSession()),
      );
      await auth.restoreSession();
      await tester.pumpWidget(
        BlocProvider.value(
          value: auth,
          child: const MaterialApp(
            locale: Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: TeacherProfilePage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('teacher-create-0')), findsOneWidget);
      expect(
        tester
            .widget<TextFormField>(find.byKey(const Key('teacher-create-0')))
            .controller!
            .text,
        isEmpty,
      );
      await tester.ensureVisible(
        find.byKey(const Key('teacher-create-submit')),
      );
      await tester.tap(find.byKey(const Key('teacher-create-submit')));
      await tester.pump();
      expect(find.text('This field is required.'), findsWidgets);
      await tester.pumpWidget(const SizedBox());
      await auth.close();
    },
  );
  test('only typed profile not found opens creation', () async {
    for (final status in [404, 500]) {
      final cubit = TeacherProfileCubit(
        MissingTeacher(
          ApiException(
            message: 'Unavailable',
            statusCode: status,
            code: status == 404 ? 'teachers.profile_not_found' : 'shared.error',
          ),
        ),
      );
      await cubit.load('teacher');
      expect(cubit.state.needsCreation, status == 404);
      expect(cubit.state.profile, isNull);
      await cubit.close();
    }
  });
}
