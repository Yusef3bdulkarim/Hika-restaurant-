import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/presentation/view_status.dart';
import 'package:hika_app/core/router/app_routes.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/state_views.dart';
import 'package:hika_app/features/menu/domain/entities/item_selection.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/presentation/bloc/item_details_bloc.dart';
import 'package:hika_app/features/menu/presentation/pages/item_details_page.dart';
import 'package:hika_app/features/menu/presentation/widgets/item_addons_section.dart';
import 'package:hika_app/features/menu/presentation/widgets/item_collapsed_bar.dart';
import 'package:hika_app/features/menu/presentation/widgets/item_details_skeleton.dart';
import 'package:hika_app/features/menu/presentation/widgets/item_flavors_section.dart';
import 'package:hika_app/features/menu/presentation/widgets/item_info_block.dart';
import 'package:hika_app/features/menu/presentation/widgets/item_size_picker.dart';
import 'package:hika_app/features/menu/presentation/widgets/item_stage_hero.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/mock_item_details_bloc.dart';

const _item = MenuItem(
  id: 'i1',
  categoryId: 'cat',
  name: 'بيتزا مارجريتا',
  price: 120,
  isBestSeller: false,
  isNew: false,
  soldOut: false,
);

const _sizedItem = MenuItem(
  id: 'i2',
  categoryId: 'cat',
  name: 'بيتزا خضار',
  sizes: [
    ItemSize(key: SizeKey.small, price: 90, soldOut: false),
    ItemSize(key: SizeKey.medium, price: 120, soldOut: false),
    ItemSize(key: SizeKey.large, price: 150, soldOut: false),
  ],
  isBestSeller: false,
  isNew: false,
  soldOut: false,
);

const _addonItem = MenuItem(
  id: 'i3',
  categoryId: 'cat',
  name: 'فطير مشكل',
  price: 140,
  addons: [
    Addon(id: 'cheese', name: 'جبنة زيادة', price: 30),
    Addon(id: 'olives', name: 'زيتون', price: 10),
  ],
  isBestSeller: false,
  isNew: false,
  soldOut: false,
);

const _flavorItem = MenuItem(
  id: 'i4',
  categoryId: 'cat',
  name: 'بيتزا ميكس',
  price: 160,
  flavors: FlavorGroup(
    count: 4,
    options: [
      FlavorOption(id: 'marg', name: 'مارجريتا'),
      FlavorOption(id: 'veg', name: 'خضار'),
    ],
  ),
  isBestSeller: false,
  isNew: false,
  soldOut: false,
);

const _menuText = 'صفحة القائمة';

void main() {
  final l10n = lookupAppLocalizations(const Locale('ar'));

  /// Pumps [ItemDetailsPage] over a mock bloc in [initial], under a router
  /// that also has the Menu tab, and returns the bloc. One frame only: the
  /// loading shimmer never settles.
  Future<MockItemDetailsBloc> pump(
    WidgetTester tester,
    ItemDetailsState initial, {
    double textScale = 1,
  }) async {
    final bloc = mockItemDetailsBloc(initial: initial);
    final router = GoRouter(
      initialLocation: '/item',
      routes: [
        GoRoute(
          path: AppRoutes.menu,
          name: AppRoutes.menuName,
          builder: (_, _) => const Scaffold(body: Text(_menuText)),
        ),
        GoRoute(
          path: '/item',
          builder: (_, _) => BlocProvider<ItemDetailsBloc>.value(
            value: bloc,
            child: const ItemDetailsPage(),
          ),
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

  const removed = ItemDetailsState(status: ViewStatus.empty);
  const offline = ItemDetailsState(status: ViewStatus.offlineEmpty);
  const failed = ItemDetailsState(status: ViewStatus.error);
  const loading = ItemDetailsState(status: ViewStatus.loading);

  group('ItemDetailsPage', () {
    for (final status in [
      ViewStatus.success,
      ViewStatus.refreshing,
      ViewStatus.offlineCached,
    ]) {
      testWidgets('should show the stage when status is $status with an item', (
        tester,
      ) async {
        // Act
        await pump(tester, ItemDetailsState(status: status, item: _item));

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
        await pump(tester, ItemDetailsState(status: status));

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
      expect(find.text(l10n.itemRemovedTitle), findsOneWidget);
      expect(find.text(l10n.itemRemovedAction), findsOneWidget);
    });

    testWidgets('should show the offline view when status is offlineEmpty', (
      tester,
    ) async {
      // Act
      await pump(tester, offline);

      // Assert
      expect(find.byType(OfflineFullScreen), findsOneWidget);
      expect(find.text(l10n.itemOfflineMessage), findsOneWidget);
    });

    testWidgets('should show the error view when status is error', (
      tester,
    ) async {
      // Act
      await pump(tester, failed);

      // Assert
      expect(find.byType(ErrorFullScreen), findsOneWidget);
      expect(find.text(l10n.itemErrorTitle), findsOneWidget);
      expect(find.text(l10n.itemErrorMessage), findsOneWidget);
    });

    for (final state in [
      removed,
      offline,
      failed,
      loading,
      const ItemDetailsState(status: ViewStatus.success, item: _item),
    ]) {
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
        'should send ItemDetailsRetried when retry is tapped on ${state.status}',
        (tester) async {
          // Arrange
          final bloc = await pump(tester, state);

          // Act
          await tester.tap(find.text(l10n.retry));
          await tester.pump();

          // Assert
          verify(() => bloc.add(const ItemDetailsRetried())).called(1);
        },
      );
    }

    testWidgets('should go to the Menu tab when the removed action is tapped', (
      tester,
    ) async {
      // Arrange
      await pump(tester, removed);

      // Act
      await tester.tap(find.text(l10n.itemRemovedAction));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(_menuText), findsOneWidget);
      expect(find.byType(ItemDetailsPage), findsNothing);
    });

    testWidgets('should hide the collapsed bar when the page is at the top', (
      tester,
    ) async {
      // Act
      await pump(
        tester,
        const ItemDetailsState(status: ViewStatus.success, item: _item),
      );

      // Assert
      expect(find.byType(ItemCollapsedBar), findsNothing);
    });

    testWidgets('should show the collapsed bar when the stage scrolls away', (
      tester,
    ) async {
      // Arrange: a fixed price sheet is short, so only a short viewport can
      // scroll the sheet top up to the bar.
      tester.view.physicalSize = const Size(400, 60);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pump(
        tester,
        const ItemDetailsState(status: ViewStatus.success, item: _item),
      );

      // Act
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
      await tester.pump();

      // Assert
      expect(
        find.descendant(
          of: find.byType(ItemCollapsedBar),
          matching: find.text(_item.name),
        ),
        findsWidgets,
      );
    });

    group('sheet', () {
      final sized = ItemDetailsState(
        status: ViewStatus.success,
        item: _sizedItem,
        selection: ItemSelection(size: SizeKey.medium),
      );

      testWidgets('should show the photo note on the stage', (tester) async {
        // Act
        await pump(
          tester,
          const ItemDetailsState(status: ViewStatus.success, item: _item),
        );

        // Assert
        expect(
          find.descendant(
            of: find.byType(ItemStageHero),
            matching: find.text(l10n.itemPhotoNote),
          ),
          findsOneWidget,
        );
      });

      testWidgets(
        'should show the info block without a size picker when the price is fixed',
        (tester) async {
          // Act
          await pump(
            tester,
            const ItemDetailsState(status: ViewStatus.success, item: _item),
          );

          // Assert
          expect(find.byType(ItemInfoBlock), findsOneWidget);
          expect(find.byType(ItemSizePicker), findsNothing);
        },
      );

      testWidgets('should give the picker the selected size of the state', (
        tester,
      ) async {
        // Act
        await pump(tester, sized);

        // Assert
        final picker = tester.widget<ItemSizePicker>(
          find.byType(ItemSizePicker),
        );
        expect(picker.selected, SizeKey.medium);
      });

      testWidgets('should send ItemSizeChosen when a size card is tapped', (
        tester,
      ) async {
        // Arrange
        final bloc = await pump(tester, sized);
        final small = find.text(l10n.itemSizeSmall);
        await tester.ensureVisible(small);
        await tester.pump();

        // Act
        await tester.tap(small);
        await tester.pump();

        // Assert
        verify(() => bloc.add(const ItemSizeChosen(SizeKey.small))).called(1);
      });

      testWidgets(
        'should not show the add-ons section when the item has none',
        (tester) async {
          // Act
          await pump(tester, sized);

          // Assert
          expect(find.byType(ItemAddonsSection), findsNothing);
        },
      );

      testWidgets(
        'should give the add-ons section the checked ids of the state',
        (tester) async {
          // Act
          await pump(
            tester,
            ItemDetailsState(
              status: ViewStatus.success,
              item: _addonItem,
              selection: ItemSelection(addonIds: const {'olives'}),
            ),
          );

          // Assert
          final section = tester.widget<ItemAddonsSection>(
            find.byType(ItemAddonsSection),
          );
          expect(section.addons, _addonItem.addons);
          expect(section.selected, {'olives'});
        },
      );

      testWidgets('should send ItemAddonToggled when an add-on row is tapped', (
        tester,
      ) async {
        // Arrange
        final bloc = await pump(
          tester,
          ItemDetailsState(
            status: ViewStatus.success,
            item: _addonItem,
            selection: ItemSelection(),
          ),
        );
        final cheese = find.text('جبنة زيادة');
        await tester.ensureVisible(cheese);
        await tester.pump();

        // Act
        await tester.tap(cheese);
        await tester.pump();

        // Assert
        verify(() => bloc.add(const ItemAddonToggled('cheese'))).called(1);
      });

      final flavored = ItemDetailsState(
        status: ViewStatus.success,
        item: _flavorItem,
        selection: ItemSelection(flavorCounts: const {'veg': 1}),
      );

      testWidgets(
        'should not show the flavors section when the item has none',
        (tester) async {
          // Act
          await pump(tester, sized);

          // Assert
          expect(find.byType(ItemFlavorsSection), findsNothing);
        },
      );

      testWidgets(
        'should give the flavors section the counts and what is missing',
        (tester) async {
          // Act
          await pump(tester, flavored);

          // Assert
          final section = tester.widget<ItemFlavorsSection>(
            find.byType(ItemFlavorsSection),
          );
          expect(section.group, _flavorItem.flavors);
          expect(section.counts, {'veg': 1});
          expect(section.missing, 3);
        },
      );

      testWidgets('should send ItemFlavorAdded when a plus is tapped', (
        tester,
      ) async {
        // Arrange
        final bloc = await pump(tester, flavored);
        final plus = find.bySemanticsLabel(l10n.itemFlavorIncrease('مارجريتا'));
        await tester.ensureVisible(plus);
        await tester.pump();

        // Act
        await tester.tap(plus);
        await tester.pump();

        // Assert
        verify(() => bloc.add(const ItemFlavorAdded('marg'))).called(1);
      });

      testWidgets('should send ItemFlavorRemoved when a minus is tapped', (
        tester,
      ) async {
        // Arrange
        final bloc = await pump(tester, flavored);
        final minus = find.bySemanticsLabel(l10n.itemFlavorDecrease('خضار'));
        await tester.ensureVisible(minus);
        await tester.pump();

        // Act
        await tester.tap(minus);
        await tester.pump();

        // Assert
        verify(() => bloc.add(const ItemFlavorRemoved('veg'))).called(1);
      });

      group('flavor max notice', () {
        /// Pumps [flavored], then lets the test push states.
        Future<StreamController<ItemDetailsState>> pumpWithChanges(
          WidgetTester tester,
        ) async {
          final changes = StreamController<ItemDetailsState>();
          addTearDown(changes.close);
          final bloc = mockItemDetailsBloc(
            initial: flavored,
            changes: changes.stream,
          );
          await tester.pumpWidget(
            MaterialApp(
              theme: HikaTheme.light(),
              locale: const Locale('ar'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: BlocProvider<ItemDetailsBloc>.value(
                value: bloc,
                child: const ItemDetailsPage(),
              ),
            ),
          );
          return changes;
        }

        /// Lets a snackbar in, waits its 4 s, then lets it out.
        Future<void> showAndHide(WidgetTester tester) async {
          await tester.pump();
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          await tester.pump(const Duration(seconds: 4));
          await tester.pump(const Duration(seconds: 1));
        }

        testWidgets('should show the max snackbar when the notice comes', (
          tester,
        ) async {
          // Arrange
          final changes = await pumpWithChanges(tester);

          // Act
          changes.add(
            flavored.copyWith(notice: const ItemFlavorMaxNotice(seq: 1)),
          );
          await tester.pump();
          await tester.pump();

          // Assert
          expect(find.text(l10n.itemFlavorsMax(4)), findsOneWidget);
        });

        testWidgets(
          'should show the snackbar again for a notice with a new seq',
          (tester) async {
            // Arrange: the first snackbar shows, then hides after 4 s.
            final changes = await pumpWithChanges(tester);
            changes.add(
              flavored.copyWith(notice: const ItemFlavorMaxNotice(seq: 1)),
            );
            await showAndHide(tester);
            expect(find.text(l10n.itemFlavorsMax(4)), findsNothing);

            // Act
            changes.add(
              flavored.copyWith(notice: const ItemFlavorMaxNotice(seq: 2)),
            );
            await tester.pump();
            await tester.pump();

            // Assert
            expect(find.text(l10n.itemFlavorsMax(4)), findsOneWidget);
          },
        );

        testWidgets(
          'should not show the snackbar again when the notice stays',
          (tester) async {
            // Arrange
            final changes = await pumpWithChanges(tester);
            final noticed = flavored.copyWith(
              notice: const ItemFlavorMaxNotice(seq: 1),
            );
            changes.add(noticed);
            await showAndHide(tester);

            // Act: another change keeps the same notice.
            changes.add(
              noticed.copyWith(
                selection: ItemSelection(flavorCounts: const {'veg': 2}),
              ),
            );
            await tester.pump();
            await tester.pump();

            // Assert
            expect(find.text(l10n.itemFlavorsMax(4)), findsNothing);
          },
        );
      });
    });

    for (final state in [
      removed,
      offline,
      failed,
      loading,
      const ItemDetailsState(status: ViewStatus.success, item: _item),
    ]) {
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
