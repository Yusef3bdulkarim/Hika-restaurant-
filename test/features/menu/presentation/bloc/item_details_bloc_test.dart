import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/presentation/view_status.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/favorites/domain/usecases/set_favorite.dart';
import 'package:hika_app/features/favorites/domain/usecases/watch_is_favorite.dart';
import 'package:hika_app/features/menu/domain/entities/item_selection.dart';
import 'package:hika_app/features/menu/domain/entities/menu.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/domain/usecases/start_menu_sync.dart';
import 'package:hika_app/features/menu/domain/usecases/watch_menu.dart';
import 'package:hika_app/features/menu/presentation/bloc/item_details_bloc.dart';
import 'package:mocktail/mocktail.dart';

class _MockWatchMenu extends Mock implements WatchMenu {}

class _MockStartMenuSync extends Mock implements StartMenuSync {}

class _MockWatchIsFavorite extends Mock implements WatchIsFavorite {}

class _MockSetFavorite extends Mock implements SetFavorite {}

const _itemId = 'pizza-mix';
const _uid = 'user-1';

const _cheese = Addon(id: 'cheese', name: 'جبنة زيادة', price: 25);
const _tuna = FlavorOption(id: 'tuna', name: 'تونة');
const _sausage = FlavorOption(id: 'sausage', name: 'سجق');

ItemSize _size(SizeKey key, {bool soldOut = false}) =>
    ItemSize(key: key, price: 100, soldOut: soldOut);

MenuItem _pizza({
  bool smallSoldOut = false,
  bool largeSoldOut = false,
  bool soldOut = false,
}) => MenuItem(
  id: _itemId,
  categoryId: 'pizza',
  name: 'بيتزا مشكل',
  isBestSeller: false,
  isNew: false,
  soldOut: soldOut,
  sizes: [
    _size(SizeKey.small, soldOut: smallSoldOut),
    _size(SizeKey.medium),
    _size(SizeKey.large, soldOut: largeSoldOut),
  ],
  addons: const [_cheese],
  flavors: const FlavorGroup(count: 2, options: [_tuna, _sausage]),
);

MenuItem _other(String id) => MenuItem(
  id: id,
  categoryId: 'pizza',
  name: 'صنف',
  price: 100,
  isBestSeller: false,
  isNew: false,
  soldOut: false,
);

Menu _menu(List<MenuItem> items) => Menu(
  categories: [MenuCategory(id: 'pizza', name: 'قسم', items: items)],
  meals: const [],
);

void main() {
  late _MockWatchMenu mockWatchMenu;
  late _MockStartMenuSync mockStartMenuSync;
  late StreamController<ApiResult<Menu>> menuController;
  late _MockWatchIsFavorite mockWatchIsFavorite;
  late _MockSetFavorite mockSetFavorite;
  late StreamController<ApiResult<bool>> favoriteController;

  setUpAll(() => registerFallbackValue((uid: '', itemId: '', on: false)));

  final pizza = _pizza();
  final menu = _menu([pizza, _other('a')]);
  final shown = ItemDetailsState(
    status: ViewStatus.success,
    item: pizza,
    selection: ItemSelection(size: SizeKey.medium),
  );

  setUp(() {
    mockWatchMenu = _MockWatchMenu();
    mockStartMenuSync = _MockStartMenuSync();
    menuController = StreamController<ApiResult<Menu>>();
    when(() => mockWatchMenu()).thenAnswer((_) => menuController.stream);
    when(() => mockStartMenuSync()).thenReturn(null);
    mockWatchIsFavorite = _MockWatchIsFavorite();
    mockSetFavorite = _MockSetFavorite();
    favoriteController = StreamController<ApiResult<bool>>();
    when(() => mockWatchIsFavorite(uid: _uid, itemId: _itemId))
        .thenAnswer((_) => favoriteController.stream);
    when(() => mockSetFavorite(any()))
        .thenAnswer((_) async => const ApiSuccess<void>(null));
  });

  // Not awaited: close() never completes on a stream nobody listened to.
  tearDown(() {
    unawaited(menuController.close());
    unawaited(favoriteController.close());
  });

  ItemDetailsBloc buildBloc() => ItemDetailsBloc(
    mockWatchMenu,
    mockStartMenuSync,
    mockWatchIsFavorite,
    mockSetFavorite,
  );

  // Lets the bloc handle what was added to the stream.
  Future<void> flush() => Future<void>.delayed(Duration.zero);

  // Starts the bloc and shows [menu], so the selection events have an item.
  Future<void> show(ItemDetailsBloc bloc) async {
    bloc.add(const ItemDetailsStarted(_itemId));
    await flush();
    menuController.add(ApiSuccess(menu));
    await flush();
  }

  group('ItemDetailsBloc', () {
    test('should start with the skeleton when created', () {
      final bloc = buildBloc();

      expect(bloc.state, const ItemDetailsState());

      bloc.close();
    });

    group('ItemDetailsStarted', () {
      blocTest<ItemDetailsBloc, ItemDetailsState>(
        'should emit success with the preselection when the item arrives',
        build: buildBloc,
        act: show,
        expect: () => [shown],
      );

      blocTest<ItemDetailsBloc, ItemDetailsState>(
        'should emit the similar items when the item is sold out',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const ItemDetailsStarted(_itemId));
          await flush();
          menuController.add(
            ApiSuccess(_menu([_pizza(soldOut: true), _other('a')])),
          );
        },
        expect: () => [
          ItemDetailsState(
            status: ViewStatus.success,
            item: _pizza(soldOut: true),
            selection: ItemSelection(size: SizeKey.medium),
            similar: [_other('a')],
          ),
        ],
      );

      blocTest<ItemDetailsBloc, ItemDetailsState>(
        'should emit empty when the menu has no such item',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const ItemDetailsStarted(_itemId));
          await flush();
          menuController.add(ApiSuccess(_menu([_other('a')])));
        },
        expect: () => const [ItemDetailsState(status: ViewStatus.empty)],
      );

      blocTest<ItemDetailsBloc, ItemDetailsState>(
        'should emit empty when the item is removed while shown',
        build: buildBloc,
        act: (bloc) async {
          await show(bloc);
          menuController.add(ApiSuccess(_menu([_other('a')])));
        },
        expect: () => [shown, const ItemDetailsState(status: ViewStatus.empty)],
      );

      blocTest<ItemDetailsBloc, ItemDetailsState>(
        'should keep empty when a network failure comes after the item is removed',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const ItemDetailsStarted(_itemId));
          await flush();
          menuController.add(ApiSuccess(_menu([_other('a')])));
          await flush();
          menuController.add(const ApiFailure(NetworkFailure()));
        },
        expect: () => const [ItemDetailsState(status: ViewStatus.empty)],
      );

      blocTest<ItemDetailsBloc, ItemDetailsState>(
        'should emit offlineEmpty when a network failure comes first',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const ItemDetailsStarted(_itemId));
          await flush();
          menuController.add(const ApiFailure(NetworkFailure()));
        },
        expect: () => const [
          ItemDetailsState(
            status: ViewStatus.offlineEmpty,
            failure: NetworkFailure(),
          ),
        ],
      );

      blocTest<ItemDetailsBloc, ItemDetailsState>(
        'should emit error when a server failure comes first',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const ItemDetailsStarted(_itemId));
          await flush();
          menuController.add(const ApiFailure(ServerFailure()));
        },
        expect: () => const [
          ItemDetailsState(status: ViewStatus.error, failure: ServerFailure()),
        ],
      );

      blocTest<ItemDetailsBloc, ItemDetailsState>(
        'should keep the item when a failure comes after it',
        build: buildBloc,
        act: (bloc) async {
          await show(bloc);
          menuController.add(const ApiFailure(NetworkFailure()));
        },
        expect: () => [shown],
      );

      blocTest<ItemDetailsBloc, ItemDetailsState>(
        'should preselect again when the chosen size sells out live',
        build: buildBloc,
        act: (bloc) async {
          await show(bloc);
          bloc.add(const ItemSizeChosen(SizeKey.large));
          await flush();
          menuController.add(ApiSuccess(_menu([_pizza(largeSoldOut: true)])));
        },
        skip: 2,
        expect: () => [
          ItemDetailsState(
            status: ViewStatus.success,
            item: _pizza(largeSoldOut: true),
            selection: ItemSelection(size: SizeKey.medium),
          ),
        ],
      );

      blocTest<ItemDetailsBloc, ItemDetailsState>(
        'should keep the valid choices when the menu changes',
        build: buildBloc,
        act: (bloc) async {
          await show(bloc);
          bloc.add(const ItemAddonToggled('cheese'));
          await flush();
          menuController.add(ApiSuccess(_menu([_pizza(largeSoldOut: true)])));
        },
        skip: 2,
        expect: () => [
          ItemDetailsState(
            status: ViewStatus.success,
            item: _pizza(largeSoldOut: true),
            selection: ItemSelection(
              size: SizeKey.medium,
              addonIds: const {'cheese'},
            ),
          ),
        ],
      );
    });

    group('ItemDetailsStarted with a line', () {
      const swap = (out: SizeKey.large, picked: SizeKey.medium);
      final line = ItemLine(
        itemId: _itemId,
        name: 'بيتزا مشكل',
        qty: 2,
        unitPrice: 125,
        size: SizeKey.large,
        addonIds: const ['cheese'],
        flavorCounts: const {'tuna': 2},
        note: 'بدون بصل',
      );

      ItemSelection lineSelection({
        SizeKey size = SizeKey.large,
        int qty = 2,
      }) => ItemSelection(
        size: size,
        addonIds: const {'cheese'},
        flavorCounts: const {'tuna': 2},
        note: 'بدون بصل',
        qty: qty,
      );

      final filled = ItemDetailsState(
        status: ViewStatus.success,
        item: pizza,
        selection: lineSelection(),
      );
      final swapped = ItemDetailsState(
        status: ViewStatus.success,
        item: _pizza(largeSoldOut: true),
        selection: lineSelection(size: SizeKey.medium),
        sizeSwap: swap,
      );

      // Starts the bloc from [line] and shows [items].
      Future<void> edit(ItemDetailsBloc bloc, List<MenuItem> items) async {
        bloc.add(ItemDetailsStarted(_itemId, line: line));
        await flush();
        menuController.add(ApiSuccess(_menu(items)));
        await flush();
      }

      blocTest<ItemDetailsBloc, ItemDetailsState>(
        'should emit the choices of the line when the item arrives',
        build: buildBloc,
        act: (bloc) => edit(bloc, [pizza]),
        expect: () => [filled],
      );

      blocTest<ItemDetailsBloc, ItemDetailsState>(
        'should emit the size swap when the size of the line is sold out',
        build: buildBloc,
        act: (bloc) => edit(bloc, [_pizza(largeSoldOut: true)]),
        expect: () => [swapped],
      );

      blocTest<ItemDetailsBloc, ItemDetailsState>(
        'should clear the size swap when another size is chosen',
        build: buildBloc,
        act: (bloc) async {
          await edit(bloc, [_pizza(largeSoldOut: true)]);
          bloc.add(const ItemSizeChosen(SizeKey.small));
        },
        skip: 1,
        expect: () => [
          ItemDetailsState(
            status: ViewStatus.success,
            item: _pizza(largeSoldOut: true),
            selection: lineSelection(size: SizeKey.small),
          ),
        ],
      );

      blocTest<ItemDetailsBloc, ItemDetailsState>(
        'should clear the size swap when the picked size is chosen again',
        build: buildBloc,
        act: (bloc) async {
          await edit(bloc, [_pizza(largeSoldOut: true)]);
          bloc.add(const ItemSizeChosen(SizeKey.medium));
        },
        skip: 1,
        expect: () => [
          ItemDetailsState(
            status: ViewStatus.success,
            item: _pizza(largeSoldOut: true),
            selection: lineSelection(size: SizeKey.medium),
          ),
        ],
      );

      blocTest<ItemDetailsBloc, ItemDetailsState>(
        'should keep the size swap when a sold-out size is chosen',
        build: buildBloc,
        act: (bloc) async {
          await edit(bloc, [_pizza(largeSoldOut: true)]);
          bloc.add(const ItemSizeChosen(SizeKey.large));
        },
        expect: () => [swapped],
      );

      blocTest<ItemDetailsBloc, ItemDetailsState>(
        'should keep the size swap when the menu changes',
        build: buildBloc,
        act: (bloc) async {
          await edit(bloc, [_pizza(largeSoldOut: true)]);
          menuController.add(ApiSuccess(menu));
        },
        skip: 1,
        expect: () => [
          ItemDetailsState(
            status: ViewStatus.success,
            item: pizza,
            selection: lineSelection(size: SizeKey.medium),
            sizeSwap: swap,
          ),
        ],
      );

      blocTest<ItemDetailsBloc, ItemDetailsState>(
        'should keep the size swap when the favorite changes',
        build: buildBloc,
        act: (bloc) async {
          await edit(bloc, [_pizza(largeSoldOut: true)]);
          bloc.add(const ItemAccountChanged(_uid));
          await flush();
          favoriteController.add(const ApiSuccess(true));
        },
        skip: 1,
        expect: () => [
          ItemDetailsState(
            status: ViewStatus.success,
            item: _pizza(largeSoldOut: true),
            selection: lineSelection(size: SizeKey.medium),
            sizeSwap: swap,
            isFavorite: true,
          ),
        ],
      );

      blocTest<ItemDetailsBloc, ItemDetailsState>(
        'should keep the change of the user when the menu changes after it',
        build: buildBloc,
        act: (bloc) async {
          await edit(bloc, [pizza]);
          bloc.add(const ItemQtyChanged(5));
          await flush();
          menuController.add(ApiSuccess(_menu([_pizza(smallSoldOut: true)])));
        },
        skip: 2,
        expect: () => [
          ItemDetailsState(
            status: ViewStatus.success,
            item: _pizza(smallSoldOut: true),
            selection: lineSelection(qty: 5),
          ),
        ],
      );

      blocTest<ItemDetailsBloc, ItemDetailsState>(
        'should emit the choices of the line when the menu arrives after a retry',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(ItemDetailsStarted(_itemId, line: line));
          await flush();
          menuController.add(const ApiFailure(NetworkFailure()));
          await flush();
          bloc.add(const ItemDetailsRetried());
          await flush();
          menuController.add(ApiSuccess(menu));
        },
        skip: 2,
        expect: () => [filled],
      );

      blocTest<ItemDetailsBloc, ItemDetailsState>(
        'should emit the choices of the line again when a removed item is back',
        build: buildBloc,
        act: (bloc) async {
          await edit(bloc, [pizza]);
          bloc.add(const ItemQtyChanged(5));
          await flush();
          menuController.add(ApiSuccess(_menu([_other('a')])));
          await flush();
          menuController.add(ApiSuccess(menu));
        },
        skip: 3,
        expect: () => [filled],
      );
    });

    group('ItemDetailsRetried', () {
      blocTest<ItemDetailsBloc, ItemDetailsState>(
        'should emit loading and start the sync when retried',
        build: buildBloc,
        act: (bloc) => bloc.add(const ItemDetailsRetried()),
        expect: () => const [ItemDetailsState(status: ViewStatus.loading)],
        verify: (_) => verify(() => mockStartMenuSync()).called(1),
      );

      blocTest<ItemDetailsBloc, ItemDetailsState>(
        'should emit success when the menu arrives after a retry',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const ItemDetailsStarted(_itemId));
          await flush();
          menuController.add(const ApiFailure(NetworkFailure()));
          await flush();
          bloc.add(const ItemDetailsRetried());
          await flush();
          menuController.add(ApiSuccess(menu));
        },
        expect: () => [
          const ItemDetailsState(
            status: ViewStatus.offlineEmpty,
            failure: NetworkFailure(),
          ),
          const ItemDetailsState(status: ViewStatus.loading),
          shown,
        ],
      );
    });

    group('selection events', () {
      ItemDetailsState withSelection(ItemSelection selection) =>
          ItemDetailsState(
            status: ViewStatus.success,
            item: pizza,
            selection: selection,
          );

      blocTest<ItemDetailsBloc, ItemDetailsState>(
        'should ignore a selection event when no item is shown',
        build: buildBloc,
        act: (bloc) => bloc.add(const ItemQtyChanged(3)),
        expect: () => const <ItemDetailsState>[],
      );

      blocTest<ItemDetailsBloc, ItemDetailsState>(
        'should pick the size when a size is chosen',
        build: buildBloc,
        act: (bloc) async {
          await show(bloc);
          bloc.add(const ItemSizeChosen(SizeKey.large));
        },
        skip: 1,
        expect: () => [withSelection(ItemSelection(size: SizeKey.large))],
      );

      blocTest<ItemDetailsBloc, ItemDetailsState>(
        'should turn the add-on on when it is toggled',
        build: buildBloc,
        act: (bloc) async {
          await show(bloc);
          bloc.add(const ItemAddonToggled('cheese'));
        },
        skip: 1,
        expect: () => [
          withSelection(
            ItemSelection(size: SizeKey.medium, addonIds: const {'cheese'}),
          ),
        ],
      );

      blocTest<ItemDetailsBloc, ItemDetailsState>(
        'should count the flavor when a flavor is added',
        build: buildBloc,
        act: (bloc) async {
          await show(bloc);
          bloc.add(const ItemFlavorAdded('tuna'));
        },
        skip: 1,
        expect: () => [
          withSelection(
            ItemSelection(
              size: SizeKey.medium,
              flavorCounts: const {'tuna': 1},
            ),
          ),
        ],
      );

      blocTest<ItemDetailsBloc, ItemDetailsState>(
        'should drop the flavor when its last one is removed',
        build: buildBloc,
        act: (bloc) async {
          await show(bloc);
          bloc
            ..add(const ItemFlavorAdded('tuna'))
            ..add(const ItemFlavorRemoved('tuna'));
        },
        skip: 2,
        expect: () => [withSelection(ItemSelection(size: SizeKey.medium))],
      );

      blocTest<ItemDetailsBloc, ItemDetailsState>(
        'should set the note when the note changes',
        build: buildBloc,
        act: (bloc) async {
          await show(bloc);
          bloc.add(const ItemNoteChanged('بدون بصل'));
        },
        skip: 1,
        expect: () => [
          withSelection(ItemSelection(size: SizeKey.medium, note: 'بدون بصل')),
        ],
      );

      blocTest<ItemDetailsBloc, ItemDetailsState>(
        'should set the qty when the qty changes',
        build: buildBloc,
        act: (bloc) async {
          await show(bloc);
          bloc.add(const ItemQtyChanged(3));
        },
        skip: 1,
        expect: () => [
          withSelection(ItemSelection(size: SizeKey.medium, qty: 3)),
        ],
      );

      blocTest<ItemDetailsBloc, ItemDetailsState>(
        'should emit a new flavor max notice each time + is tapped at the max',
        build: buildBloc,
        act: (bloc) async {
          await show(bloc);
          bloc
            ..add(const ItemFlavorAdded('tuna'))
            ..add(const ItemFlavorAdded('sausage'))
            ..add(const ItemFlavorAdded('tuna'))
            ..add(const ItemFlavorAdded('tuna'));
        },
        skip: 3,
        expect: () {
          final full = ItemSelection(
            size: SizeKey.medium,
            flavorCounts: const {'tuna': 1, 'sausage': 1},
          );
          return [
            withSelection(full)
                .copyWith(notice: const ItemFlavorMaxNotice(seq: 1)),
            withSelection(full)
                .copyWith(notice: const ItemFlavorMaxNotice(seq: 2)),
          ];
        },
      );
    });

    group('favorite', () {
      // Starts the bloc and signs in, so the heart is watched.
      Future<void> signIn(ItemDetailsBloc bloc) async {
        bloc
          ..add(const ItemDetailsStarted(_itemId))
          ..add(const ItemAccountChanged(_uid));
        await flush();
      }

      blocTest<ItemDetailsBloc, ItemDetailsState>(
        'should emit the watched value when an account is set',
        build: buildBloc,
        act: (bloc) async {
          await signIn(bloc);
          favoriteController.add(const ApiSuccess(true));
        },
        expect: () => const [ItemDetailsState(isFavorite: true)],
      );

      blocTest<ItemDetailsBloc, ItemDetailsState>(
        'should emit false and stop the watch when the account becomes null',
        build: buildBloc,
        act: (bloc) async {
          await signIn(bloc);
          favoriteController.add(const ApiSuccess(true));
          await flush();
          bloc.add(const ItemAccountChanged(null));
          await flush();
        },
        expect: () => const [
          ItemDetailsState(isFavorite: true),
          ItemDetailsState(),
        ],
        verify: (_) => expect(favoriteController.hasListener, isFalse),
      );

      blocTest<ItemDetailsBloc, ItemDetailsState>(
        'should emit false with a failed notice when the watch fails',
        build: buildBloc,
        act: (bloc) async {
          await signIn(bloc);
          favoriteController.add(const ApiSuccess(true));
          await flush();
          favoriteController.add(const ApiFailure(ServerFailure()));
        },
        expect: () => const [
          ItemDetailsState(isFavorite: true),
          ItemDetailsState(notice: ItemFavoriteFailedNotice(seq: 1)),
        ],
      );

      blocTest<ItemDetailsBloc, ItemDetailsState>(
        'should keep the heart when the menu changes',
        build: buildBloc,
        act: (bloc) async {
          await signIn(bloc);
          favoriteController.add(const ApiSuccess(true));
          await flush();
          menuController.add(ApiSuccess(menu));
        },
        expect: () => [
          const ItemDetailsState(isFavorite: true),
          shown.copyWith(isFavorite: true),
        ],
      );

      blocTest<ItemDetailsBloc, ItemDetailsState>(
        'should remove the favorite when toggled on a favorite',
        build: buildBloc,
        act: (bloc) async {
          await signIn(bloc);
          favoriteController.add(const ApiSuccess(true));
          await flush();
          bloc.add(const ItemFavoriteToggled());
        },
        verify: (_) => verify(
          () => mockSetFavorite((uid: _uid, itemId: _itemId, on: false)),
        ).called(1),
      );

      blocTest<ItemDetailsBloc, ItemDetailsState>(
        'should send one write when toggled twice before the watch shows the first',
        setUp: () =>
            when(() => mockSetFavorite(any()))
                .thenAnswer((_) => Completer<ApiResult<void>>().future),
        build: buildBloc,
        act: (bloc) async {
          await signIn(bloc);
          favoriteController.add(const ApiSuccess(false));
          await flush();
          bloc
            ..add(const ItemFavoriteToggled())
            ..add(const ItemFavoriteToggled());
        },
        verify: (_) => verify(
          () => mockSetFavorite((uid: _uid, itemId: _itemId, on: true)),
        ).called(1),
      );

      blocTest<ItemDetailsBloc, ItemDetailsState>(
        'should send the next write when the watch shows the first before the server answers',
        setUp: () =>
            when(() => mockSetFavorite(any()))
                .thenAnswer((_) => Completer<ApiResult<void>>().future),
        build: buildBloc,
        act: (bloc) async {
          await signIn(bloc);
          favoriteController.add(const ApiSuccess(false));
          await flush();
          bloc.add(const ItemFavoriteToggled());
          await flush();
          favoriteController.add(const ApiSuccess(true));
          await flush();
          bloc.add(const ItemFavoriteToggled());
        },
        verify: (_) => verifyInOrder([
          () => mockSetFavorite((uid: _uid, itemId: _itemId, on: true)),
          () => mockSetFavorite((uid: _uid, itemId: _itemId, on: false)),
        ]),
      );

      blocTest<ItemDetailsBloc, ItemDetailsState>(
        'should send no write when toggled before the watch gives a value',
        build: buildBloc,
        act: (bloc) async {
          await signIn(bloc);
          bloc.add(const ItemFavoriteToggled());
        },
        verify: (_) => verifyNever(() => mockSetFavorite(any())),
      );

      blocTest<ItemDetailsBloc, ItemDetailsState>(
        'should do nothing when toggled with no account',
        build: buildBloc,
        act: (bloc) => bloc
          ..add(const ItemDetailsStarted(_itemId))
          ..add(const ItemFavoriteToggled()),
        expect: () => const <ItemDetailsState>[],
        verify: (_) => verifyNever(() => mockSetFavorite(any())),
      );

      blocTest<ItemDetailsBloc, ItemDetailsState>(
        'should emit a failed notice when the write fails',
        setUp: () =>
            when(() => mockSetFavorite(any()))
                .thenAnswer((_) async => const ApiFailure(NetworkFailure())),
        build: buildBloc,
        act: (bloc) async {
          await signIn(bloc);
          favoriteController.add(const ApiSuccess(true));
          await flush();
          bloc.add(const ItemFavoriteToggled());
        },
        expect: () => const [
          ItemDetailsState(isFavorite: true),
          ItemDetailsState(
            isFavorite: true,
            notice: ItemFavoriteFailedNotice(seq: 1),
          ),
        ],
      );
    });
  });
}
