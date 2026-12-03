import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/assignments/parent_assignments_view.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'parent_assignments_fixtures.dart';

// Perşembe 26 Kasım 2026, 14:00 (yerel).
final _now = DateTime(2026, 11, 26, 14);

Future<void> _pump(
  WidgetTester tester, {
  List<ChildAssignmentItem>? items,
  String? childName = 'Elif',
  double textScale = 1,
  Locale locale = const Locale('tr'),
}) {
  return tester.pumpWidget(
    MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: MediaQuery.withClampedTextScaling(
        minScaleFactor: textScale,
        maxScaleFactor: textScale,
        child: Scaffold(
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ParentAssignmentsView(
                items: items ?? elifAssignments(_now),
                childName: childName,
                now: _now,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Future<void> _tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text));
  await tester.pumpAndSettle();
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

void main() {
  test('İngilizce: gecikme "late", puan tekil/çoğul', () {
    final en = lookupAppLocalizations(const Locale('en'));
    expect(en.parentAssignments_relDaysPast(1), '1 day late');
    expect(en.parentAssignments_relDaysPast(3), '3 days late');
    expect(en.parentAssignments_chipScore(1), '1 point');
    expect(en.parentAssignments_chipScore(85), '85 points');
    expect(en.parentAssignments_bandApprovedScore(1), 'Approved · 1 point');
  });

  testWidgets('İngilizce tam gün: hafta günü önce, virgüllü', (tester) async {
    await _pump(tester, locale: const Locale('en'));
    await _tapText(tester, 'Limit konu tekrarı');
    expect(
      find.text(
        'Elif will upload a new solution by the end of Saturday, November 28.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('özet: başlık iyelik ekiyle, çubuk sayıları ve etiketleri', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.text("Elif'in 9 ödevi"), findsOneWidget);
    for (final label in ['gecikti', 'yapacak', 'öğretmende', 'onaylandı']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    expect(
      find.bySemanticsLabel(RegExp('1 gecikti')),
      findsOneWidget,
      reason: 'sayı ve etiket tek parça okunur',
    );
    expect(find.bySemanticsLabel(RegExp('4 yapacak')), findsOneWidget);
  });

  testWidgets(
    'özet çubuğu: dört dilim 10 px yüksek, genişlik sayıyla orantılı',
    (tester) async {
      await _pump(tester);

      final segments = find.descendant(
        of: find.byKey(const ValueKey<String>('parent-assignments-bar')),
        matching: find.byType(DecoratedBox),
      );
      expect(segments, findsNWidgets(4));
      final sizes = [
        for (var i = 0; i < 4; i++) tester.getSize(segments.at(i)),
      ];
      for (final s in sizes) {
        expect(s.height, 10);
      }
      // gecikti 1 · yapacak 4 · öğretmende 2 · onaylandı 2
      expect(sizes[1].width, closeTo(sizes[0].width * 4, 1));
      expect(sizes[2].width, closeTo(sizes[0].width * 2, 1));
    },
  );

  testWidgets('gruplar sırayla; satırda öğretmen · ders ve göreli gün', (
    tester,
  ) async {
    await _pump(tester);

    final headers = [
      'Gecikti',
      'Bu hafta',
      'Sonra',
      'Tarihsiz',
      'Öğretmende',
      'Onaylananlar',
    ];
    // Görünüm tek bir sütundur; tüm başlıklar çizilir, sıra konumlarla doğrulanır.
    final positions = [
      for (final h in headers) tester.getTopLeft(find.text(h)).dy,
    ];
    for (var i = 1; i < positions.length; i++) {
      expect(
        positions[i] > positions[i - 1],
        isTrue,
        reason: '${headers[i]} ${headers[i - 1]} sonrasında',
      );
    }
    expect(find.text('Ayşe Kaya · Matematik'), findsWidgets);
    expect(find.text('1 gün geçti'), findsOneWidget);
    expect(find.text('Yarın'), findsOneWidget);
    expect(find.text('Cumartesi'), findsOneWidget);
    expect(find.text('6 gün var'), findsOneWidget);
    expect(find.text('Düzeltme istendi'), findsOneWidget);
    expect(find.text('Dosyasız'), findsOneWidget);
  });

  testWidgets('satır yerinde açılır; aynı anda tek satır açık', (tester) async {
    await _pump(tester);
    const desc =
        'Kitaptaki 4. bölüm sonu sorularını çöz, çözümlerini fotoğraflayıp yükle.';
    expect(find.text(desc), findsNothing);

    await _tapText(tester, 'Türev alıştırmaları – 20 soru');
    expect(find.text(desc), findsOneWidget);
    expect(find.text('Yarın son gün'), findsOneWidget);
    expect(find.textContaining('Elif henüz teslim etmedi.'), findsOneWidget);
    expect(find.text('Verildi 24 Kasım'), findsOneWidget);

    await _tapText(tester, 'Limit konu tekrarı');
    expect(find.text(desc), findsNothing);
    // Düzeltme: hap + bant, öğretmenin notu ve teslim anı.
    expect(find.text('Düzeltme istendi'), findsNWidgets(2));
    expect(
      find.text(
        'Elif yeni çözümünü 28 Kasım Cumartesi gün sonuna kadar yükleyecek.',
      ),
      findsOneWidget,
    );
    expect(find.text('Öğretmenin notu · Ayşe Kaya'), findsOneWidget);
    expect(
      find.text('3. ve 7. soruların çözüm adımlarını da ekler misin?'),
      findsOneWidget,
    );
    expect(
      find.text('Verildi 21 Kasım · Teslim 24 Kasım 21:10'),
      findsOneWidget,
    );

    await _tapText(tester, 'Limit konu tekrarı');
    expect(find.text('Öğretmenin notu · Ayşe Kaya'), findsNothing);
  });

  testWidgets('öğretmendeki satır: bant ve son gün metası', (tester) async {
    await _pump(tester);
    await _tapText(tester, 'Polinomlar – tarama testi');
    expect(find.text('Teslim etti · öğretmen bakıyor'), findsOneWidget);
    expect(find.text('25 Kasım 22:40 · dosyayla'), findsOneWidget);
    expect(find.text('Verildi 22 Kasım · Son gün 25 Kasım'), findsOneWidget);
  });

  testWidgets('Onaylananlar varsayılan kapalı, dokununca açılır', (
    tester,
  ) async {
    await _pump(tester);
    expect(find.text('Fonksiyonlar deneme seti'), findsNothing);
    expect(find.text('2'), findsWidgets);

    await _tapText(tester, 'Onaylananlar');
    expect(find.text('Fonksiyonlar deneme seti'), findsOneWidget);
    expect(find.text('Elektrik devreleri soru seti'), findsOneWidget);
    expect(find.text('85 puan'), findsOneWidget);
    expect(find.text('Geç teslim'), findsOneWidget);

    await _tapText(tester, 'Fonksiyonlar deneme seti');
    expect(find.text('Onaylandı · 85 puan'), findsOneWidget);
    expect(find.text('Ayşe Kaya · 20 Kasım'), findsOneWidget);
    expect(
      find.text('Çok iyi, bileşke fonksiyon sorularında hızlandın.'),
      findsOneWidget,
    );

    await _tapText(tester, 'Onaylananlar');
    expect(find.text('Fonksiyonlar deneme seti'), findsNothing);
  });

  testWidgets('ödev yoksa boş durum çocuğun adıyla', (tester) async {
    await _pump(tester, items: const []);
    expect(find.text("Elif'in henüz ödevi yok"), findsOneWidget);
    expect(
      find.text('Öğretmeni ödev verdiğinde burada görünür.'),
      findsOneWidget,
    );
    expect(find.text('Gecikti'), findsNothing);
  });

  testWidgets('ad yoksa adsız başlıklar', (tester) async {
    await _pump(tester, childName: null);
    expect(find.text('9 ödev'), findsOneWidget);
    await _pump(tester, items: const [], childName: null);
    expect(find.text('Henüz ödev yok'), findsOneWidget);
  });

  testWidgets('öğretmen profili yoksa satır adsız çizilir, uydurma yok', (
    tester,
  ) async {
    await _pump(
      tester,
      items: [
        ChildAssignmentItem(
          id: 'x',
          title: 'Profilsiz öğretmenin ödevi',
          createdOnUtc: DateTime(2026, 11, 20).toUtc(),
          status: 'ReturnedForRevision',
          teacherFeedback: 'Tekrar bak',
        ),
      ],
    );
    await _tapText(tester, 'Profilsiz öğretmenin ödevi');
    expect(find.text('Öğretmenin notu'), findsOneWidget);
    expect(find.text('Elif yeni çözümünü yükleyecek.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('satırlar en az 44 px yüksek, düğme ve açıklık bildirilir', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _pump(tester);
    final row = find.byKey(const ValueKey<String>('a1'));
    expect(tester.getSize(row).height, greaterThanOrEqualTo(44));
    expect(
      tester.getSemantics(row),
      isSemantics(isButton: true, hasTapAction: true, isExpanded: false),
    );
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(row),
      isSemantics(isButton: true, hasTapAction: true, isExpanded: true),
    );
    handle.dispose();
  });

  testWidgets('320 px + 1.3 yazı ölçeğinde açık satır ve açık bölüm taşmaz', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _pump(tester, textScale: 1.3);
    await _tapText(tester, 'Limit konu tekrarı');
    await _tapText(tester, 'Onaylananlar');
    await _tapText(tester, 'Elektrik devreleri soru seti');
    await tester.drag(find.byType(ListView), const Offset(0, -4000));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'geniş ekranda göreli gün sağda, dar ekranda başlığın altına iner',
    (tester) async {
      const title = 'Kelime listesi – Unit 4 özeti';
      addTearDown(tester.view.reset);
      tester.view.devicePixelRatio = 1;

      tester.view.physicalSize = const Size(390, 844);
      await _pump(tester);
      expect(
        tester.getTopLeft(find.text('1 gün geçti')).dx,
        greaterThan(tester.getTopRight(find.text(title)).dx),
        reason: '390 px: göreli gün başlığın sağında',
      );

      tester.view.physicalSize = const Size(320, 640);
      await _pump(tester, textScale: 1.3);
      expect(
        tester.getTopLeft(find.text('1 gün geçti')).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(find.text(title)).dy),
        reason: '320 px + büyük yazı: göreli gün başlığın altında',
      );
      expect(
        tester.getSize(find.text(title)).width,
        greaterThan(140),
        reason: 'başlık sütunu daralmaz',
      );
    },
  );
}
