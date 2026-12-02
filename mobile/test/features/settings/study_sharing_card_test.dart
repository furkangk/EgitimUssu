import 'dart:async';

import 'package:egitim_ussu_mobile/features/settings/domain/settings_contracts.dart';
import 'package:egitim_ussu_mobile/features/settings/presentation/sharing/study_sharing_card.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

const _people = SharingPeople(
  parentNames: ['Ayşe Yılmaz'],
  teacherNames: ['Ayşe Kaya', 'Mehmet Öztürk'],
);

Widget _host({
  required StudySharingChoice value,
  required Future<bool> Function(StudySharingChoice) onChanged,
  required void Function(String) onToast,
  SharingPeople people = _people,
}) {
  return MaterialApp(
    locale: const Locale('tr'),
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: SingleChildScrollView(
        child: StudySharingCard(
          value: value,
          busy: false,
          people: people,
          onChanged: onChanged,
          onToast: onToast,
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('Onaylıyorum anahtarı açar', (tester) async {
    StudySharingChoice? changed;
    final toasts = <String>[];
    await tester.pumpWidget(_host(
      value: const StudySharingChoice(),
      onChanged: (c) async {
        changed = c;
        return true;
      },
      onToast: toasts.add,
    ));
    await tester.tap(find.byKey(const ValueKey('sharing-teacher-study')));
    await tester.pumpAndSettle();
    expect(changed, isNull);
    expect(find.text('Öğretmenlerin çalışma verilerini görebilecek'), findsOneWidget);
    expect(find.text('Açılacak'), findsOneWidget);
    expect(find.textContaining('Ayşe Kaya ve Mehmet Öztürk'), findsWidgets);
    await tester.tap(find.text('Onaylıyorum'));
    await tester.pumpAndSettle();
    expect(changed, const StudySharingChoice(studyTeacher: true));
    expect(toasts, ['Paylaşım açıldı']);
  });

  testWidgets('Vazgeç hiçbir şey değiştirmez', (tester) async {
    var calls = 0;
    final toasts = <String>[];
    await tester.pumpWidget(_host(
      value: const StudySharingChoice(),
      onChanged: (_) async {
        calls++;
        return true;
      },
      onToast: toasts.add,
    ));
    await tester.tap(find.byKey(const ValueKey('sharing-parent-tests')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vazgeç'));
    await tester.pumpAndSettle();
    expect(calls, 0);
    expect(toasts, isEmpty);
    expect(find.text('Onaylıyorum'), findsNothing);
  });

  testWidgets('kapatma onaysız, kişi kapandı bildirimi', (tester) async {
    StudySharingChoice? changed;
    final toasts = <String>[];
    await tester.pumpWidget(_host(
      value: const StudySharingChoice(studyParent: true),
      onChanged: (c) async {
        changed = c;
        return true;
      },
      onToast: toasts.add,
    ));
    expect(find.text('Ayşe Yılmaz · yalnız çalışma süreni görür'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sharing-parent-study')));
    await tester.pumpAndSettle();
    expect(find.text('Onaylıyorum'), findsNothing);
    expect(changed, const StudySharingChoice());
    expect(toasts, ['Velinle paylaşım kapandı']);
  });

  testWidgets('kişi yoksa alt satır ve anahtarlar', (tester) async {
    await tester.pumpWidget(_host(
      value: const StudySharingChoice(),
      onChanged: (_) async => true,
      onToast: (_) {},
      people: const SharingPeople(parentNames: [], teacherNames: []),
    ));
    expect(find.text('Henüz bağlı velin yok · hiçbir şey görmez'), findsOneWidget);
    expect(find.text('Henüz öğretmenin yok · hiçbir şey görmez'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sharing-parent-study')));
    await tester.pumpAndSettle();
    expect(find.text('Velin çalışma verilerini görebilecek'), findsOneWidget);
  });

  testWidgets('kayıt başarısızsa başarı bildirimi yok', (tester) async {
    final toasts = <String>[];
    var calls = 0;
    await tester.pumpWidget(_host(
      value: const StudySharingChoice(studyParent: true),
      onChanged: (_) async {
        calls++;
        return false;
      },
      onToast: toasts.add,
    ));
    await tester.tap(find.byKey(const ValueKey('sharing-parent-study')));
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(toasts, isEmpty);
  });

  testWidgets('kart kayıt sürerken kaldırılırsa bildirim yok', (tester) async {
    final toasts = <String>[];
    final pending = Completer<bool>();
    await tester.pumpWidget(_host(
      value: const StudySharingChoice(studyParent: true),
      onChanged: (_) => pending.future,
      onToast: toasts.add,
    ));
    await tester.tap(find.byKey(const ValueKey('sharing-parent-study')));
    await tester.pump();
    // Kayıt sürerken sayfa kapanır (kart ağaçtan çıkar).
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    pending.complete(true);
    await tester.pumpAndSettle();
    expect(toasts, isEmpty);
    expect(tester.takeException(), isNull);
  });
}
