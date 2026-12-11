import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/providers.dart';
import '../../stories/models/story_models.dart';
import '../listener/listener_library.dart';
import 'episode_page.dart';
import 'series_page.dart';

void openSeries(BuildContext context, StorySeries series) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => SeriesPage(series: series)));

Future<void> startSeries(
  BuildContext context,
  WidgetRef ref,
  StorySeries series,
) async {
  try {
    final episodes = await ref.read(episodesProvider(series.id).future);
    if (!context.mounted) return;
    if (episodes.isEmpty) {
      openSeries(context, series);
      return;
    }
    final recent = ref
        .read(listenerLibraryProvider)
        .valueOrNull
        ?.recent
        .where((item) => item.series.id == series.id)
        .firstOrNull;
    final first = [...episodes]
      ..sort((a, b) => a.episodeNumber.compareTo(b.episodeNumber));
    final episode = recent == null
        ? first.first
        : episodes.where((item) => item.id == recent.episode.id).firstOrNull ??
              first.first;
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              EpisodePage(series: series, episode: episode, autoplay: true),
        ),
      ),
    );
  } catch (_) {
    if (context.mounted) openSeries(context, series);
  }
}
