import 'package:flutter/material.dart';
import 'package:ui/ui.dart';
import '../profile/my_profile_page.dart';
import 'people_page.dart';

class AuthenticatedShell extends StatefulWidget {
  const AuthenticatedShell({super.key});
  @override
  State<AuthenticatedShell> createState() => _AuthenticatedShellState();
}

class _AuthenticatedShellState extends State<AuthenticatedShell> {
  int selected = 0;
  @override
  Widget build(BuildContext context) => Scaffold(
        body: IndexedStack(index: selected, children: [
          const PeoplePage(),
          Scaffold(
              appBar: AppBar(title: const Text('Chats')),
              body: const SafeArea(
                  child: AppEmptyState(
                      title: 'Your conversations',
                      description: 'Messaging is coming soon.',
                      icon: Icons.chat_bubble_outline))),
          const MyProfilePage(),
        ]),
        bottomNavigationBar: NavigationBar(
            selectedIndex: selected,
            onDestinationSelected: (index) {
              FocusScope.of(context).unfocus();
              setState(() => selected = index);
            },
            destinations: const [
              NavigationDestination(
                  icon: Icon(Icons.people_outline), label: 'People'),
              NavigationDestination(
                  icon: Icon(Icons.chat_bubble_outline), label: 'Chats'),
              NavigationDestination(
                  icon: Icon(Icons.person_outline), label: 'Profile'),
            ]),
      );
}
