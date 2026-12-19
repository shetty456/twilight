import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:sneha/people/people_controller.dart';
import 'package:sneha/people/people_repository.dart';
import 'package:sneha/people/people_providers.dart';
import 'package:sneha/profile/profile_models.dart';

DiscoverablePerson person(String id) => DiscoverablePerson(
    PublicProfile(userId: id, displayName: id, avatarId: '😊', bio: ''));

class ControlledRepository implements PeopleRepository {
  final requests = <Completer<PeoplePageResult>>[];
  @override
  Future<PeoplePageResult> list(
      {required String currentUserId, String query = '', String? cursor}) {
    final request = Completer<PeoplePageResult>();
    requests.add(request);
    return request.future;
  }

  @override
  Future<DiscoverablePerson?> publicProfile(String userId) async =>
      person(userId);
}

void main() {
  test(
      'sample users require explicit development mode and cannot run in release',
      () {
    expect(
        allowDiscoveryMocks(requested: true, development: true, release: false),
        isTrue);
    expect(
        allowDiscoveryMocks(
            requested: false, development: true, release: false),
        isFalse);
    expect(
        allowDiscoveryMocks(
            requested: true, development: false, release: false),
        isFalse);
    expect(
        allowDiscoveryMocks(requested: true, development: true, release: true),
        isFalse);
  });
  test('mock repository supports a truly empty state', () async {
    final result =
        await MockPeopleRepository(fixtures: []).list(currentUserId: 'self');
    expect(result.people, isEmpty);
    expect(result.nextCursor, isNull);
  });
  test(
      'excludes self, removes duplicate pages, preserves data after page failure',
      () async {
    final repo = ControlledRepository();
    final controller = PeopleController(repo, 'self', autoLoad: false);
    addTearDown(controller.dispose);
    final first = controller.refresh();
    repo.requests[0].complete(PeoplePageResult(
        [person('self'), person('a'), person('a')],
        nextCursor: 'next'));
    await first;
    expect(controller.state.people.map((p) => p.profile.userId), ['a']);
    final second = controller.loadMore();
    repo.requests[1].completeError(StateError('offline'));
    await second;
    expect(controller.state.people.length, 1);
    expect(controller.state.pageError, isNotNull);
    final retry = controller.loadMore();
    repo.requests[2].complete(PeoplePageResult([person('a'), person('b')]));
    await retry;
    expect(controller.state.people.map((p) => p.profile.userId), ['a', 'b']);
    expect(controller.state.nextCursor, isNull);
  });
  test('older search responses cannot overwrite a newer query', () async {
    final repo = ControlledRepository();
    final controller = PeopleController(repo, 'self', autoLoad: false);
    addTearDown(controller.dispose);
    final old = controller.refresh();
    controller.search('new');
    final current = controller.refresh();
    repo.requests[1].complete(PeoplePageResult([person('new')]));
    await current;
    repo.requests[0].complete(PeoplePageResult([person('old')]));
    await old;
    expect(controller.state.query, 'new');
    expect(controller.state.people.single.profile.userId, 'new');
  });
  testWidgets('search debounce makes one request for quick typing',
      (tester) async {
    final repo = ControlledRepository();
    final controller = PeopleController(repo, 'self', autoLoad: false);
    addTearDown(controller.dispose);
    controller.search('s');
    controller.search('sk');
    controller.search('sky');
    await tester.pump(const Duration(milliseconds: 349));
    expect(repo.requests, isEmpty);
    await tester.pump(const Duration(milliseconds: 1));
    expect(repo.requests.length, 1);
    repo.requests.single.complete(const PeoplePageResult([]));
    await tester.pump();
    expect(controller.state.query, 'sky');
  });
  test(
      'fixture listing searches by name and paginates without presence guesses',
      () async {
    final repo = MockPeopleRepository();
    final first = await repo.list(currentUserId: 'demo-person-0');
    expect(
        first.people.every((p) => p.profile.userId != 'demo-person-0'), isTrue);
    expect(first.people.every((p) => p.isOnline == null), isTrue);
    expect(demoPeople.length, 3);
    expect(first.nextCursor, isNull);
    final search = await repo.list(currentUserId: 'self', query: 'sUnNy');
    expect(search.people.single.profile.displayName, 'Sunny');
  });
}
