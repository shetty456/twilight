import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sri/design/sri_style.dart';
import 'package:sri/tracker/credit_history_page.dart';
import 'package:sri/tracker/tracker_repository.dart';

void main() {
  testWidgets('shows ledger totals and filters transactions', (tester) async {
    final date = DateTime.utc(2026, 12, 7, 10);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        rewardsSummaryProvider.overrideWith((ref) async => const RewardsSummary(
            balance: 1003,
            welcomeAmount: 1000,
            welcomeAwarded: true,
            totalEarned: 1005,
            totalDeducted: 2,
            totalSpent: 0)),
        filteredCreditLedgerProvider('all').overrideWith((ref) async => [
              CreditTransaction(
                  id: 'welcome',
                  amount: 1000,
                  reason: 'welcome',
                  createdAt: date),
              CreditTransaction(
                  id: 'session',
                  amount: 5,
                  reason: 'session',
                  createdAt: date.subtract(const Duration(hours: 1))),
              CreditTransaction(
                  id: 'missed',
                  amount: -2,
                  reason: 'missed_day',
                  createdAt: date.subtract(const Duration(days: 1))),
            ]),
        filteredCreditLedgerProvider('deducted').overrideWith((ref) async => [
              CreditTransaction(
                  id: 'missed',
                  amount: -2,
                  reason: 'missed_day',
                  createdAt: date.subtract(const Duration(days: 1))),
            ]),
        filteredCreditLedgerProvider('spent').overrideWith((ref) async => []),
      ],
      child:
          MaterialApp(theme: SriTheme.dark(), home: const CreditHistoryPage()),
    ));
    await tester.pumpAndSettle();

    expect(find.text('1003'), findsOneWidget);
    expect(find.text('+1005'), findsOneWidget);
    expect(find.text('−2'), findsOneWidget);
    await tester.tap(find.text('Deducted'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -350));
    await tester.pumpAndSettle();
    expect(find.text('Missed day'), findsOneWidget);
    expect(find.text('Welcome credits'), findsNothing);
    await tester.drag(find.byType(ListView).last, const Offset(0, 350));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Spent'));
    await tester.pumpAndSettle();
    expect(find.text('No credits spent yet.'), findsOneWidget);
    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -350));
    await tester.pumpAndSettle();
    expect(find.text('Welcome credits'), findsOneWidget);
    expect(find.text('Meditation session'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty ledger renders in light theme at phone width',
      (tester) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        rewardsSummaryProvider.overrideWith((ref) async => const RewardsSummary(
            balance: 0,
            welcomeAmount: 1000,
            welcomeAwarded: false,
            totalEarned: 0,
            totalDeducted: 0,
            totalSpent: 0)),
        filteredCreditLedgerProvider('all').overrideWith((ref) async => []),
      ],
      child:
          MaterialApp(theme: SriTheme.light(), home: const CreditHistoryPage()),
    ));
    await tester.pumpAndSettle();
    expect(find.text('No credit transactions yet.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
