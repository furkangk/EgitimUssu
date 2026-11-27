import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/invite_code_card.dart';
import 'package:egitim_ussu_mobile/shared/widgets/invite_code_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'code rejects ambiguous characters and accepts normalized input',
    (tester) async {
      final controller = TextEditingController();
      final key = GlobalKey<FormState>();
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Form(
              key: key,
              child: InviteCodeField(controller: controller),
            ),
          ),
        ),
      );
      await tester.enterText(find.byType(TextFormField), 'IO123456');
      expect(key.currentState!.validate(), isFalse);
      await tester.enterText(find.byType(TextFormField), 'abcd2345');
      expect(key.currentState!.validate(), isTrue);
      await tester.pumpWidget(const SizedBox());
      controller.dispose();
    },
  );
  testWidgets('sharing dismissed keeps code and makes no success claim', (
    tester,
  ) async {
    final calls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/share'),
      (call) async {
        calls.add(call);
        return 'dev.fluttercommunity.plus/share/dismissed';
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('dev.fluttercommunity.plus/share'),
        null,
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: InviteCodeCard(
            code: 'ABCD2345',
            expiresOnUtc: DateTime.utc(2026, 11, 23),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Share code'));
    await tester.pumpAndSettle();
    expect(calls, hasLength(1));
    expect(find.text('ABCD2345'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
  });
}
