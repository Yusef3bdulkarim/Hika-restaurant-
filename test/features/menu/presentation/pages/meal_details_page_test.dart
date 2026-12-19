import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/presentation/view_status.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/core/router/app_routes.dart';
import 'package:hika_app/core/theme/hika_motion.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/utils/formatters.dart';
import 'package:hika_app/core/widgets/hika_button.dart';
import 'package:hika_app/core/widgets/hika_pressable.dart';
import 'package:hika_app/core/widgets/state_views.dart';
import 'package:hika_app/features/auth/domain/entities/app_user.dart';
import 'package:hika_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_bloc.dart';
import 'package:hika_app/features/menu/domain/entities/meal.dart';
import 'package:hika_app/features/menu/domain/entities/meal_selection.dart';
import 'package:hika_app/features/menu/domain/entities/menu.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/domain/usecases/start_menu_sync.dart';
import 'package:hika_app/features/menu/domain/usecases/watch_menu.dart';
import 'package:hika_app/features/menu/presentation/bloc/meal_details_bloc.dart';
import 'package:hika_app/features/menu/presentation/pages/meal_details_page.dart';
import 'package:hika_app/features/menu/presentation/widgets/item_bottom_bar.dart';
import 'package:hika_app/features/menu/presentation/widgets/item_collapsed_bar.dart';
import 'package:hika_app/features/menu/presentation/widgets/item_details_skeleton.dart';
import 'package:hika_app/features/menu/presentation/widgets/item_favorite_button.dart';
import 'package:hika_app/features/menu/presentation/widgets/item_notes_row.dart';
import 'package:hika_app/features/menu/presentation/widgets/item_stage_hero.dart';
import 'package:hika_app/features/menu/presentation/widgets/meal_info_block.dart';
import 'package:hika_app/features/menu/presentation/widgets/meal_slots_section.dart';
import 'package:hika_app/features/menu/presentation/widgets/meal_sold_out_block.dart';
import 'package:hika_app/features/menu/presentation/widgets/meal_swap_notice.dart';
import 'package:hika_app/features/menu/presentation/widgets/other_meal_card.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/mock_cart_bloc.dart';
import '../../../../helpers/mock_meal_details_bloc.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

class _MockWatchMenu extends Mock implements WatchMenu {}

class _MockStartMenuSync extends Mock implements StartMenuSync {}

const _pizza = MenuItem(
  id: 'i1',
  categoryId: 'cat',
  name: 'بيتزا مارجريتا',
  price: 120,
  isBestSeller: false,
  isNew: false,
  soldOut: false,
);

const _cola = MenuItem(
  id: 'i2',
  categoryId: 'drinks',
  name: 'كوكاكولا',
  price: 20,
  isBestSeller: false,
  isNew: false,
  soldOut: true,
);

const _pepsi = MenuItem(
  id: 'i3',
  categoryId: 'drinks',
  name: 'بيبسي',
  price: 20,
  isBestSeller: false,
  isNew: false,
  soldOut: false,
);

const _sprite = MenuItem(
  id: 'i4',
  categoryId: 'drinks',
  name: 'سبرايت',
  price: 25,
  isBestSeller: false,
  isNew: false,
  soldOut: false,
);

const _option = MealOption(item: _pizza, priceDiff: 0);
const _colaOption = MealOption(item: _cola, priceDiff: 0);
const _pepsiOption = MealOption(item: _pepsi, priceDiff: 0);
const _spritePaid = MealOption(item: _sprite, priceDiff: 30);

const _drinkSlotName = 'المشروب';

const _slots = [
  MealSlot(
    name: 'البيتزا',
    fixed: true,
    options: [_option],
    defaultOption: _option,
  ),
  MealSlot(
    name: _drinkSlotName,
    fixed: false,
    options: [_colaOption, _pepsiOption, _spritePaid],
    defaultOption: _colaOption,
  ),
];

const _meal = Meal(
  id: 'm1',
  name: 'وجبة العيلة',
  price: 250,
  soldOut: false,
  slots: _slots,
);

const _outMeal = Meal(
  id: 'm1',
  name: 'وجبة العيلة',
  price: 250,
  soldOut: true,
  slots: _slots,
);

const _swap = MealSwap(slotIndex: 1, out: _colaOption, picked: _pepsiOption);

const _otherMeals = [
  Meal(id: 'm2', name: 'وجبة الفرد', price: 160, soldOut: false, slots: []),
  Meal(id: 'm3', name: 'وجبة الاتنين', price: 200, soldOut: false, slots: []),
  Meal(id: 'm4', name: 'وجبة الشلة', price: 400, soldOut: false, slots: []),
];

const _menuText = 'صفحة القائمة';
const _otherMealText = 'وجبة تانية';
const _extraText = 'مع بيانات';
const _closeGateKey = Key('close-gate');
const _passGateKey = Key('pass-gate');

/// Stub for `/auth`: pops `false`, like a guest who closes the gate, or
/// `true`, like a guest who signs in.
class _StubAuthPage extends StatelessWidget {
  const _StubAuthPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          TextButton(
            key: _closeGateKey,
            onPressed: () => Navigator.of(context).pop(false),
            child: const SizedBox.square(dimension: 48),
          ),
          TextButton(
            key: _passGateKey,
            onPressed: () => Navigator.of(context).pop(true),
            child: const SizedBox.square(dimension: 48),
          ),
        ],
      ),
    );
  }
}

void main() {
  final l10n = lookupAppLocalizations(const Locale('ar'));

  setUpAll(() {
    registerFallbackValue(const MealDetailsRetried());
    registerFallbackValue(
      CartLineAdded(ItemLine(itemId: 'x', name: 'x', qty: 1, unitPrice: 1)),
    );
  });

  /// Pumps the app at [initialLocation], with [MealDetailsPage] over [bloc]
  /// at `/menu/meal`, at [textScale], with [authState] and [cartBloc] above,
  /// and returns its router. [editing] is the cart line the page edits. One
  /// frame only: the loading shimmer never settles.
  Future<GoRouter> pumpApp(
    WidgetTester tester,
    MealDetailsBloc bloc, {
    required String initialLocation,
    double textScale = 1,
    MealLine? editing,
    CartBloc? cartBloc,
    AuthState authState = const AuthSignedIn(
      AppUser(uid: 'u1', hasProfile: true),
    ),
  }) async {
    final authBloc = _MockAuthBloc();
    whenListen(
      authBloc,
      const Stream<AuthState>.empty(),
      initialState: authState,
    );
    final router = GoRouter(
      initialLocation: initialLocation,
      routes: [
        GoRoute(
          path: AppRoutes.menu,
          name: AppRoutes.menuName,
          builder: (_, _) => const Scaffold(body: Text(_menuText)),
          routes: [
            GoRoute(
              path: 'meal',
              // A page with the theme's transition, as in the app router.
              pageBuilder: (_, state) => MaterialPage(
                key: state.pageKey,
                child: BlocProvider<MealDetailsBloc>.value(
                  value: bloc,
                  child: MealDetailsPage(editing: editing),
                ),
              ),
            ),
          ],
        ),
        GoRoute(path: AppRoutes.auth, builder: (_, _) => const _StubAuthPage()),
        GoRoute(
          path: AppRoutes.meal,
          name: AppRoutes.mealName,
          builder: (_, state) => Scaffold(
            body: Column(
              children: [
                Text('$_otherMealText ${state.pathParameters['id']}'),
                if (state.extra != null) const Text(_extraText),
              ],
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: authBloc),
          BlocProvider<CartBloc>.value(value: cartBloc ?? mockCartBloc()),
        ],
        child: MaterialApp.router(
          theme: HikaTheme.light(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pump();
    return router;
  }

  /// Pumps [MealDetailsPage] over a mock bloc in [initial] then [changes],
  /// pushed over the Menu tab, and returns the bloc. See [pumpApp] for the
  /// rest.
  Future<MockMealDetailsBloc> pump(
    WidgetTester tester,
    MealDetailsState initial, {
    Stream<MealDetailsState> changes = const Stream.empty(),
    double textScale = 1,
    MealLine? editing,
    CartBloc? cartBloc,
    AuthState authState = const AuthSignedIn(
      AppUser(uid: 'u1', hasProfile: true),
    ),
  }) async {
    final bloc = mockMealDetailsBloc(initial: initial, changes: changes);
    await pumpApp(
      tester,
      bloc,
      initialLocation: '${AppRoutes.menu}/meal',
      textScale: textScale,
      editing: editing,
      cartBloc: cartBloc,
      authState: authState,
    );
    return bloc;
  }

  /// Scrolls to the drink slot's change link and taps it.
  Future<void> openSwapSheet(WidgetTester tester) async {
    await tester.ensureVisible(find.text(l10n.mealSlotChange));
    await tester.pump();
    await tester.tap(find.text(l10n.mealSlotChange));
    await tester.pumpAndSettle();
  }

  final selection = MealSelection.from(picks: const [_option, _pepsiOption]);
  final shown = MealDetailsState(
    status: ViewStatus.success,
    meal: _meal,
    selection: selection,
    swaps: const [_swap],
  );
  final out = MealDetailsState(
    status: ViewStatus.success,
    meal: _outMeal,
    selection: MealSelection.from(picks: const [_option, _colaOption]),
  );
  const removed = MealDetailsState(status: ViewStatus.empty);
  const offline = MealDetailsState(status: ViewStatus.offlineEmpty);
  const failed = MealDetailsState(status: ViewStatus.error);
  const loading = MealDetailsState(status: ViewStatus.loading);

  group('MealDetailsPage', () {
    for (final status in [
      ViewStatus.success,
      ViewStatus.refreshing,
      ViewStatus.offlineCached,
    ]) {
      testWidgets('should show the stage when status is $status with a meal', (
        tester,
      ) async {
        // Act
        await pump(
          tester,
          MealDetailsState(status: status, meal: _meal, selection: selection),
        );

        // Assert
        expect(find.byType(ItemStageHero), findsOneWidget);
        expect(find.byType(ItemDetailsSkeleton), findsNothing);
      });
    }

    for (final status in [ViewStatus.initial, ViewStatus.loading]) {
      testWidgets('should show the skeleton when status is $status', (
        tester,
      ) async {
        // Act
        await pump(tester, MealDetailsState(status: status));

        // Assert
        expect(find.byType(ItemDetailsSkeleton), findsOneWidget);
        expect(find.byType(ItemStageHero), findsNothing);
      });
    }

    testWidgets('should show the removed view when status is empty', (
      tester,
    ) async {
      // Act
      await pump(tester, removed);

      // Assert
      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.text(l10n.mealRemovedTitle), findsOneWidget);
      expect(find.text(l10n.mealRemovedMessage), findsOneWidget);
      expect(find.text(l10n.mealRemovedAction), findsOneWidget);
    });

    testWidgets('should show the offline view when status is offlineEmpty', (
      tester,
    ) async {
      // Act
      await pump(tester, offline);

      // Assert
      expect(find.byType(OfflineFullScreen), findsOneWidget);
      expect(find.text(l10n.mealOfflineMessage), findsOneWidget);
    });

    testWidgets('should show the error view when status is error', (
      tester,
    ) async {
      // Act
      await pump(tester, failed);

      // Assert
      expect(find.byType(ErrorFullScreen), findsOneWidget);
      expect(find.text(l10n.mealErrorTitle), findsOneWidget);
      expect(find.text(l10n.mealErrorMessage), findsOneWidget);
    });

    for (final state in [removed, offline, failed, loading, shown]) {
      testWidgets(
        'should show one round back button when status is ${state.status}',
        (tester) async {
          // Act
          await pump(tester, state);

          // Assert
          expect(find.bySemanticsLabel(l10n.appBarBack), findsOneWidget);
        },
      );
    }

    for (final state in [offline, failed]) {
      testWidgets(
        'should send MealDetailsRetried when retry is tapped on ${state.status}',
        (tester) async {
          // Arrange
          final bloc = await pump(tester, state);

          // Act
          await tester.tap(find.text(l10n.retry));
          await tester.pump();

          // Assert
          verify(() => bloc.add(const MealDetailsRetried())).called(1);
        },
      );
    }

    testWidgets('should go to the Menu tab when the removed action is tapped', (
      tester,
    ) async {
      // Arrange
      await pump(tester, removed);

      // Act
      await tester.tap(find.text(l10n.mealRemovedAction));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(_menuText), findsOneWidget);
      expect(find.byType(MealDetailsPage), findsNothing);
    });

    testWidgets('should hide the collapsed bar when the page is at the top', (
      tester,
    ) async {
      // Act
      await pump(tester, shown);

      // Assert
      expect(find.byType(ItemCollapsedBar), findsNothing);
    });

    testWidgets('should show the collapsed bar when the stage scrolls away', (
      tester,
    ) async {
      // Arrange: a short viewport over the bottom bar, so the sheet can
      // scroll its top up to the collapsed bar.
      tester.view.physicalSize = const Size(400, 400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pump(tester, shown);

      // Act
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
      await tester.pump();

      // Assert
      expect(
        find.descendant(
          of: find.byType(ItemCollapsedBar),
          matching: find.text(_meal.name),
        ),
        findsWidgets,
      );
    });

    testWidgets('should show no favorite heart when a meal shows', (
      tester,
    ) async {
      // Act
      await pump(tester, shown);

      // Assert
      expect(find.byType(ItemFavoriteButton), findsNothing);
    });

    testWidgets(
      'should show no favorite heart in the collapsed bar when it shows',
      (tester) async {
        // Arrange: a short viewport, as in the collapsed bar test above.
        tester.view.physicalSize = const Size(400, 400);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await pump(tester, shown);

        // Act
        await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
        await tester.pump();

        // Assert
        expect(find.byType(ItemCollapsedBar), findsOneWidget);
        expect(find.byType(ItemFavoriteButton), findsNothing);
      },
    );

    testWidgets('should show the info block with the picks when a meal shows', (
      tester,
    ) async {
      // Act
      await pump(tester, shown);

      // Assert
      final info = tester.widget<MealInfoBlock>(find.byType(MealInfoBlock));
      expect(info.picks, selection.picks);
      expect(find.text('بيتزا مارجريتا + بيبسي'), findsOneWidget);
    });

    testWidgets('should show one notice per swap when the meal has swaps', (
      tester,
    ) async {
      // Act
      await pump(tester, shown);

      // Assert
      final notice = tester.widget<MealSwapNotice>(find.byType(MealSwapNotice));
      expect(notice.swap, _swap);
      expect(
        find.text(l10n.mealSwapNotice('كوكاكولا', 'بيبسي')),
        findsOneWidget,
      );
    });

    testWidgets('should show no notice when the meal has no swaps', (
      tester,
    ) async {
      // Act
      await pump(
        tester,
        MealDetailsState(
          status: ViewStatus.success,
          meal: _meal,
          selection: selection,
        ),
      );

      // Assert
      expect(find.byType(MealSwapNotice), findsNothing);
      expect(find.byType(MealSlotsSection), findsOneWidget);
    });

    testWidgets('should show the change link when the meal is not out', (
      tester,
    ) async {
      // Act
      await pump(tester, shown);

      // Assert
      expect(find.byType(MealSlotsSection), findsOneWidget);
      expect(find.text(l10n.mealSlotChange), findsOneWidget);
    });

    testWidgets('should open the swap sheet when the change link is tapped', (
      tester,
    ) async {
      // Arrange
      await pump(tester, shown);

      // Act
      await openSwapSheet(tester);

      // Assert
      expect(find.text(l10n.mealSwapTitle(_drinkSlotName)), findsOneWidget);
    });

    testWidgets('should send MealPickChosen when an option is picked', (
      tester,
    ) async {
      // Arrange
      final bloc = await pump(tester, shown);
      await openSwapSheet(tester);

      // Act: the row name (the thumb with no photo shows it too).
      await tester.tap(
        find
            .descendant(
              of: find.byType(BottomSheet),
              matching: find.text(_pepsi.name),
            )
            .last,
      );
      await tester.pumpAndSettle();

      // Assert
      verify(() => bloc.add(const MealPickChosen(1, _pepsiOption))).called(1);
    });

    testWidgets('should send no event when the swap sheet is closed', (
      tester,
    ) async {
      // Arrange
      final bloc = await pump(tester, shown);
      await openSwapSheet(tester);

      // Act
      await tester.tap(find.bySemanticsLabel(l10n.sheetClose));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(l10n.mealSwapTitle(_drinkSlotName)), findsNothing);
      verifyNever(() => bloc.add(any()));
    });

    testWidgets('should show the slots read only when the meal is out', (
      tester,
    ) async {
      // Act
      await pump(tester, out);

      // Assert
      final slots = tester.widget<MealSlotsSection>(
        find.byType(MealSlotsSection),
      );
      expect(slots.onChange, isNull);
      expect(find.text(l10n.mealSlotChange), findsNothing);
    });

    testWidgets('should mark the info block out when the meal is out', (
      tester,
    ) async {
      // Act
      await pump(tester, out);

      // Assert
      expect(
        tester.widget<MealInfoBlock>(find.byType(MealInfoBlock)).isOut,
        isTrue,
      );
    });

    testWidgets('should not overflow when the meal is out at font 1.3', (
      tester,
    ) async {
      // Act
      await pump(tester, out, textScale: 1.3);

      // Assert
      expect(tester.takeException(), isNull);
    });

    group('meal out', () {
      final outWithOthers = MealDetailsState(
        status: ViewStatus.success,
        meal: _outMeal,
        selection: MealSelection.from(picks: const [_option, _colaOption]),
        others: _otherMeals,
      );

      testWidgets(
        'should show the out line and the other meals when the meal is out',
        (tester) async {
          // Act
          await pump(tester, outWithOthers);

          // Assert
          expect(find.text(l10n.mealSoldOutLine), findsOneWidget);
          expect(find.text(l10n.mealOthersTitle), findsOneWidget);
          expect(find.byType(OtherMealCard), findsNWidgets(3));
        },
      );

      testWidgets('should show the out line when there are no other meals', (
        tester,
      ) async {
        // Act
        await pump(tester, out);

        // Assert
        expect(find.text(l10n.mealSoldOutLine), findsOneWidget);
        expect(find.byType(OtherMealCard), findsNothing);
      });

      testWidgets('should show no out block when the meal is not out', (
        tester,
      ) async {
        // Act
        await pump(
          tester,
          MealDetailsState(
            status: ViewStatus.success,
            meal: _meal,
            selection: selection,
            others: _otherMeals,
          ),
        );

        // Assert
        expect(find.byType(MealSoldOutBlock), findsNothing);
      });

      testWidgets(
        'should push the meal page with its id when an other meal is tapped',
        (tester) async {
          // Arrange
          await pump(tester, outWithOthers);
          final card = find.byType(OtherMealCard).at(1);
          await tester.ensureVisible(card);
          await tester.pump();

          // Act
          await tester.tap(card);
          await tester.pumpAndSettle();

          // Assert
          expect(find.text('$_otherMealText m3'), findsOneWidget);
        },
      );

      testWidgets(
        'should not overflow when the meal is out with others at font 1.3',
        (tester) async {
          // Act
          await pump(tester, outWithOthers, textScale: 1.3);

          // Assert
          expect(tester.takeException(), isNull);
        },
      );
    });

    for (final state in [removed, offline, failed, loading, shown]) {
      testWidgets(
        'should not overflow when status is ${state.status} at font 1.3',
        (tester) async {
          // Act
          await pump(tester, state, textScale: 1.3);

          // Assert
          expect(tester.takeException(), isNull);
        },
      );
    }

    group('bottom bar and notes', () {
      final ready = MealDetailsState(
        status: ViewStatus.success,
        meal: _meal,
        selection: MealSelection.from(
          picks: const [_option, _spritePaid],
          note: 'بدون بصل',
          qty: 2,
        ),
      );

      ItemBottomBar bar(WidgetTester tester) =>
          tester.widget<ItemBottomBar>(find.byType(ItemBottomBar));

      Finder addButton() => find.descendant(
        of: find.byType(ItemBottomBar),
        matching: find.byType(HikaButton),
      );

      testWidgets(
        'should give the bar the qty and total when a selection shows',
        (tester) async {
          // Act
          await pump(tester, ready);

          // Assert: (250 + 30) × 2.
          expect(bar(tester).qty, 2);
          expect(bar(tester).total, 560);
          expect(bar(tester).missing, 0);
        },
      );

      testWidgets('should update the total when a paid pick is chosen', (
        tester,
      ) async {
        // Arrange
        await pump(
          tester,
          shown,
          changes: Stream.value(
            shown.copyWith(
              selection: MealSelection.from(
                picks: const [_option, _spritePaid],
              ),
            ),
          ),
        );

        // Act
        await tester.pump();

        // Assert
        expect(bar(tester).total, 280);
      });

      testWidgets('should update the total when the qty changes', (
        tester,
      ) async {
        // Arrange
        await pump(
          tester,
          shown,
          changes: Stream.value(
            shown.copyWith(selection: selection.withQty(3)),
          ),
        );

        // Act
        await tester.pump();

        // Assert
        expect(bar(tester).qty, 3);
        expect(bar(tester).total, 750);
      });

      testWidgets('should not show the bar when there is no selection', (
        tester,
      ) async {
        // Act
        await pump(
          tester,
          const MealDetailsState(status: ViewStatus.success, meal: _meal),
        );

        // Assert
        expect(find.byType(ItemBottomBar), findsNothing);
      });

      testWidgets('should send MealQtyChanged when plus is tapped', (
        tester,
      ) async {
        // Arrange
        final bloc = await pump(tester, ready);

        // Act
        await tester.tap(find.bySemanticsLabel(l10n.qtyIncrease));
        await tester.pump();

        // Assert
        verify(() => bloc.add(const MealQtyChanged(3))).called(1);
      });

      testWidgets('should send MealQtyChanged when minus is tapped', (
        tester,
      ) async {
        // Arrange
        final bloc = await pump(tester, ready);

        // Act
        await tester.tap(find.bySemanticsLabel(l10n.qtyDecrease));
        await tester.pump();

        // Assert
        verify(() => bloc.add(const MealQtyChanged(1))).called(1);
      });

      testWidgets('should send MealNoteChanged when a note is typed', (
        tester,
      ) async {
        // Arrange
        final bloc = await pump(tester, shown);
        final title = find.text(l10n.itemNotesTitle);
        await tester.ensureVisible(title);
        await tester.pump();
        await tester.tap(title);
        await tester.pump();

        // Act
        await tester.enterText(
          find.descendant(
            of: find.byType(ItemNotesRow),
            matching: find.byType(TextField),
          ),
          'حار',
        );
        await tester.pump();

        // Assert
        verify(() => bloc.add(const MealNoteChanged('حار'))).called(1);
      });

      testWidgets(
        'should send CartLineAdded with the meal line and close the page when add is tapped',
        (tester) async {
          // Arrange
          final cartBloc = mockCartBloc();
          await pump(tester, ready, cartBloc: cartBloc);

          // Act
          await tester.tap(addButton());
          await tester.pumpAndSettle();

          // Assert
          verify(
            () => cartBloc.add(
              CartLineAdded(
                MealLine(
                  mealId: 'm1',
                  name: 'وجبة العيلة',
                  picks: const [
                    MealPick(itemId: 'i1'),
                    MealPick(itemId: 'i4'),
                  ],
                  qty: 2,
                  unitPrice: 280,
                  note: 'بدون بصل',
                ),
              ),
            ),
          ).called(1);
          expect(find.byType(MealDetailsPage), findsNothing);
          expect(find.text(_menuText), findsOneWidget);
        },
      );

      testWidgets(
        'should not add nor close the page when a guest closes the gate',
        (tester) async {
          // Arrange
          final cartBloc = mockCartBloc();
          await pump(
            tester,
            ready,
            cartBloc: cartBloc,
            authState: const AuthGuest(),
          );
          await tester.tap(addButton());
          await tester.pumpAndSettle();

          // Act
          await tester.tap(find.byKey(_closeGateKey));
          await tester.pumpAndSettle();

          // Assert
          verifyNever(() => cartBloc.add(any()));
          expect(find.byType(MealDetailsPage), findsOneWidget);
        },
      );

      group('a guest with the gate open', () {
        /// Pumps [ready] as a guest with [changes], taps add and leaves the
        /// gate open.
        Future<void> openGate(
          WidgetTester tester,
          MockCartBloc cartBloc,
          Stream<MealDetailsState> changes,
        ) async {
          await pump(
            tester,
            ready,
            changes: changes,
            cartBloc: cartBloc,
            authState: const AuthGuest(),
          );
          await tester.tap(addButton());
          await tester.pumpAndSettle();
        }

        testWidgets(
          'should add the line with the new price when the price changes while the gate is open',
          (tester) async {
            // Arrange
            final cartBloc = mockCartBloc();
            final changes = StreamController<MealDetailsState>();
            addTearDown(changes.close);
            await openGate(tester, cartBloc, changes.stream);
            changes.add(
              MealDetailsState(
                status: ViewStatus.success,
                meal: const Meal(
                  id: 'm1',
                  name: 'وجبة العيلة',
                  price: 300,
                  soldOut: false,
                  slots: _slots,
                ),
                selection: ready.selection,
              ),
            );
            await tester.pump();

            // Act
            await tester.tap(find.byKey(_passGateKey));
            await tester.pumpAndSettle();

            // Assert: 300 + 30.
            verify(
              () => cartBloc.add(
                CartLineAdded(
                  MealLine(
                    mealId: 'm1',
                    name: 'وجبة العيلة',
                    picks: const [
                      MealPick(itemId: 'i1'),
                      MealPick(itemId: 'i4'),
                    ],
                    qty: 2,
                    unitPrice: 330,
                    note: 'بدون بصل',
                  ),
                ),
              ),
            ).called(1);
            expect(find.text(_menuText), findsOneWidget);
          },
        );

        testWidgets(
          'should add nothing and stay open when the meal goes out while the gate is open',
          (tester) async {
            // Arrange
            final cartBloc = mockCartBloc();
            final changes = StreamController<MealDetailsState>();
            addTearDown(changes.close);
            await openGate(tester, cartBloc, changes.stream);
            changes.add(
              MealDetailsState(
                status: ViewStatus.success,
                meal: _outMeal,
                selection: ready.selection,
              ),
            );
            await tester.pump();

            // Act
            await tester.tap(find.byKey(_passGateKey));
            await tester.pumpAndSettle();

            // Assert
            verifyNever(() => cartBloc.add(any()));
            expect(find.byType(MealDetailsPage), findsOneWidget);
            expect(find.byType(MealSoldOutBlock), findsOneWidget);
          },
        );

        testWidgets(
          'should add one line and pop once when add is tapped twice before the gate opens',
          (tester) async {
            // Arrange
            final cartBloc = mockCartBloc();
            await pump(
              tester,
              ready,
              cartBloc: cartBloc,
              authState: const AuthGuest(),
            );
            await tester.tap(addButton());
            await tester.tap(addButton());
            await tester.pumpAndSettle();

            // Act
            await tester.tap(find.byKey(_passGateKey));
            await tester.pumpAndSettle();

            // Assert
            verify(() => cartBloc.add(any())).called(1);
            expect(find.text(_menuText), findsOneWidget);
            expect(tester.takeException(), isNull);
          },
        );
      });

      testWidgets('should not show the bar when the meal is out', (
        tester,
      ) async {
        // Act
        await pump(tester, out);

        // Assert
        expect(find.byType(ItemBottomBar), findsNothing);
      });

      testWidgets('should not show the notes row when the meal is out', (
        tester,
      ) async {
        // Act
        await pump(tester, out);

        // Assert
        expect(find.byType(ItemNotesRow), findsNothing);
      });

      testWidgets('should not overflow when the bar shows at font 1.3', (
        tester,
      ) async {
        // Act
        await pump(tester, ready, textScale: 1.3);

        // Assert
        expect(find.byType(ItemBottomBar), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    });

    group('edit', () {
      // Saved at an old price: the live one is 250.
      final line = MealLine(
        mealId: 'm1',
        name: 'وجبة العيلة',
        picks: const [
          MealPick(itemId: 'i1'),
          MealPick(itemId: 'i3'),
        ],
        qty: 2,
        unitPrice: 200,
        note: 'بدون بصل',
      );
      final opened = MealDetailsState(
        status: ViewStatus.success,
        meal: _meal,
        selection: MealSelection.from(
          picks: const [_option, _pepsiOption],
          note: 'بدون بصل',
          qty: 2,
        ),
      );
      final changed = opened.copyWith(
        selection: MealSelection.from(
          picks: const [_option, _spritePaid],
          note: 'بدون بصل',
          qty: 3,
        ),
      );

      testWidgets('should show the save label when a line is edited', (
        tester,
      ) async {
        // Act
        await pump(tester, opened, editing: line);

        // Assert
        expect(find.text(l10n.itemSaveEdit), findsOneWidget);
        expect(find.text(l10n.itemAddToCart), findsNothing);
      });

      testWidgets(
        'should show the total at the live price when the line has an old one',
        (tester) async {
          // Act
          await pump(tester, opened, editing: line);

          // Assert
          expect(
            find.descendant(
              of: find.byType(ItemBottomBar),
              matching: find.text(l10n.money(500)),
            ),
            findsOneWidget,
          );
        },
      );

      testWidgets('should show the note of the line when a line is edited', (
        tester,
      ) async {
        // Act
        await pump(tester, opened, editing: line);

        // Assert
        expect(
          find.descendant(
            of: find.byType(ItemNotesRow),
            matching: find.text('بدون بصل'),
          ),
          findsOneWidget,
        );
      });

      testWidgets(
        'should replace the old line with the new one and close the page when save is tapped',
        (tester) async {
          // Arrange
          final cartBloc = mockCartBloc();
          await pump(tester, changed, editing: line, cartBloc: cartBloc);

          // Act
          await tester.tap(find.text(l10n.itemSaveEdit));
          await tester.pumpAndSettle();

          // Assert
          final sent = verify(() => cartBloc.add(captureAny())).captured;
          expect(sent, [
            CartLineReplaced(
              line.key,
              MealLine(
                mealId: 'm1',
                name: 'وجبة العيلة',
                picks: const [
                  MealPick(itemId: 'i1'),
                  MealPick(itemId: 'i4'),
                ],
                qty: 3,
                unitPrice: 280,
                note: 'بدون بصل',
              ),
            ),
          ]);
          expect(find.byType(MealDetailsPage), findsNothing);
          expect(find.text(_menuText), findsOneWidget);
        },
      );

      testWidgets(
        'should replace the line at the live price and close the page when save is tapped with no change',
        (tester) async {
          // Arrange
          final cartBloc = mockCartBloc();
          await pump(tester, opened, editing: line, cartBloc: cartBloc);

          // Act
          await tester.tap(find.text(l10n.itemSaveEdit));
          await tester.pumpAndSettle();

          // Assert
          final sent = verify(() => cartBloc.add(captureAny())).captured;
          expect(sent, [CartLineReplaced(line.key, line.withUnitPrice(250))]);
          expect(find.byType(MealDetailsPage), findsNothing);
          expect(find.text(_menuText), findsOneWidget);
        },
      );

      testWidgets(
        'should send nothing to the cart when back is tapped after a change',
        (tester) async {
          // Arrange
          final cartBloc = mockCartBloc();
          final changes = StreamController<MealDetailsState>();
          addTearDown(changes.close);
          await pump(
            tester,
            opened,
            changes: changes.stream,
            editing: line,
            cartBloc: cartBloc,
          );
          changes.add(changed);
          await tester.pump();

          // Act
          await tester.tap(find.bySemanticsLabel(l10n.appBarBack));
          await tester.pumpAndSettle();

          // Assert
          verifyNever(() => cartBloc.add(any()));
          expect(find.byType(MealDetailsPage), findsNothing);
          expect(find.text(_menuText), findsOneWidget);
        },
      );

      for (final (name, state) in [
        ('the meal is sold out', out),
        ('the meal is removed', removed),
        ('the menu failed', failed),
        ('the phone is offline with no menu', offline),
      ]) {
        testWidgets('should show no save button when $name', (tester) async {
          // Act
          await pump(tester, state, editing: line);

          // Assert
          expect(find.byType(ItemBottomBar), findsNothing);
          expect(find.text(l10n.itemSaveEdit), findsNothing);
        });
      }

      testWidgets('should open the other meal to add when its card is tapped', (
        tester,
      ) async {
        // Arrange
        await pump(
          tester,
          MealDetailsState(
            status: ViewStatus.success,
            meal: _outMeal,
            selection: out.selection,
            others: _otherMeals,
          ),
          editing: line,
        );
        final card = find.byType(OtherMealCard).first;
        await tester.ensureVisible(card);
        await tester.pump();

        // Act
        await tester.tap(card);
        await tester.pumpAndSettle();

        // Assert: no line goes with it.
        expect(find.text('$_otherMealText m2'), findsOneWidget);
        expect(find.text(_extraText), findsNothing);
      });

      // Over the real bloc: the sheet, the pick and the notice follow each
      // other through it.
      group('sheet of the part that is out', () {
        const halfway = Duration(milliseconds: 150);
        final colaLine = MealLine(
          mealId: 'm1',
          name: 'وجبة العيلة',
          picks: const [
            MealPick(itemId: 'i1'),
            MealPick(itemId: 'i2'),
          ],
          qty: 1,
          unitPrice: 250,
        );
        // The meal's items are on the menu too: the line's picks are read
        // from there.
        const categories = [
          MenuCategory(id: 'cat', name: 'بيتزا', items: [_pizza]),
          MenuCategory(
            id: 'drinks',
            name: 'مشروبات',
            items: [_cola, _pepsi, _sprite],
          ),
        ];
        const menu = Menu(categories: categories, meals: [_meal]);
        const outMenu = Menu(categories: categories, meals: [_outMeal]);
        const pricierMenu = Menu(
          categories: categories,
          meals: [
            Meal(
              id: 'm1',
              name: 'وجبة العيلة',
              price: 300,
              soldOut: false,
              slots: _slots,
            ),
          ],
        );

        late StreamController<ApiResult<Menu>> menus;

        setUp(() => menus = StreamController());

        // Not awaited: close() never completes on a stream nobody listened to.
        tearDown(() => unawaited(menus.close()));

        /// Sends [menu] to the page, as a menu update does.
        Future<void> sendMenu(WidgetTester tester, Menu menu) async {
          menus.add(ApiSuccess(menu));
          await tester.pump();
          await tester.pump();
        }

        /// Pushes the page for [colaLine] over the Menu tab, for its part
        /// [outItemId], with [menu] already loaded unless null. Stops on the
        /// first frame of the page's entrance and returns the router.
        Future<GoRouter> pushPage(
          WidgetTester tester, {
          Menu? menu = menu,
          String? outItemId = 'i2',
        }) async {
          final watchMenu = _MockWatchMenu();
          when(() => watchMenu()).thenAnswer((_) => menus.stream);
          final bloc = MealDetailsBloc(watchMenu, _MockStartMenuSync())
            ..add(
              MealDetailsStarted('m1', line: colaLine, outItemId: outItemId),
            );
          addTearDown(() => unawaited(bloc.close()));
          final router = await pumpApp(
            tester,
            bloc,
            initialLocation: AppRoutes.menu,
            editing: colaLine,
          );
          if (menu != null) await sendMenu(tester, menu);
          unawaited(router.push('${AppRoutes.menu}/meal'));
          await tester.pump();
          await tester.pump();
          expect(find.byType(MealDetailsPage), findsOneWidget);
          return router;
        }

        Finder sheet() => find.byType(BottomSheet);

        List<MealOption> picks(WidgetTester tester) =>
            tester.widget<MealInfoBlock>(find.byType(MealInfoBlock)).picks;

        Future<void> closeSheet(WidgetTester tester) async {
          await tester.tap(find.bySemanticsLabel(l10n.sheetClose));
          await tester.pumpAndSettle();
        }

        testWidgets('should open no sheet when the page is still coming in', (
          tester,
        ) async {
          // Arrange
          await pushPage(tester);

          // Act
          await tester.pump(halfway);

          // Assert
          expect(sheet(), findsNothing);
        });

        testWidgets(
          'should open one sheet of the part when the page is in place',
          (tester) async {
            // Arrange
            await pushPage(tester);

            // Act
            await tester.pumpAndSettle();

            // Assert
            expect(sheet(), findsOneWidget);
            expect(
              find.text(l10n.mealSwapTitle(_drinkSlotName)),
              findsOneWidget,
            );
          },
        );

        testWidgets('should open one sheet when motion is reduced', (
          tester,
        ) async {
          // Arrange
          tester.platformDispatcher.accessibilityFeaturesTestValue =
              const FakeAccessibilityFeatures(disableAnimations: true);
          addTearDown(
            tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
          );
          await pushPage(tester);

          // Act
          await tester.pumpAndSettle();

          // Assert
          expect(sheet(), findsOneWidget);
        });

        testWidgets(
          'should open one sheet when the menu loads after the page is in place',
          (tester) async {
            // Arrange
            await pushPage(tester, menu: null);
            await tester.pump(HikaMotion.slowIn);
            await tester.pump();
            expect(find.byType(ItemDetailsSkeleton), findsOneWidget);

            // Act
            await sendMenu(tester, menu);
            await tester.pumpAndSettle();

            // Assert
            expect(sheet(), findsOneWidget);
          },
        );

        testWidgets(
          "should open the sheet on the line's own part when the menu does not know it is out",
          (tester) async {
            // Arrange
            const cola = MenuItem(
              id: 'i2',
              categoryId: 'drinks',
              name: 'كوكاكولا',
              price: 20,
              isBestSeller: false,
              isNew: false,
              soldOut: false,
            );
            const colaOption = MealOption(item: cola, priceDiff: 0);
            await pushPage(
              tester,
              menu: const Menu(
                categories: [
                  MenuCategory(
                    id: 'cat',
                    name: 'كل الاصناف',
                    items: [_pizza, _pepsi, cola],
                  ),
                ],
                meals: [
                  Meal(
                    id: 'm1',
                    name: 'وجبة العيلة',
                    price: 250,
                    soldOut: false,
                    slots: [
                      MealSlot(
                        name: 'البيتزا',
                        fixed: true,
                        options: [_option],
                        defaultOption: _option,
                      ),
                      MealSlot(
                        name: _drinkSlotName,
                        fixed: false,
                        options: [_pepsiOption, colaOption],
                        defaultOption: _pepsiOption,
                      ),
                    ],
                  ),
                ],
              ),
            );

            // Act
            await tester.pumpAndSettle();

            // Assert
            final checked = find.descendant(
              of: sheet(),
              matching: find.byWidgetPredicate(
                (widget) => widget is HikaPressable && widget.checked == true,
              ),
            );
            expect(
              find.descendant(of: checked, matching: find.text('كوكاكولا')),
              findsWidgets,
            );
          },
        );

        testWidgets(
          'should change the pick and hide the notice when an option is chosen',
          (tester) async {
            // Arrange
            await pushPage(tester);
            await tester.pumpAndSettle();
            expect(find.byType(MealSwapNotice), findsOneWidget);

            // Act
            await tester.tap(
              find
                  .descendant(of: sheet(), matching: find.text(_sprite.name))
                  .last,
            );
            await tester.pumpAndSettle();

            // Assert
            expect(sheet(), findsNothing);
            expect(picks(tester), const [_option, _spritePaid]);
            expect(find.byType(MealSwapNotice), findsNothing);
          },
        );

        testWidgets(
          'should keep the pick and the notice when the sheet is closed',
          (tester) async {
            // Arrange
            await pushPage(tester);
            await tester.pumpAndSettle();

            // Act
            await closeSheet(tester);

            // Assert
            expect(sheet(), findsNothing);
            expect(picks(tester), const [_option, _pepsiOption]);
            expect(find.byType(MealSwapNotice), findsOneWidget);
          },
        );

        testWidgets(
          'should open no second sheet when the menu changes after it is closed',
          (tester) async {
            // Arrange
            await pushPage(tester);
            await tester.pumpAndSettle();
            await closeSheet(tester);

            // Act
            await sendMenu(tester, pricierMenu);
            await tester.pumpAndSettle();

            // Assert
            expect(find.text(l10n.money(300)), findsWidgets);
            expect(sheet(), findsNothing);
          },
        );

        testWidgets(
          'should open no sheet when the meal goes out while the page comes in',
          (tester) async {
            // Arrange
            await pushPage(tester);
            await tester.pump(halfway);

            // Act
            await sendMenu(tester, outMenu);
            await tester.pumpAndSettle();

            // Assert
            expect(find.byType(MealSoldOutBlock), findsOneWidget);
            expect(sheet(), findsNothing);
          },
        );

        testWidgets(
          'should open no sheet when the page is closed while it comes in',
          (tester) async {
            // Arrange
            final router = await pushPage(tester);
            await tester.pump(halfway);

            // Act
            router.pop();
            await tester.pumpAndSettle();

            // Assert
            expect(find.byType(MealDetailsPage), findsNothing);
            expect(sheet(), findsNothing);
            expect(tester.takeException(), isNull);
          },
        );

        testWidgets(
          'should open no second sheet when the user opens it while the page comes in',
          (tester) async {
            // Arrange
            await pushPage(tester);
            await tester.ensureVisible(find.text(l10n.mealSlotChange));
            await tester.pump(halfway);

            // Act
            await tester.tap(find.text(l10n.mealSlotChange));
            await tester.pumpAndSettle();

            // Assert
            expect(sheet(), findsOneWidget);
          },
        );

        testWidgets('should open no sheet when the page opens for no part', (
          tester,
        ) async {
          // Arrange
          await pushPage(tester, outItemId: null);

          // Act
          await tester.pumpAndSettle();

          // Assert
          expect(find.byType(MealSwapNotice), findsOneWidget);
          expect(sheet(), findsNothing);
        });
      });
    });
  });
}
