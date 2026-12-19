import 'package:flutter/material.dart';

import '../../app.dart';
import '../listener/listener_library.dart';
import '../../stories/models/story_models.dart';
import 'story_artwork.dart';

class StoryPosterCard extends StatefulWidget {
  const StoryPosterCard({
    super.key,
    required this.width,
    required this.series,
    required this.onTap,
    this.onPlay,
  });

  final double width;
  final StorySeries series;
  final VoidCallback onTap;
  final Future<void> Function()? onPlay;

  @override
  State<StoryPosterCard> createState() => _StoryPosterCardState();
}

class _StoryPosterCardState extends State<StoryPosterCard> {
  bool _starting = false;

  Future<void> _play() async {
    if (_starting || widget.onPlay == null) return;
    setState(() => _starting = true);
    try {
      await widget.onPlay!();
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: widget.width,
    child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: widget.onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 3 / 4,
            child: Stack(
              fit: StackFit.expand,
              children: [
                StoryArtwork(
                  thumbnail:
                      widget.series.thumbnailUrl ?? widget.series.thumbnail,
                  borderRadius: 10,
                ),
                if (widget.onPlay != null)
                  Positioned(
                    right: 8,
                    bottom: 8,
                    child: SizedBox.square(
                      dimension: 40,
                      child: IconButton.filled(
                        key: ValueKey('play-${widget.series.id}'),
                        tooltip: 'Listen to ${widget.series.title}',
                        onPressed: _starting ? null : _play,
                        icon: _starting
                            ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.play_arrow_rounded),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            widget.series.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: VelaColors.ink,
              fontWeight: FontWeight.w700,
              height: 1.2,
            ),
          ),
          SeriesStatsLabel(series: widget.series),
        ],
      ),
    ),
  );
}

class RecentListenCard extends StatelessWidget {
  const RecentListenCard({
    super.key,
    required this.listen,
    required this.onTap,
    this.width,
  });

  final RecentListen listen;
  final VoidCallback onTap;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final progress = listen.durationSeconds > 0
        ? (listen.positionSeconds / listen.durationSeconds).clamp(0.0, 1.0)
        : 0.0;
    return SizedBox(
      width: width,
      child: Material(
        color: VelaColors.surface,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                SizedBox(
                  width: 72,
                  height: 96,
                  child: StoryArtwork(
                    thumbnail:
                        listen.series.thumbnailUrl ?? listen.series.thumbnail,
                    borderRadius: 12,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        listen.series.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: VelaColors.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Episode ${listen.episode.episodeNumber} · ${listen.episode.title}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: VelaColors.plum,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 4,
                          backgroundColor: VelaColors.blush,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.play_circle_fill_rounded,
                  color: VelaColors.plum,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SeriesStatsLabel extends StatelessWidget {
  const SeriesStatsLabel({super.key, required this.series, this.color});

  final StorySeries series;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final stats = series.stats;
    if (stats == null) return const SizedBox.shrink();
    final format = MaterialLocalizations.of(context).formatDecimal;
    final episodes = stats.episodeCount;
    return Text(
      [
        '${format(episodes)} ${episodes == 1 ? 'episode' : 'episodes'}',
        if (stats.audioEpisodeCount > 0 && stats.listenCount > 0)
          '${format(stats.listenCount)} ${stats.listenCount == 1 ? 'listen' : 'listens'}',
      ].join(' · '),
      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: color),
    );
  }
}
