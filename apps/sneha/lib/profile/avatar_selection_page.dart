import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';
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
            const Text('Pick a character that feels like you.'),
            const SizedBox(height: 12),
            Text(avatarGlyph(selected), style: const TextStyle(fontSize: 72)),
            const SizedBox(height: 12),
            Expanded(
                child: LayoutBuilder(
                    builder: (context, constraints) => EmojiPicker(
                          onEmojiSelected: (_, emoji) =>
                              setState(() => selected = emoji.emoji),
                          config: Config(
                            height: constraints.maxHeight,
                            emojiViewConfig: EmojiViewConfig(
                                backgroundColor:
                                    Theme.of(context).colorScheme.surface,
                                columns: 7),
                            categoryViewConfig: CategoryViewConfig(
                                backgroundColor:
                                    Theme.of(context).colorScheme.surface,
                                indicatorColor:
                                    Theme.of(context).colorScheme.primary),
                            searchViewConfig: SearchViewConfig(
                                backgroundColor:
                                    Theme.of(context).colorScheme.surface),
                          ),
                        ))),
            const SizedBox(height: 12),
            AppButton(
                label: 'Confirm',
                expanded: true,
                onPressed: () => Navigator.of(context).pop(selected)),
          ]),
        )),
      );
}
