import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sneha/chat/chat_controller.dart';
import 'package:sneha/chat/chat_navigation.dart';
import 'package:sneha/chat/chat_page.dart';
import 'package:sneha/chat/chat_providers.dart';
import 'package:sneha/chat/mock_chat_repository.dart';
import 'package:sneha/calling/call_history.dart';
import 'package:sneha/profile/profile_models.dart';
import 'package:sneha/profile/profile_providers.dart';
import 'package:ui/ui.dart';
import 'chat_test_support.dart';

void main() {
  testWidgets(
      'composer validation and new messages preserve the older-history reading position',
      (tester) async {
    final storage = Future.value(MemoryChatStorage());
    final repository = MockChatRepository(storage, 'self');
    await repository.connect();
    final conversation = (await repository.conversations()).items.single;
    final mine = PrivateProfile(
        userId: 'self',
        displayName: 'Me',
        avatarId: '😊',
        dateOfBirth: DateTime(2000),
        bio: '',
        isComplete: true,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026));
    final controller = ChatController(repository, 'self', storage);
    await controller.ready;
    await tester.pumpWidget(ProviderScope(
        overrides: [
          chatControllerProvider.overrideWith((ref) => controller),
          chatRepositoryProvider.overrideWith((ref) => repository),
          myProfileProvider.overrideWith((ref) async => mine),
          callHistoryProvider(conversation.id).overrideWith((ref) async => [
                CallHistoryItem(
                    id: 'call-1',
                    actorUserId: 'self',
                    outcome: 'completed',
                    createdAt: conversation.lastActivity.add(const Duration(seconds: 1)),
                    durationSeconds: 154),
              ]),
        ],
        child: MaterialApp(
            theme: AppTheme.light(),
            navigatorObservers: [chatRouteObserver],
            home: ChatPage(conversation: conversation))));
    await tester.pumpAndSettle();
    expect(find.text('Audio call · 2 min 34 sec'), findsOneWidget);
    AppIconButton sendButton() =>
        tester.widget<AppIconButton>(find.byType(AppIconButton));
    expect(sendButton().onPressed, isNull);
    await tester.enterText(find.byType(TextFormField), '   ');
    expect(sendButton().onPressed, isNull);
    final scroll = tester.widget<ListView>(find.byType(ListView)).controller!;
    scroll.jumpTo(240);
    await tester.pumpAndSettle();
    await repository.simulateIncoming(conversation.id);
    await tester.pumpAndSettle();
    expect(scroll.offset, greaterThan(0));
    expect(find.textContaining('New messages ('), findsOneWidget);
    expect(controller.state.conversations.single.unreadCount, 1);
    await tester.tap(find.textContaining('New messages ('));
    await tester.pumpAndSettle();
    expect(scroll.offset, 0);
    expect(controller.state.conversations.single.unreadCount, 0);
    await tester.enterText(find.byType(TextFormField), 'A new hello');
    await tester.pump();
    await tester.tap(find.byTooltip('Send message'));
    await tester.pumpAndSettle();
    expect(find.text('A new hello'), findsOneWidget);
    expect(
        tester
            .widget<TextFormField>(find.byType(TextFormField))
            .controller!
            .text,
        isEmpty);
    await tester.pumpWidget(const SizedBox());
    await repository.dispose();
  });
}
