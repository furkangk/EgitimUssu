import 'package:egitim_ussu_mobile/features/study/presentation/goals/goal_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// Ortam yazı stili (uygulamada temanın Inter'i) ölçüme de girmeli; yoksa
/// yerleşim çizilenden farklı genişliklerle kararlaştırılır.
Widget _host({
  required double width,
  required TextStyle ambient,
  required Widget child,
}) {
  return MaterialApp(
    home: Scaffold(
      body: DefaultTextStyle.merge(
        style: ambient,
        child: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(width: width, child: child),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('ölçüm stili ortamın yazı ailesini ve ayarlarını taşır', (
    tester,
  ) async {
    late TextStyle measured;
    late TextStyle ambient;
    await tester.pumpWidget(
      MaterialApp(
        home: DefaultTextStyle(
          style: const TextStyle(fontFamily: 'Inter', letterSpacing: 3),
          child: Builder(
            builder: (context) {
              ambient = DefaultTextStyle.of(context).style;
              measured = goalMeasureStyle(
                context,
                const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              );
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    expect(measured.fontFamily, ambient.fontFamily);
    expect(measured.fontFamily, 'Inter');
    expect(measured.letterSpacing, 3);
    expect(measured.fontSize, 20);
    expect(measured.fontWeight, FontWeight.w800);
  });

  testWidgets('adımlayıcı değer kutusu çizilen en geniş değeri sarmadan alır', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        width: 600,
        ambient: const TextStyle(letterSpacing: 4),
        child: GoalStepper(
          label: 'Haftada',
          valueText: '49 sa 30 dk',
          widestValueText: '49 sa 30 dk',
          decreaseLabel: '30 dakika azalt',
          increaseLabel: '30 dakika artır',
          onDecrease: () {},
          onIncrease: () {},
        ),
      ),
    );
    final RenderParagraph value = tester.renderObject<RenderParagraph>(
      find.text('49 sa 30 dk'),
    );
    expect(
      value.getMaxIntrinsicWidth(double.infinity),
      lessThanOrEqualTo(value.size.width + 0.5),
      reason: 'en geniş değer kutuda tek satıra sığmalı',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('ilerleme oranı ortam stiliyle ölçülür, taşmaz', (tester) async {
    await tester.pumpWidget(
      _host(
        width: 340,
        ambient: const TextStyle(letterSpacing: 10),
        child: const GoalProgress(
          fraction: 0.5,
          caption: 'Bugün 15 dk kaldı',
          ratio: '3 sa 20 dk / 6 sa',
          tone: GoalTone.daily,
          semanticLabel: 'Bugünkü ilerleme',
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
