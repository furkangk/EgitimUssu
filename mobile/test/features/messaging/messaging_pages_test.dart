import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/messaging/domain/messaging_contracts.dart';
import 'package:egitim_ussu_mobile/features/messaging/presentation/cubit/chat_cubit.dart';
import 'package:egitim_ussu_mobile/features/messaging/presentation/cubit/conversations_cubit.dart';
import 'package:egitim_ussu_mobile/features/messaging/presentation/pages/chat_page.dart';
import 'package:egitim_ussu_mobile/features/messaging/presentation/pages/messaging_inbox_page.dart';
import 'package:egitim_ussu_mobile/features/messaging/presentation/widgets/messaging_widgets.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_messaging_repository.dart';

/// P10 Task 4 (D-08/M16-1): Gelen kutusu + sohbet ekranı.
///
/// Sözleşme kontrolleri: okunmamış rozeti gerçek sayıyı gösterir, engelli sohbette
/// yazma alanı **kapanır** (kullanıcı boşuna yazmasın), silinmiş mesaj listede kalır
/// ama içeriği gösterilmez ve başarısız gönderim "tekrar dene" ile geri alınabilir.
void main() {
  const conversationId = 'c-1';
  final start = DateTime.utc(2026, 9, 4, 12);

  ConversationSummary summary({
    int unread = 0,
    bool blocked = false,
    String? name,
    String role = kParticipantRoleStudent,
  }) => ConversationSummary(
    id: conversationId,
    counterpartUserId: 'other',
    counterpartRole: role,
    studentId: 's-1',
    lastMessageOnUtc: start,
    lastMessagePreview: 'Yarınki dersi konuşalım',
    unreadCount: unread,
    isBlocked: blocked,
    counterpartDisplayName: name,
  );

  group('MessagingInboxPage', () {
    testWidgets('sohbet yoksa bos durum gosterilir', (tester) async {
      await _pumpInbox(tester, FakeMessagingRepository());

      expect(find.text('Henüz mesajın yok'), findsOneWidget);
    });

    testWidgets('sohbet satiri onizleme ve okunmamis rozetini gosterir', (
      tester,
    ) async {
      await _pumpInbox(
        tester,
        FakeMessagingRepository(
          inbox: <ConversationSummary>[summary(unread: 3)],
        ),
      );

      expect(find.text('Yarınki dersi konuşalım'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('3 okunmamış mesaj'), findsOneWidget);
    });

    testWidgets('okunmamis yoksa rozet cikmaz', (tester) async {
      await _pumpInbox(
        tester,
        FakeMessagingRepository(inbox: <ConversationSummary>[summary()]),
      );

      expect(find.text('0'), findsNothing);
      expect(find.textContaining('okunmamış'), findsNothing);
    });

    testWidgets('yukleme hatasi tekrar dene ile gosterilir', (tester) async {
      await _pumpInbox(
        tester,
        FakeMessagingRepository(
          inboxError: const ApiException(message: 'Sunucuya baglanilamadi.'),
        ),
      );

      expect(find.text('Sunucuya baglanilamadi.'), findsOneWidget);
    });

    // MS4 (2026-12-02): rol ayrı satır değil, adın hemen yanında renkli hap.
    for (final (role, label) in [
      (kParticipantRoleStudent, 'Öğrenci'),
      (kParticipantRoleParent, 'Veli'),
      (kParticipantRoleTeacher, 'Öğretmen'),
    ]) {
      testWidgets('$label rolu adin yaninda hap olarak durur', (tester) async {
        await _pumpInbox(
          tester,
          FakeMessagingRepository(
            inbox: <ConversationSummary>[
              summary(name: 'Elif Yılmaz', role: role),
            ],
          ),
        );

        // Üst başlıkta da rol hapı var; yalnız sohbet satırındakine bak.
        final name = tester.getRect(find.text('Elif Yılmaz'));
        final pill = tester.getRect(
          find.descendant(
            of: find.byType(ConversationTile),
            matching: find.text(label),
          ),
        );
        expect((pill.center.dy - name.center.dy).abs(), lessThan(1));
        expect(pill.left, greaterThan(name.right));
      });
    }

    // Tasarım genişliği (390). Test fontunda her harf 1em genişliğinde olduğundan
    // 320px'te 1x yazı bile büyük yazı gibi davranır; o durum 2x testinde.
    testWidgets('uzun adda hap saatin solunda kalir ve tasma olmaz', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      const longName = 'Ayşegül Karaosmanoğlu Yıldırımoğulları';

      await _pumpInbox(
        tester,
        FakeMessagingRepository(
          inbox: <ConversationSummary>[summary(name: longName)],
        ),
      );

      expect(tester.takeException(), isNull);
      final name = tester.getRect(find.text(longName));
      final pill = tester.getRect(find.text('Öğrenci'));
      final time = tester.getRect(find.text(_timeLabel(tester, start)));
      expect((pill.center.dy - name.center.dy).abs(), lessThan(1));
      expect(pill.right, lessThanOrEqualTo(time.left));
    });

    for (final (locale, label) in [('tr', 'Öğretmen'), ('en', 'Teacher')]) {
      testWidgets('$locale 320px ve 2x yazida rol hapi kesilmez, tasma olmaz', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(320, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await _pumpInbox(
          tester,
          FakeMessagingRepository(
            inbox: <ConversationSummary>[
              summary(
                name: 'Ayşegül Karaosmanoğlu',
                role: kParticipantRoleTeacher,
              ),
            ],
          ),
          locale: locale,
          textScale: 2,
        );

        expect(tester.takeException(), isNull);
        final pillText = find.descendant(
          of: find.byType(ConversationTile),
          matching: find.text(label),
        );
        final pill = tester.getRect(
          find.ancestor(of: pillText, matching: find.byType(Container)).first,
        );
        // 11px etiket 2x ölçekte 22px: hap yazıyla büyümeli, yazıyı kesmemeli.
        expect(pill.height, greaterThanOrEqualTo(22));
        // Hap adın yanına sığmıyorsa altına iner; ad yine okunur genişlikte kalır.
        expect(
          tester.getRect(find.text('Ayşegül Karaosmanoğlu')).width,
          greaterThan(60),
        );
      });
    }

    testWidgets('saat okunur gri tonda (textSecondary) yazilir', (
      tester,
    ) async {
      await _pumpInbox(
        tester,
        FakeMessagingRepository(inbox: <ConversationSummary>[summary()]),
      );

      final time = tester.widget<Text>(find.text(_timeLabel(tester, start)));
      expect(time.style?.color, AppColors.textSecondary);
    });
  });

  group('ChatPage', () {
    testWidgets('mesajlar balonlarda gorunur ve yazma alani aciktir', (
      tester,
    ) async {
      final repository = FakeMessagingRepository(
        messages: <ChatMessage>[
          ChatMessage(
            id: 'm-1',
            conversationId: conversationId,
            senderUserId: 'other',
            body: 'Merhaba',
            sentOnUtc: start,
            readOnUtc: null,
            isDeleted: false,
          ),
        ],
      );

      await _pumpChat(tester, repository);

      expect(find.text('Merhaba'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
    });

    testWidgets('silinmis mesaj listede kalir ama icerigi gizlenir', (
      tester,
    ) async {
      final repository = FakeMessagingRepository(
        messages: <ChatMessage>[
          ChatMessage(
            id: 'm-1',
            conversationId: conversationId,
            senderUserId: 'other',
            body: null,
            sentOnUtc: start,
            readOnUtc: null,
            isDeleted: true,
          ),
        ],
      );

      await _pumpChat(tester, repository);

      expect(find.text('Bu mesaj silindi'), findsOneWidget);
    });

    testWidgets('engelli sohbette yazma alani kapalidir', (tester) async {
      final repository = FakeMessagingRepository(
        messages: <ChatMessage>[
          ChatMessage(
            id: 'm-1',
            conversationId: conversationId,
            senderUserId: 'other',
            body: 'Merhaba',
            sentOnUtc: start,
            readOnUtc: null,
            isDeleted: false,
          ),
        ],
        detail: ConversationDetail(
          id: conversationId,
          teacherUserId: 'teacher-1',
          counterpartUserId: 'other',
          counterpartRole: kParticipantRoleStudent,
          studentId: 's-1',
          lastMessageOnUtc: start,
          lastMessagePreview: null,
          isBlocked: true,
          blockedByMe: true,
        ),
      );

      await _pumpChat(tester, repository, detail: repository.detail);

      expect(find.byType(TextField), findsNothing);
      expect(
        find.text('Bu sohbet engellendiği için mesaj gönderemezsin.'),
        findsOneWidget,
      );
    });

    testWidgets('gonderim basarisiz olursa mesaj kalir ve tekrar dene cikar', (
      tester,
    ) async {
      final repository = FakeMessagingRepository(
        sendError: const ApiException(message: 'Sunucuya baglanilamadi.'),
      );

      await _pumpChat(tester, repository);

      await tester.enterText(find.byType(TextField), 'Merhaba');
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Merhaba'), findsOneWidget);
      expect(find.text('Tekrar dene'), findsOneWidget);
    });
  });
}

Future<void> _pumpInbox(
  WidgetTester tester,
  FakeMessagingRepository repository, {
  String locale = 'tr',
  double textScale = 1,
}) async {
  await _pump(
    tester,
    MessagingInboxPage(cubit: ConversationsCubit(repository)),
    locale: locale,
    textScale: textScale,
  );
}

/// Satırdaki göreli zaman; makinenin saat diliminden bağımsız olsun diye
/// beklenen metin ekrandaki yerelleştirmeyle aynı fonksiyondan üretilir.
String _timeLabel(WidgetTester tester, DateTime utc) => relativeTime(
  utc,
  AppLocalizations.of(tester.element(find.byType(ConversationTile))),
);

Future<void> _pumpChat(
  WidgetTester tester,
  FakeMessagingRepository repository, {
  ConversationDetail? detail,
}) async {
  await _pump(
    tester,
    ChatPage(
      conversationId: 'c-1',
      detail: detail,
      cubit: ChatCubit(repository: repository, currentUserId: 'test-user'),
    ),
  );
}

Future<void> _pump(
  WidgetTester tester,
  Widget page, {
  String locale = 'tr',
  double textScale = 1,
}) async {
  final authCubit = AuthCubit(
    FakeAuthRepository(session: FakeAuthRepository.defaultSession()),
  );
  await authCubit.restoreSession();
  addTearDown(authCubit.close);

  await tester.pumpWidget(
    BlocProvider<AuthCubit>.value(
      value: authCubit,
      child: MaterialApp(
        locale: Locale(locale),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: page,
      ),
    ),
  );
  await tester.pumpAndSettle();
}
