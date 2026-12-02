import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/pages/test_entry_page.dart';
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
  testWidgets('ders detayından açılınca ders dolu ve tür Konu testi gelir', (
    tester,
  ) async {
    await _pump(
      tester,
      const TestEntryPage(
        studentId: 's',
        initialSubject: 'Matematik',
        initialType: 'Topic',
      ),
    );
    final subject = tester.widget<TextField>(find.byType(TextField).first);
    expect(subject.controller!.text, 'Matematik');
    expect(find.text('Konu testi'), findsOneWidget);
    expect(find.text('Genel deneme'), findsNothing);
  });

  testWidgets('parametresiz açılış eski davranışı korur', (tester) async {
    await _pump(tester, const TestEntryPage(studentId: 's'));
    final subject = tester.widget<TextField>(find.byType(TextField).first);
    expect(subject.controller!.text, isEmpty);
    expect(find.text('Genel deneme'), findsOneWidget);
  });

  testWidgets('bilinmeyen tür Genel denemeye düşer', (tester) async {
    await _pump(
      tester,
      const TestEntryPage(studentId: 's', initialType: 'Bogus'),
    );
    expect(find.text('Genel deneme'), findsOneWidget);
  });
}
