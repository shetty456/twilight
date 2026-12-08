import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:storage/storage.dart';
import '../auth/phone_auth.dart';

final profileStorageProvider = FutureProvider<StorageService>(
  (ref) => SharedPreferencesStorage.create(),
);

final recommendationChimeProvider = FutureProvider<bool>((ref) async {
  final storage = await ref.watch(profileStorageProvider.future);
  final preferences = TypedPreferences(storage, namespace: 'sri.profile');
  return await preferences.readBool('recommendationChime') ?? true;
});

final meditationSoundProvider = FutureProvider<bool>((ref) async {
  final storage = await ref.watch(profileStorageProvider.future);
  final preferences = TypedPreferences(storage, namespace: 'sri.profile');
  return await preferences.readBool('meditationSound') ?? true;
});

final profileSettingsProvider = StateNotifierProvider<ProfileSettingsController,
    AsyncValue<ProfileSettings>>(
  (ref) => ProfileSettingsController(
    ref.read(phoneAuthProvider),
    ref.read(profileStorageProvider.future),
  ),
);

class ProfileSettings {
  const ProfileSettings({
    required this.phone,
    required this.appearance,
    this.recommendationChime = true,
    this.meditationSound = true,
  });
  final String? phone;
  final ThemeMode appearance;
  final bool recommendationChime;
  final bool meditationSound;

  ProfileSettings copyWith(
          {ThemeMode? appearance,
          bool? recommendationChime,
          bool? meditationSound}) =>
      ProfileSettings(
        phone: phone,
        appearance: appearance ?? this.appearance,
        recommendationChime: recommendationChime ?? this.recommendationChime,
        meditationSound: meditationSound ?? this.meditationSound,
      );
}

class ProfileSettingsController
    extends StateNotifier<AsyncValue<ProfileSettings>> {
  ProfileSettingsController(this._auth, this._storage)
      : super(const AsyncLoading()) {
    load();
  }
  final PhoneAuthService _auth;
  final Future<StorageService> _storage;
  TypedPreferences? _preferences;

  Future<void> load() async {
    try {
      final storage = await _storage;
      _preferences = TypedPreferences(storage, namespace: 'sri.profile');
      final phone = await _auth.phone();
      final mode = await _preferences!.readString('appearance');
      final recommendationChime =
          await _preferences!.readBool('recommendationChime');
      final meditationSound = await _preferences!.readBool('meditationSound');
      state = AsyncData(
        ProfileSettings(
          phone: phone,
          recommendationChime: recommendationChime ?? true,
          meditationSound: meditationSound ?? true,
          appearance: switch (mode) {
            'light' => ThemeMode.light,
            'system' => ThemeMode.system,
            _ => ThemeMode.dark,
          },
        ),
      );
    } catch (error, stack) {
      state = AsyncError(error, stack);
    }
  }

  Future<void> setAppearance(ThemeMode mode) async {
    final current = state.valueOrNull;
    if (current == null || _preferences == null) return;
    await _preferences!.writeString('appearance', mode.name);
    state = AsyncData(current.copyWith(appearance: mode));
  }

  Future<void> setRecommendationChime(bool enabled) async {
    final current = state.valueOrNull;
    if (current == null || _preferences == null) return;
    await _preferences!.writeBool('recommendationChime', enabled);
    state = AsyncData(current.copyWith(recommendationChime: enabled));
  }

  Future<void> setMeditationSound(bool enabled) async {
    final current = state.valueOrNull;
    if (current == null || _preferences == null) return;
    await _preferences!.writeBool('meditationSound', enabled);
    state = AsyncData(current.copyWith(meditationSound: enabled));
  }
}
