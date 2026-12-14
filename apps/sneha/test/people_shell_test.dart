import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sneha/people/authenticated_shell.dart';
import 'package:sneha/chat/chat_providers.dart';
import 'package:sneha/chat/chat_repository.dart';
import 'package:sneha/calling/call_providers.dart';
import 'package:sneha/calling/call_service.dart';
import 'package:sneha/people/people_providers.dart';
import 'package:sneha/people/people_repository.dart';
import 'package:sneha/profile/profile_models.dart';
import 'package:sneha/profile/profile_providers.dart';
import 'package:ui/ui.dart';

void main() {
  testWidgets(
      'People is default, search survives tab switches, public profile actions are unavailable',
      (tester) async {
    final mine = PrivateProfile(
        userId: 'self',
        displayName: 'Me',
        avatarId: '😊',
        dateOfBirth: DateTime(2000),
        bio: 'My bio',
        isComplete: true,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026));
    await tester.pumpWidget(ProviderScope(
        overrides: [
          callSignalingProvider.overrideWith((ref) => UnavailableCallSignaling()),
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
    await tester.tap(find.text('Message'));
    await tester.pumpAndSettle();
    expect(find.text('Messaging is not available yet'), findsOneWidget);
    expect(find.textContaining('2000'), findsNothing);
  });
}
