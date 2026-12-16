import 'package:flutter/material.dart';
import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../chat/chat_providers.dart';
import '../calling/call_providers.dart';
import '../calling/call_controller.dart';
import '../chat/conversations_page.dart';
import '../profile/my_profile_page.dart';
import 'people_page.dart';

class AuthenticatedShell extends ConsumerStatefulWidget {
  const AuthenticatedShell({super.key});
  @override
  ConsumerState<AuthenticatedShell> createState() => _AuthenticatedShellState();
}

class _AuthenticatedShellState extends ConsumerState<AuthenticatedShell>
    with WidgetsBindingObserver {
  late final CallController callController;
  @override
  void initState() {
    super.initState();
    callController = ref.read(callControllerProvider.notifier);
    unawaited(callController.setForeground(true));
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    unawaited(callController.setForeground(state == AppLifecycleState.resumed));
    unawaited(ref
        .read(chatControllerProvider.notifier)
        .setForeground(state == AppLifecycleState.resumed));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(callController.end(showEnding: false));
    super.dispose();
  }

  int selected = 0;
  @override
  Widget build(BuildContext context) {
    ref.watch(callControllerProvider);
    ref.watch(chatControllerProvider);
    return Scaffold(
      body: IndexedStack(index: selected, children: [
        const PeoplePage(),
        ConversationsPage(onDiscover: () => _select(0)),
        const MyProfilePage(),
      ]),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainer,
          border: Border(
              top: BorderSide(
                  color: Theme.of(context).colorScheme.outlineVariant)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 56,
            child: Row(children: [
              _NavItem(
                  label: 'People',
                  icon: Icons.people_outline,
                  selectedIcon: Icons.people_rounded,
                  selected: selected == 0,
                  onTap: () => _select(0)),
              _NavItem(
                  label: 'Chats',
                  icon: Icons.chat_bubble_outline,
                  selectedIcon: Icons.chat_bubble_rounded,
                  selected: selected == 1,
                  onTap: () => _select(1)),
              _NavItem(
                  label: 'Profile',
                  icon: Icons.person_outline_rounded,
                  selectedIcon: Icons.person_rounded,
                  selected: selected == 2,
                  onTap: () => _select(2)),
            ]),
          ),
        ),
      ),
    );
  }

  void _select(int index) {
    FocusScope.of(context).unfocus();
    setState(() => selected = index);
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem(
      {required this.label,
      required this.icon,
      required this.selectedIcon,
      required this.selected,
      required this.onTap});
  final String label;
  final IconData icon, selectedIcon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Semantics(
          button: true,
          selected: selected,
          label: label,
          child: InkWell(
            onTap: onTap,
            splashFactory: NoSplash.splashFactory,
            child:
                Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(selected ? selectedIcon : icon,
                  size: 22,
                  color: selected
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context).colorScheme.onSurfaceVariant),
              const SizedBox(height: 2),
              Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: selected
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  )),
            ]),
          ),
        ),
      );
}
