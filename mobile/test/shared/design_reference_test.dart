import 'package:egitim_ussu_mobile/core/theme/app_theme.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/app_bottom_nav.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'teacher navigation has five destinations and one Program entry',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('tr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(
            bottomNavigationBar: AppBottomNav(current: AppNavTab.lessons),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(AppBottomNav),
          matching: find.byType(InkWell),
        ),
        findsNWidgets(5),
      );
      expect(find.text('Program'), findsOneWidget);
      expect(find.text('Takvim'), findsNothing);
      expect(find.text('Dersler'), findsNothing);
    },
  );

  test(
    'shared typography matches the reference instead of silently falling back',
    () {
      final theme = AppTheme.lightTheme;
      expect(theme.textTheme.headlineSmall!.fontFamily, 'Inter');
      expect(theme.textTheme.headlineSmall!.fontSize, 22);
      expect(theme.textTheme.bodyMedium!.fontSize, 14);
      expect(theme.textTheme.titleMedium!.fontWeight, FontWeight.w700);
    },
  );
}
