import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/presentation/view_status.dart';
import 'package:hika_app/core/router/app_routes.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/state_views.dart';
import 'package:hika_app/features/menu/domain/entities/meal.dart';
import 'package:hika_app/features/menu/domain/entities/meal_selection.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/presentation/bloc/meal_details_bloc.dart';
import 'package:hika_app/features/menu/presentation/pages/meal_details_page.dart';
import 'package:hika_app/features/menu/presentation/widgets/item_collapsed_bar.dart';
import 'package:hika_app/features/menu/presentation/widgets/item_details_skeleton.dart';
import 'package:hika_app/features/menu/presentation/widgets/item_favorite_button.dart';
import 'package:hika_app/features/menu/presentation/widgets/item_stage_hero.dart';
import 'package:hika_app/features/menu/presentation/widgets/meal_info_block.dart';
import 'package:hika_app/features/menu/presentation/widgets/meal_slots_section.dart';
import 'package:hika_app/features/menu/presentation/widgets/meal_swap_notice.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/mock_meal_details_bloc.dart';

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

const _option = MealOption(item: _pizza, priceDiff: 0);
const _colaOption = MealOption(item: _cola, priceDiff: 0);
const _pepsiOption = MealOption(item: _pepsi, priceDiff: 0);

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
    options: [_colaOption, _pepsiOption],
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

const _menuText = 'صفحة القائمة';

void main() {
  final l10n = lookupAppLocalizations(const Locale('ar'));

  setUpAll(() => registerFallbackValue(const MealDetailsRetried()));

  /// Pumps [MealDetailsPage] over a mock bloc in [initial], pushed over the
  /// Menu tab at [textScale], and returns the bloc. One frame only: the
  /// loading shimmer never settles.
  Future<MockMealDetailsBloc> pump(
    WidgetTester tester,
    MealDetailsState initial, {
    double textScale = 1,
  }) async {
    final bloc = mockMealDetailsBloc(initial: initial);
    final router = GoRouter(
      initialLocation: '${AppRoutes.menu}/meal',
      routes: [
        GoRoute(
          path: AppRoutes.menu,
          name: AppRoutes.menuName,
          builder: (_, _) => const Scaffold(body: Text(_menuText)),
          routes: [
            GoRoute(
              path: 'meal',
              builder: (_, _) => BlocProvider<MealDetailsBloc>.value(
                value: bloc,
                child: const MealDetailsPage(),
              ),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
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
    );
    await tester.pump();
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
      // Arrange: a short viewport, so the sheet can scroll its top up to
      // the bar.
      tester.view.physicalSize = const Size(400, 60);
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
        // Arrange
        tester.view.physicalSize = const Size(400, 60);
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
  });
}
