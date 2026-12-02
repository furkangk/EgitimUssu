import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/pages/study_notes_page.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/screen_audit_fixture.dart';

Future<void> _pump(WidgetTester tester, Widget page) async {
  final authRepo = registerAuditRepositories('Student');
  addTearDown(injector.reset);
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
        home: page,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('ders detayından "Not ekle": editör ders dolu açılır', (
    tester,
  ) async {
    await _pump(
      tester,
      const StudyNotesPage(
        studentId: 'student',
        initialSubject: 'Matematik',
        openEditor: true,
      ),
    );
    final subjectField = find.byWidgetPredicate(
      (w) => w is TextField && w.controller?.text == 'Matematik',
    );
    expect(subjectField, findsOneWidget);
  });

  testWidgets('parametresiz açılışta editör kendiliğinden açılmaz', (
    tester,
  ) async {
    await _pump(tester, const StudyNotesPage(studentId: 'student'));
    expect(
      find.byWidgetPredicate(
        (w) => w is TextField && w.controller?.text == 'Matematik',
      ),
      findsNothing,
    );
    expect(find.byType(TextField), findsNothing);
  });
}
