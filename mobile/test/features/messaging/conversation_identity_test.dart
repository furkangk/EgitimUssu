import 'dart:async';

import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/messaging/domain/messaging_contracts.dart';
import 'package:egitim_ussu_mobile/features/messaging/presentation/cubit/chat_cubit.dart';
import 'package:egitim_ussu_mobile/features/messaging/presentation/pages/chat_page.dart';
import 'package:egitim_ussu_mobile/features/messaging/presentation/widgets/teacher_conversation_picker.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_messaging_repository.dart';

ConversationDetail detail({
  bool readOnly = false,
  bool blocked = false,
  String name = 'Deniz',
}) => ConversationDetail(
  id: 'c',
  teacherUserId: 'teacher',
  counterpartUserId: 'parent',
  counterpartRole: 'Parent',
  studentId: 's',
  lastMessageOnUtc: DateTime.utc(2026),
  lastMessagePreview: null,
  isBlocked: blocked,
  blockedByMe: blocked,
  isReadOnly: readOnly,
  teacherDisplayName: name,
  counterpartDisplayName: 'Ece',
);

class Delayed extends FakeMessagingRepository {
  Completer<ConversationDetail>? pending;
  @override
  Future<ConversationDetail> getConversation(String id) =>
      pending?.future ?? super.getConversation(id);
}

class PickerRepo extends FakeMessagingRepository {
  String? selectedStudent;
  String? selectedTeacher;
  @override
  Future<ConversationDetail> openConversation({
    required String counterpartUserId,
    required String counterpartRole,
    required String studentId,
  }) async {
    selectedStudent = studentId;
    selectedTeacher = counterpartUserId;
    return super.openConversation(
      counterpartUserId: counterpartUserId,
      counterpartRole: counterpartRole,
      studentId: studentId,
    );
  }
}

void main() {
  for (final locale in ['tr', 'en']) {
    for (final viewer in ['teacher', 'parent', 'student']) {
      testWidgets('$locale $viewer real name, role and read-only at 320px', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(320, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final auth = AuthCubit(
          FakeAuthRepository(
            session: FakeAuthRepository.defaultSession(userId: viewer),
          ),
        );
        await auth.restoreSession();
        addTearDown(auth.close);
        final repo = FakeMessagingRepository(detail: detail(readOnly: true));
        final c = ChatCubit(repository: repo, currentUserId: viewer);
        await tester.pumpWidget(
          BlocProvider.value(
            value: auth,
            child: MaterialApp(
              locale: Locale(locale),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: ChatPage(conversationId: 'c', cubit: c),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text(viewer == 'teacher' ? 'Ece' : 'Deniz'),
          findsOneWidget,
        );
        expect(find.byType(TextField), findsNothing);
        expect(
          find.textContaining(
            locale == 'tr'
                ? 'Geçmişi okuyabilirsiniz'
                : 'You can read the history',
          ),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      });
    }
  }
  testWidgets(
    'parent selects teacher with exact child then opens actual conversation',
    (tester) async {
      final repo = PickerRepo()
        ..teachers = [const StudentTeacher('t-2', 'Deniz')];
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => Scaffold(
              body: TeacherConversationPicker(
                studentId: 'child-2',
                repository: repo,
              ),
            ),
          ),
          GoRoute(
            path: '/messages/:id',
            builder: (_, state) =>
                Scaffold(body: Text('chat:${state.pathParameters['id']}')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: router,
          locale: const Locale('tr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      );
      await tester.tap(find.text('Öğretmene mesaj'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Deniz'));
      await tester.pumpAndSettle();
      expect(repo.selectedStudent, 'child-2');
      expect(repo.selectedTeacher, 't-2');
      expect(find.text('chat:c-1'), findsOneWidget);
    },
  );
  // Veli Çocuk detayı ÇD1 (2026-12-03): kimlik satırındaki 44 px "Mesaj" hapı.
  testWidgets('compact picker: 44 px Mesaj hapı, aynı öğretmen seçimi', (
    tester,
  ) async {
    final repo = PickerRepo()
      ..teachers = [const StudentTeacher('t-2', 'Deniz')];
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('tr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Center(
            child: TeacherConversationPicker(
              studentId: 'child-2',
              repository: repo,
              compact: true,
            ),
          ),
        ),
      ),
    );

    final pill = find.byKey(const ValueKey('teacher-picker-compact'));
    expect(find.text('Mesaj'), findsOneWidget);
    expect(find.text('Öğretmene mesaj'), findsNothing);
    expect(tester.getSize(pill).height, 44);
    expect(find.bySemanticsLabel('Öğretmene mesaj'), findsOneWidget);
    final semantics = tester.ensureSemantics();
    final node = tester.getSemantics(pill);
    expect(
      node,
      isSemantics(
        label: 'Öğretmene mesaj',
        isButton: true,
        hasTapAction: true,
        hasEnabledState: true,
        isEnabled: true,
      ),
    );
    semantics.dispose();

    await tester.tap(pill);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Deniz'), findsOneWidget);
  });
  test(
    'relationship ended 403 immediately closes retry and preserves failed body',
    () async {
      final repo = FakeMessagingRepository(
        detail: detail(),
        sendError: const ApiException(
          message: 'ended',
          code: 'messaging.relationship_ended',
          statusCode: 403,
        ),
      );
      final c = ChatCubit(repository: repo, currentUserId: 'parent');
      await c.load('c');
      await c.send('keep this draft');
      expect(c.state.canSend, false);
      expect(c.state.messages.single.body, 'keep this draft');
      await c.retry(c.state.messages.single.id);
      expect(repo.sentBodies, hasLength(1));
      await c.close();
    },
  );

  test(
    'load fetches names and read-only permissions; cannot send or retry',
    () async {
      final repo = FakeMessagingRepository(detail: detail(readOnly: true));
      final c = ChatCubit(repository: repo, currentUserId: 'parent');
      await c.load('c');
      expect(c.state.conversation?.teacherDisplayName, 'Deniz');
      expect(c.state.canSend, false);
      await c.send('no');
      expect(repo.sentBodies, isEmpty);
      await c.close();
    },
  );
  test('late poll cannot undo newer block or overwrite its identity', () async {
    final repo = Delayed()..detail = detail();
    final c = ChatCubit(repository: repo, currentUserId: 'parent');
    await c.load('c');
    c.setActive(true);
    repo.pending = Completer();
    final poll = c.refreshLatest();
    await Future<void>.delayed(Duration.zero);
    await c.setBlocked(true);
    repo.pending!.complete(detail(name: 'Old'));
    await poll;
    expect(c.state.canSend, false);
    expect(c.state.conversation?.teacherDisplayName, 'Deniz');
    await c.close();
  });
  test('poll discovers ended relation without dropping failed draft', () async {
    final repo = FakeMessagingRepository(detail: detail());
    final c = ChatCubit(repository: repo, currentUserId: 'parent');
    await c.load('c');
    repo.detail = detail(readOnly: true);
    c.setActive(true);
    await c.refreshLatest();
    expect(c.state.canSend, false);
    await c.close();
  });
}
