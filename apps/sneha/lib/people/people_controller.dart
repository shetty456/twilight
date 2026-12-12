import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'people_repository.dart';

class PeopleState {
  const PeopleState(
      {this.people = const [],
      this.query = '',
      this.loading = true,
      this.loadingMore = false,
      this.nextCursor,
      this.error,
      this.pageError});
  final List<DiscoverablePerson> people;
  final String query;
  final bool loading, loadingMore;
  final String? nextCursor;
  final Object? error, pageError;
}

class PeopleController extends StateNotifier<PeopleState> {
  PeopleController(this.repository, this.currentUserId, {bool autoLoad = true})
      : super(const PeopleState()) {
    if (autoLoad) refresh();
  }
  final PeopleRepository repository;
  final String currentUserId;
  Timer? _debounce;
  int _generation = 0;

  void search(String query) {
    _debounce?.cancel();
    ++_generation; // Invalidate in-flight results immediately, before debounce.
    state = PeopleState(query: query);
    _debounce = Timer(const Duration(milliseconds: 350), refresh);
  }

  Future<void> refresh() async {
    _debounce?.cancel();
    final generation = ++_generation;
    final query = state.query;
    state = PeopleState(query: query);
    try {
      final result =
          await repository.list(currentUserId: currentUserId, query: query);
      if (!mounted || generation != _generation) return;
      state = PeopleState(
          query: query,
          people: _unique(result.people),
          nextCursor: result.nextCursor,
          loading: false);
    } catch (error) {
      if (mounted && generation == _generation) {
        state = PeopleState(query: query, loading: false, error: error);
      }
    }
  }

  List<DiscoverablePerson> _unique(Iterable<DiscoverablePerson> people) {
    final byId = <String, DiscoverablePerson>{};
    for (final person in people) {
      if (person.profile.userId != currentUserId) {
        byId[person.profile.userId] = person;
      }
    }
    return List.unmodifiable(byId.values);
  }

  Future<void> loadMore() async {
    final previous = state;
    if (previous.loading ||
        previous.loadingMore ||
        previous.nextCursor == null) {
      return;
    }
    final generation = _generation;
    state = PeopleState(
        query: previous.query,
        people: previous.people,
        nextCursor: previous.nextCursor,
        loading: false,
        loadingMore: true);
    try {
      final result = await repository.list(
          currentUserId: currentUserId,
          query: previous.query,
          cursor: previous.nextCursor);
      if (!mounted || generation != _generation) return;
      state = PeopleState(
          query: previous.query,
          people: _unique([...previous.people, ...result.people]),
          loading: false,
          nextCursor: result.nextCursor == previous.nextCursor
              ? null
              : result.nextCursor);
    } catch (error) {
      if (mounted && generation == _generation) {
        state = PeopleState(
            query: previous.query,
            people: previous.people,
            nextCursor: previous.nextCursor,
            loading: false,
            pageError: error);
      }
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    ++_generation;
    super.dispose();
  }
}
