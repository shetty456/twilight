import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ui/ui.dart';

import 'avatar_selection_page.dart';
import 'profile_models.dart';
import 'profile_providers.dart';

class ProfileFormPage extends ConsumerStatefulWidget {
  const ProfileFormPage({super.key, this.profile});
  final PrivateProfile? profile;

  @override
  ConsumerState<ProfileFormPage> createState() => _ProfileFormPageState();
}

class _ProfileFormPageState extends ConsumerState<ProfileFormPage> {
  late final name = TextEditingController(text: widget.profile?.displayName);
  late final bio = TextEditingController(text: widget.profile?.bio);
  late String avatar = widget.profile?.avatarId ?? randomStarterAvatar();
  late DateTime? birthDate = widget.profile?.dateOfBirth;
  bool busy = false;
  bool allowPop = false;
  String? error;

  bool get creating => widget.profile == null;
  ProfileDraft get draft => ProfileDraft(
      displayName: name.text,
      avatarId: avatar,
      bio: bio.text,
      dateOfBirth: birthDate);
  bool get changed =>
      creating ||
      name.text.trim() != widget.profile!.displayName ||
      bio.text.trim() != widget.profile!.bio ||
      avatar != widget.profile!.avatarId;
  bool get valid => draft.validate(creating: creating) == null;

  @override
  void initState() {
    super.initState();
    name.addListener(_refresh);
    bio.addListener(_refresh);
  }

  void _refresh() => setState(() {
        error = null;
      });

  @override
  void dispose() {
    name.dispose();
    bio.dispose();
    super.dispose();
  }

  Future<bool> _canLeave() async {
    if (busy) return false;
    if (!changed ||
        creating &&
            name.text.trim().isEmpty &&
            bio.text.isEmpty &&
            birthDate == null) {
      return true;
    }
    return await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
                  title: const Text('Discard changes?'),
                  content:
                      const Text('Your profile changes have not been saved.'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Keep editing')),
                    TextButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Discard'))
                  ],
                )) ??
        false;
  }

  Future<void> _chooseDate() async {
    final today = DateTime.now();
    final chosen = await showDatePicker(
        context: context,
        initialDate:
            birthDate ?? DateTime(today.year - 20, today.month, today.day),
        firstDate: DateTime(1900),
        lastDate: today);
    if (chosen != null) {
      setState(() {
        birthDate = chosen;
        error = null;
      });
    }
  }

  Future<void> _chooseAvatar() async {
    final choice = await Navigator.of(context).push<String>(MaterialPageRoute(
        builder: (_) => AvatarSelectionPage(initial: avatar)));
    if (choice != null) setState(() => avatar = choice);
  }

  Future<void> _save() async {
    if (busy || !valid || !changed) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await saveProfile(ref, draft, creating: creating);
      if (mounted && !creating) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Profile updated successfully.')));
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        setState(() => error = e is FormatException
            ? e.message
            : 'Could not save your profile. Please try again.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: allowPop || !changed && !busy,
        onPopInvokedWithResult: (didPop, _) async {
          if (!didPop && await _canLeave() && context.mounted) {
            setState(() => allowPop = true);
            Navigator.of(context).pop();
          }
        },
        child: Scaffold(
          appBar: AppBar(
              title: Text(creating ? 'Let’s get to know you' : 'Edit profile'),
              automaticallyImplyLeading: !creating),
          body: SafeArea(
              child: SingleChildScrollView(
                  child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (creating) ...[
                    const Text(
                        'Create your profile to start connecting with people on Sneha.'),
                    const SizedBox(height: 24)
                  ],
                  Center(
                      child: Text(avatarGlyph(avatar),
                          style: const TextStyle(fontSize: 78))),
                  const SizedBox(height: 8),
                  Center(
                      child: TextButton(
                          onPressed: busy ? null : _chooseAvatar,
                          child: const Text('Choose an emoji avatar'))),
                  const SizedBox(height: 20),
                  AppTextField(
                      controller: name,
                      label: 'Display name (nickname)',
                      hint: 'How should people know you?',
                      maxLength: 60,
                      errorText:
                          name.text.isNotEmpty && name.text.trim().isEmpty
                              ? 'Enter a nickname.'
                              : null),
                  if (creating) ...[
                    const SizedBox(height: 16),
                    AppCard(
                        onTap: busy ? null : _chooseDate,
                        child: Row(children: [
                          const Icon(Icons.calendar_today_outlined),
                          const SizedBox(width: 12),
                          Expanded(
                              child: Text(birthDate == null
                                  ? 'Date of birth'
                                  : '${birthDate!.day}/${birthDate!.month}/${birthDate!.year}')),
                          const Icon(Icons.chevron_right),
                        ])),
                    if (birthDate != null &&
                        ProfileDraft(
                                    displayName: name.text,
                                    avatarId: avatar,
                                    bio: bio.text,
                                    dateOfBirth: birthDate)
                                .validate(creating: true) ==
                            'You must be at least 18 years old.')
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text('You must be at least 18 years old.',
                            style: TextStyle(
                                color: Theme.of(context).colorScheme.error)),
                      ),
                  ],
                  const SizedBox(height: 16),
                  AppTextField(
                      controller: bio,
                      label: 'Bio (optional)',
                      hint: 'A little about you',
                      maxLength: 150,
                      maxLines: 3),
                  if (error != null) ...[
                    const SizedBox(height: 12),
                    Text(error!,
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.error))
                  ],
                  const SizedBox(height: 24),
                  AppButton(
                      label: creating ? 'Get started' : 'Save changes',
                      expanded: true,
                      isLoading: busy,
                      onPressed: valid && changed && !busy ? _save : null),
                ]),
          ))),
        ),
      );
}
