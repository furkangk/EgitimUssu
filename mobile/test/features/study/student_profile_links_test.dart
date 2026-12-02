import 'dart:async';

import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/core/routing/app_router.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/membership/domain/membership_contracts.dart';
import 'package:egitim_ussu_mobile/features/membership/presentation/cubit/membership_cubit.dart';
import 'package:egitim_ussu_mobile/features/notifications/domain/notification_contracts.dart';
import 'package:egitim_ussu_mobile/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:egitim_ussu_mobile/features/students/domain/student_contracts.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/screen_audit_fixture.dart';

class Profiles extends Fake implements StudentRepository {
  @override
  Future<void> setRate(
    String studentId,
    String teacherUserId,
    int amountMinor,
    String currency,
  ) async => throw UnimplementedError();
  @override
  Future<void> archive(String studentId, String teacherUserId) async =>
      throw UnimplementedError();
  @override
  Future<void> unarchive(String studentId, String teacherUserId) async =>
      throw UnimplementedError();

  StudentProfile profile = const StudentProfile(
    id: 'profile',
    fullName: 'Sunucudaki Ad',
    gradeLevel: '9',
    origin: 'SelfRegistered',
    subjects: [],
    targetExam: 'LGS',
  );
  int writes = 0;
  StudentProfile? sent;
  Completer<StudentProfile>? pending;
  @override
  Future<StudentProfile?> getByUser(String userId) async => profile;
  @override
  Future<StudentProfile> updateOwnProfile(StudentProfile p) async {
    writes++;
    sent = p;
    return pending?.future ?? Future.value(p);
  }
}

void main() {
  tearDown(injector.reset);
  testWidgets(
    'profile edit uses current name, validates date, single flight and shows write failure',
    (tester) async {
      final fakeAuth = registerAuditRepositories('Student');
      await injector.unregister<StudentRepository>();
      final profiles = Profiles();
      injector.registerSingleton<StudentRepository>(profiles);
      final auth = AuthCubit(fakeAuth);
      await auth.restoreSession();
      final app = AppRouter(
        authCubit: auth,
        initialLocation: '/student/profile/edit',
      );
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider.value(value: auth),
            BlocProvider(
              create: (_) =>
                  NotificationsCubit(injector<NotificationRepository>()),
            ),
            BlocProvider(
              create: (_) => MembershipCubit(injector<MembershipRepository>()),
            ),
          ],
          child: MaterialApp.router(
            locale: const Locale('tr'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: app.router,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Sunucudaki Ad'), findsOneWidget);
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(5), '2026-02-31');
      await tester.ensureVisible(find.text('Kaydet'));
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(profiles.writes, 0);
      expect(
        find.text('Geçerli bir tarih girin (YYYY-AA-GG).'),
        findsOneWidget,
      );
      await tester.enterText(fields.at(5), '2010-05-20');
      profiles.pending = Completer<StudentProfile>();
      await tester.ensureVisible(find.text('Kaydet'));
      await tester.tap(find.text('Kaydet'));
      await tester.pump();
      await tester.tap(find.text('Kaydet'));
      await tester.pump();
      expect(profiles.writes, 1);
      expect(profiles.sent!.targetExam, 'LGS');
      expect(profiles.sent!.fullName, 'Sunucudaki Ad');
      profiles.pending!.completeError(
        const ApiException(message: 'Connection lost'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Connection lost'), findsOneWidget);
      app.dispose();
      await auth.close();
    },
  );
  testWidgets(
    'profile entries open actual parent edit settings and membership routes',
    (tester) async {
      final fakeAuth = registerAuditRepositories('Student');
      final auth = AuthCubit(fakeAuth);
      await auth.restoreSession();
      final app = AppRouter(
        authCubit: auth,
        initialLocation: '/student/profile',
      );
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider.value(value: auth),
            BlocProvider(
              create: (_) =>
                  NotificationsCubit(injector<NotificationRepository>()),
            ),
            BlocProvider(
              create: (_) => MembershipCubit(injector<MembershipRepository>()),
            ),
          ],
          child: MaterialApp.router(
            locale: const Locale('tr'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: app.router,
          ),
        ),
      );
      // Profil PR2: kalem → düzenleme, veli avatarı → Velilerim, karolar ve
      // Mesajlar satırı gerçek rotalara gider.
      for (final entry in <Finder, String>{
        find.byKey(const Key('profile-edit')): '/student/profile/edit',
        find.text('Velin'): '/student/parents',
        find.text('Üyeliğim'): '/membership',
        find.text('Gizlilik'): '/settings/privacy',
        find.text('Bildirimler'): '/settings/notifications',
        find.text('Hesap'): '/account-info',
        find.text('Mesajlar'): '/messages',
      }.entries) {
        app.router.go('/student/profile');
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          entry.key,
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await Scrollable.ensureVisible(
          tester.element(entry.key),
          alignment: 0.5,
        );
        await tester.pumpAndSettle();
        await tester.tap(entry.key);
        await tester.pumpAndSettle();
        expect(
          app.router.routerDelegate.currentConfiguration.last.matchedLocation,
          entry.value,
          reason: entry.key.toString(),
        );
        expect(tester.takeException(), isNull);
      }
      app.dispose();
      await auth.close();
    },
  );
}
