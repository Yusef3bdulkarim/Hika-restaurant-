import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/presentation/view_status.dart';
import 'package:hika_app/core/router/app_routes.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/features/app_config/domain/entities/app_config.dart';
import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
import 'package:hika_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_bloc.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/offers/domain/entities/offers.dart';
import 'package:hika_app/features/offers/domain/entities/promo_code.dart';
import 'package:hika_app/features/offers/presentation/bloc/offers_bloc.dart';
import 'package:hika_app/features/offers/presentation/pages/offers_page.dart';
import 'package:hika_app/features/offers/presentation/widgets/code_ticket.dart';
import 'package:hika_app/features/offers/presentation/widgets/free_delivery_strip.dart';
import 'package:hika_app/features/offers/presentation/widgets/item_ticket.dart';
import 'package:hika_app/features/offers/presentation/widgets/offer_filter_chips.dart';
import 'package:hika_app/features/offers/presentation/widgets/offers_skeleton.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/mock_app_config_bloc.dart';
import '../../../../helpers/mock_cart_bloc.dart';
import '../../../../helpers/mock_offers_bloc.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

const _endingSoon = 'ينتهي قريبا';
const _allOffers = 'كل العروض';
const _partialError = 'تعذر تحميل باقي العروض';
const _noCodes = 'لا توجد أكواد خصم الآن';
const _noItems = 'لا توجد أصناف بخصم الآن';
const _retry = 'إعادة المحاولة';

final _now = DateTime(2026, 11, 1, 13);

CodeOffer _code(String code, {int daysLeft = 10}) => CodeOffer(
  code: PromoCode(
    code: code,
    value: const PercentOff(20),
    endsAt: _now.add(Duration(days: daysLeft)),
  ),
  lastDay: DateTime.utc(2026, 11, 1 + daysLeft),
  daysLeft: daysLeft,
);

/// Has two sizes, so its button is «اطلبه».
ItemOffer _item(String id) => ItemOffer(
  item: MenuItem(
    id: id,
    categoryId: 'pizza',
    name: 'بيتزا $id',
    sizes: const [
      ItemSize(key: SizeKey.small, price: 150, soldOut: false),
      ItemSize(key: SizeKey.large, price: 250, soldOut: false),
    ],
    discount: ItemDiscount(percent: 20, endsAt: DateTime(2026, 11, 11, 13)),
    isBestSeller: false,
    isNew: false,
    soldOut: false,
  ),
  lastDay: DateTime.utc(2026, 11, 11),
  daysLeft: 10,
);

OffersState _state({
  List<Offer> endingSoon = const [],
  List<Offer> all = const [],
  OfferFilter filter = OfferFilter.all,
  ViewStatus status = ViewStatus.success,
  bool codesFailed = false,
  bool itemsFailed = false,
}) => OffersState(
  status: status,
  offers: Offers(endingSoon: endingSoon, all: all),
  filter: filter,
  builtAt: _now,
  codesFailed: codesFailed,
  itemsFailed: itemsFailed,
);

AppConfigState _config({int? freeDeliveryMinOrder}) => AppConfigLoaded(
  AppConfig(
    minSupportedVersion: '1.0.0',
    latestVersion: '1.0.0',
    isUnderMaintenance: false,
    freeDeliveryMinOrder: freeDeliveryMinOrder,
  ),
);

void main() {
  /// The page pushed over a home route, so it has a back button.
  Future<GoRouter> pump(
    WidgetTester tester, {
    required OffersState state,
    Stream<OffersState> changes = const Stream.empty(),
    AppConfigState? config,
    MockOffersBloc? bloc,
  }) async {
    // The design's phone.
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // The skeleton shines for ever, so it would never settle.
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    final offersBloc = bloc ?? mockOffersBloc(initial: state, changes: changes);
    final authBloc = _MockAuthBloc();
    whenListen(
      authBloc,
      const Stream<AuthState>.empty(),
      initialState: const AuthGuest(),
    );
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const SizedBox()),
        GoRoute(
          path: AppRoutes.offers,
          builder: (_, _) => BlocProvider<OffersBloc>.value(
            value: offersBloc,
            child: const OffersPage(),
          ),
        ),
        GoRoute(
          path: AppRoutes.item,
          name: AppRoutes.itemName,
          builder: (_, state) => Text('item ${state.pathParameters['id']}'),
        ),
        GoRoute(
          path: AppRoutes.menu,
          name: AppRoutes.menuName,
          builder: (_, _) => const Text('menu tab'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: authBloc),
          BlocProvider<CartBloc>.value(value: mockCartBloc()),
          BlocProvider<AppConfigBloc>.value(
            value: mockAppConfigBloc(
              initial: config ?? _config(freeDeliveryMinOrder: 300),
            ),
          ),
        ],
        child: MaterialApp.router(
          theme: HikaTheme.light(),
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    unawaited(router.push(AppRoutes.offers));
    await tester.pumpAndSettle();
    return router;
  }

  double topOf(WidgetTester tester, Finder finder) =>
      tester.getTopLeft(finder).dy;

  group('OffersPage header', () {
    testWidgets('should show the title', (tester) async {
      // Arrange + Act
      await pump(tester, state: _state(all: [_code('A')]));

      // Assert
      expect(find.text('العروض'), findsOneWidget);
    });

    testWidgets('should leave when back is tapped', (tester) async {
      // Arrange
      await pump(tester, state: _state(all: [_code('A')]));

      // Act
      await tester.tap(find.bySemanticsLabel('رجوع'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(OffersPage), findsNothing);
    });
  });

  group('OffersPage filter', () {
    testWidgets('should select the chip of the state filter', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        state: _state(all: [_code('A')], filter: OfferFilter.codes),
      );

      // Assert
      final chips = tester.widget<OfferFilterChips>(
        find.byType(OfferFilterChips),
      );
      expect(chips.selected, OfferFilter.codes);
    });

    testWidgets('should ask for the codes when «أكواد» is tapped', (
      tester,
    ) async {
      // Arrange
      final bloc = mockOffersBloc(initial: _state(all: [_code('A')]));
      await pump(tester, state: bloc.state, bloc: bloc);

      // Act
      await tester.tap(find.text('أكواد'));

      // Assert
      verify(() => bloc.add(const OffersFilterChanged(OfferFilter.codes)))
          .called(1);
    });

    testWidgets('should keep the chips in place when the list scrolls', (
      tester,
    ) async {
      // Arrange
      await pump(
        tester,
        state: _state(all: [for (var i = 0; i < 10; i++) _code('C$i')]),
      );
      final before = topOf(tester, find.byType(OfferFilterChips));

      // Act
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
      await tester.pump();

      // Assert
      expect(find.text('C0'), findsNothing);
      expect(topOf(tester, find.byType(OfferFilterChips)), before);
    });

    testWidgets('should start at the top when the filter changes', (
      tester,
    ) async {
      // Arrange
      final changes = StreamController<OffersState>();
      addTearDown(changes.close);
      final codes = [for (var i = 0; i < 10; i++) _code('C$i')];
      await pump(
        tester,
        state: _state(all: codes),
        changes: changes.stream,
      );
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
      await tester.pump();

      // Act
      changes.add(_state(all: codes, filter: OfferFilter.codes));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('C0'), findsOneWidget);
    });

    testWidgets('should keep the place when new data comes', (tester) async {
      // Arrange
      final changes = StreamController<OffersState>();
      addTearDown(changes.close);
      final codes = [for (var i = 0; i < 10; i++) _code('C$i')];
      await pump(
        tester,
        state: _state(all: codes),
        changes: changes.stream,
      );
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
      await tester.pump();

      // Act
      changes.add(_state(all: [...codes, _code('C10')]));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('C0'), findsNothing);
    });
  });

  group('OffersPage free delivery', () {
    testWidgets('should show the strip over the groups on «الكل»', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, state: _state(all: [_code('A')]));

      // Assert
      final strip = tester.widget<FreeDeliveryStrip>(
        find.byType(FreeDeliveryStrip),
      );
      expect(strip.minOrder, 300);
      expect(
        topOf(tester, find.byType(FreeDeliveryStrip)),
        lessThan(topOf(tester, find.text(_allOffers))),
      );
    });

    for (final filter in [OfferFilter.codes, OfferFilter.items]) {
      testWidgets('should hide the strip on the ${filter.name} filter', (
        tester,
      ) async {
        // Arrange + Act
        await pump(
          tester,
          state: _state(all: [_code('A')], filter: filter),
        );

        // Assert
        expect(find.byType(FreeDeliveryStrip), findsNothing);
      });
    }

    testWidgets('should hide the strip when free delivery is off', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        state: _state(all: [_code('A')]),
        config: _config(),
      );

      // Assert
      expect(find.byType(FreeDeliveryStrip), findsNothing);
    });

    testWidgets('should hide the strip when the config is not loaded', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        state: _state(all: [_code('A')]),
        config: const AppConfigInitial(),
      );

      // Assert
      expect(find.byType(FreeDeliveryStrip), findsNothing);
    });
  });

  group('OffersPage groups', () {
    testWidgets('should show each offer under its group title', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        state: _state(
          endingSoon: [_code('SOON', daysLeft: 1)],
          all: [_code('LATER')],
        ),
      );

      // Assert
      final tops = [
        topOf(tester, find.text(_endingSoon)),
        topOf(tester, find.text('SOON')),
        topOf(tester, find.text(_allOffers)),
        topOf(tester, find.text('LATER')),
      ];
      expect(tops, [...tops]..sort());
    });

    testWidgets('should hide «ينتهي قريبا» when nothing ends soon', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, state: _state(all: [_code('A')]));

      // Assert
      expect(find.text(_endingSoon), findsNothing);
      expect(find.text(_allOffers), findsOneWidget);
    });

    testWidgets('should hide «كل العروض» when every offer ends soon', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, state: _state(endingSoon: [_code('A', daysLeft: 1)]));

      // Assert
      expect(find.text(_endingSoon), findsOneWidget);
      expect(find.text(_allOffers), findsNothing);
    });

    testWidgets('should read the group titles as headers', (tester) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(tester, state: _state(all: [_code('A')]));

      // Assert
      expect(
        tester.getSemantics(find.text(_allOffers)),
        isSemantics(label: _allOffers, isHeader: true),
      );
      semantics.dispose();
    });

    testWidgets('should keep 12 between tickets and 16 at the sides', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, state: _state(all: [_code('A'), _item('i1')]));

      // Assert
      final code = tester.getRect(find.byType(CodeTicket));
      final item = tester.getRect(find.byType(ItemTicket));
      expect((code.left, code.right), (16, 375 - 16));
      expect(item.top - code.bottom, 12);
    });

    testWidgets('should build only the tickets near the screen', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        state: _state(all: [for (var i = 0; i < 50; i++) _code('C$i')]),
      );

      // Assert
      expect(
        tester.widgetList(find.byType(CodeTicket, skipOffstage: false)).length,
        lessThan(15),
      );
    });

    testWidgets('should keep the list on screen while it refreshes', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        state: _state(all: [_code('A')], status: ViewStatus.refreshing),
      );

      // Assert
      expect(find.byType(CodeTicket), findsOneWidget);
    });
  });

  group('OffersPage item ticket', () {
    testWidgets('should price the item at the time the list was built', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, state: _state(all: [_item('i1')]));

      // Assert
      expect(tester.widget<ItemTicket>(find.byType(ItemTicket)).now, _now);
    });

    testWidgets('should open the item page when «اطلبه» is tapped', (
      tester,
    ) async {
      // Arrange
      await pump(tester, state: _state(all: [_item('i1')]));

      // Act
      await tester.tap(find.text('اطلبه'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('item i1'), findsOneWidget);
    });

    testWidgets('should come back to the offers from the item page', (
      tester,
    ) async {
      // Arrange
      final router = await pump(tester, state: _state(all: [_item('i1')]));
      await tester.tap(find.text('اطلبه'));
      await tester.pumpAndSettle();

      // Act
      router.pop();
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(OffersPage), findsOneWidget);
    });
  });

  group('OffersPage loading', () {
    for (final status in [ViewStatus.initial, ViewStatus.loading]) {
      testWidgets('should show the skeleton alone when ${status.name}', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, state: OffersState(status: status));

        // Assert
        expect(find.byType(OffersSkeleton), findsOneWidget);
        expect(find.byType(OfferFilterChips), findsNothing);
      });
    }
  });

  group('OffersPage filter with no offers', () {
    for (final (filter, message, otherMessage) in [
      (OfferFilter.codes, _noCodes, _noItems),
      (OfferFilter.items, _noItems, _noCodes),
    ]) {
      testWidgets(
        'should say so under the chips on the ${filter.name} filter',
        (tester) async {
          // Arrange + Act
          await pump(tester, state: _state(filter: filter));

          // Assert
          expect(find.text(message), findsOneWidget);
          expect(find.text(otherMessage), findsNothing);
          expect(find.byType(OfferFilterChips), findsOneWidget);
        },
      );

      testWidgets(
        'should ask for every offer when «عرض كل العروض» is tapped on '
        'the ${filter.name} filter',
        (tester) async {
          // Arrange
          final bloc = mockOffersBloc(initial: _state(filter: filter));
          await pump(tester, state: bloc.state, bloc: bloc);

          // Act
          await tester.tap(find.text('عرض كل العروض'));

          // Assert
          verify(() => bloc.add(const OffersFilterChanged(OfferFilter.all)))
              .called(1);
        },
      );
    }

    testWidgets('should still say so when the other source failed', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        state: _state(filter: OfferFilter.codes, itemsFailed: true),
      );

      // Assert
      expect(find.text(_noCodes), findsOneWidget);
      expect(find.text(_partialError), findsNothing);
    });
  });

  group('OffersPage with a part that failed', () {
    for (final (name, codesFailed, filter, isShown) in [
      ('codes', true, OfferFilter.all, true),
      ('codes', true, OfferFilter.codes, true),
      ('codes', true, OfferFilter.items, false),
      ('items', false, OfferFilter.all, true),
      ('items', false, OfferFilter.codes, false),
      ('items', false, OfferFilter.items, true),
    ]) {
      testWidgets('should ${isShown ? 'show' : 'hide'} the error block on the '
          '${filter.name} filter when the $name failed', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          state: _state(
            all: [if (codesFailed) _item('i1') else _code('A')],
            filter: filter,
            codesFailed: codesFailed,
            itemsFailed: !codesFailed,
          ),
        );

        // Assert
        expect(
          find.text(_partialError),
          isShown ? findsOneWidget : findsNothing,
        );
      });
    }

    testWidgets('should have no error block when nothing failed', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, state: _state(all: [_code('A')]));

      // Assert
      expect(find.text(_partialError), findsNothing);
    });

    testWidgets('should put the error block over the strip and the offers', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, state: _state(all: [_code('A')], itemsFailed: true));

      // Assert
      final tops = [
        topOf(tester, find.text(_partialError)),
        topOf(tester, find.byType(FreeDeliveryStrip)),
        topOf(tester, find.byType(CodeTicket)),
      ];
      expect(tops, [...tops]..sort());
    });

    for (final (filter, message) in [
      (OfferFilter.codes, _noCodes),
      (OfferFilter.items, _noItems),
    ]) {
      testWidgets(
        'should not say there are no ${filter.name} when they failed',
        (tester) async {
          // Arrange + Act
          await pump(
            tester,
            state: _state(
              filter: filter,
              codesFailed: filter == OfferFilter.codes,
              itemsFailed: filter == OfferFilter.items,
            ),
          );

          // Assert
          expect(find.text(message), findsNothing);
          expect(find.text(_partialError), findsOneWidget);
        },
      );
    }

    testWidgets('should keep the error block while it loads again', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        state: _state(
          all: [_code('A')],
          itemsFailed: true,
          status: ViewStatus.refreshing,
        ),
      );

      // Assert
      expect(find.text(_partialError), findsOneWidget);
    });

    testWidgets('should ask again when its retry is tapped', (tester) async {
      // Arrange
      final bloc = mockOffersBloc(
        initial: _state(all: [_code('A')], itemsFailed: true),
      );
      await pump(tester, state: bloc.state, bloc: bloc);

      // Act
      await tester.tap(find.text(_retry));

      // Assert
      verify(() => bloc.add(const OffersRetried())).called(1);
    });
  });

  group('OffersPage with nothing to show', () {
    for (final (status, title, message) in [
      (
        ViewStatus.empty,
        'لا توجد عروض اليوم',
        'تظهر العروض الجديدة هنا ويصلك إشعار بها',
      ),
      (ViewStatus.error, 'تعذر تحميل العروض', 'نعمل على حل المشكلة'),
      (
        ViewStatus.offlineEmpty,
        'لا يوجد اتصال بالإنترنت',
        'ستظهر العروض عند عودة الاتصال',
      ),
    ]) {
      testWidgets('should show the ${status.name} view with no chips', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, state: OffersState(status: status));

        // Assert
        expect(find.text(title), findsOneWidget);
        expect(find.text(message), findsOneWidget);
        expect(find.byType(OfferFilterChips), findsNothing);
        expect(find.byType(FreeDeliveryStrip), findsNothing);
      });
    }

    for (final status in [ViewStatus.error, ViewStatus.offlineEmpty]) {
      testWidgets('should ask again when retry is tapped on ${status.name}', (
        tester,
      ) async {
        // Arrange
        final bloc = mockOffersBloc(initial: OffersState(status: status));
        await pump(tester, state: bloc.state, bloc: bloc);

        // Act
        await tester.tap(find.text(_retry));

        // Assert
        verify(() => bloc.add(const OffersRetried())).called(1);
      });
    }

    testWidgets('should go to the menu tab when «تصفح القائمة» is tapped', (
      tester,
    ) async {
      // Arrange
      final router = await pump(
        tester,
        state: const OffersState(status: ViewStatus.empty),
      );

      // Act
      await tester.tap(find.text('تصفح القائمة'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('menu tab'), findsOneWidget);
      expect(router.canPop(), isFalse);
    });

    testWidgets('should have no notifications button on the empty view', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, state: const OffersState(status: ViewStatus.empty));

      // Assert
      expect(find.text('تفعيل إشعارات العروض'), findsNothing);
    });
  });
}
