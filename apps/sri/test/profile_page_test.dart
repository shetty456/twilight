import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:storage/storage.dart';
import 'package:sri/auth/phone_auth.dart';
import 'package:sri/design/sri_style.dart';
import 'package:sri/profile/profile_page.dart';
import 'package:sri/profile/profile_repository.dart';
import 'package:sri/profile/profile_settings.dart';

class _MemoryStorage implements StorageService {
  final values = <String, String>{};
  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    values.remove(key);
  }

  @override
  Future<void> clear() async {
    values.clear();
  }
}

class _FakePhoneAuth implements PhoneAuthService {
  @override
  Future<String?> phone() async => '+919876543210';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeProfileRepository implements SriProfileRepository {
  bool sound = true;
  @override
  Future<AccountProfile> account() async => const AccountProfile(
      id: 'user-1', name: 'Asha', verifiedPhone: '+919876543210');
  @override
  Future<SriPreferences> preferences() async => SriPreferences(
        meditationSoundEnabled: sound,
        recommendationChimeEnabled: true,
        language: 'en',
        remindersEnabled: false,
        reminderTimezone: 'UTC',
      );
  @override
  Future<SriPreferences> updatePreferences(Map<String, dynamic> change) async {
    sound = change['meditation_sound_enabled'] as bool? ?? sound;
    return preferences();
  }
}

void main() {
  testWidgets('profile shows account and saves appearance', (tester) async {
    final storage = _MemoryStorage();
    final profile = _FakeProfileRepository();
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          phoneAuthProvider.overrideWithValue(_FakePhoneAuth()),
          profileStorageProvider.overrideWith((ref) async => storage),
          profileRepositoryProvider.overrideWithValue(profile),
        ],
        child: MaterialApp(
          theme: SriTheme.dark(),
          home: const Scaffold(
            body: SingleChildScrollView(child: ProfileContent()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('+919876543210'), findsOneWidget);
    expect(find.text('Asha'), findsOneWidget);
    expect(find.text('Meditation preferences'), findsOneWidget);
    expect(find.text('App preferences'), findsOneWidget);
    expect(find.text('Account and support'), findsOneWidget);
    expect(find.text('Daily goal'), findsNothing);
    expect(find.text('Edit profile'), findsNothing);
    await tester.ensureVisible(find.text('Meditation sounds'));
    await tester.tap(find.byType(SwitchListTile).first);
    await tester.pumpAndSettle();
    expect(profile.sound, isFalse);
    await tester.ensureVisible(find.text('Appearance'));
    await tester.tap(find.text('Appearance'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Light').last);
    await tester.pumpAndSettle();
    expect(storage.values['sri.profile.appearance'], 'light');
    expect(tester.takeException(), isNull);
  });
}
