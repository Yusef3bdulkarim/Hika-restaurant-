import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/presentation/view_status.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/core/usecase/usecase.dart';
import 'package:hika_app/features/menu/domain/entities/meal.dart';
import 'package:hika_app/features/menu/domain/entities/menu.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/domain/entities/search_results.dart';
import 'package:hika_app/features/menu/domain/usecases/clear_recent_searches.dart';
import 'package:hika_app/features/menu/domain/usecases/load_recent_searches.dart';
import 'package:hika_app/features/menu/domain/usecases/remove_recent_search.dart';
import 'package:hika_app/features/menu/domain/usecases/save_recent_search.dart';
import 'package:hika_app/features/menu/domain/usecases/start_menu_sync.dart';
import 'package:hika_app/features/menu/domain/usecases/watch_menu.dart';
import 'package:hika_app/features/menu/domain/utils/recent_searches.dart';
import 'package:hika_app/features/menu/domain/utils/search_menu.dart';
import 'package:hika_app/features/menu/presentation/bloc/search_bloc.dart';
import 'package:mocktail/mocktail.dart';

class _MockWatchMenu extends Mock implements WatchMenu {}

class _MockStartMenuSync extends Mock implements StartMenuSync {}

class _MockLoadRecentSearches extends Mock implements LoadRecentSearches {}

class _MockSaveRecentSearch extends Mock implements SaveRecentSearch {}

class _MockRemoveRecentSearch extends Mock implements RemoveRecentSearch {}

class _MockClearRecentSearches extends Mock implements ClearRecentSearches {}

MenuItem _item(
  String id,
  String name, {
  bool isBestSeller = false,
  bool soldOut = false,
}) => MenuItem(
  id: id,
  categoryId: 'pizza',
  name: name,
  price: 100,
  isBestSeller: isBestSeller,
  isNew: false,
  soldOut: soldOut,
);

MenuCategory _category(String id, String name, List<MenuItem> items) =>
    MenuCategory(id: id, name: name, items: items);

Menu _menu(List<MenuCategory> categories, {List<Meal> meals = const []}) =>
    Menu(categories: categories, meals: meals);

const _saved = ApiSuccess<void>(null);
const _notSaved = ApiFailure<void>(CacheFailure());

void main() {
  late _MockWatchMenu mockWatchMenu;
  late _MockStartMenuSync mockStartMenuSync;
  late _MockLoadRecentSearches mockLoadRecentSearches;
  late _MockSaveRecentSearch mockSaveRecentSearch;
  late _MockRemoveRecentSearch mockRemoveRecentSearch;
  late _MockClearRecentSearches mockClearRecentSearches;
  late StreamController<ApiResult<Menu>> menuController;
  late Completer<ApiResult<List<String>>> read;

  final margherita = _item('a', 'بيتزا مارجريتا', isBestSeller: true);
  final veggie = _item('b', 'بيتزا خضار');
  final pizza = _category('pizza', 'بيتزا', [margherita, veggie]);
  final menu = _menu([pizza]);
  final shown = SearchState(
    status: ViewStatus.success,
    bestSellers: [margherita],
    categories: [pizza],
  );
  const emptyMenu = Menu(categories: [], meals: []);

  setUpAll(() {
    registerFallbackValue((recent: const <String>[], query: ''));
    registerFallbackValue((recent: const <String>[], entry: ''));
  });

  setUp(() {
    mockWatchMenu = _MockWatchMenu();
    mockStartMenuSync = _MockStartMenuSync();
    mockLoadRecentSearches = _MockLoadRecentSearches();
    mockSaveRecentSearch = _MockSaveRecentSearch();
    mockRemoveRecentSearch = _MockRemoveRecentSearch();
    mockClearRecentSearches = _MockClearRecentSearches();
    menuController = StreamController<ApiResult<Menu>>();
    when(() => mockWatchMenu()).thenAnswer((_) => menuController.stream);
    when(() => mockStartMenuSync()).thenReturn(null);
    when(() => mockLoadRecentSearches(const NoParams()))
        .thenAnswer((_) async => const ApiSuccess(<String>[]));
  });

  // Not awaited: close() never completes on a stream nobody listened to.
  tearDown(() => unawaited(menuController.close()));

  SearchBloc buildBloc() => SearchBloc(
    mockWatchMenu,
    mockStartMenuSync,
    mockLoadRecentSearches,
    mockSaveRecentSearch,
    mockRemoveRecentSearch,
    mockClearRecentSearches,
  );

  // Lets the bloc handle what was added to it or to the stream.
  Future<void> flush() => Future<void>.delayed(Duration.zero);

  // The recent searches are read only when [read] is completed.
  void stubSlowRead() {
    read = Completer();
    when(() => mockLoadRecentSearches(const NoParams()))
        .thenAnswer((_) => read.future);
  }

  // In a `verify`, the list inside the params record is matched by identity:
  // the const lists there are the same instances as the seeded state's.
  void stubSave(RecentSearchesUpdate update) {
    when(() => mockSaveRecentSearch(any())).thenAnswer((_) async => update);
  }

  void stubRemove(RecentSearchesUpdate update) {
    when(() => mockRemoveRecentSearch(any())).thenAnswer((_) async => update);
  }

  void stubClear(RecentSearchesUpdate update) {
    when(() => mockClearRecentSearches()).thenAnswer((_) async => update);
  }

  group('SearchBloc', () {
    test('should start with the skeleton when created', () {
      final bloc = buildBloc();

      expect(bloc.state, const SearchState());
      expect(bloc.state.status, ViewStatus.initial);

      bloc.close();
    });

    group('SearchStarted', () {
      blocTest<SearchBloc, SearchState>(
        'should emit the recent searches when they are read',
        setUp: () =>
            when(() => mockLoadRecentSearches(const NoParams()))
                .thenAnswer((_) async => const ApiSuccess(['فطير', 'بيتزا'])),
        build: buildBloc,
        act: (bloc) => bloc.add(const SearchStarted()),
        expect: () => const [
          SearchState(recent: ['فطير', 'بيتزا']),
        ],
      );

      blocTest<SearchBloc, SearchState>(
        'should keep the recent list empty and follow the menu when the '
        'read fails',
        setUp: () =>
            when(() => mockLoadRecentSearches(const NoParams()))
                .thenAnswer((_) async => const ApiFailure(CacheFailure())),
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const SearchStarted());
          await flush();
          menuController.add(ApiSuccess(menu));
        },
        expect: () => [shown],
      );

      blocTest<SearchBloc, SearchState>(
        'should show the menu when the recent searches are still being read',
        setUp: stubSlowRead,
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const SearchStarted());
          await flush();
          menuController.add(ApiSuccess(menu));
          await flush();
          read.complete(const ApiSuccess(['فطير']));
        },
        expect: () => [
          shown,
          shown.copyWith(recent: ['فطير']),
        ],
      );

      blocTest<SearchBloc, SearchState>(
        'should emit success with the best sellers and the categories when '
        'the menu arrives',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const SearchStarted());
          await flush();
          menuController.add(ApiSuccess(menu));
        },
        expect: () => [
          const SearchState(),
          SearchState(
            status: ViewStatus.success,
            bestSellers: [margherita],
            categories: [pizza],
          ),
        ],
      );

      blocTest<SearchBloc, SearchState>(
        'should leave out sold out best sellers and categories with no '
        'items when the menu arrives',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const SearchStarted());
          await flush();
          menuController.add(
            ApiSuccess(
              _menu([
                _category('pizza', 'بيتزا', [
                  margherita,
                  _item('c', 'بيتزا جمبري', isBestSeller: true, soldOut: true),
                ]),
                _category('feteer', 'فطير', const []),
              ]),
            ),
          );
        },
        skip: 1,
        verify: (bloc) {
          expect(bloc.state.bestSellers, [margherita]);
          expect(bloc.state.categories.map((c) => c.id), ['pizza']);
        },
      );

      blocTest<SearchBloc, SearchState>(
        'should take the best sellers from the meals section when the menu '
        'has meals',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const SearchStarted());
          await flush();
          menuController.add(
            ApiSuccess(
              _menu(
                [pizza],
                meals: const [
                  Meal(
                    id: 'm1',
                    name: 'وجبة',
                    price: 200,
                    soldOut: false,
                    slots: [],
                  ),
                ],
              ),
            ),
          );
        },
        skip: 1,
        verify: (bloc) => expect(bloc.state.bestSellers, [margherita]),
      );

      blocTest<SearchBloc, SearchState>(
        'should keep every best seller and show six chips when the menu has '
        'more than six',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const SearchStarted());
          await flush();
          menuController.add(
            ApiSuccess(
              _menu([
                _category('pizza', 'بيتزا', [
                  for (var i = 0; i < 8; i++)
                    _item('s$i', 'بيتزا $i', isBestSeller: true),
                ]),
              ]),
            ),
          );
        },
        skip: 1,
        verify: (bloc) {
          expect(bloc.state.bestSellers.map((i) => i.id), [
            for (var i = 0; i < 8; i++) 's$i',
          ]);
          expect(bloc.state.bestSellerChips.map((i) => i.id), [
            for (var i = 0; i < 6; i++) 's$i',
          ]);
        },
      );

      blocTest<SearchBloc, SearchState>(
        'should emit empty when the menu has nothing to show',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const SearchStarted());
          await flush();
          menuController.add(const ApiSuccess(emptyMenu));
        },
        skip: 1,
        expect: () => const [SearchState(status: ViewStatus.empty)],
      );

      blocTest<SearchBloc, SearchState>(
        'should emit offlineEmpty when a network failure comes first',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const SearchStarted());
          await flush();
          menuController.add(const ApiFailure(NetworkFailure()));
        },
        skip: 1,
        expect: () => const [SearchState(status: ViewStatus.offlineEmpty)],
      );

      blocTest<SearchBloc, SearchState>(
        'should emit error when a server failure comes first',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const SearchStarted());
          await flush();
          menuController.add(const ApiFailure(ServerFailure()));
        },
        skip: 1,
        expect: () => const [SearchState(status: ViewStatus.error)],
      );

      blocTest<SearchBloc, SearchState>(
        'should keep the menu when a failure comes after it',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const SearchStarted());
          await flush();
          menuController.add(ApiSuccess(menu));
          await flush();
          menuController.add(const ApiFailure(NetworkFailure()));
        },
        skip: 1,
        expect: () => [shown],
      );

      blocTest<SearchBloc, SearchState>(
        'should emit error when a failure comes after an empty menu',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const SearchStarted());
          await flush();
          menuController.add(const ApiSuccess(emptyMenu));
          await flush();
          menuController.add(const ApiFailure(ServerFailure()));
        },
        skip: 1,
        expect: () => const [
          SearchState(status: ViewStatus.empty),
          SearchState(status: ViewStatus.error),
        ],
      );

      blocTest<SearchBloc, SearchState>(
        'should search the query again when the menu changes',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const SearchStarted());
          await flush();
          menuController.add(
            ApiSuccess(
              _menu([
                _category('pizza', 'بيتزا', [margherita]),
              ]),
            ),
          );
          await flush();
          bloc.add(const SearchQueryChanged('خضار'));
          await flush();
          menuController.add(ApiSuccess(menu));
        },
        skip: 2,
        expect: () => [
          SearchState(
            status: ViewStatus.success,
            query: 'خضار',
            bestSellers: [margherita],
            categories: [
              _category('pizza', 'بيتزا', [margherita]),
            ],
          ),
          SearchState(
            status: ViewStatus.success,
            query: 'خضار',
            results: searchMenu(menu, 'خضار'),
            bestSellers: [margherita],
            categories: [pizza],
          ),
        ],
        verify: (bloc) => expect(bloc.state.results.items.single.item, veggie),
      );
    });

    group('SearchQueryChanged', () {
      blocTest<SearchBloc, SearchState>(
        'should emit the query and what it finds when the menu is loaded',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const SearchStarted());
          await flush();
          menuController.add(ApiSuccess(menu));
          await flush();
          bloc.add(const SearchQueryChanged('مارج'));
        },
        skip: 2,
        expect: () => [
          SearchState(
            status: ViewStatus.success,
            query: 'مارج',
            results: searchMenu(menu, 'مارج'),
            bestSellers: [margherita],
            categories: [pizza],
          ),
        ],
        verify: (bloc) {
          expect(bloc.state.results.items.single.item, margherita);
          expect(bloc.state.hasQuery, isTrue);
        },
      );

      blocTest<SearchBloc, SearchState>(
        'should emit the query with no results when no menu has arrived',
        build: buildBloc,
        act: (bloc) => bloc.add(const SearchQueryChanged('مارج')),
        expect: () => const [SearchState(query: 'مارج')],
      );

      blocTest<SearchBloc, SearchState>(
        'should emit no results and no query to show when the text is under '
        'two letters',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const SearchStarted());
          await flush();
          menuController.add(ApiSuccess(menu));
          await flush();
          bloc.add(const SearchQueryChanged(' ب '));
        },
        skip: 2,
        expect: () => [
          SearchState(
            status: ViewStatus.success,
            query: ' ب ',
            bestSellers: [margherita],
            categories: [pizza],
          ),
        ],
        verify: (bloc) {
          expect(bloc.state.results, SearchResults.empty);
          expect(bloc.state.hasQuery, isFalse);
        },
      );

      blocTest<SearchBloc, SearchState>(
        'should clear the results when the text is emptied',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const SearchStarted());
          await flush();
          menuController.add(ApiSuccess(menu));
          await flush();
          bloc.add(const SearchQueryChanged('مارج'));
          await flush();
          bloc.add(const SearchQueryChanged(''));
        },
        skip: 3,
        expect: () => [shown],
      );
    });

    group('SearchRetried', () {
      blocTest<SearchBloc, SearchState>(
        'should emit loading and start the sync when retried',
        build: buildBloc,
        act: (bloc) => bloc.add(const SearchRetried()),
        expect: () => const [SearchState(status: ViewStatus.loading)],
        verify: (_) => verify(() => mockStartMenuSync()).called(1),
      );

      blocTest<SearchBloc, SearchState>(
        'should emit success when the menu arrives after a retry',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const SearchStarted());
          await flush();
          menuController.add(const ApiFailure(NetworkFailure()));
          await flush();
          bloc.add(const SearchRetried());
          await flush();
          menuController.add(ApiSuccess(menu));
        },
        skip: 1,
        expect: () => [
          const SearchState(status: ViewStatus.offlineEmpty),
          const SearchState(status: ViewStatus.loading),
          shown,
        ],
      );
    });

    group('SearchSubmitted', () {
      blocTest<SearchBloc, SearchState>(
        'should save the query and emit the new recent list when the query '
        'can search',
        setUp: () => stubSave((recent: ['مارج', 'فطير'], saved: _saved)),
        build: buildBloc,
        seed: () => const SearchState(query: 'مارج', recent: ['فطير']),
        act: (bloc) => bloc.add(const SearchSubmitted()),
        expect: () => const [
          SearchState(query: 'مارج', recent: ['مارج', 'فطير']),
        ],
        verify: (_) => verify(
          () => mockSaveRecentSearch((recent: const ['فطير'], query: 'مارج')),
        ).called(1),
      );

      blocTest<SearchBloc, SearchState>(
        'should save nothing when the query is under two letters',
        build: buildBloc,
        seed: () => const SearchState(query: ' م ', recent: ['فطير']),
        act: (bloc) => bloc.add(const SearchSubmitted()),
        expect: () => const <SearchState>[],
        verify: (_) => verifyNever(() => mockSaveRecentSearch(any())),
      );

      blocTest<SearchBloc, SearchState>(
        'should save the query when it is exactly two letters',
        setUp: () => stubSave((recent: ['في'], saved: _saved)),
        build: buildBloc,
        seed: () => const SearchState(query: 'في'),
        act: (bloc) => bloc.add(const SearchSubmitted()),
        expect: () => const [
          SearchState(query: 'في', recent: ['في']),
        ],
      );

      blocTest<SearchBloc, SearchState>(
        'should emit the new recent list when the save fails',
        setUp: () => stubSave((recent: ['مارج', 'فطير'], saved: _notSaved)),
        build: buildBloc,
        seed: () => const SearchState(query: 'مارج', recent: ['فطير']),
        act: (bloc) => bloc.add(const SearchSubmitted()),
        expect: () => const [
          SearchState(query: 'مارج', recent: ['مارج', 'فطير']),
        ],
      );

      blocTest<SearchBloc, SearchState>(
        'should add to the saved searches when submitted before they are '
        'read',
        setUp: () {
          stubSlowRead();
          stubSave((recent: const ['بيتزا', 'فطير'], saved: _saved));
        },
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const SearchStarted());
          await flush();
          bloc
            ..add(const SearchQueryChanged('بيتزا'))
            ..add(const SearchSubmitted());
          await flush();
          read.complete(const ApiSuccess(['فطير']));
        },
        verify: (bloc) {
          verify(
            () =>
                mockSaveRecentSearch((recent: const ['فطير'], query: 'بيتزا')),
          ).called(1);
          expect(bloc.state.recent, ['بيتزا', 'فطير']);
        },
      );
    });

    group('SearchResultOpened', () {
      blocTest<SearchBloc, SearchState>(
        'should save the query and emit the new recent list when a result '
        'is opened',
        setUp: () => stubSave((recent: ['مارج'], saved: _saved)),
        build: buildBloc,
        seed: () => const SearchState(query: 'مارج'),
        act: (bloc) => bloc.add(const SearchResultOpened()),
        expect: () => const [
          SearchState(query: 'مارج', recent: ['مارج']),
        ],
        verify: (_) => verify(
          () => mockSaveRecentSearch((recent: const <String>[], query: 'مارج')),
        ).called(1),
      );

      blocTest<SearchBloc, SearchState>(
        'should save nothing when the query is under two letters',
        build: buildBloc,
        seed: () => const SearchState(query: 'م'),
        act: (bloc) => bloc.add(const SearchResultOpened()),
        expect: () => const <SearchState>[],
        verify: (_) => verifyNever(() => mockSaveRecentSearch(any())),
      );
    });

    group('RecentSearchRemoved', () {
      blocTest<SearchBloc, SearchState>(
        'should emit the list without the entry when one is removed',
        setUp: () => stubRemove((recent: ['بيتزا'], saved: _saved)),
        build: buildBloc,
        seed: () => const SearchState(recent: ['فطير', 'بيتزا']),
        act: (bloc) => bloc.add(const RecentSearchRemoved('فطير')),
        expect: () => const [
          SearchState(recent: ['بيتزا']),
        ],
        verify: (_) => verify(
          () => mockRemoveRecentSearch((
            recent: const ['فطير', 'بيتزا'],
            entry: 'فطير',
          )),
        ).called(1),
      );

      blocTest<SearchBloc, SearchState>(
        'should emit the list without the entry when the save fails',
        setUp: () => stubRemove((recent: ['بيتزا'], saved: _notSaved)),
        build: buildBloc,
        seed: () => const SearchState(recent: ['فطير', 'بيتزا']),
        act: (bloc) => bloc.add(const RecentSearchRemoved('فطير')),
        expect: () => const [
          SearchState(recent: ['بيتزا']),
        ],
      );

      blocTest<SearchBloc, SearchState>(
        'should remove both entries when two are removed before the first '
        'save ends',
        setUp: () =>
            when(() => mockRemoveRecentSearch(any()))
                .thenAnswer((invocation) async {
                  final params =
                      invocation.positionalArguments.single
                          as ({List<String> recent, String entry});
                  await Future<void>.delayed(Duration.zero);
                  return (
                    recent: [
                      for (final entry in params.recent)
                        if (entry != params.entry) entry,
                    ],
                    saved: _saved,
                  );
                }),
        build: buildBloc,
        seed: () => const SearchState(recent: ['فطير', 'بيتزا', 'حواوشي']),
        act: (bloc) => bloc
          ..add(const RecentSearchRemoved('فطير'))
          ..add(const RecentSearchRemoved('بيتزا')),
        wait: const Duration(milliseconds: 10),
        expect: () => const [
          SearchState(recent: ['بيتزا', 'حواوشي']),
          SearchState(recent: ['حواوشي']),
        ],
      );
    });

    group('RecentSearchesCleared', () {
      blocTest<SearchBloc, SearchState>(
        'should emit an empty recent list when cleared',
        setUp: () => stubClear((recent: const [], saved: _saved)),
        build: buildBloc,
        seed: () => const SearchState(recent: ['فطير', 'بيتزا']),
        act: (bloc) => bloc.add(const RecentSearchesCleared()),
        expect: () => const [SearchState()],
        verify: (_) => verify(() => mockClearRecentSearches()).called(1),
      );

      blocTest<SearchBloc, SearchState>(
        'should emit an empty recent list when the save fails',
        setUp: () => stubClear((recent: const [], saved: _notSaved)),
        build: buildBloc,
        seed: () => const SearchState(recent: ['فطير', 'بيتزا']),
        act: (bloc) => bloc.add(const RecentSearchesCleared()),
        expect: () => const [SearchState()],
      );
    });
  });
}
