import 'package:flutter/material.dart';
import 'package:ui/ui.dart';

import 'profile_models.dart';

class AvatarSelectionPage extends StatefulWidget {
  const AvatarSelectionPage({super.key, required this.initial});
  final String initial;

  @override
  State<AvatarSelectionPage> createState() => _AvatarSelectionPageState();
}

class _AvatarSelectionPageState extends State<AvatarSelectionPage> {
  late String selected = widget.initial;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Choose your avatar')),
        body: SafeArea(
            child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(children: [
            const Text('Choose the face that feels like you.'),
            const SizedBox(height: 12),
            Text(avatarGlyph(selected), style: const TextStyle(fontSize: 76)),
            const SizedBox(height: 16),
            Expanded(
                child: GridView.builder(
              itemCount: faceAvatars.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3, mainAxisSpacing: 12, crossAxisSpacing: 12),
              itemBuilder: (context, index) {
                final emoji = faceAvatars[index];
                final isSelected = selected == emoji.emoji;
                return AppCard(
                  onTap: () => setState(() => selected = emoji.emoji),
                  child: Center(
                      child: Semantics(
                    label: emoji.name,
                    selected: isSelected,
                    child: Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected
                              ? Theme.of(context).colorScheme.primary
                              : Colors.transparent,
                          width: 3,
                        ),
                      ),
                      child: Text(emoji.emoji,
                          style: const TextStyle(fontSize: 40)),
                    ),
                  )),
                );
              },
            )),
            const SizedBox(height: 16),
            AppButton(
                label: 'Confirm',
                expanded: true,
                onPressed: () => Navigator.of(context).pop(selected)),
          ]),
        )),
      );
}
