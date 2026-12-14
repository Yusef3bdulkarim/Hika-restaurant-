import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/presentation/view_status.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/menu/domain/entities/meal.dart';
import 'package:hika_app/features/menu/domain/entities/meal_selection.dart';
import 'package:hika_app/features/menu/domain/entities/menu.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/domain/usecases/start_menu_sync.dart';
import 'package:hika_app/features/menu/domain/usecases/watch_menu.dart';
import 'package:hika_app/features/menu/presentation/bloc/meal_details_bloc.dart';
import 'package:mocktail/mocktail.dart';

class _MockWatchMenu extends Mock implements WatchMenu {}

class _MockStartMenuSync extends Mock implements StartMenuSync {}

const _mealId = 'meal-single';

MenuItem _item(String id, {bool soldOut = false}) => MenuItem(
  id: id,
  categoryId: 'cat',
  name: id,
  price: 50,
  isBestSeller: false,
  isNew: false,
  soldOut: soldOut,
);

MealOption _option(String id, {int priceDiff = 0, bool soldOut = false}) =>
    MealOption(
      item: _item(id, soldOut: soldOut),
      priceDiff: priceDiff,
    );

final _chicken = _option('sarokh-chicken');
final _mix = _option('sarokh-mix');
final _shrimp = _option('sarokh-shrimp', priceDiff: 30);
final _fries = _option('fries');

// Slot 0 rockets (default chicken) · slot 1 fixed fries.
Meal _meal({
  String id = _mealId,
  List<MealOption>? rockets,
  MealOption? friesOption,
  bool soldOut = false,
}) {
  final options = rockets ?? [_chicken, _mix, _shrimp];
  final fries = friesOption ?? _fries;
  return Meal(
    id: id,
    name: 'وجبة',
    price: 160,
    soldOut: soldOut,
    slots: [
      MealSlot(
        name: 'الصاروخ',
        fixed: false,
        options: options,
        defaultOption: options.first,
      ),
      MealSlot(
        name: 'البطاطس',
        fixed: true,
        options: [fries],
        defaultOption: fries,
      ),
    ],
  );
}

Menu _menu(List<Meal> meals) => Menu(categories: const [], meals: meals);

void main() {
  late _MockWatchMenu mockWatchMenu;
  late _MockStartMenuSync mockStartMenuSync;
  late StreamController<ApiResult<Menu>> menuController;

  final meal = _meal();
  final chickenOut = _option('sarokh-chicken', soldOut: true);
  final shown = MealDetailsState(
    status: ViewStatus.success,
    meal: meal,
    selection: MealSelection.from(picks: [_chicken, _fries]),
  );

  setUp(() {
    mockWatchMenu = _MockWatchMenu();
    mockStartMenuSync = _MockStartMenuSync();
    menuController = StreamController<ApiResult<Menu>>();
    when(() => mockWatchMenu()).thenAnswer((_) => menuController.stream);
    when(() => mockStartMenuSync()).thenReturn(null);
  });

  // Not awaited: close() never completes on a stream nobody listened to.
  tearDown(() => unawaited(menuController.close()));

  MealDetailsBloc buildBloc() =>
      MealDetailsBloc(mockWatchMenu, mockStartMenuSync);

  // Lets the bloc handle what was added to the stream.
  Future<void> flush() => Future<void>.delayed(Duration.zero);

  // Starts the bloc and shows [menu].
  Future<void> show(MealDetailsBloc bloc, Menu menu) async {
    bloc.add(const MealDetailsStarted(_mealId));
    await flush();
    menuController.add(ApiSuccess(menu));
    await flush();
  }

  group('MealDetailsBloc', () {
    test('should start with the skeleton when created', () {
      final bloc = buildBloc();

      expect(bloc.state, const MealDetailsState());

      bloc.close();
    });

    group('MealDetailsStarted', () {
      blocTest<MealDetailsBloc, MealDetailsState>(
        'should emit success with the defaults when the meal arrives',
        build: buildBloc,
        act: (bloc) => show(bloc, _menu([meal])),
        expect: () => [shown],
      );

      blocTest<MealDetailsBloc, MealDetailsState>(
        'should emit the auto swap when the default is out',
        build: buildBloc,
        act: (bloc) => show(
          bloc,
          _menu([
            _meal(rockets: [chickenOut, _mix, _shrimp]),
          ]),
        ),
        expect: () => [
          isA<MealDetailsState>()
              .having((s) => s.selection?.picks, 'picks', [_mix, _fries])
              .having((s) => s.swaps, 'swaps', [
                MealSwap(slotIndex: 0, out: chickenOut, picked: _mix),
              ]),
        ],
      );

      blocTest<MealDetailsBloc, MealDetailsState>(
        'should emit empty when the meal is not in the menu',
        build: buildBloc,
        act: (bloc) => show(bloc, _menu([_meal(id: 'other')])),
        expect: () => [const MealDetailsState(status: ViewStatus.empty)],
      );

      blocTest<MealDetailsBloc, MealDetailsState>(
        'should emit empty when the meal is removed after it was shown',
        build: buildBloc,
        act: (bloc) async {
          await show(bloc, _menu([meal]));
          menuController.add(ApiSuccess(_menu(const [])));
        },
        expect: () => [shown, const MealDetailsState(status: ViewStatus.empty)],
      );

      blocTest<MealDetailsBloc, MealDetailsState>(
        'should emit offline empty when a network failure comes first',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const MealDetailsStarted(_mealId));
          await flush();
          menuController.add(const ApiFailure(NetworkFailure()));
        },
        expect: () => [
          const MealDetailsState(
            status: ViewStatus.offlineEmpty,
            failure: NetworkFailure(),
          ),
        ],
      );

      blocTest<MealDetailsBloc, MealDetailsState>(
        'should emit error when another failure comes first',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const MealDetailsStarted(_mealId));
          await flush();
          menuController.add(const ApiFailure(ServerFailure()));
        },
        expect: () => [
          const MealDetailsState(
            status: ViewStatus.error,
            failure: ServerFailure(),
          ),
        ],
      );

      blocTest<MealDetailsBloc, MealDetailsState>(
        'should keep the meal when a failure comes after it was shown',
        build: buildBloc,
        act: (bloc) async {
          await show(bloc, _menu([meal]));
          menuController.add(const ApiFailure(NetworkFailure()));
        },
        expect: () => [shown],
      );

      blocTest<MealDetailsBloc, MealDetailsState>(
        'should emit success with other meals when the meal is out',
        build: buildBloc,
        act: (bloc) => show(
          bloc,
          _menu([
            _meal(soldOut: true),
            _meal(id: 'b'),
            _meal(id: 'c', soldOut: true),
          ]),
        ),
        expect: () => [
          MealDetailsState(
            status: ViewStatus.success,
            meal: _meal(soldOut: true),
            selection: MealSelection.from(picks: [_chicken, _fries]),
            others: [_meal(id: 'b')],
          ),
        ],
      );
    });

    group('live menu change', () {
      blocTest<MealDetailsBloc, MealDetailsState>(
        'should reconcile with a swap when the pick goes out',
        build: buildBloc,
        act: (bloc) async {
          await show(bloc, _menu([meal]));
          bloc.add(MealPickChosen(0, _shrimp));
          await flush();
          final shrimpOut = _option(
            'sarokh-shrimp',
            priceDiff: 30,
            soldOut: true,
          );
          menuController.add(
            ApiSuccess(
              _menu([
                _meal(rockets: [_chicken, _mix, shrimpOut]),
              ]),
            ),
          );
        },
        skip: 2,
        expect: () => [
          isA<MealDetailsState>()
              .having((s) => s.selection?.picks, 'picks', [_chicken, _fries])
              .having((s) => s.swaps, 'swaps', [
                MealSwap(slotIndex: 0, out: _shrimp, picked: _chicken),
              ]),
        ],
      );

      blocTest<MealDetailsBloc, MealDetailsState>(
        'should show the new meal when the menu changes',
        build: buildBloc,
        act: (bloc) async {
          await show(bloc, _menu([meal]));
          final shrimp40 = _option('sarokh-shrimp', priceDiff: 40);
          menuController.add(
            ApiSuccess(
              _menu([
                _meal(rockets: [_chicken, _mix, shrimp40]),
              ]),
            ),
          );
        },
        skip: 1,
        expect: () => [
          isA<MealDetailsState>().having(
            (s) => s.meal?.slots.first.options.last.priceDiff,
            'new diff',
            40,
          ),
        ],
      );

      blocTest<MealDetailsBloc, MealDetailsState>(
        'should keep the note and qty when the menu changes',
        build: buildBloc,
        act: (bloc) async {
          await show(bloc, _menu([meal]));
          bloc
            ..add(const MealNoteChanged('بدون بصل'))
            ..add(const MealQtyChanged(3));
          await flush();
          final shrimp40 = _option('sarokh-shrimp', priceDiff: 40);
          menuController.add(
            ApiSuccess(
              _menu([
                _meal(rockets: [_chicken, _mix, shrimp40]),
              ]),
            ),
          );
        },
        skip: 3,
        expect: () => [
          isA<MealDetailsState>()
              .having((s) => s.selection?.note, 'note', 'بدون بصل')
              .having((s) => s.selection?.qty, 'qty', 3),
        ],
      );

      blocTest<MealDetailsBloc, MealDetailsState>(
        'should show the meal with the defaults when it comes back after out',
        build: buildBloc,
        act: (bloc) async {
          await show(bloc, _menu([_meal(soldOut: true)]));
          menuController.add(ApiSuccess(_menu([meal])));
        },
        skip: 1,
        expect: () => [shown],
      );

      blocTest<MealDetailsBloc, MealDetailsState>(
        'should keep empty when a failure comes after the meal was removed',
        build: buildBloc,
        act: (bloc) async {
          await show(bloc, _menu(const []));
          menuController.add(const ApiFailure(NetworkFailure()));
        },
        expect: () => [const MealDetailsState(status: ViewStatus.empty)],
      );

      blocTest<MealDetailsBloc, MealDetailsState>(
        'should keep a shown swap when another slot gets a new one',
        build: buildBloc,
        act: (bloc) async {
          await show(
            bloc,
            _menu([
              _meal(rockets: [chickenOut, _mix, _shrimp]),
            ]),
          );
          final friesOut = _option('fries', soldOut: true);
          final curly = _option('curly');
          menuController.add(
            ApiSuccess(
              _menu([
                Meal(
                  id: _mealId,
                  name: 'وجبة',
                  price: 160,
                  soldOut: false,
                  slots: [
                    MealSlot(
                      name: 'الصاروخ',
                      fixed: false,
                      options: [chickenOut, _mix, _shrimp],
                      defaultOption: chickenOut,
                    ),
                    MealSlot(
                      name: 'البطاطس',
                      fixed: false,
                      options: [friesOut, curly],
                      defaultOption: friesOut,
                    ),
                  ],
                ),
              ]),
            ),
          );
        },
        skip: 1,
        expect: () => [
          isA<MealDetailsState>().having((s) => s.swaps, 'swaps', [
            MealSwap(slotIndex: 0, out: chickenOut, picked: _mix),
            MealSwap(slotIndex: 1, out: _fries, picked: _option('curly')),
          ]),
        ],
      );

      blocTest<MealDetailsBloc, MealDetailsState>(
        'should drop the swaps when the meal goes out',
        build: buildBloc,
        act: (bloc) async {
          await show(
            bloc,
            _menu([
              _meal(rockets: [chickenOut, _mix, _shrimp]),
            ]),
          );
          menuController.add(
            ApiSuccess(
              _menu([
                _meal(rockets: [chickenOut, _mix, _shrimp], soldOut: true),
              ]),
            ),
          );
        },
        skip: 1,
        expect: () => [
          isA<MealDetailsState>()
              .having((s) => s.selection?.picks, 'picks', [chickenOut, _fries])
              .having((s) => s.swaps, 'swaps', isEmpty),
        ],
      );
    });

    group('MealDetailsRetried', () {
      blocTest<MealDetailsBloc, MealDetailsState>(
        'should show the skeleton and restart the sync when retried',
        build: buildBloc,
        seed: () => const MealDetailsState(
          status: ViewStatus.error,
          failure: ServerFailure(),
        ),
        act: (bloc) => bloc.add(const MealDetailsRetried()),
        expect: () => [const MealDetailsState(status: ViewStatus.loading)],
        verify: (_) => verify(() => mockStartMenuSync()).called(1),
      );

      blocTest<MealDetailsBloc, MealDetailsState>(
        'should show the meal when a result comes after the retry',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const MealDetailsStarted(_mealId));
          await flush();
          menuController.add(const ApiFailure(ServerFailure()));
          await flush();
          bloc.add(const MealDetailsRetried());
          await flush();
          menuController.add(ApiSuccess(_menu([meal])));
        },
        expect: () => [
          const MealDetailsState(
            status: ViewStatus.error,
            failure: ServerFailure(),
          ),
          const MealDetailsState(status: ViewStatus.loading),
          shown,
        ],
      );
    });

    group('MealPickChosen', () {
      blocTest<MealDetailsBloc, MealDetailsState>(
        'should pick the option when it is available',
        build: buildBloc,
        act: (bloc) async {
          await show(bloc, _menu([meal]));
          bloc.add(MealPickChosen(0, _shrimp));
        },
        skip: 1,
        expect: () => [
          isA<MealDetailsState>().having((s) => s.selection?.picks, 'picks', [
            _shrimp,
            _fries,
          ]),
        ],
      );

      blocTest<MealDetailsBloc, MealDetailsState>(
        'should clear the slot swap when the user picks in that slot',
        build: buildBloc,
        act: (bloc) async {
          await show(
            bloc,
            _menu([
              _meal(rockets: [chickenOut, _mix, _shrimp]),
            ]),
          );
          bloc.add(MealPickChosen(0, _shrimp));
        },
        skip: 1,
        expect: () => [
          isA<MealDetailsState>()
              .having((s) => s.selection?.picks, 'picks', [_shrimp, _fries])
              .having((s) => s.swaps, 'swaps', isEmpty),
        ],
      );

      blocTest<MealDetailsBloc, MealDetailsState>(
        'should clear the slot swap when the user picks the same option',
        build: buildBloc,
        act: (bloc) async {
          await show(
            bloc,
            _menu([
              _meal(rockets: [chickenOut, _mix, _shrimp]),
            ]),
          );
          bloc.add(MealPickChosen(0, _mix));
        },
        skip: 1,
        expect: () => [
          isA<MealDetailsState>()
              .having((s) => s.selection?.picks, 'picks', [_mix, _fries])
              .having((s) => s.swaps, 'swaps', isEmpty),
        ],
      );

      blocTest<MealDetailsBloc, MealDetailsState>(
        'should keep the swap when the picked option is sold out',
        build: buildBloc,
        act: (bloc) async {
          await show(
            bloc,
            _menu([
              _meal(rockets: [chickenOut, _mix, _shrimp]),
            ]),
          );
          bloc.add(MealPickChosen(0, chickenOut));
        },
        skip: 1,
        expect: () => <MealDetailsState>[],
      );

      blocTest<MealDetailsBloc, MealDetailsState>(
        'should ignore the pick when the slot index is out of range',
        build: buildBloc,
        act: (bloc) async {
          await show(
            bloc,
            _menu([
              _meal(rockets: [chickenOut, _mix, _shrimp]),
            ]),
          );
          bloc.add(MealPickChosen(5, _mix));
        },
        skip: 1,
        expect: () => <MealDetailsState>[],
      );

      blocTest<MealDetailsBloc, MealDetailsState>(
        'should ignore the pick when the meal is out',
        build: buildBloc,
        act: (bloc) async {
          await show(bloc, _menu([_meal(soldOut: true)]));
          bloc.add(MealPickChosen(0, _mix));
        },
        skip: 1,
        expect: () => <MealDetailsState>[],
      );

      blocTest<MealDetailsBloc, MealDetailsState>(
        'should ignore the pick when the meal is not shown yet',
        build: buildBloc,
        act: (bloc) => bloc.add(MealPickChosen(0, _shrimp)),
        expect: () => <MealDetailsState>[],
      );
    });

    group('MealNoteChanged', () {
      blocTest<MealDetailsBloc, MealDetailsState>(
        'should set the note when it changes',
        build: buildBloc,
        act: (bloc) async {
          await show(bloc, _menu([meal]));
          bloc.add(const MealNoteChanged('بدون بصل'));
        },
        skip: 1,
        expect: () => [
          isA<MealDetailsState>().having(
            (s) => s.selection?.note,
            'note',
            'بدون بصل',
          ),
        ],
      );

      blocTest<MealDetailsBloc, MealDetailsState>(
        'should ignore the note when the meal is not shown yet',
        build: buildBloc,
        act: (bloc) => bloc.add(const MealNoteChanged('بدون بصل')),
        expect: () => <MealDetailsState>[],
      );
    });

    group('MealQtyChanged', () {
      blocTest<MealDetailsBloc, MealDetailsState>(
        'should set the qty when it changes',
        build: buildBloc,
        act: (bloc) async {
          await show(bloc, _menu([meal]));
          bloc.add(const MealQtyChanged(4));
        },
        skip: 1,
        expect: () => [
          isA<MealDetailsState>().having((s) => s.selection?.qty, 'qty', 4),
        ],
      );

      blocTest<MealDetailsBloc, MealDetailsState>(
        'should ignore the qty when the meal is not shown yet',
        build: buildBloc,
        act: (bloc) => bloc.add(const MealQtyChanged(4)),
        expect: () => <MealDetailsState>[],
      );
    });
  });
}
