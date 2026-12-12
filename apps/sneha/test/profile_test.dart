import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sneha/profile/profile_models.dart';
import 'package:sneha/profile/profile_repository.dart';

void main() {
  test('random default is an allowed starter avatar', () {
    for (var i = 0; i < 100; i++) {
      expect(faceAvatarValues, contains(randomStarterAvatar()));
    }
    expect(faceAvatars.length, greaterThan(30));
    expect(isValidAvatar('😊'), isTrue);
  });

  test('requires an adult nickname profile', () {
    final now = DateTime(2026, 12, 12);
    expect(
        ProfileDraft(
                displayName: ' ',
                avatarId: 'avatar_1',
                bio: '',
                dateOfBirth: DateTime(2000))
            .validate(creating: true, now: now),
        isNotNull);
    expect(
        ProfileDraft(
                displayName: 'Sky',
                avatarId: 'avatar_1',
                bio: '',
                dateOfBirth: DateTime(2008, 12, 13))
            .validate(creating: true, now: now),
        'You must be at least 18 years old.');
    expect(
        ProfileDraft(
                displayName: 'Sky',
                avatarId: 'avatar_1',
                bio: '',
                dateOfBirth: DateTime(2008, 12, 12))
            .validate(creating: true, now: now),
        isNull);
    expect(
        ProfileDraft(
                displayName: 'Sky',
                avatarId: 'avatar_1',
                bio: 'x' * 151,
                dateOfBirth: DateTime(2000))
            .validate(creating: true, now: now),
        isNotNull);
  });

  test('mock profile persists per user and public view excludes date of birth',
      () async {
    SharedPreferences.setMockInitialValues({});
    final repo =
        MockSnehaProfileRepository(await SharedPreferences.getInstance());
    final draft = ProfileDraft(
        displayName: 'Sky',
        avatarId: 'avatar_3',
        dateOfBirth: DateTime(2000, 5, 14),
        bio: 'Hello');
    await repo.create('alice', draft);
    expect((await repo.mine('alice'))?.displayName, 'Sky');
    expect(await repo.mine('bob'), isNull);
    final public = await repo.publicProfile('alice');
    expect(public?.avatarId, 'avatar_3');
    expect(public?.userId, 'alice');
    expect(public.toString(), isNot(contains('2000')));
    await repo.update(
        'alice',
        const ProfileDraft(
            displayName: 'Bird', avatarId: 'avatar_2', bio: 'Music'));
    expect((await repo.mine('alice'))?.displayName, 'Bird');
    expect((await repo.mine('alice'))?.dateOfBirth, DateTime(2000, 5, 14));
  });
}
