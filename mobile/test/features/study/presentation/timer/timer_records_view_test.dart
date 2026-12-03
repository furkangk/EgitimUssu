import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/timer/timer_records_cubit.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/timer/timer_records_view.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/semantics_audit.dart';

void main() {
  testWidgets('elle ekleme formunda Tarih alanı ekran okuyucuyla açılır', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    final TimerRecordsCubit cubit = TimerRecordsCubit(_Repo());
    addTearDown(cubit.close);
    await cubit.load('student');
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('tr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: BlocProvider<TimerRecordsCubit>.value(
            value: cubit,
            child: const TimerRecordsView(studentId: 'student'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Unuttuğun bir çalışmayı ekle'));
    await tester.pumpAndSettle();

    expect(untappableButtons(tester), isEmpty);
    final SemanticsNode date = tester.getSemantics(
      find.byKey(const Key('krono-add-date')),
    );
    expect(
      date,
      isSemantics(label: 'Tarih', isButton: true, hasTapAction: true),
    );
    date.owner!.performAction(date.id, SemanticsAction.tap);
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
    semantics.dispose();
  });
}

class _Repo implements StudyRepository {
  @override
  Future<List<StudySession>> listSessions(String studentId) async =>
      const <StudySession>[];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
