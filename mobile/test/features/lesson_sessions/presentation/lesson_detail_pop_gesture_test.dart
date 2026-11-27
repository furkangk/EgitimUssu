import 'package:egitim_ussu_mobile/features/lesson_sessions/presentation/pages/lesson_detail_page.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Uygulama içi geri düğmesi yok: iOS'ta kenardan kaydırma tek çıkış yoludur,
/// bu yüzden Ders Detayı sistem geri hareketini asla engellememeli.
void main() {
  testWidgets(
    'iOS: Ders Detayı kenardan kaydırma ile kapanabilir',
    (tester) async {
      expect(defaultTargetPlatform, TargetPlatform.iOS);
      tester.view.physicalSize = const Size(900, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('tr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const LessonDetailPage(
                        payload: LessonDetailPayload(
                          studentName: 'Öğrenci',
                          subject: 'Matematik',
                          dateLabel: '14 Aralık 2026',
                          timeLabel: '19:00',
                          modeLabel: 'Online',
                          accent: Colors.blue,
                        ),
                      ),
                    ),
                  ),
                  child: const Text('aç'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('aç'));
      await tester.pumpAndSettle();

      final route = ModalRoute.of(
        tester.element(find.byType(LessonDetailPage)),
      )!;
      expect(route.isCurrent, isTrue);
      expect(route.popGestureEnabled, isTrue);

      // Sistem geri: sayfa kapanır (engelleyen PopScope yok).
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(LessonDetailPage), findsNothing);
      expect(find.text('aç'), findsOneWidget);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );
}
