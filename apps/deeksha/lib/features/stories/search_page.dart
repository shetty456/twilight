import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ui/ui.dart';

import '../../config/providers.dart';
import 'story_cards.dart';
import 'story_launch.dart';
import 'story_loading.dart';
import 'story_request_error.dart';

class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key});

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  final TextEditingController _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stories = ref.watch(seriesProvider);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: AppTextField(
                key: const ValueKey('story-search-field'),
                controller: _search,
                hint: 'Search stories',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        onPressed: () {
                          _search.clear();
                          setState(() => _query = '');
                        },
                        icon: const Icon(Icons.close_rounded, size: 18),
                      ),
                size: AppTextFieldSize.small,
                autofocus: false,
                textInputAction: TextInputAction.search,
                onChanged: (value) => setState(() => _query = value.trim()),
              ),
            ),
            Expanded(
              child: stories.when(
                data: (series) {
                  final query = _query.toLowerCase();
                  final results = series
                      .where(
                        (item) =>
                            item.title.toLowerCase().contains(query) ||
                            (item.description ?? '').toLowerCase().contains(
                              query,
                            ),
                      )
                      .toList();
                  if (results.isEmpty) {
                    return AppEmptyState(
                      title: _query.isEmpty ? 'No stories yet' : 'No matches',
                      description: _query.isEmpty
                          ? 'Stories will appear here as soon as they are published.'
                          : 'Try another title or keyword.',
                      icon: _query.isEmpty
                          ? Icons.auto_stories_outlined
                          : Icons.search_off_rounded,
                    );
                  }
                  return LayoutBuilder(
                    builder: (context, constraints) {
                      final columns = constraints.maxWidth < 500 ? 2 : 3;
                      final tileWidth =
                          (constraints.maxWidth - 40 - 14 * (columns - 1)) /
                          columns;
                      return GridView.builder(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columns,
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 14,
                          mainAxisExtent: tileWidth * 4 / 3 + 48,
                        ),
                        itemCount: results.length,
                        itemBuilder: (context, index) {
                          final item = results[index];
                          return StoryPosterCard(
                            width: tileWidth,
                            series: item,
                            onTap: () => openSeries(context, item),
                            onPlay: () => startSeries(context, ref, item),
                          );
                        },
                      );
                    },
                  );
                },
                loading: () => const StoryGridSkeleton(),
                error: (error, _) => StoryRequestError(
                  error: error,
                  subject: 'stories',
                  onRetry: () => ref.invalidate(seriesProvider),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
