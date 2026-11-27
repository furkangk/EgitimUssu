import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/shared/widgets/s2_nav_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

List<S2NavItem> _items(int n, int selected, List<int> taps) => [
  for (var i = 0; i < n; i++)
    S2NavItem(
      icon: Icons.home_outlined,
      selectedIcon: Icons.home_rounded,
      label: 'Sekme$i',
      selected: i == selected,
      onTap: () => taps.add(i),
    ),
];

Future<void> _pump(WidgetTester t, S2NavBar bar, {double w = 390}) async {
  t.view.physicalSize = Size(w, 800);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(home: Scaffold(bottomNavigationBar: bar)));
}

void main() {
  testWidgets('seçili öğe dolu ikon, primary w700 etiket, tek çizgi', (
    t,
  ) async {
    await _pump(t, S2NavBar(items: _items(4, 1, [])));
    final sel = t.widget<Text>(find.text('Sekme1'));
    expect(sel.style!.color, AppColors.primary);
    expect(sel.style!.fontWeight, FontWeight.w700);
    final un = t.widget<Text>(find.text('Sekme0'));
    expect(un.style!.color, AppColors.navInactive);
    expect(find.byIcon(Icons.home_rounded), findsOneWidget);
    expect(find.byIcon(Icons.home_outlined), findsNWidgets(3));
    expect(find.byKey(const ValueKey('s2-indicator')), findsOneWidget);
    final size = t.getSize(find.byKey(const ValueKey('s2-indicator')));
    expect(size, const Size(28, 2));
  });

  testWidgets('seçiliye dokunmak onTap çağırmaz, diğeri çağırır', (t) async {
    final taps = <int>[];
    await _pump(t, S2NavBar(items: _items(4, 1, taps)));
    await t.tap(find.text('Sekme1'));
    expect(taps, isEmpty);
    await t.tap(find.text('Sekme2'));
    expect(taps, [2]);
  });

  for (final n in [4, 5]) {
    testWidgets('$n öğe 320 genişlikte taşmaz', (t) async {
      await _pump(t, S2NavBar(items: _items(n, 0, [])), w: 320);
      expect(t.takeException(), isNull);
    });
  }
}
