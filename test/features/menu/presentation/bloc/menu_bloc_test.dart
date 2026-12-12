import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/presentation/view_status.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/menu/domain/entities/menu.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/domain/usecases/start_menu_sync.dart';
import 'package:hika_app/features/menu/domain/usecases/watch_menu.dart';
import 'package:hika_app/features/menu/domain/utils/menu_sections.dart';
import 'package:hika_app/features/menu/presentation/bloc/menu_bloc.dart';
import 'package:mocktail/mocktail.dart';

class _MockWatchMenu extends Mock implements WatchMenu {}

class _MockStartMenuSync extends Mock implements StartMenuSync {}

MenuItem _item(String id) => MenuItem(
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

  final menu = _menu([_item('a')]);
  final shown = MenuState(
    status: ViewStatus.success,
    sections: menuSections(menu),
  );
  const emptyMenu = Menu(categories: [], meals: []);

  setUp(() {
    mockWatchMenu = _MockWatchMenu();
    mockStartMenuSync = _MockStartMenuSync();
    menuController = StreamController<ApiResult<Menu>>();
    when(() => mockWatchMenu()).thenAnswer((_) => menuController.stream);
    when(() => mockStartMenuSync()).thenReturn(null);
  });

  // Not awaited: close() never completes on a stream nobody listened to.
  tearDown(() => unawaited(menuController.close()));

  MenuBloc buildBloc() => MenuBloc(mockWatchMenu, mockStartMenuSync);

  // Lets the bloc handle what was added to the stream.
  Future<void> flush() => Future<void>.delayed(Duration.zero);

  group('MenuBloc', () {
    test('should start with the skeleton when created', () {
      final bloc = buildBloc();

      expect(bloc.state, const MenuState());
      expect(bloc.state.status, ViewStatus.initial);

      bloc.close();
    });

    group('MenuStarted', () {
      blocTest<MenuBloc, MenuState>(
        'should emit success with the sections when the menu arrives',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const MenuStarted());
          await flush();
          menuController.add(ApiSuccess(menu));
        },
        expect: () => [shown],
      );

      blocTest<MenuBloc, MenuState>(
        'should emit the new sections when the menu changes',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const MenuStarted());
          await flush();
          menuController.add(ApiSuccess(menu));
          await flush();
          menuController.add(ApiSuccess(_menu([_item('a'), _item('b')])));
        },
        expect: () => [
          shown,
          MenuState(
            status: ViewStatus.success,
            sections: menuSections(_menu([_item('a'), _item('b')])),
          ),
        ],
      );

      blocTest<MenuBloc, MenuState>(
        'should emit empty when the menu has nothing to show',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const MenuStarted());
          await flush();
          menuController.add(const ApiSuccess(emptyMenu));
        },
        expect: () => const [MenuState(status: ViewStatus.empty)],
      );

      blocTest<MenuBloc, MenuState>(
        'should emit offlineEmpty when a network failure comes first',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const MenuStarted());
          await flush();
          menuController.add(const ApiFailure(NetworkFailure()));
        },
        expect: () => const [
          MenuState(status: ViewStatus.offlineEmpty, failure: NetworkFailure()),
        ],
      );

      blocTest<MenuBloc, MenuState>(
        'should emit error when a server failure comes first',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const MenuStarted());
          await flush();
          menuController.add(const ApiFailure(ServerFailure()));
        },
        expect: () => const [
          MenuState(status: ViewStatus.error, failure: ServerFailure()),
        ],
      );

      blocTest<MenuBloc, MenuState>(
        'should keep the menu when a failure comes after it',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const MenuStarted());
          await flush();
          menuController.add(ApiSuccess(menu));
          await flush();
          menuController.add(const ApiFailure(NetworkFailure()));
        },
        expect: () => [shown],
      );

      blocTest<MenuBloc, MenuState>(
        'should emit error when a failure comes after an empty menu',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const MenuStarted());
          await flush();
          menuController.add(const ApiSuccess(emptyMenu));
          await flush();
          menuController.add(const ApiFailure(ServerFailure()));
        },
        expect: () => const [
          MenuState(status: ViewStatus.empty),
          MenuState(status: ViewStatus.error, failure: ServerFailure()),
        ],
      );
    });

    group('MenuRetried', () {
      blocTest<MenuBloc, MenuState>(
        'should emit loading and start the sync when retried',
        build: buildBloc,
        act: (bloc) => bloc.add(const MenuRetried()),
        expect: () => const [MenuState(status: ViewStatus.loading)],
        verify: (_) => verify(() => mockStartMenuSync()).called(1),
      );

      blocTest<MenuBloc, MenuState>(
        'should emit success when the menu arrives after a retry',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const MenuStarted());
          await flush();
          menuController.add(const ApiFailure(NetworkFailure()));
          await flush();
          bloc.add(const MenuRetried());
          await flush();
          menuController.add(ApiSuccess(menu));
        },
        expect: () => [
          const MenuState(
            status: ViewStatus.offlineEmpty,
            failure: NetworkFailure(),
          ),
          const MenuState(status: ViewStatus.loading),
          shown,
        ],
      );
    });
  });
}
