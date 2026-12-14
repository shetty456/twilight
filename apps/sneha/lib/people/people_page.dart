import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ui/ui.dart';
import '../profile/profile_avatar.dart';
import 'communication_actions.dart';
import 'people_controller.dart';
import 'people_providers.dart';
import 'public_profile_page.dart';
import '../calling/call_providers.dart';
import '../calling/call_service.dart';
import '../profile/profile_models.dart';

class PeoplePage extends ConsumerStatefulWidget {
  const PeoplePage({super.key});
  @override
  ConsumerState<PeoplePage> createState() => _PeoplePageState();
}

class _PeoplePageState extends ConsumerState<PeoplePage> {
  final search = TextEditingController();
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(peopleProvider);
    final controller = ref.read(peopleProvider.notifier);
    return Scaffold(
      appBar: AppBar(title: const Text('Sneha'), actions: [
        if (ref.watch(callSignalingProvider).isMock)
          IconButton(
              tooltip: 'Preview incoming audio call',
              icon: const Icon(Icons.call_received),
              onPressed: () =>
                  (ref.read(callSignalingProvider) as MockCallSignaling)
                      .simulateIncoming(
                          'preview-${DateTime.now().microsecondsSinceEpoch}',
                          const PublicProfile(
                              userId: 'preview-caller',
                              displayName: 'Preview caller',
                              avatarId: '😊',
                              bio: ''))),
      ]),
      body: SafeArea(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppTextField(
                      controller: search,
                      hint: 'Search people',
                      size: AppTextFieldSize.medium,
                      prefixIcon: const Icon(Icons.search),
                      onChanged: controller.search,
                      suffixIcon: state.query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear search',
                              icon: const Icon(Icons.close),
                              onPressed: () {
                                search.clear();
                                controller.search('');
                              })),
                ])),
        Expanded(
            child: state.loading
                ? const AppSkeletonList()
                : RefreshIndicator(
                    onRefresh: controller.refresh, child: _list(state))),
      ])),
    );
  }

  Widget _list(PeopleState state) {
    final controller = ref.read(peopleProvider.notifier);
    if (state.error != null || state.people.isEmpty) {
      final offline = state.error is NetworkException &&
          (state.error as NetworkException).message == 'No internet connection';
      return LayoutBuilder(
          builder: (context, constraints) => ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    SizedBox(
                        height: constraints.maxHeight,
                        child: state.error != null
                            ? AppErrorState(
                                title: offline
                                    ? 'You’re offline'
                                    : "Couldn't load people",
                                description: offline
                                    ? 'Check your connection and try again.'
                                    : 'Something went wrong. Please try again.',
                                actionLabel: 'Retry',
                                onRetry: controller.refresh)
                            : AppEmptyState(
                                title: state.query.trim().isEmpty
                                    ? 'No people yet'
                                    : 'No people found',
                                description: state.query.trim().isEmpty
                                    ? 'New people will appear here as they join Sneha.'
                                    : 'Try searching with a different name.')),
                  ]));
    }
    return ListView.separated(
      key: const PageStorageKey('people-list'),
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: state.people.length + 1,
      separatorBuilder: (_, __) =>
          const Divider(height: 1, indent: 20, endIndent: 20),
      itemBuilder: (context, index) {
        if (index == state.people.length) {
          if (state.nextCursor == null) return const SizedBox(height: 20);
          return Padding(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                if (state.pageError != null)
                  const Text('Could not load more people. Please try again.'),
                AppButton(
                    label: state.pageError != null ? 'Retry' : 'Load more',
                    size: AppButtonSize.small,
                    variant: AppButtonVariant.ghost,
                    isLoading: state.loadingMore,
                    onPressed: state.loadingMore ? null : controller.loadMore),
              ]));
        }
        final person = state.people[index];
        return ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
          leading: ProfileAvatar(avatarId: person.profile.avatarId),
          title: Text(person.profile.displayName,
              maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: person.isOnline == null
              ? null
              : Text(person.isOnline! ? 'Online' : 'Offline'),
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) =>
                  PublicProfilePage(userId: person.profile.userId))),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            IconButton(
                tooltip: 'Message ${person.profile.displayName}',
                icon: const Icon(Icons.chat_bubble_outline),
                onPressed: () => openCommunication(context, ref, person.profile,
                    call: false)),
            IconButton(
                tooltip: 'Call ${person.profile.displayName}',
                icon: const Icon(Icons.call_outlined),
                onPressed: () => openCommunication(context, ref, person.profile,
                    call: true)),
          ]),
        );
      },
    );
  }
}
