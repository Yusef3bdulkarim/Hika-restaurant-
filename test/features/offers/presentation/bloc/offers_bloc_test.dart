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
import 'package:hika_app/features/offers/domain/entities/offers.dart';
import 'package:hika_app/features/offers/domain/entities/promo_code.dart';
import 'package:hika_app/features/offers/domain/usecases/start_promo_codes_sync.dart';
import 'package:hika_app/features/offers/domain/usecases/watch_promo_codes.dart';
import 'package:hika_app/features/offers/domain/utils/build_offers.dart';
import 'package:hika_app/features/offers/presentation/bloc/offers_bloc.dart';
import 'package:mocktail/mocktail.dart';

class _MockWatchMenu extends Mock implements WatchMenu {}

class _MockStartMenuSync extends Mock implements StartMenuSync {}

class _MockWatchPromoCodes extends Mock implements WatchPromoCodes {}

class _MockStartPromoCodesSync extends Mock implements StartPromoCodesSync {}

final _noon = DateTime(2026, 12, 15, 12);

PromoCode _code(String code, {int days = 10}) => PromoCode(
  code: code,
  value: const PercentOff(20),
  endsAt: _noon.add(Duration(days: days)),
);

MenuItem _item(String id, {bool discounted = true}) => MenuItem(
  id: id,
  categoryId: 'pizza',
  name: 'صنف',
  price: 100,
  isBestSeller: false,
  isNew: false,
  soldOut: false,
  discount: discounted
      ? ItemDiscount(percent: 15, endsAt: _noon.add(const Duration(days: 10)))
      : null,
);

Menu _menu(List<MenuItem> items) => Menu(
  categories: [
    for (final item in items)
      MenuCategory(id: 'c-${item.id}', name: 'قسم', items: [item]),
  ],
  meals: const [],
);

void main() {
  late _MockWatchMenu mockWatchMenu;
  late _MockStartMenuSync mockStartMenuSync;
  late _MockWatchPromoCodes mockWatchPromoCodes;
  late _MockStartPromoCodesSync mockStartPromoCodesSync;
  late StreamController<ApiResult<Menu>> menuController;
  late StreamController<ApiResult<List<PromoCode>>> codesController;
  late DateTime now;

  final code = _code('HIKA20');
  final item = _item('tuna');
  const noOffers = Menu(categories: [], meals: []);

  setUp(() {
    mockWatchMenu = _MockWatchMenu();
    mockStartMenuSync = _MockStartMenuSync();
    mockWatchPromoCodes = _MockWatchPromoCodes();
    mockStartPromoCodesSync = _MockStartPromoCodesSync();
    menuController = StreamController<ApiResult<Menu>>();
    codesController = StreamController<ApiResult<List<PromoCode>>>();
    now = _noon;
    when(() => mockWatchMenu()).thenAnswer((_) => menuController.stream);
    when(() => mockWatchPromoCodes()).thenAnswer((_) => codesController.stream);
    when(() => mockStartMenuSync()).thenReturn(null);
    when(() => mockStartPromoCodesSync()).thenReturn(null);
  });

  // Not awaited: close() never completes on a stream nobody listened to.
  tearDown(() {
    unawaited(menuController.close());
    unawaited(codesController.close());
  });

  OffersBloc buildBloc() => OffersBloc(
    mockWatchMenu,
    mockStartMenuSync,
    mockWatchPromoCodes,
    mockStartPromoCodesSync,
    clock: () => now,
  );

  // Lets the bloc handle what was added before.
  Future<void> flush() => Future<void>.delayed(Duration.zero);

  Future<void> add(OffersBloc bloc, OffersEvent event) {
    bloc.add(event);
    return flush();
  }

  Future<void> sendMenu(ApiResult<Menu> result) {
    menuController.add(result);
    return flush();
  }

  Future<void> sendCodes(ApiResult<List<PromoCode>> result) {
    codesController.add(result);
    return flush();
  }

  /// Opens the page and gives the first answer of both sources.
  Future<void> open(
    OffersBloc bloc, {
    required ApiResult<List<PromoCode>> codes,
    required ApiResult<Menu> menu,
  }) async {
    await add(bloc, const OffersStarted());
    await sendCodes(codes);
    await sendMenu(menu);
  }

  OffersState shown({
    List<PromoCode> codes = const [],
    List<MenuItem> items = const [],
    OfferFilter filter = OfferFilter.all,
    ViewStatus status = ViewStatus.success,
    DateTime? at,
    bool codesFailed = false,
    bool itemsFailed = false,
  }) => OffersState(
    status: status,
    offers: buildOffers(
      codes: codes,
      items: items,
      now: at ?? _noon,
      filter: filter,
    ),
    filter: filter,
    builtAt: at ?? _noon,
    codesFailed: codesFailed,
    itemsFailed: itemsFailed,
  );

  // The state after the first of the two answers: still the skeleton.
  const waiting = OffersState();

  const offline = ApiFailure<Menu>(NetworkFailure());
  const codesOffline = ApiFailure<List<PromoCode>>(NetworkFailure());

  group('OffersBloc', () {
    test('should start with the skeleton when created', () {
      final bloc = buildBloc();
      addTearDown(bloc.close);

      expect(bloc.state, const OffersState());
      expect(bloc.state.status, ViewStatus.initial);
    });

    group('OffersStarted', () {
      blocTest<OffersBloc, OffersState>(
        'should keep the skeleton when only the codes answered',
        build: buildBloc,
        act: (bloc) async {
          await add(bloc, const OffersStarted());
          await sendCodes(ApiSuccess([code]));
        },
        expect: () => const [waiting],
      );

      blocTest<OffersBloc, OffersState>(
        'should keep the skeleton when only the menu answered',
        build: buildBloc,
        act: (bloc) async {
          await add(bloc, const OffersStarted());
          await sendMenu(ApiSuccess(_menu([item])));
        },
        expect: () => const [waiting],
      );

      blocTest<OffersBloc, OffersState>(
        'should keep the skeleton when the first answer is a failure',
        build: buildBloc,
        act: (bloc) async {
          await add(bloc, const OffersStarted());
          await sendCodes(codesOffline);
        },
        expect: () => const [waiting],
      );

      blocTest<OffersBloc, OffersState>(
        'should emit the codes and the items when both sources answered',
        build: buildBloc,
        act: (bloc) => open(
          bloc,
          codes: ApiSuccess([code]),
          menu: ApiSuccess(_menu([item])),
        ),
        expect: () => [
          waiting,
          shown(codes: [code], items: [item]),
        ],
      );

      blocTest<OffersBloc, OffersState>(
        'should take the items of every category in menu order',
        build: buildBloc,
        act: (bloc) => open(
          bloc,
          codes: const ApiSuccess([]),
          menu: ApiSuccess(_menu([_item('b'), _item('a')])),
        ),
        expect: () => [
          waiting,
          shown(items: [_item('b'), _item('a')]),
        ],
      );

      blocTest<OffersBloc, OffersState>(
        'should emit the new offers when the codes change',
        build: buildBloc,
        act: (bloc) async {
          await open(
            bloc,
            codes: ApiSuccess([code]),
            menu: const ApiSuccess(noOffers),
          );
          await sendCodes(ApiSuccess([code, _code('FETEER15')]));
        },
        skip: 2,
        expect: () => [
          shown(codes: [code, _code('FETEER15')]),
        ],
      );
    });

    group('one source failed', () {
      blocTest<OffersBloc, OffersState>(
        'should show the items and mark the codes when the codes failed',
        build: buildBloc,
        act: (bloc) =>
            open(bloc, codes: codesOffline, menu: ApiSuccess(_menu([item]))),
        expect: () => [
          waiting,
          shown(items: [item], codesFailed: true),
        ],
      );

      blocTest<OffersBloc, OffersState>(
        'should show the codes and mark the items when the menu failed',
        build: buildBloc,
        act: (bloc) => open(bloc, codes: ApiSuccess([code]), menu: offline),
        expect: () => [
          waiting,
          shown(codes: [code], itemsFailed: true),
        ],
      );

      blocTest<OffersBloc, OffersState>(
        'should clear the mark when the failed source gives a value',
        build: buildBloc,
        act: (bloc) async {
          await open(bloc, codes: ApiSuccess([code]), menu: offline);
          await sendMenu(ApiSuccess(_menu([item])));
        },
        skip: 2,
        expect: () => [
          shown(codes: [code], items: [item]),
        ],
      );

      blocTest<OffersBloc, OffersState>(
        'should keep the last codes when they fail later',
        build: buildBloc,
        act: (bloc) async {
          await open(
            bloc,
            codes: ApiSuccess([code]),
            menu: ApiSuccess(_menu([item])),
          );
          await sendCodes(codesOffline);
        },
        verify: (bloc) =>
            expect(bloc.state, shown(codes: [code], items: [item])),
      );

      blocTest<OffersBloc, OffersState>(
        'should keep the last items when the menu fails later',
        build: buildBloc,
        act: (bloc) async {
          await open(
            bloc,
            codes: ApiSuccess([code]),
            menu: ApiSuccess(_menu([item])),
          );
          await sendMenu(offline);
        },
        verify: (bloc) =>
            expect(bloc.state, shown(codes: [code], items: [item])),
      );
    });

    group('nothing to show', () {
      blocTest<OffersBloc, OffersState>(
        'should emit empty when both sources are fine',
        build: buildBloc,
        act: (bloc) => open(
          bloc,
          codes: const ApiSuccess([]),
          menu: ApiSuccess(_menu([_item('plain', discounted: false)])),
        ),
        expect: () => const [waiting, OffersState(status: ViewStatus.empty)],
      );

      blocTest<OffersBloc, OffersState>(
        'should emit offlineEmpty when both failed with no network',
        build: buildBloc,
        act: (bloc) => open(bloc, codes: codesOffline, menu: offline),
        expect: () => const [
          waiting,
          OffersState(
            status: ViewStatus.offlineEmpty,
            codesFailed: true,
            itemsFailed: true,
            failure: NetworkFailure(),
          ),
        ],
      );

      blocTest<OffersBloc, OffersState>(
        'should emit offlineEmpty when one is offline and the other is empty',
        build: buildBloc,
        act: (bloc) =>
            open(bloc, codes: codesOffline, menu: const ApiSuccess(noOffers)),
        expect: () => const [
          waiting,
          OffersState(
            status: ViewStatus.offlineEmpty,
            codesFailed: true,
            failure: NetworkFailure(),
          ),
        ],
      );

      blocTest<OffersBloc, OffersState>(
        'should emit error when only one of the two failures is the network',
        build: buildBloc,
        act: (bloc) => open(
          bloc,
          codes: codesOffline,
          menu: const ApiFailure(ServerFailure()),
        ),
        expect: () => const [
          waiting,
          OffersState(
            status: ViewStatus.error,
            codesFailed: true,
            itemsFailed: true,
            failure: ServerFailure(),
          ),
        ],
      );

      blocTest<OffersBloc, OffersState>(
        'should emit error when one failed and the other is empty',
        build: buildBloc,
        act: (bloc) => open(
          bloc,
          codes: const ApiFailure(PermissionFailure()),
          menu: const ApiSuccess(noOffers),
        ),
        expect: () => const [
          waiting,
          OffersState(
            status: ViewStatus.error,
            codesFailed: true,
            failure: PermissionFailure(),
          ),
        ],
      );
    });

    group('OffersFilterChanged', () {
      blocTest<OffersBloc, OffersState>(
        'should emit only the codes when the codes chip is chosen',
        build: buildBloc,
        act: (bloc) async {
          await open(
            bloc,
            codes: ApiSuccess([code]),
            menu: ApiSuccess(_menu([item])),
          );
          await add(bloc, const OffersFilterChanged(OfferFilter.codes));
        },
        skip: 2,
        expect: () => [
          shown(codes: [code], filter: OfferFilter.codes),
        ],
      );

      blocTest<OffersBloc, OffersState>(
        'should stay a success when only the chosen filter has no offers',
        build: buildBloc,
        act: (bloc) async {
          await open(
            bloc,
            codes: ApiSuccess([code]),
            menu: const ApiSuccess(noOffers),
          );
          await add(bloc, const OffersFilterChanged(OfferFilter.items));
        },
        skip: 2,
        expect: () => [shown(filter: OfferFilter.items)],
      );

      blocTest<OffersBloc, OffersState>(
        'should keep the filter when a live update arrives',
        build: buildBloc,
        act: (bloc) async {
          await open(
            bloc,
            codes: ApiSuccess([code]),
            menu: ApiSuccess(_menu([item])),
          );
          await add(bloc, const OffersFilterChanged(OfferFilter.items));
          await sendMenu(ApiSuccess(_menu([item, _item('new')])));
        },
        skip: 3,
        expect: () => [
          shown(items: [item, _item('new')], filter: OfferFilter.items),
        ],
      );

      blocTest<OffersBloc, OffersState>(
        'should leave out an offer that ended when a chip is chosen',
        build: buildBloc,
        act: (bloc) async {
          await open(
            bloc,
            codes: ApiSuccess([code, _code('SOON', days: 1)]),
            menu: const ApiSuccess(noOffers),
          );
          now = _noon.add(const Duration(days: 2));
          await add(bloc, const OffersFilterChanged(OfferFilter.codes));
        },
        skip: 2,
        expect: () => [
          shown(
            codes: [code],
            filter: OfferFilter.codes,
            at: _noon.add(const Duration(days: 2)),
          ),
        ],
      );

      blocTest<OffersBloc, OffersState>(
        'should emit empty when every offer ended before the chip is chosen',
        build: buildBloc,
        act: (bloc) async {
          await open(
            bloc,
            codes: ApiSuccess([code]),
            menu: const ApiSuccess(noOffers),
          );
          now = code.endsAt;
          await add(bloc, const OffersFilterChanged(OfferFilter.codes));
        },
        skip: 2,
        expect: () => const [
          OffersState(status: ViewStatus.empty, filter: OfferFilter.codes),
        ],
      );
    });

    group('OffersRetried', () {
      blocTest<OffersBloc, OffersState>(
        'should emit loading and start both syncs when nothing is shown',
        build: buildBloc,
        act: (bloc) async {
          await open(bloc, codes: codesOffline, menu: offline);
          await add(bloc, const OffersRetried());
        },
        skip: 2,
        expect: () => const [OffersState(status: ViewStatus.loading)],
        verify: (_) {
          verify(() => mockStartMenuSync()).called(1);
          verify(() => mockStartPromoCodesSync()).called(1);
        },
      );

      blocTest<OffersBloc, OffersState>(
        'should keep loading when only one of two failed sources answered',
        build: buildBloc,
        act: (bloc) async {
          await open(bloc, codes: codesOffline, menu: offline);
          await add(bloc, const OffersRetried());
          await sendCodes(ApiSuccess([code]));
        },
        verify: (bloc) =>
            expect(bloc.state, const OffersState(status: ViewStatus.loading)),
      );

      blocTest<OffersBloc, OffersState>(
        'should emit the offers when both sources answer after a retry',
        build: buildBloc,
        act: (bloc) async {
          await open(bloc, codes: codesOffline, menu: offline);
          await add(bloc, const OffersRetried());
          await sendCodes(ApiSuccess([code]));
          await sendMenu(ApiSuccess(_menu([item])));
        },
        verify: (bloc) =>
            expect(bloc.state, shown(codes: [code], items: [item])),
      );

      blocTest<OffersBloc, OffersState>(
        'should emit refreshing with the offers when some are shown',
        build: buildBloc,
        act: (bloc) async {
          await open(
            bloc,
            codes: codesOffline,
            menu: ApiSuccess(_menu([item])),
          );
          await add(bloc, const OffersRetried());
        },
        skip: 2,
        expect: () => [
          shown(
            items: [item],
            codesFailed: true,
            status: ViewStatus.refreshing,
          ),
        ],
      );

      blocTest<OffersBloc, OffersState>(
        'should emit success again when the failed source fails again',
        build: buildBloc,
        act: (bloc) async {
          await open(
            bloc,
            codes: codesOffline,
            menu: ApiSuccess(_menu([item])),
          );
          await add(bloc, const OffersRetried());
          await sendCodes(codesOffline);
        },
        skip: 3,
        expect: () => [
          shown(items: [item], codesFailed: true),
        ],
      );

      blocTest<OffersBloc, OffersState>(
        'should emit loading when the shown offers ended before the answer',
        build: buildBloc,
        act: (bloc) async {
          await open(bloc, codes: ApiSuccess([code]), menu: offline);
          now = code.endsAt;
          await add(bloc, const OffersRetried());
        },
        skip: 2,
        expect: () => const [OffersState(status: ViewStatus.loading)],
      );

      blocTest<OffersBloc, OffersState>(
        'should start the syncs once when retried again before the answer',
        build: buildBloc,
        act: (bloc) async {
          await open(bloc, codes: codesOffline, menu: offline);
          await add(bloc, const OffersRetried());
          await add(bloc, const OffersRetried());
        },
        verify: (_) {
          verify(() => mockStartMenuSync()).called(1);
          verify(() => mockStartPromoCodesSync()).called(1);
        },
      );

      blocTest<OffersBloc, OffersState>(
        'should keep the filter when retried',
        build: buildBloc,
        act: (bloc) async {
          await open(bloc, codes: ApiSuccess([code]), menu: offline);
          await add(bloc, const OffersFilterChanged(OfferFilter.items));
          await add(bloc, const OffersRetried());
          await sendMenu(ApiSuccess(_menu([item])));
        },
        verify: (bloc) =>
            expect(bloc.state, shown(items: [item], filter: OfferFilter.items)),
      );
    });
  });
}
