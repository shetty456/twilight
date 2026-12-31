import 'dart:async';

import 'package:analytics/analytics.dart';
import 'package:app_review/app_review.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ui/ui.dart';

import '../../app.dart';
import '../stories/episode_page.dart';
import '../stories/library_page.dart';
import '../stories/search_page.dart';
import '../stories/story_artwork.dart';
import '../stories/story_loading.dart';
import '../stories/story_playback.dart';
import 'listener_library.dart';
import 'profile_page.dart';

final listenerRouteObserverProvider =
    Provider<RouteObserver<ModalRoute<dynamic>>>(
      (_) => RouteObserver<ModalRoute<dynamic>>(),
    );

final deekshaPlayReviewProvider = Provider<PlayReviewService>(
  (_) => PlayReviewService(appId: 'com.twilight.deeksha'),
);

class ListenerShellLoading extends StatelessWidget {
  const ListenerShellLoading({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: ListView(children: const [StoryHomeSkeleton()])),
    bottomNavigationBar: const _ListenerNavigationBar(selectedIndex: 0),
  );
}

class ListenerShell extends ConsumerStatefulWidget {
  const ListenerShell({super.key});

  @override
  ConsumerState<ListenerShell> createState() => _ListenerShellState();
}

class _ListenerShellState extends ConsumerState<ListenerShell> with RouteAware {
  int _index = 0;
  bool _reviewAttempted = false;
  late final _routeObserver = ref.read(listenerRouteObserverProvider);

  @override
  void initState() {
    super.initState();
    _trackHomeVisit();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _routeObserver.unsubscribe(this);
    final route = ModalRoute.of(context);
    if (route != null) _routeObserver.subscribe(this, route);
  }

  @override
  void didPopNext() => _considerPlayReview();

  @override
  void dispose() {
    _routeObserver.unsubscribe(this);
    super.dispose();
  }

  void _considerPlayReview() {
    if (kDebugMode || _reviewAttempted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_requestPlayReview());
    });
  }

  Future<void> _requestPlayReview() async {
    final playback = ref.read(storyPlaybackProvider);
    if (_reviewAttempted || !playback.hasListenedToCompletedEpisode) return;
    final result = await ref
        .read(deekshaPlayReviewProvider)
        .requestIfEligible(
          canPresent: () =>
              mounted &&
              _index == 0 &&
              ModalRoute.of(context)?.isCurrent == true &&
              WidgetsBinding.instance.lifecycleState ==
                  AppLifecycleState.resumed &&
              !playback.queue.playing &&
              !playback.queue.loading,
        );
    if (!mounted || result == PlayReviewResult.skipped) return;
    _reviewAttempted = true;
    if (result == PlayReviewResult.failed ||
        result == PlayReviewResult.unavailable) {
      await ref
          .read(analyticsServiceProvider)
          .track(
            AnalyticsEvent(
              'review_request_failed',
              properties: {'reason': result.name},
            ),
          );
    }
  }

  void _trackHomeVisit() {
    unawaited(
      ref
          .read(analyticsServiceProvider)
          .track(const AnalyticsEvent('home_page_visited')),
    );
  }

  void _selectTab(int index) {
    if (index == _index) return;
    setState(() => _index = index);
    if (index == 0) {
      _trackHomeVisit();
      _considerPlayReview();
    }
  }

  @override
  Widget build(BuildContext context) {
    final playback = ref.watch(storyPlaybackProvider);
    final recent = ref
        .watch(listenerLibraryProvider)
        .valueOrNull
        ?.recent
        .firstOrNull;
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          const HomePage(),
          const SearchPage(),
          ProfilePage(onExplore: () => _selectTab(0)),
        ],
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: playback.queue,
            builder: (context, _) {
              final series = playback.series ?? recent?.series;
              final episode = playback.series == null
                  ? recent?.episode
                  : playback.currentEpisode;
              if (series == null || episode == null) {
                return const SizedBox.shrink();
              }
              final active =
                  playback.series?.id == series.id &&
                  playback.currentEpisode?.id == episode.id;
              final duration = active
                  ? playback.queue.duration.inMilliseconds
                  : (recent?.durationSeconds ?? 0) * 1000;
              final position = active
                  ? playback.queue.position.inMilliseconds
                  : (recent?.positionSeconds ?? 0) * 1000;
              final progress = duration > 0
                  ? (position / duration).clamp(0.0, 1.0)
                  : 0.0;
              void open() => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => EpisodePage(
                    series: series,
                    episode: episode,
                    autoplay: !active,
                  ),
                ),
              );
              return Padding(
                padding: const EdgeInsets.fromLTRB(8, 0, 8, 4),
                child: AppCard(
                  onTap: open,
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      SizedBox(
                        height: 60,
                        child: Row(
                          children: [
                            const SizedBox(width: 8),
                            SizedBox.square(
                              dimension: 44,
                              child: StoryArtwork(
                                thumbnail:
                                    series.thumbnailUrl ?? series.thumbnail,
                                borderRadius: 6,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    series.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    episode.title,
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
                            IconButton(
                              tooltip: active && playback.queue.playing
                                  ? 'Pause'
                                  : 'Play',
                              onPressed: () async {
                                if (!active || !playback.queue.ready) {
                                  open();
                                } else if (playback.queue.playing) {
                                  await playback.pause();
                                } else {
                                  playback.play();
                                }
                              },
                              icon: Icon(
                                active && playback.queue.playing
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                              ),
                            ),
                            const SizedBox(width: 4),
                          ],
                        ),
                      ),
                      LinearProgressIndicator(
                        value: progress,
                        minHeight: 2,
                        backgroundColor: VelaColors.blush,
                        color: VelaColors.apricot,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          _ListenerNavigationBar(selectedIndex: _index, onSelect: _selectTab),
        ],
      ),
    );
  }
}

class _ListenerNavigationBar extends StatelessWidget {
  const _ListenerNavigationBar({required this.selectedIndex, this.onSelect});

  final int selectedIndex;
  final ValueChanged<int>? onSelect;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: VelaSystemUi.navigationStyle,
    child: DecoratedBox(
      decoration: const BoxDecoration(
        color: VelaColors.surface,
        border: Border(top: BorderSide(color: VelaColors.blush)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 56,
          child: Row(
            children: [
              _NavItem(
                label: 'Home',
                icon: Icons.home_outlined,
                selectedIcon: Icons.home_rounded,
                selected: selectedIndex == 0,
                onTap: onSelect == null ? null : () => onSelect!(0),
              ),
              _NavItem(
                label: 'Search',
                icon: Icons.search_rounded,
                selectedIcon: Icons.search_rounded,
                selected: selectedIndex == 1,
                onTap: onSelect == null ? null : () => onSelect!(1),
              ),
              _NavItem(
                label: 'Profile',
                icon: Icons.person_outline_rounded,
                selectedIcon: Icons.person_rounded,
                selected: selectedIndex == 2,
                onTap: onSelect == null ? null : () => onSelect!(2),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        splashFactory: NoSplash.splashFactory,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              selected ? selectedIcon : icon,
              size: 22,
              color: selected ? VelaColors.apricot : VelaColors.plum,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: selected ? VelaColors.apricot : VelaColors.plum,
                fontSize: 11,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
