import 'dart:async';
import 'dart:ui';

import 'package:analytics/analytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ui/ui.dart';

import '../../app.dart';
import '../../config/providers.dart';
import '../../stories/models/story_models.dart';
import '../listener/listener_library.dart';
import 'episode_page.dart';
import 'story_artwork.dart';
import 'story_cards.dart';
import 'story_loading.dart';
import 'story_request_error.dart';

class SeriesPage extends ConsumerStatefulWidget {
  const SeriesPage({super.key, required this.series});
  final StorySeries series;

  @override
  ConsumerState<SeriesPage> createState() => _SeriesPageState();
}

class _SeriesPageState extends ConsumerState<SeriesPage> {
  StorySeries get series => widget.series;
  RecentListen? _remoteResume;

  @override
  void initState() {
    super.initState();
    unawaited(
      ref
          .read(analyticsServiceProvider)
          .track(
            AnalyticsEvent(
              'series_detail_page_opened',
              properties: {'series_id': series.id},
            ),
          ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final repository = ref.read(listenerLibraryProvider.notifier).repository;
      if (repository == null) return;
      unawaited(repository.recordView(series.id).catchError((Object _) {}));
      final recent = await ref
          .read(listenerLibraryProvider.notifier)
          .resumeForSeries(series.id);
      if (mounted) setState(() => _remoteResume = recent);
    });
  }

  @override
  Widget build(BuildContext context) {
    final episodes = ref.watch(episodesProvider(series.id));
    final libraryState = ref.watch(listenerLibraryProvider);
    final saved = libraryState.valueOrNull?.isSaved(series.id) ?? false;
    final recent =
        libraryState.valueOrNull?.recent
            .where((item) => item.series.id == series.id)
            .firstOrNull ??
        _remoteResume;
    final items = episodes.valueOrNull;
    final sorted = [...?items]
      ..sort((a, b) => a.episodeNumber.compareTo(b.episodeNumber));
    final resume = recent == null
        ? null
        : sorted.where((item) => item.id == recent.episode.id).firstOrNull;
    final nextEpisode = resume ?? sorted.firstOrNull;
    return Scaffold(
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: VelaSystemUi.style,
        child: SafeArea(
          child: Column(
            children: [
              SizedBox(
                height: 48,
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Back',
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const Icon(Icons.arrow_back_rounded),
                    ),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'SERIES',
                            style: TextStyle(
                              fontSize: 10,
                              letterSpacing: 2,
                              color: VelaColors.plum,
                            ),
                          ),
                          Text(
                            series.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    8,
                    20,
                    56 + MediaQuery.viewPaddingOf(context).bottom,
                  ),
                  children: [
                    _StoryOverview(
                      title: series.title,
                      description: series.description?.trim().isNotEmpty == true
                          ? series.description!.trim()
                          : 'A story to enjoy one episode at a time.',
                      thumbnail: series.thumbnailUrl ?? series.thumbnail,
                    ),
                    SeriesStatsLabel(series: series),
                    const SizedBox(height: 24),
                    if (libraryState.hasError) ...[
                      const AppMessageBox(
                        message:
                            'Your library is unavailable. Saving is paused.',
                        kind: AppMessageKind.warning,
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: () =>
                              ref.invalidate(listenerLibraryProvider),
                          child: const Text('Retry library'),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (nextEpisode != null) ...[
                      Row(
                        children: [
                          Expanded(
                            child: AppButton(
                              size: AppButtonSize.small,
                              label: resume == null
                                  ? 'Start listening'
                                  : 'Resume episode ${resume.episodeNumber}',
                              icon: Icons.play_arrow_rounded,
                              expanded: true,
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => EpisodePage(
                                    episode: nextEpisode,
                                    series: series,
                                    autoplay: true,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          SizedBox(
                            width: 40,
                            height: 40,
                            child: IconButton.filledTonal(
                              tooltip: saved
                                  ? 'Remove from My Library'
                                  : 'Save to My Library',
                              onPressed: libraryState.hasError
                                  ? null
                                  : () => ref
                                        .read(listenerLibraryProvider.notifier)
                                        .toggleSaved(series),
                              icon: Icon(
                                saved
                                    ? Icons.bookmark_rounded
                                    : Icons.bookmark_add_outlined,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 30),
                    ] else ...[
                      AppButton(
                        size: AppButtonSize.small,
                        label: saved
                            ? 'Remove from My Library'
                            : 'Save to My Library',
                        icon: saved
                            ? Icons.bookmark_rounded
                            : Icons.bookmark_add_outlined,
                        variant: AppButtonVariant.secondary,
                        expanded: true,
                        onPressed: libraryState.hasError
                            ? null
                            : () => ref
                                  .read(listenerLibraryProvider.notifier)
                                  .toggleSaved(series),
                      ),
                      const SizedBox(height: 30),
                    ],
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Episodes',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                        if (items != null && items.isNotEmpty)
                          Flexible(
                            child: Text(
                              '${items.length} available',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: VelaColors.plum),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    ...episodes.when(
                      data: (items) => items.isEmpty
                          ? [
                              const AppEmptyState(
                                title: 'No episodes yet',
                                description:
                                    'Episodes will appear here when published.',
                                icon: Icons.headphones_outlined,
                              ),
                            ]
                          : [
                              for (final episode in sorted) ...[
                                AppCard(
                                  key: ValueKey('episode-card-${episode.id}'),
                                  padding: const EdgeInsets.all(10),
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => EpisodePage(
                                        episode: episode,
                                        series: series,
                                        autoplay: true,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      SizedBox(
                                        width: 96,
                                        child: AspectRatio(
                                          aspectRatio: 4 / 3,
                                          child: StoryArtwork(
                                            thumbnail:
                                                series.thumbnailUrl ??
                                                series.thumbnail,
                                            borderRadius: 8,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              episode.title,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w700,
                                                height: 1.2,
                                              ),
                                            ),
                                            const SizedBox(height: 5),
                                            Text(
                                              episode.audioDuration != null &&
                                                      episode.audioDuration! > 0
                                                  ? 'Episode ${episode.episodeNumber} · ${(episode.audioDuration! / 60).ceil()} min'
                                                  : 'Episode ${episode.episodeNumber}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: VelaColors.plum,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Icon(
                                        episode.audioKey == null
                                            ? Icons.menu_book_rounded
                                            : Icons.play_circle_rounded,
                                        color: VelaColors.apricot,
                                        size: 28,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 9),
                              ],
                            ],
                      loading: () => [const EpisodeListSkeleton()],
                      error: (error, _) => [
                        StoryRequestError(
                          error: error,
                          subject: 'episodes',
                          onRetry: () =>
                              ref.invalidate(episodesProvider(series.id)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StoryOverview extends StatefulWidget {
  const _StoryOverview({
    required this.title,
    required this.description,
    required this.thumbnail,
  });

  final String title;
  final String description;
  final String? thumbnail;

  @override
  State<_StoryOverview> createState() => _StoryOverviewState();
}

class _StoryOverviewState extends State<_StoryOverview> {
  bool _expanded = false;

  static const _descriptionStyle = TextStyle(
    fontSize: 14,
    height: 1.4,
    color: VelaColors.plum,
  );

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      AspectRatio(
        aspectRatio: 4 / 3,
        child: ClipRRect(
          key: const ValueKey('series-hero'),
          borderRadius: BorderRadius.circular(14),
          child: Stack(
            fit: StackFit.expand,
            children: [
              ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                child: StoryArtwork(
                  thumbnail: widget.thumbnail,
                  borderRadius: 0,
                ),
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x66100D13), Color(0xCC100D13)],
                  ),
                ),
              ),
              Center(
                child: AspectRatio(
                  aspectRatio: 3 / 4,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: StoryArtwork(
                      thumbnail: widget.thumbnail,
                      borderRadius: 8,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 20),
      Text(
        widget.title,
        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
          color: VelaColors.ink,
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: 10),
      LayoutBuilder(
        builder: (context, constraints) {
          final painter = TextPainter(
            text: TextSpan(text: widget.description, style: _descriptionStyle),
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
            maxLines: 3,
          )..layout(maxWidth: constraints.maxWidth);
          final hasOverflow = painter.didExceedMaxLines;
          painter.dispose();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.description,
                maxLines: _expanded ? null : 3,
                overflow: _expanded ? null : TextOverflow.ellipsis,
                style: _descriptionStyle,
              ),
              if (hasOverflow)
                TextButton(
                  onPressed: () => setState(() => _expanded = !_expanded),
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 32),
                    alignment: Alignment.centerLeft,
                  ),
                  child: Text(_expanded ? 'Read less' : 'Read more'),
                ),
            ],
          );
        },
      ),
    ],
  );
}
