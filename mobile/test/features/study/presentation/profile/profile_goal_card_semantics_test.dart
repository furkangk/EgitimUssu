import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/profile/profile_logic.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/profile/profile_widgets.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/semantics_audit.dart';

void main() {
  testWidgets('Hedef kartında kalem ekran okuyucuyla düzenlemeyi açar', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    int edits = 0;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('tr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: ProfileGoalCard(
              examLabel: 'YKS',
              goalState: ProfileGoalState.complete,
              goal: 'Tıp fakültesi',
              streak: const StudyStreak(
                currentStreakDays: 3,
                longestStreakDays: 5,
                totalStudyDays: 12,
                studiedToday: true,
                todayEffectiveMinutes: 40,
              ),
              badgesEarned: 2,
              badgesTotal: 10,
              onEdit: () => edits++,
              onBadges: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(untappableButtons(tester), isEmpty);
    final SemanticsNode edit = tester.getSemantics(
      find.byKey(const Key('profile-edit')),
    );
    expect(edit, isSemantics(isButton: true, hasTapAction: true));
    edit.owner!.performAction(edit.id, SemanticsAction.tap);
    expect(edits, 1);
    semantics.dispose();
  });
}
