import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/widgets/child_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('childInitial', () {
    test('ilk adın baş harfini Türkçe büyük harfle döner', () {
      expect(childInitial('Elif Yılmaz'), 'E');
      expect(childInitial('ilknur'), 'İ');
      expect(childInitial('ışıl'), 'I');
      expect(childInitial('  can'), 'C');
    });

    test('boş adda soru işareti döner', () {
      expect(childInitial(''), '?');
      expect(childInitial('   '), '?');
    });
  });

  test('palet ÇK1 sırasıyla döner ve dört renkten sonra başa sarar', () {
    expect(childAvatarColors(0).background, AppColors.primaryLight);
    expect(childAvatarColors(0).foreground, AppColors.primary);
    expect(childAvatarColors(1).background, AppColors.tealSurface);
    expect(childAvatarColors(1).foreground, AppColors.tealText);
    expect(childAvatarColors(2).background, AppColors.purpleSurface);
    expect(childAvatarColors(2).foreground, AppColors.purpleText);
    expect(childAvatarColors(3).background, AppColors.warningSurfaceStrong);
    expect(childAvatarColors(3).foreground, AppColors.warningText);
    expect(childAvatarColors(4).background, AppColors.primaryLight);
    expect(childAvatarColors(-1).background, AppColors.primaryLight);
  });

  testWidgets('ChildAvatar baş harfi verilen boyutta çizer', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(child: ChildAvatar(name: 'Zeynep', colorIndex: 2)),
      ),
    );

    expect(find.text('Z'), findsOneWidget);
    expect(tester.getSize(find.byType(ChildAvatar)), const Size(48, 48));
    final text = tester.widget<Text>(find.text('Z'));
    expect(text.style?.color, AppColors.purpleText);
    expect(text.style?.fontSize, 18);
  });
}
