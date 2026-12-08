import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:storage/storage.dart';
import '../auth/phone_auth.dart';
import 'profile_repository.dart';

final profileStorageProvider = FutureProvider<StorageService>(
  (ref) => SharedPreferencesStorage.create(),
);

final recommendationChimeProvider = FutureProvider<bool>((ref) async =>
    (await ref.watch(sriPreferencesProvider.future))
        .recommendationChimeEnabled);
final meditationSoundProvider = FutureProvider<bool>((ref) async =>
    (await ref.watch(sriPreferencesProvider.future)).meditationSoundEnabled);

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
  });
  final String? phone;
  final ThemeMode appearance;

  ProfileSettings copyWith({ThemeMode? appearance}) => ProfileSettings(
        phone: phone,
        appearance: appearance ?? this.appearance,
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
      state = AsyncData(
        ProfileSettings(
          phone: phone,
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
}
