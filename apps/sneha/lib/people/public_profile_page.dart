import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ui/ui.dart';
import '../profile/profile_avatar.dart';
import 'people_providers.dart';
import 'communication_actions.dart';

class PublicProfilePage extends ConsumerWidget {
  const PublicProfilePage({super.key, required this.userId});
  final String userId;
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
        appBar: AppBar(title: const Text('Profile')),
        body: SafeArea(
            child: ref.watch(publicPersonProvider(userId)).when(
                  loading: () => const _ProfileSkeleton(),
                  error: (_, __) => AppErrorState(
                      title: 'Couldn’t load this profile',
                      actionLabel: 'Retry',
                      onRetry: () =>
                          ref.invalidate(publicPersonProvider(userId))),
                  data: (person) => person == null
                      ? const AppEmptyState(
                          title: 'Profile unavailable',
                          description:
                              'This person may no longer be available.')
                      : ListView(padding: const EdgeInsets.all(24), children: [
                          Center(
                              child: ProfileAvatar(
                                  avatarId: person.profile.avatarId, size: 80)),
                          const SizedBox(height: 16),
                          Text(person.profile.displayName,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.headlineSmall),
                          if (person.isOnline != null) ...[
                            const SizedBox(height: 8),
                            Text(person.isOnline! ? 'Online' : 'Offline',
                                textAlign: TextAlign.center),
                          ],
                          if (person.profile.bio.isNotEmpty) ...[
                            const SizedBox(height: 20),
                            Text(person.profile.bio,
                                textAlign: TextAlign.center),
                          ],
                          const SizedBox(height: 32),
                          AppButton(
                              label: 'Message',
                              icon: Icons.chat_bubble_outline,
                              expanded: true,
                              onPressed: () => openCommunication(
                                  context, ref, person.profile,
                                  call: false)),
                          const SizedBox(height: 12),
                          AppButton(
                              label: 'Audio call',
                              icon: Icons.call_outlined,
                              expanded: true,
                              variant: AppButtonVariant.secondary,
                              onPressed: () => openCommunication(
                                  context, ref, person.profile,
                                  call: true)),
                        ]),
                )),
      );
}

class _ProfileSkeleton extends StatelessWidget {
  const _ProfileSkeleton();

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(24),
        children: const [
          Center(child: AppSkeletonBox(width: 80, height: 80, radius: 40)),
          SizedBox(height: 20),
          Center(child: AppSkeletonBox(width: 160, height: 24)),
          SizedBox(height: 12),
          Center(child: AppSkeletonBox(width: 64, height: 14)),
          SizedBox(height: 28),
          Center(child: AppSkeletonBox(width: 230, height: 16)),
          SizedBox(height: 36),
          AppSkeletonBox(height: 48),
          SizedBox(height: 12),
          AppSkeletonBox(height: 48),
        ],
      );
}
