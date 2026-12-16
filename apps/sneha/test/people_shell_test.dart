import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sneha/people/authenticated_shell.dart';
import 'package:sneha/chat/chat_providers.dart';
import 'package:sneha/chat/chat_page.dart';
import 'package:sneha/chat/mock_chat_repository.dart';
import 'package:sneha/calling/call_history.dart';
import 'package:sneha/calling/call_models.dart';
import 'package:sneha/people/public_profile_page.dart';
import 'chat_test_support.dart';
import 'package:sneha/chat/chat_repository.dart';
import 'package:sneha/calling/call_providers.dart';
import 'package:sneha/calling/call_service.dart';
import 'package:sneha/people/people_providers.dart';
import 'package:sneha/people/people_repository.dart';
import 'package:sneha/profile/profile_models.dart';
import 'package:sneha/profile/profile_providers.dart';
import 'package:ui/ui.dart';

final mine = PrivateProfile(
    userId: 'self',
    displayName: 'Me',
    avatarId: '😊',
    dateOfBirth: DateTime(2000),
    bio: 'My bio',
    isComplete: true,
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026));

void main() {
  testWidgets(
      'People is default, search survives tab switches, tapping a person handles unavailable chat',
      (tester) async {
    await tester.pumpWidget(ProviderScope(
        overrides: [
          callSignalingProvider
              .overrideWith((ref) => UnavailableCallSignaling()),
          chatRepositoryProvider
              .overrideWith((ref) => UnavailableChatRepository()),
          peopleRepositoryProvider
              .overrideWith((ref) => MockPeopleRepository()),
          myProfileProvider.overrideWith((ref) async => mine),
        ],
        child: MaterialApp(
            theme: AppTheme.light(),
            home: Consumer(
                builder: (context, ref, _) =>
                    ref.watch(myProfileProvider).hasValue
                        ? const AuthenticatedShell()
                        : const SizedBox()))));
    await tester.pumpAndSettle();
    expect(find.text('Sneha'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'Sunny');
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(find.widgetWithText(ListTile, 'Sunny'), findsOneWidget);
    await tester.tap(find.text('Chats').last);
    await tester.pumpAndSettle();
    expect(find.text('Messaging is not available yet'), findsOneWidget);
    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();
    expect(find.text('My profile'), findsOneWidget);
    await tester.tap(find.text('People').last);
    await tester.pumpAndSettle();
    expect(find.text('Sunny'), findsWidgets);
    expect(
        tester
            .widget<TextFormField>(find.byType(TextFormField))
            .controller!
            .text,
        'Sunny');
    await tester.tap(find.widgetWithText(ListTile, 'Sunny'));
    await tester.pumpAndSettle();
    expect(find.text('Online'), findsNothing);
    expect(find.text('Offline'), findsNothing);
    expect(find.byType(PublicProfilePage), findsNothing);
    expect(find.text('Messaging is not available yet'), findsOneWidget);
    expect(find.textContaining('2000'), findsNothing);
  });

  testWidgets(
      'tap a person, send a message, revisit the chat and explicitly call',
      (tester) async {
    final storage = Future.value(MemoryChatStorage());
    final chat = MockChatRepository(storage, 'self', seedSamples: false);
    final calls = MockCallSignaling();
    await tester.pumpWidget(ProviderScope(
        overrides: [
          myProfileProvider.overrideWith((ref) async => mine),
          peopleRepositoryProvider
              .overrideWith((ref) => MockPeopleRepository()),
          chatRepositoryProvider.overrideWith((ref) => chat),
          chatStorageProvider.overrideWith((ref) => storage),
          callHistoryProvider.overrideWith((ref, id) async => []),
          callSignalingProvider.overrideWith((ref) => calls),
        ],
        child: MaterialApp(
            theme: AppTheme.light(),
            home: Consumer(
              builder: (context, ref, _) =>
                  ref.watch(myProfileProvider).hasValue
                      ? const AuthenticatedShell()
                      : const SizedBox(),
            ))));
    await tester.pumpAndSettle();
    final row = find.widgetWithText(ListTile, 'Sunny');
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(find.byType(ChatPage), findsOneWidget);
    expect((await calls.current()).phase, CallPhase.idle);
    await tester.enterText(find.byType(TextFormField), 'Hello Sunny');
    await tester.pump();
    await tester.tap(find.byTooltip('Send message'));
    await tester.pumpAndSettle();
    expect(find.text('Hello Sunny'), findsOneWidget);
    await tester.tap(find.text('View profile'));
    await tester.pumpAndSettle();
    expect(find.byType(PublicProfilePage), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(find.text('Hello Sunny'), findsOneWidget);
    expect((await chat.conversations()).items, hasLength(1));
    await tester.tap(find.byTooltip('Audio call'));
    await tester.pump();
    expect((await calls.current()).phase, CallPhase.outgoingRinging);
    expect((await calls.current()).participant?.displayName, 'Sunny');
    await tester.pumpWidget(const SizedBox());
    await calls.dispose();
    await chat.dispose();
  });
}
