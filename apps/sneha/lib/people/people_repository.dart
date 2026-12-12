import '../profile/profile_models.dart';

/// Null presence means the backend has supplied no reliable presence data.
class DiscoverablePerson {
  const DiscoverablePerson(this.profile, {this.isOnline});
  final PublicProfile profile;
  final bool? isOnline;
}

class PeoplePageResult {
  const PeoplePageResult(this.people, {this.nextCursor});
  final List<DiscoverablePerson> people;
  final String? nextCursor;
}

abstract class PeopleRepository {
  Future<PeoplePageResult> list(
      {required String currentUserId, String query = '', String? cursor});
  Future<DiscoverablePerson?> publicProfile(String userId);
}

/// Development fixture only; does not represent real registered accounts.
class MockPeopleRepository implements PeopleRepository {
  MockPeopleRepository({List<DiscoverablePerson>? fixtures})
      : people = fixtures ?? demoPeople;
  final List<DiscoverablePerson> people;

  @override
  Future<PeoplePageResult> list(
      {required String currentUserId,
      String query = '',
      String? cursor}) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    final filtered = people
        .where((person) =>
            person.profile.userId != currentUserId &&
            person.profile.displayName
                .toLowerCase()
                .contains(query.trim().toLowerCase()))
        .toList();
    final start = int.tryParse(cursor ?? '0') ?? 0;
    final page = filtered.skip(start).take(10).toList();
    return PeoplePageResult(page,
        nextCursor: start + page.length < filtered.length
            ? '${start + page.length}'
            : null);
  }

  @override
  Future<DiscoverablePerson?> publicProfile(String userId) async {
    for (final person in people) {
      if (person.profile.userId == userId) return person;
    }
    return null;
  }
}

const _demoNames = [
  'Sky',
  'Sunny',
  'River',
  'Coco',
  'Milo',
  'Moon',
  'Nova',
  'Echo',
  'Breezy',
  'Ari',
  'Ash',
  'Luna',
  'Robin',
  'Sage',
  'Pixel',
  'Peach',
  'Cloud',
  'Chai',
  'Indigo',
  'Joy',
  'Pip',
  'Rain',
  'Star',
  'Blue'
];
final demoPeople = List<DiscoverablePerson>.generate(
    _demoNames.length,
    (i) => DiscoverablePerson(PublicProfile(
        userId: 'demo-person-$i',
        displayName: _demoNames[i],
        avatarId: ['😊', '😎', '🤗', '🙂'][i % 4],
        bio: [
          'Always up for a good conversation.',
          'Books, music and little adventures.',
          'Tell me something that made you smile.'
        ][i % 3])));
