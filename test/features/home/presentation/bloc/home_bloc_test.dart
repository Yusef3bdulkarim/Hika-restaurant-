import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/presentation/view_status.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/home/domain/entities/home_banner.dart';
import 'package:hika_app/features/home/domain/usecases/start_banners_sync.dart';
import 'package:hika_app/features/home/domain/usecases/watch_banners.dart';
import 'package:hika_app/features/home/domain/utils/build_home.dart';
import 'package:hika_app/features/home/presentation/bloc/home_bloc.dart';
import 'package:hika_app/features/menu/domain/entities/menu.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/domain/usecases/start_menu_sync.dart';
import 'package:hika_app/features/menu/domain/usecases/watch_menu.dart';
import 'package:hika_app/features/offers/domain/entities/promo_code.dart';
import 'package:hika_app/features/offers/domain/usecases/start_promo_codes_sync.dart';
import 'package:hika_app/features/offers/domain/usecases/watch_promo_codes.dart';
import 'package:mocktail/mocktail.dart';

class _MockWatchMenu extends Mock implements WatchMenu {}

class _MockStartMenuSync extends Mock implements StartMenuSync {}

class _MockWatchBanners extends Mock implements WatchBanners {}

class _MockStartBannersSync extends Mock implements StartBannersSync {}

class _MockWatchPromoCodes extends Mock implements WatchPromoCodes {}

class _MockStartPromoCodesSync extends Mock implements StartPromoCodesSync {}

final _noon = DateTime(2026, 12, 17, 12);
final _later = _noon.add(const Duration(days: 2));

Menu _menu(String itemId) => Menu(
  categories: [
    MenuCategory(
      id: 'pizza',
      name: 'بيتزا',
      items: [
        MenuItem(
          id: itemId,
          categoryId: 'pizza',
          name: 'بيتزا تونة',
          price: 100,
          isBestSeller: true,
          isNew: false,
          soldOut: false,
        ),
      ],
    ),
  ],
  meals: const [],
);

final _tuna = _menu('tuna');
const _emptyMenu = Menu(
  categories: [MenuCategory(id: 'pizza', name: 'بيتزا', items: [])],
  meals: [],
);

const _banner = HomeBanner(
  id: 'pizza',
  title: 'كل أنواع البيتزا',
  target: CategoryBannerTarget('pizza'),
);

/// Ends between [_noon] and [_later].
final _code = PromoCode(
  code: 'HIKA20',
  value: const PercentOff(20),
  endsAt: _noon.add(const Duration(days: 1)),
);

const _menuOffline = ApiFailure<Menu>(NetworkFailure());
const _menuError = ApiFailure<Menu>(ServerFailure());
const _bannersError = ApiFailure<List<HomeBanner>>(ServerFailure());
const _codesError = ApiFailure<List<PromoCode>>(ServerFailure());

void main() {
  late _MockWatchMenu mockWatchMenu;
  late _MockStartMenuSync mockStartMenuSync;
  late _MockWatchBanners mockWatchBanners;
  late _MockStartBannersSync mockStartBannersSync;
  late _MockWatchPromoCodes mockWatchPromoCodes;
  late _MockStartPromoCodesSync mockStartPromoCodesSync;
  late StreamController<ApiResult<Menu>> menuController;
  late StreamController<ApiResult<List<HomeBanner>>> bannersController;
  late StreamController<ApiResult<List<PromoCode>>> codesController;
  late DateTime now;

  setUp(() {
    mockWatchMenu = _MockWatchMenu();
    mockStartMenuSync = _MockStartMenuSync();
    mockWatchBanners = _MockWatchBanners();
    mockStartBannersSync = _MockStartBannersSync();
    mockWatchPromoCodes = _MockWatchPromoCodes();
    mockStartPromoCodesSync = _MockStartPromoCodesSync();
    menuController = StreamController<ApiResult<Menu>>();
    bannersController = StreamController<ApiResult<List<HomeBanner>>>();
    codesController = StreamController<ApiResult<List<PromoCode>>>();
    now = _noon;
    when(() => mockWatchMenu()).thenAnswer((_) => menuController.stream);
    when(() => mockWatchBanners()).thenAnswer((_) => bannersController.stream);
    when(() => mockWatchPromoCodes()).thenAnswer((_) => codesController.stream);
    when(() => mockStartMenuSync()).thenReturn(null);
    when(() => mockStartBannersSync()).thenReturn(null);
    when(() => mockStartPromoCodesSync()).thenReturn(null);
  });

  // Not awaited: close() never completes on a stream nobody listened to.
  tearDown(() {
    unawaited(menuController.close());
    unawaited(bannersController.close());
    unawaited(codesController.close());
  });

  HomeBloc buildBloc() => HomeBloc(
    mockWatchMenu,
    mockStartMenuSync,
    mockWatchBanners,
    mockStartBannersSync,
    mockWatchPromoCodes,
    mockStartPromoCodesSync,
    clock: () => now,
  );

  // Lets the bloc handle what was added before.
  Future<void> flush() => Future<void>.delayed(Duration.zero);

  Future<void> add(HomeBloc bloc, HomeEvent event) {
    bloc.add(event);
    return flush();
  }

  Future<void> sendMenu(ApiResult<Menu> result) {
    menuController.add(result);
    return flush();
  }

  Future<void> sendBanners(ApiResult<List<HomeBanner>> result) {
    bannersController.add(result);
    return flush();
  }

  Future<void> sendCodes(ApiResult<List<PromoCode>> result) {
    codesController.add(result);
    return flush();
  }

  /// Opens the page and gives the first answer of every source: two
  /// skeleton answers (one state), then the page.
  Future<void> open(
    HomeBloc bloc, {
    ApiResult<Menu>? menu,
    ApiResult<List<HomeBanner>> banners = const ApiSuccess([_banner]),
    ApiResult<List<PromoCode>>? codes,
  }) async {
    await add(bloc, const HomeStarted());
    await sendCodes(codes ?? ApiSuccess([_code]));
    await sendBanners(banners);
    await sendMenu(menu ?? ApiSuccess(_tuna));
  }

  HomeState shown({
    Menu? menu,
    List<HomeBanner> banners = const [_banner],
    List<PromoCode>? codes,
    DateTime? at,
  }) => HomeState(
    status: ViewStatus.success,
    content: buildHome(
      menu: menu ?? _tuna,
      banners: banners,
      codes: codes ?? [_code],
      now: at ?? _noon,
    ),
    builtAt: at ?? _noon,
  );

  void verifySyncs(int times) {
    if (times == 0) {
      verifyNever(() => mockStartMenuSync());
      verifyNever(() => mockStartBannersSync());
      verifyNever(() => mockStartPromoCodesSync());
      return;
    }
    verify(() => mockStartMenuSync()).called(times);
    verify(() => mockStartBannersSync()).called(times);
    verify(() => mockStartPromoCodesSync()).called(times);
  }

  // The state after an answer that is not enough yet: still the skeleton.
  const waiting = HomeState();
  const loading = HomeState(status: ViewStatus.loading);
  const offline = HomeState(
    status: ViewStatus.offlineEmpty,
    failure: NetworkFailure(),
  );

  group('HomeBloc', () {
    test('should start with the skeleton when created', () {
      final bloc = buildBloc();
      addTearDown(bloc.close);

      expect(bloc.state, waiting);
      expect(bloc.state.status, ViewStatus.initial);
    });

    group('HomeStarted', () {
      blocTest<HomeBloc, HomeState>(
        'should keep the skeleton when only the menu answered',
        build: buildBloc,
        act: (bloc) async {
          await add(bloc, const HomeStarted());
          await sendMenu(ApiSuccess(_tuna));
        },
        expect: () => const [waiting],
      );

      blocTest<HomeBloc, HomeState>(
        'should keep the skeleton when only the banners answered',
        build: buildBloc,
        act: (bloc) async {
          await add(bloc, const HomeStarted());
          await sendBanners(const ApiSuccess([_banner]));
        },
        expect: () => const [waiting],
      );

      blocTest<HomeBloc, HomeState>(
        'should emit the page without offers when the codes did not answer',
        build: buildBloc,
        act: (bloc) async {
          await add(bloc, const HomeStarted());
          await sendMenu(ApiSuccess(_tuna));
          await sendBanners(const ApiSuccess([_banner]));
        },
        expect: () => [waiting, shown(codes: [])],
      );

      blocTest<HomeBloc, HomeState>(
        'should add the offers when the codes answer last',
        build: buildBloc,
        act: (bloc) async {
          await add(bloc, const HomeStarted());
          await sendMenu(ApiSuccess(_tuna));
          await sendBanners(const ApiSuccess([_banner]));
          await sendCodes(ApiSuccess([_code]));
        },
        skip: 2,
        expect: () => [shown()],
      );

      blocTest<HomeBloc, HomeState>(
        'should emit the new page when the menu changes',
        build: buildBloc,
        act: (bloc) async {
          await open(bloc);
          await sendMenu(ApiSuccess(_menu('cheese')));
        },
        skip: 2,
        expect: () => [shown(menu: _menu('cheese'))],
      );

      blocTest<HomeBloc, HomeState>(
        'should emit the new page when the banners change',
        build: buildBloc,
        act: (bloc) async {
          await open(bloc);
          await sendBanners(const ApiSuccess([]));
        },
        skip: 2,
        expect: () => [shown(banners: [])],
      );

      blocTest<HomeBloc, HomeState>(
        'should emit empty when no category of the menu has items',
        build: buildBloc,
        act: (bloc) => open(bloc, menu: const ApiSuccess(_emptyMenu)),
        expect: () => const [waiting, HomeState(status: ViewStatus.empty)],
      );
    });

    group('one source failed', () {
      blocTest<HomeBloc, HomeState>(
        'should emit offlineEmpty when the menu failed with no network',
        build: buildBloc,
        act: (bloc) => open(bloc, menu: _menuOffline),
        expect: () => const [waiting, offline],
      );

      blocTest<HomeBloc, HomeState>(
        'should emit error when the menu failed for another reason',
        build: buildBloc,
        act: (bloc) => open(bloc, menu: _menuError),
        expect: () => const [
          waiting,
          HomeState(status: ViewStatus.error, failure: ServerFailure()),
        ],
      );

      blocTest<HomeBloc, HomeState>(
        'should emit the page without banners when the banners failed',
        build: buildBloc,
        act: (bloc) => open(bloc, banners: _bannersError),
        expect: () => [waiting, shown(banners: [])],
      );

      blocTest<HomeBloc, HomeState>(
        'should emit the page without the codes when the codes failed',
        build: buildBloc,
        act: (bloc) => open(bloc, codes: _codesError),
        expect: () => [waiting, shown(codes: [])],
      );

      blocTest<HomeBloc, HomeState>(
        'should emit the page when the failed menu gives a value',
        build: buildBloc,
        act: (bloc) async {
          await open(bloc, menu: _menuOffline);
          await sendMenu(ApiSuccess(_tuna));
        },
        skip: 2,
        expect: () => [shown()],
      );

      blocTest<HomeBloc, HomeState>(
        'should keep the page when every source fails later',
        build: buildBloc,
        act: (bloc) async {
          await open(bloc);
          await sendMenu(_menuOffline);
          await sendBanners(_bannersError);
          await sendCodes(_codesError);
        },
        skip: 2,
        expect: () => const <HomeState>[],
        verify: (bloc) => expect(bloc.state, shown()),
      );
    });

    group('HomeRetried', () {
      blocTest<HomeBloc, HomeState>(
        'should emit loading and start every sync when the menu failed',
        build: buildBloc,
        act: (bloc) async {
          await open(bloc, menu: _menuOffline);
          await add(bloc, const HomeRetried());
        },
        skip: 2,
        expect: () => const [loading],
        verify: (_) => verifySyncs(1),
      );

      blocTest<HomeBloc, HomeState>(
        'should emit the page when the menu answers after a retry',
        build: buildBloc,
        act: (bloc) async {
          await open(bloc, menu: _menuOffline);
          await add(bloc, const HomeRetried());
          await sendMenu(ApiSuccess(_tuna));
        },
        skip: 3,
        expect: () => [shown()],
      );

      blocTest<HomeBloc, HomeState>(
        'should emit the failure again when the retry fails',
        build: buildBloc,
        act: (bloc) async {
          await open(bloc, menu: _menuOffline);
          await add(bloc, const HomeRetried());
          await sendMenu(_menuOffline);
        },
        skip: 3,
        expect: () => const [offline],
      );

      blocTest<HomeBloc, HomeState>(
        'should keep loading when the failed banners did not answer yet',
        build: buildBloc,
        act: (bloc) async {
          await open(bloc, menu: _menuOffline, banners: _bannersError);
          await add(bloc, const HomeRetried());
          await sendMenu(ApiSuccess(_tuna));
        },
        skip: 3,
        expect: () => const <HomeState>[],
        verify: (bloc) => expect(bloc.state, loading),
      );

      blocTest<HomeBloc, HomeState>(
        'should keep the page when retried after the menu came back',
        build: buildBloc,
        act: (bloc) async {
          await open(bloc, banners: _bannersError);
          await add(bloc, const HomeRetried());
        },
        skip: 2,
        expect: () => const <HomeState>[],
        verify: (bloc) => expect(bloc.state, shown(banners: [])),
      );

      blocTest<HomeBloc, HomeState>(
        'should start the syncs once when retried again before the answer',
        build: buildBloc,
        act: (bloc) async {
          await open(bloc, menu: _menuOffline);
          await add(bloc, const HomeRetried());
          await add(bloc, const HomeRetried());
        },
        verify: (_) => verifySyncs(1),
      );
    });

    group('HomeRefreshed', () {
      blocTest<HomeBloc, HomeState>(
        'should emit the page at the new time with no loading when shown',
        build: buildBloc,
        act: (bloc) async {
          await open(bloc);
          now = _later;
          await add(bloc, const HomeRefreshed());
        },
        skip: 2,
        expect: () => [shown(at: _later)],
        verify: (bloc) => expect(bloc.state.content?.offers, isEmpty),
      );

      blocTest<HomeBloc, HomeState>(
        'should start every sync when the page is shown',
        build: buildBloc,
        act: (bloc) async {
          await open(bloc);
          await add(bloc, const HomeRefreshed());
        },
        verify: (_) => verifySyncs(1),
      );

      blocTest<HomeBloc, HomeState>(
        'should show the banners when they answer after a refresh',
        build: buildBloc,
        act: (bloc) async {
          await open(bloc, banners: _bannersError);
          await add(bloc, const HomeRefreshed());
          await sendBanners(const ApiSuccess([_banner]));
        },
        skip: 2,
        expect: () => [shown()],
      );

      blocTest<HomeBloc, HomeState>(
        'should keep the failure with no loading when the menu failed',
        build: buildBloc,
        act: (bloc) async {
          await open(bloc, menu: _menuOffline);
          await add(bloc, const HomeRefreshed());
        },
        skip: 2,
        expect: () => const <HomeState>[],
        verify: (bloc) {
          expect(bloc.state, offline);
          verifySyncs(1);
        },
      );

      blocTest<HomeBloc, HomeState>(
        'should start no sync when the first answer is on its way',
        build: buildBloc,
        act: (bloc) async {
          await add(bloc, const HomeStarted());
          await add(bloc, const HomeRefreshed());
        },
        expect: () => const <HomeState>[],
        verify: (_) => verifySyncs(0),
      );
    });
  });
}
