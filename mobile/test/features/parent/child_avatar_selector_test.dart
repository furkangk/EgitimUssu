import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/widgets/child_avatar.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/widgets/child_avatar_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

ChildLink _child(String id, String name) => ChildLink(
  id: 'link-$id',
  parentUserId: 'p',
  studentId: id,
  status: 'Approved',
  isPrimaryContact: true,
  requestedOnUtc: DateTime.utc(2026),
  childDisplayName: name,
);

Future<void> _pump(
  WidgetTester tester,
  List<ChildLink> children, {
  String? selectedId,
  ValueChanged<String>? onSelect,
}) {
  return tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ChildAvatarSelector(
              children: children,
              selectedId: selectedId,
              onSelect: onSelect ?? (_) {},
            ),
          ],
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('tek çocukta hiçbir şey çizmez', (tester) async {
    await _pump(tester, [_child('a', 'Ada Kaya')], selectedId: 'a');

    expect(find.byType(ChildAvatar), findsNothing);
    expect(find.text('Ada'), findsNothing);
  });

  testWidgets('çocukları ilk ad ve harfli avatarla sırayla çizer', (
    tester,
  ) async {
    await _pump(tester, [
      _child('e', 'Elif Yılmaz'),
      _child('c', 'Can Yılmaz'),
    ], selectedId: 'e');

    expect(find.byType(ChildAvatar), findsNWidgets(2));
    expect(find.text('Elif'), findsOneWidget);
    expect(find.text('Can'), findsOneWidget);
    final avatars = tester
        .widgetList<ChildAvatar>(find.byType(ChildAvatar))
        .toList();
    expect(avatars.map((a) => a.colorIndex), [0, 1]);
  });

  testWidgets('dokununca seçilen çocuğun kimliğini bildirir', (tester) async {
    String? picked;
    await _pump(
      tester,
      [_child('e', 'Elif Yılmaz'), _child('c', 'Can Yılmaz')],
      selectedId: 'e',
      onSelect: (id) => picked = id,
    );

    await tester.tap(find.text('Can'));
    expect(picked, 'c');
  });

  testWidgets('ekran okuyucuya tam ad ve seçili bilgisi verir', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, [
      _child('e', 'Elif Yılmaz'),
      _child('c', 'Can Yılmaz'),
    ], selectedId: 'c');

    expect(
      tester.getSemantics(find.bySemanticsLabel('Can Yılmaz')),
      isSemantics(
        label: 'Can Yılmaz',
        isButton: true,
        isSelected: true,
        hasTapAction: true,
      ),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Elif Yılmaz')),
      isSemantics(
        label: 'Elif Yılmaz',
        isButton: true,
        isSelected: false,
        hasTapAction: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('altı çocukta şerit kayar ve seçili çocuk görünür olur', (
    tester,
  ) async {
    final kids = [
      _child('1', 'Elif Y'),
      _child('2', 'Can Y'),
      _child('3', 'Zeynep Y'),
      _child('4', 'Ali Y'),
      _child('5', 'Defne Y'),
      _child('6', 'Mert Y'),
    ];
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await _pump(tester, kids, selectedId: '6');
    await tester.pumpAndSettle();

    final mert = tester.getRect(find.text('Mert'));
    expect(mert.right, lessThanOrEqualTo(390));
    expect(mert.left, greaterThanOrEqualTo(0));
  });

  testWidgets('büyük yazı boyutunda taşmaz', (tester) async {
    for (final scale in [1.3, 2.0]) {
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(scale)),
            child: Scaffold(
              body: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  ChildAvatarSelector(
                    children: [
                      _child('e', 'Elif Yılmaz'),
                      _child('c', 'Can Yılmaz'),
                    ],
                    selectedId: 'e',
                    onSelect: (_) {},
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull, reason: 'ölçek $scale');
    }
  });
}
