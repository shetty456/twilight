import 'package:deeksha/config/providers.dart';
import 'package:deeksha/features/stories/search_page.dart';
import 'package:deeksha/stories/models/story_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui/ui.dart';

void main() {
  testWidgets('search uses a compact shared field and clears results', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          seriesProvider.overrideWith(
            (ref) async => const [
              StorySeries(id: 'one', title: 'Panchatantra'),
              StorySeries(id: 'two', title: 'Aesop Tales'),
            ],
          ),
        ],
        child: MaterialApp(theme: AppTheme.dark(), home: const SearchPage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getSize(find.byKey(const ValueKey('story-search-field'))).height,
      40,
    );
    await tester.enterText(find.byType(TextFormField), 'Aesop');
    await tester.pumpAndSettle();
    expect(find.text('Aesop Tales'), findsOneWidget);
    expect(find.text('Panchatantra'), findsNothing);
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(find.text('Panchatantra'), findsOneWidget);
    expect(find.text('Aesop Tales'), findsOneWidget);
    expect(find.byKey(const ValueKey('play-one')), findsOneWidget);
  });
}
