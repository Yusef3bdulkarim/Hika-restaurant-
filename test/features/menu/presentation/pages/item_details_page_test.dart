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
import 'package:hika_app/core/utils/formatters.dart';
import 'package:hika_app/core/widgets/hika_button.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/state_views.dart';
import 'package:hika_app/features/auth/domain/entities/app_user.dart';
import 'package:hika_app/features/auth/domain/entities/auth_reason.dart';
import 'package:hika_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_bloc.dart';
import 'package:hika_app/features/menu/domain/entities/item_selection.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/presentation/bloc/item_details_bloc.dart';
import 'package:hika_app/features/menu/presentation/pages/item_details_page.dart';
import 'package:hika_app/features/menu/presentation/widgets/item_addons_section.dart';
import 'package:hika_app/features/menu/presentation/widgets/item_bottom_bar.dart';
import 'package:hika_app/features/menu/presentation/widgets/item_collapsed_bar.dart';
import 'package:hika_app/features/menu/presentation/widgets/item_details_skeleton.dart';
import 'package:hika_app/features/menu/presentation/widgets/item_favorite_button.dart';
import 'package:hika_app/features/menu/presentation/widgets/item_flavors_section.dart';
import 'package:hika_app/features/menu/presentation/widgets/item_info_block.dart';
import 'package:hika_app/features/menu/presentation/widgets/item_notes_row.dart';
import 'package:hika_app/features/menu/presentation/widgets/item_size_picker.dart';
import 'package:hika_app/features/menu/presentation/widgets/item_size_swap_notice.dart';
import 'package:hika_app/features/menu/presentation/widgets/item_sold_out_block.dart';
import 'package:hika_app/features/menu/presentation/widgets/item_stage_hero.dart';
import 'package:hika_app/features/menu/presentation/widgets/similar_item_card.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/mock_cart_bloc.dart';
import '../../../../helpers/mock_item_details_bloc.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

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

/// Sold out, with every kind of choice, so the test sees none of them shows.
const _soldOutItem = MenuItem(
  id: 'i5',
  categoryId: 'cat',
  name: 'بيتزا سجق',
  sizes: [
    ItemSize(key: SizeKey.small, price: 90, soldOut: false),
    ItemSize(key: SizeKey.medium, price: 120, soldOut: false),
  ],
  addons: [Addon(id: 'cheese', name: 'جبنة زيادة', price: 30)],
  flavors: FlavorGroup(
    count: 2,
    options: [
      FlavorOption(id: 'marg', name: 'مارجريتا'),
      FlavorOption(id: 'veg', name: 'خضار'),
    ],
  ),
  isBestSeller: false,
  isNew: false,
  soldOut: true,
);

const _similarItems = [_item, _sizedItem, _addonItem];

const _menuText = 'صفحة القائمة';
const _otherItemText = 'صفحة صنف';
const _extraText = 'مع بيانات';
const _closeGateKey = Key('close-gate');
const _passGateKey = Key('pass-gate');

/// Stub for `/auth`: shows the `?reason=` it got and pops `false`, like a
/// guest who closes the gate, or `true`, like a guest who signs in.
class _StubAuthPage extends StatelessWidget {
  const _StubAuthPage({this.reason});

  final String? reason;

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
          if (reason case final reason?) Text(reason),
        ],
      ),
    );
  }
}

void main() {
  final l10n = lookupAppLocalizations(const Locale('ar'));

  setUpAll(() {
    registerFallbackValue(
      CartLineAdded(ItemLine(itemId: 'x', name: 'x', qty: 1, unitPrice: 1)),
    );
    registerFallbackValue(const ItemFavoriteToggled());
  });

  /// Pumps [ItemDetailsPage] over a mock bloc in [initial] then [changes],
  /// pushed over the Menu tab, with [authState] then [authChanges] and
  /// [cartBloc] above, and returns the bloc. [editing] is the cart line the
  /// page edits. One frame only: the loading shimmer never settles.
  Future<MockItemDetailsBloc> pump(
    WidgetTester tester,
    ItemDetailsState initial, {
    Stream<ItemDetailsState> changes = const Stream.empty(),
    double textScale = 1,
    ItemLine? editing,
    CartBloc? cartBloc,
    AuthState authState = const AuthSignedIn(
      AppUser(uid: 'u1', hasProfile: true),
    ),
    Stream<AuthState> authChanges = const Stream.empty(),
  }) async {
    final bloc = mockItemDetailsBloc(initial: initial, changes: changes);
    final authBloc = _MockAuthBloc();
    whenListen(authBloc, authChanges, initialState: authState);
    final router = GoRouter(
      initialLocation: '${AppRoutes.menu}/item',
      routes: [
        GoRoute(
          path: AppRoutes.menu,
          name: AppRoutes.menuName,
          builder: (_, _) => const Scaffold(body: Text(_menuText)),
          routes: [
            GoRoute(
              path: 'item',
              builder: (_, _) => BlocProvider<ItemDetailsBloc>.value(
                value: bloc,
                child: ItemDetailsPage(editing: editing),
              ),
            ),
          ],
        ),
        GoRoute(
          path: AppRoutes.auth,
          builder: (_, state) =>
              _StubAuthPage(reason: state.uri.queryParameters['reason']),
        ),
        GoRoute(
          path: AppRoutes.item,
          name: AppRoutes.itemName,
          builder: (_, state) => Scaffold(
            body: Column(
              children: [
                Text('$_otherItemText ${state.pathParameters['id']}'),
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
          final authBloc = _MockAuthBloc();
          whenListen(
            authBloc,
            const Stream<AuthState>.empty(),
            initialState: const AuthGuest(),
          );
          await tester.pumpWidget(
            MaterialApp(
              theme: HikaTheme.light(),
              locale: const Locale('ar'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: MultiBlocProvider(
                providers: [
                  BlocProvider<AuthBloc>.value(value: authBloc),
                  BlocProvider<ItemDetailsBloc>.value(value: bloc),
                ],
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

    group('bottom bar', () {
      final ready = ItemDetailsState(
        status: ViewStatus.success,
        item: _item,
        selection: ItemSelection(qty: 2, note: 'بدون بصل'),
      );
      final waiting = ItemDetailsState(
        status: ViewStatus.success,
        item: _flavorItem,
        selection: ItemSelection(flavorCounts: const {'veg': 1}),
      );

      Finder addButton() => find.descendant(
        of: find.byType(ItemBottomBar),
        matching: find.byType(HikaButton),
      );

      testWidgets('should not show the bar when there is no selection', (
        tester,
      ) async {
        // Act
        await pump(
          tester,
          const ItemDetailsState(status: ViewStatus.success, item: _item),
        );

        // Assert
        expect(find.byType(ItemBottomBar), findsNothing);
      });

      testWidgets('should give the bar the qty and total of the state', (
        tester,
      ) async {
        // Act
        await pump(tester, ready);

        // Assert
        final bar = tester.widget<ItemBottomBar>(find.byType(ItemBottomBar));
        expect(bar.qty, 2);
        expect(bar.total, 240);
        expect(bar.missing, 0);
        expect(bar.onAdd, isNotNull);
      });

      testWidgets('should give the bar what is missing and no add', (
        tester,
      ) async {
        // Act
        await pump(tester, waiting);

        // Assert
        final bar = tester.widget<ItemBottomBar>(find.byType(ItemBottomBar));
        expect(bar.missing, 3);
        expect(bar.onAdd, isNull);
      });

      testWidgets('should send ItemQtyChanged when plus is tapped', (
        tester,
      ) async {
        // Arrange
        final bloc = await pump(tester, ready);

        // Act
        await tester.tap(find.bySemanticsLabel(l10n.qtyIncrease));
        await tester.pump();

        // Assert
        verify(() => bloc.add(const ItemQtyChanged(3))).called(1);
      });

      testWidgets('should send ItemNoteChanged when a note is typed', (
        tester,
      ) async {
        // Arrange
        final bloc = await pump(
          tester,
          ItemDetailsState(
            status: ViewStatus.success,
            item: _item,
            selection: ItemSelection(),
          ),
        );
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
        verify(() => bloc.add(const ItemNoteChanged('حار'))).called(1);
      });

      testWidgets(
        'should scroll to the flavors and flash them when missing is tapped',
        (tester) async {
          // Arrange: short enough that the flavors start below the fold.
          tester.view.physicalSize = const Size(400, 500);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          await pump(tester, waiting);
          final scroll = tester.state<ScrollableState>(
            find
                .descendant(
                  of: find.byType(CustomScrollView),
                  matching: find.byType(Scrollable),
                )
                .first,
          );

          // Act: the scroll runs, then the flash starts.
          await tester.tap(find.text(l10n.itemAddMissing(3)));
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          await tester.pump();
          await tester.pump(ItemFlavorsSection.flashDuration ~/ 4);

          // Assert
          expect(scroll.position.pixels, greaterThan(0));
          final flash = tester.widget<ScaleTransition>(
            find
                .ancestor(
                  of: find.text(l10n.itemFlavorsProgress(1, 4)),
                  matching: find.byType(ScaleTransition),
                )
                .first,
          );
          expect(flash.scale.value, greaterThan(1));
        },
      );

      testWidgets('should not add when missing is tapped', (tester) async {
        // Arrange
        final cartBloc = mockCartBloc();
        await pump(tester, waiting, cartBloc: cartBloc);

        // Act
        await tester.tap(find.text(l10n.itemAddMissing(3)));
        await tester.pumpAndSettle();

        // Assert
        verifyNever(() => cartBloc.add(any()));
        expect(find.byType(ItemDetailsPage), findsOneWidget);
      });

      testWidgets(
        'should send CartLineAdded with the line and close the page when add is tapped',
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
                ItemLine(
                  itemId: 'i1',
                  name: 'بيتزا مارجريتا',
                  qty: 2,
                  unitPrice: 120,
                  note: 'بدون بصل',
                ),
              ),
            ),
          ).called(1);
          expect(find.byType(ItemDetailsPage), findsNothing);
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
          expect(find.byType(ItemDetailsPage), findsOneWidget);
        },
      );

      group('a guest with the gate open', () {
        /// Pumps [ready] as a guest with [changes], taps add and leaves the
        /// gate open.
        Future<void> openGate(
          WidgetTester tester,
          MockCartBloc cartBloc,
          Stream<ItemDetailsState> changes,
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
            final changes = StreamController<ItemDetailsState>();
            addTearDown(changes.close);
            await openGate(tester, cartBloc, changes.stream);
            changes.add(
              ItemDetailsState(
                status: ViewStatus.success,
                item: const MenuItem(
                  id: 'i1',
                  categoryId: 'cat',
                  name: 'بيتزا مارجريتا',
                  price: 150,
                  isBestSeller: false,
                  isNew: false,
                  soldOut: false,
                ),
                selection: ready.selection,
              ),
            );
            await tester.pump();

            // Act
            await tester.tap(find.byKey(_passGateKey));
            await tester.pumpAndSettle();

            // Assert
            verify(
              () => cartBloc.add(
                CartLineAdded(
                  ItemLine(
                    itemId: 'i1',
                    name: 'بيتزا مارجريتا',
                    qty: 2,
                    unitPrice: 150,
                    note: 'بدون بصل',
                  ),
                ),
              ),
            ).called(1);
            expect(find.text(_menuText), findsOneWidget);
          },
        );

        testWidgets(
          'should add nothing and stay open when the item sells out while the gate is open',
          (tester) async {
            // Arrange
            final cartBloc = mockCartBloc();
            final changes = StreamController<ItemDetailsState>();
            addTearDown(changes.close);
            await openGate(tester, cartBloc, changes.stream);
            changes.add(
              ItemDetailsState(
                status: ViewStatus.success,
                item: const MenuItem(
                  id: 'i1',
                  categoryId: 'cat',
                  name: 'بيتزا مارجريتا',
                  price: 120,
                  isBestSeller: false,
                  isNew: false,
                  soldOut: true,
                ),
                selection: ready.selection,
              ),
            );
            await tester.pump();

            // Act
            await tester.tap(find.byKey(_passGateKey));
            await tester.pumpAndSettle();

            // Assert
            verifyNever(() => cartBloc.add(any()));
            expect(find.byType(ItemDetailsPage), findsOneWidget);
            expect(find.byType(ItemSoldOutBlock), findsOneWidget);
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

      for (final (name, state) in [('ready', ready), ('missing', waiting)]) {
        testWidgets('should not overflow at font 1.3 when the bar is $name', (
          tester,
        ) async {
          // Act
          await pump(tester, state, textScale: 1.3);

          // Assert
          expect(tester.takeException(), isNull);
        });
      }
    });

    group('sold out', () {
      final soldOut = ItemDetailsState(
        status: ViewStatus.success,
        item: _soldOutItem,
        selection: ItemSelection(),
        similar: _similarItems,
      );

      testWidgets('should show the sold out block when the item is sold out', (
        tester,
      ) async {
        // Act
        await pump(tester, soldOut);

        // Assert
        expect(find.byType(ItemSoldOutBlock), findsOneWidget);
        expect(find.text(l10n.itemSoldOutLine), findsOneWidget);
        expect(
          tester.widget<ItemInfoBlock>(find.byType(ItemInfoBlock)).soldOut,
          isTrue,
        );
      });

      testWidgets('should show no bottom bar when the item is sold out', (
        tester,
      ) async {
        // Act
        await pump(tester, soldOut);

        // Assert
        expect(find.byType(ItemBottomBar), findsNothing);
      });

      testWidgets('should show no choices when the item is sold out', (
        tester,
      ) async {
        // Act
        await pump(tester, soldOut);

        // Assert
        expect(find.byType(ItemSizePicker), findsNothing);
        expect(find.byType(ItemAddonsSection), findsNothing);
        expect(find.byType(ItemFlavorsSection), findsNothing);
        expect(find.byType(ItemNotesRow), findsNothing);
      });

      testWidgets('should show a card per similar item of the state', (
        tester,
      ) async {
        // Act
        await pump(tester, soldOut);

        // Assert
        expect(find.byType(SimilarItemCard), findsNWidgets(3));
      });

      testWidgets(
        'should push the item page with its id when a similar card is tapped',
        (tester) async {
          // Arrange
          await pump(tester, soldOut);
          final card = find.byType(SimilarItemCard).at(1);
          await tester.ensureVisible(card);
          await tester.pump();

          // Act
          await tester.tap(card);
          await tester.pumpAndSettle();

          // Assert
          expect(find.text('$_otherItemText i2'), findsOneWidget);
        },
      );

      testWidgets('should not overflow at font 1.3 when the item is sold out', (
        tester,
      ) async {
        // Act
        await pump(tester, soldOut, textScale: 1.3);

        // Assert
        expect(tester.takeException(), isNull);
      });
    });

    group('edit', () {
      // Saved at an old price: the live one is 120.
      final line = ItemLine(
        itemId: 'i2',
        name: 'بيتزا خضار',
        qty: 2,
        unitPrice: 100,
        size: SizeKey.medium,
        note: 'بدون بصل',
      );
      final opened = ItemDetailsState(
        status: ViewStatus.success,
        item: _sizedItem,
        selection: ItemSelection(
          size: SizeKey.medium,
          note: 'بدون بصل',
          qty: 2,
        ),
      );
      final changed = opened.copyWith(
        selection: ItemSelection(size: SizeKey.large, note: 'بدون بصل', qty: 3),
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
              matching: find.text(l10n.money(240)),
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
              ItemLine(
                itemId: 'i2',
                name: 'بيتزا خضار',
                qty: 3,
                unitPrice: 150,
                size: SizeKey.large,
                note: 'بدون بصل',
              ),
            ),
          ]);
          expect(find.byType(ItemDetailsPage), findsNothing);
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
          expect(sent, [CartLineReplaced(line.key, line.withUnitPrice(120))]);
          expect(find.byType(ItemDetailsPage), findsNothing);
          expect(find.text(_menuText), findsOneWidget);
        },
      );

      testWidgets(
        'should send nothing to the cart when back is tapped after a change',
        (tester) async {
          // Arrange
          final cartBloc = mockCartBloc();
          final changes = StreamController<ItemDetailsState>();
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
          expect(find.byType(ItemDetailsPage), findsNothing);
          expect(find.text(_menuText), findsOneWidget);
        },
      );

      for (final (name, state) in [
        (
          'the item is sold out',
          ItemDetailsState(
            status: ViewStatus.success,
            item: _soldOutItem,
            selection: ItemSelection(),
          ),
        ),
        ('the item is removed', removed),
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

      testWidgets(
        'should open the similar item to add when its card is tapped',
        (tester) async {
          // Arrange
          await pump(
            tester,
            ItemDetailsState(
              status: ViewStatus.success,
              item: _soldOutItem,
              selection: ItemSelection(),
              similar: _similarItems,
            ),
            editing: line,
          );
          final card = find.byType(SimilarItemCard).first;
          await tester.ensureVisible(card);
          await tester.pump();

          // Act
          await tester.tap(card);
          await tester.pumpAndSettle();

          // Assert: no line goes with it.
          expect(find.text('$_otherItemText i1'), findsOneWidget);
          expect(find.text(_extraText), findsNothing);
        },
      );

      group('size notice', () {
        const swap = (out: SizeKey.large, picked: SizeKey.medium);
        final swapped = ItemDetailsState(
          status: ViewStatus.success,
          item: _sizedItem,
          selection: ItemSelection(size: SizeKey.medium),
          sizeSwap: swap,
        );

        testWidgets(
          'should show the notice over the sizes when the size was swapped',
          (tester) async {
            // Act
            await pump(tester, swapped, editing: line);

            // Assert
            final notice = find.byType(ItemSizeSwapNotice);
            expect(tester.widget<ItemSizeSwapNotice>(notice).swap, swap);
            expect(
              tester.getBottomLeft(notice).dy,
              lessThan(tester.getTopLeft(find.byType(ItemSizePicker)).dy),
            );
          },
        );

        testWidgets('should hide the notice when a size is chosen', (
          tester,
        ) async {
          // Arrange
          final changes = StreamController<ItemDetailsState>();
          addTearDown(changes.close);
          await pump(tester, swapped, changes: changes.stream, editing: line);

          // Act: the picked size itself, so only the swap goes.
          changes.add(swapped.copyWith(clearSizeSwap: true));
          await tester.pump();
          await tester.pump();

          // Assert
          expect(find.byType(ItemSizeSwapNotice), findsNothing);
        });

        testWidgets(
          'should hide the notice when the selected size is not the picked one',
          (tester) async {
            // Act
            await pump(
              tester,
              swapped.copyWith(selection: ItemSelection(size: SizeKey.small)),
              editing: line,
            );

            // Assert
            expect(find.byType(ItemSizeSwapNotice), findsNothing);
          },
        );

        for (final (name, state) in [
          (
            'the item is sold out',
            ItemDetailsState(
              status: ViewStatus.success,
              item: _soldOutItem,
              selection: ItemSelection(size: SizeKey.medium),
              sizeSwap: swap,
            ),
          ),
          (
            'the item is removed',
            ItemDetailsState(
              status: ViewStatus.empty,
              selection: ItemSelection(size: SizeKey.medium),
              sizeSwap: swap,
            ),
          ),
        ]) {
          testWidgets('should not show the notice when $name', (tester) async {
            // Act
            await pump(tester, state, editing: line);

            // Assert
            expect(find.byType(ItemSizeSwapNotice), findsNothing);
          });
        }

        testWidgets('should not overflow at font 1.3 when the notice shows', (
          tester,
        ) async {
          // Act
          await pump(tester, swapped, editing: line, textScale: 1.3);

          // Assert
          expect(tester.takeException(), isNull);
        });
      });
    });

    group('favorite heart', () {
      const shown = ItemDetailsState(status: ViewStatus.success, item: _item);
      const guest = AuthGuest();
      const signedIn = AuthSignedIn(AppUser(uid: 'u1', hasProfile: true));
      const needsPhone = AuthNeedsPhone(AppUser(uid: 'u1', hasProfile: false));

      Finder stageHeart() => find.bySemanticsLabel(l10n.itemFavoriteAdd);

      testWidgets('should show the heart on the stage when an item shows', (
        tester,
      ) async {
        // Act
        await pump(tester, shown);

        // Assert
        expect(find.byType(ItemFavoriteButton), findsOneWidget);
      });

      testWidgets('should show the heart when the item is sold out', (
        tester,
      ) async {
        // Act
        await pump(
          tester,
          const ItemDetailsState(
            status: ViewStatus.success,
            item: _soldOutItem,
          ),
        );

        // Assert
        expect(find.byType(ItemFavoriteButton), findsOneWidget);
      });

      for (final state in [removed, offline, failed, loading]) {
        testWidgets('should show no heart when status is ${state.status}', (
          tester,
        ) async {
          // Act
          await pump(tester, state);

          // Assert
          expect(find.byType(ItemFavoriteButton), findsNothing);
        });
      }

      testWidgets('should show the remove heart when the item is a favorite', (
        tester,
      ) async {
        // Act
        await pump(tester, shown.copyWith(isFavorite: true));

        // Assert
        expect(find.bySemanticsLabel(l10n.itemFavoriteRemove), findsOneWidget);
        expect(find.bySemanticsLabel(l10n.itemFavoriteAdd), findsNothing);
      });

      testWidgets('should show the heart in the collapsed bar too', (
        tester,
      ) async {
        // Arrange: a short viewport, as in the collapsed bar test above.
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
            matching: find.byType(ItemFavoriteButton),
          ),
          findsOneWidget,
        );
      });

      testWidgets(
        'should send ItemFavoriteToggled when a signed in user taps the heart',
        (tester) async {
          // Arrange
          final bloc = await pump(tester, shown);

          // Act
          await tester.tap(stageHeart());
          await tester.pump();

          // Assert
          verify(() => bloc.add(const ItemFavoriteToggled())).called(1);
        },
      );

      testWidgets(
        'should open the auth gate for favorites when a guest taps the heart',
        (tester) async {
          // Arrange
          await pump(tester, shown, authState: guest);

          // Act
          await tester.tap(stageHeart());
          await tester.pumpAndSettle();

          // Assert
          expect(find.byKey(_closeGateKey), findsOneWidget);
          expect(find.text(AuthReason.favorites.name), findsOneWidget);
        },
      );

      testWidgets('should send no toggle when a guest closes the gate', (
        tester,
      ) async {
        // Arrange
        final bloc = await pump(tester, shown, authState: guest);
        await tester.tap(stageHeart());
        await tester.pumpAndSettle();

        // Act
        await tester.tap(find.byKey(_closeGateKey));
        await tester.pumpAndSettle();

        // Assert
        verifyNever(() => bloc.add(const ItemFavoriteToggled()));
        expect(find.byType(ItemDetailsPage), findsOneWidget);
      });

      for (final (name, authState, uid) in [
        ('signed in', signedIn, 'u1'),
        ('a guest', guest, null),
        ('waiting for the phone step', needsPhone, null),
      ]) {
        testWidgets(
          'should send ItemAccountChanged($uid) on open when the user is $name',
          (tester) async {
            // Act
            final bloc = await pump(tester, shown, authState: authState);

            // Assert
            verify(() => bloc.add(ItemAccountChanged(uid))).called(1);
          },
        );
      }

      testWidgets(
        'should send no ItemAccountChanged on open when the session is unknown',
        (tester) async {
          // Act
          final bloc = await pump(
            tester,
            shown,
            authState: const AuthUnknown(),
          );

          // Assert
          verifyNever(() => bloc.add(any(that: isA<ItemAccountChanged>())));
        },
      );

      testWidgets(
        'should send ItemAccountChanged with the uid when the session becomes known',
        (tester) async {
          // Arrange
          final authChanges = StreamController<AuthState>();
          addTearDown(authChanges.close);
          final bloc = await pump(
            tester,
            shown,
            authState: const AuthUnknown(),
            authChanges: authChanges.stream,
          );

          // Act
          authChanges.add(signedIn);
          await tester.pump();

          // Assert
          verify(() => bloc.add(const ItemAccountChanged('u1'))).called(1);
        },
      );

      testWidgets(
        'should send ItemAccountChanged(null) when the user signs out',
        (tester) async {
          // Arrange
          final authChanges = StreamController<AuthState>();
          addTearDown(authChanges.close);
          final bloc = await pump(
            tester,
            shown,
            authChanges: authChanges.stream,
          );

          // Act
          authChanges.add(guest);
          await tester.pump();

          // Assert
          verify(() => bloc.add(const ItemAccountChanged(null))).called(1);
        },
      );

      testWidgets(
        'should send nothing more when only sessionLost changes for a guest',
        (tester) async {
          // Arrange
          final authChanges = StreamController<AuthState>();
          addTearDown(authChanges.close);
          final bloc = await pump(
            tester,
            shown,
            authState: guest,
            authChanges: authChanges.stream,
          );

          // Act
          authChanges.add(const AuthGuest(sessionLost: true));
          await tester.pump();

          // Assert: only the one sent on open.
          verify(() => bloc.add(const ItemAccountChanged(null))).called(1);
        },
      );

      testWidgets(
        'should show the error snackbar when the favorite failed notice comes',
        (tester) async {
          // Arrange
          final changes = StreamController<ItemDetailsState>();
          addTearDown(changes.close);
          await pump(tester, shown, changes: changes.stream);

          // Act
          changes.add(
            shown.copyWith(notice: const ItemFavoriteFailedNotice(seq: 1)),
          );
          await tester.pump();
          await tester.pump();

          // Assert
          expect(find.text(l10n.itemFavoriteFailed), findsOneWidget);
          expect(
            find.descendant(
              of: find.byType(SnackBar),
              matching: find.byWidgetPredicate(
                (w) => w is HikaIcon && w.icon == HikaIcons.error,
              ),
            ),
            findsOneWidget,
          );
        },
      );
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
