import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/utils/formatters.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/hika_network_image.dart';
import 'package:hika_app/core/widgets/qty_stepper.dart';
import 'package:hika_app/features/auth/domain/entities/app_user.dart';
import 'package:hika_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_bloc.dart';
import 'package:hika_app/features/cart/presentation/fly_to_cart.dart';
import 'package:hika_app/features/cart/presentation/widgets/cross_sell_card.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/fake_cache_manager.dart';
import '../../../../helpers/mock_cart_bloc.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

const _name = 'باكيت بطاطس';
const _longName = 'باكيت بطاطس كبير بالجبنة الشيدر والصوص الحار';
const _url = 'https://example.com/photo.png';

MenuItem _item({
  String name = _name,
  String? imageUrl,
  ItemDiscount? discount,
}) => MenuItem(
  id: 'fries',
  categoryId: 'sides',
  name: name,
  price: 30,
  imageUrl: imageUrl,
  discount: discount,
  isBestSeller: false,
  isNew: false,
  soldOut: false,
  showInCart: true,
);

final _line = ItemLine(itemId: 'fries', name: _name, qty: 1, unitPrice: 30);

CartState _cartWith(List<CartLine> lines) => CartState(
  uid: 'u1',
  cart: Cart(lines: lines),
);

void main() {
  const colors = HikaColors.light;
  final l10n = lookupAppLocalizations(const Locale('ar'));
  final now = DateTime(2026, 12, 19, 13);
  final label = '$_name\n${l10n.money(30)}';

  setUpAll(() => registerFallbackValue(CartLineAdded(_line)));

  // Loaded photos stay in the image cache; each test starts empty.
  tearDown(() {
    PaintingBinding.instance.imageCache
      ..clear()
      ..clearLiveImages();
  });

  late int opened;

  setUp(() => opened = 0);

  /// Pumps the card for a signed in customer, with a cart tab to fly to.
  Future<void> pump(
    WidgetTester tester, {
    MenuItem? item,
    MockCartBloc? cartBloc,
    FakeCacheManager? cacheManager,
    double textScale = 1,
  }) async {
    final authBloc = _MockAuthBloc();
    whenListen(
      authBloc,
      const Stream<AuthState>.empty(),
      initialState: const AuthSignedIn(AppUser(uid: 'u1', hasProfile: true)),
    );
    // The account gate of the quick add needs a router.
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(
            body: Align(
              alignment: Alignment.topCenter,
              child: CrossSellCard(
                item: item ?? _item(),
                now: now,
                onTap: () => opened++,
                cacheManager: cacheManager,
              ),
            ),
            bottomNavigationBar: SizedBox(key: cartTabKey, height: 64),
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
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          routerConfig: router,
        ),
      ),
    );
  }

  Finder photo() => find.byType(HikaNetworkImage);

  /// With no photo the photo shows the name too, and it comes first in the
  /// tree, so the title is the last match.
  Finder title([String name = _name]) => find.text(name).last;

  Finder plus() => find.bySemanticsLabel(l10n.menuAddItem(_name));

  group('CrossSellCard', () {
    group('price', () {
      testWidgets('should show the fixed price when not discounted', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester);

        // Assert
        final price = tester.widget<Text>(find.text(l10n.money(30)));
        expect(price.style!.color, colors.textPrimary);
      });

      testWidgets('should show the new price alone when a discount runs', (
        tester,
      ) async {
        // Arrange
        final discount = ItemDiscount(
          percent: 20,
          endsAt: now.add(const Duration(hours: 1)),
        );

        // Act
        await pump(tester, item: _item(discount: discount));

        // Assert
        final price = tester.widget<Text>(find.text(l10n.money(24)));
        expect(price.style!.color, colors.textPrimary);
        expect(find.text(l10n.money(30)), findsNothing);
      });
    });

    group('photo', () {
      testWidgets('should be 120 by 88 in a 120 wide card', (tester) async {
        // Arrange + Act
        await pump(tester);

        // Assert
        expect(tester.getSize(photo()), const Size(120, 88));
        expect(tester.getSize(find.byType(CrossSellCard)).width, 120);
      });

      testWidgets('should cover its box when the item has a photo', (
        tester,
      ) async {
        // Arrange
        final cache = await loadedPhotoCache(tester, _url);

        // Act
        await pump(
          tester,
          item: _item(imageUrl: _url),
          cacheManager: cache,
        );

        // Assert
        final image = find.descendant(
          of: photo(),
          matching: find.byWidgetPredicate(
            (w) => w is Image && w.semanticLabel == _name,
          ),
        );
        expect(tester.widget<Image>(image).fit, BoxFit.cover);
      });

      testWidgets('should show the placeholder when the item has no photo', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester);

        // Assert
        final icon = tester.widget<HikaIcon>(
          find.descendant(of: photo(), matching: find.byType(HikaIcon)),
        );
        expect(icon.icon, HikaIcons.oven);
      });
    });

    group('button', () {
      testWidgets('should sit on the bottom end corner of the photo', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester);

        // Assert: RTL, so the end side is the left.
        expect(tester.getBottomLeft(plus()), tester.getBottomLeft(photo()));
      });

      testWidgets('should send one CartLineAdded with the plain line when plus '
          'is tapped', (tester) async {
        // Arrange
        final cartBloc = mockCartBloc();
        await pump(tester, cartBloc: cartBloc);

        // Act
        await tester.tap(plus());
        await tester.pump();

        // Assert
        verify(() => cartBloc.add(CartLineAdded(_line))).called(1);
        verifyNever(() => cartBloc.add(any(that: isNot(CartLineAdded(_line)))));
      });

      testWidgets('should not fly the item when plus is tapped', (
        tester,
      ) async {
        // Arrange
        await pump(tester);

        // Act
        await tester.tap(plus());
        await tester.pump();

        // Assert: the only oven is the placeholder of the card.
        expect(
          find.byWidgetPredicate(
            (w) => w is HikaIcon && w.icon == HikaIcons.oven,
          ),
          findsOneWidget,
        );
      });

      testWidgets('should turn into the stepper when the line is added', (
        tester,
      ) async {
        // Arrange
        final changes = StreamController<CartState>();
        addTearDown(changes.close);
        await pump(tester, cartBloc: mockCartBloc(changes: changes.stream));

        // Act
        changes.add(_cartWith([_line]));
        await tester.pumpAndSettle();

        // Assert
        expect(find.byType(QtyStepper), findsOneWidget);
        expect(plus(), findsNothing);
      });

      testWidgets('should turn back into plus when the line is removed', (
        tester,
      ) async {
        // Arrange
        final changes = StreamController<CartState>();
        addTearDown(changes.close);
        await pump(
          tester,
          cartBloc: mockCartBloc(
            initial: _cartWith([_line]),
            changes: changes.stream,
          ),
        );

        // Act
        changes.add(_cartWith([]));
        await tester.pumpAndSettle();

        // Assert
        expect(plus(), findsOneWidget);
        expect(find.byType(QtyStepper), findsNothing);
      });

      for (final (button, qty, next) in [
        (l10n.qtyIncrease, 2, 3),
        (l10n.qtyDecrease, 2, 1),
        (l10n.qtyRemove, 1, 0),
      ]) {
        testWidgets('should send quantity $next when «$button» is tapped at '
            '$qty', (tester) async {
          // Arrange
          final cartBloc = mockCartBloc(
            initial: _cartWith([_line.withQty(qty)]),
          );
          await pump(tester, cartBloc: cartBloc);

          // Act
          await tester.tap(find.bySemanticsLabel(button));

          // Assert
          verify(() => cartBloc.add(CartLineQtyChanged(_line.key, next)))
              .called(1);
        });
      }

      testWidgets('should send nothing when the stepper plus is tapped at the '
          'maximum', (tester) async {
        // Arrange
        final cartBloc = mockCartBloc(
          initial: _cartWith([_line.withQty(maxLineQty)]),
        );
        await pump(tester, cartBloc: cartBloc);

        // Act
        await tester.tap(find.bySemanticsLabel(l10n.qtyIncrease));

        // Assert
        verifyNever(() => cartBloc.add(any()));
      });
    });

    group('tap', () {
      testWidgets('should call onTap once when the photo is tapped', (
        tester,
      ) async {
        // Arrange
        await pump(tester);

        // Act: the top start corner, away from the button.
        await tester.tapAt(tester.getTopRight(photo()) + const Offset(-10, 10));

        // Assert
        expect(opened, 1);
      });

      testWidgets('should call onTap once when the name is tapped', (
        tester,
      ) async {
        // Arrange
        await pump(tester);

        // Act
        await tester.tap(title());

        // Assert
        expect(opened, 1);
      });

      testWidgets('should not call onTap when plus is tapped', (tester) async {
        // Arrange
        await pump(tester);

        // Act
        await tester.tap(plus());
        await tester.pump();

        // Assert
        expect(opened, 0);
      });

      testWidgets('should not call onTap when the count is tapped', (
        tester,
      ) async {
        // Arrange
        await pump(
          tester,
          cartBloc: mockCartBloc(initial: _cartWith([_line.withQty(3)])),
        );

        // Act
        await tester.tap(find.text('3'));

        // Assert
        expect(opened, 0);
      });

      testWidgets('should not call onTap when the stepper plus is tapped at '
          'the maximum', (tester) async {
        // Arrange
        await pump(
          tester,
          cartBloc: mockCartBloc(
            initial: _cartWith([_line.withQty(maxLineQty)]),
          ),
        );

        // Act
        await tester.tap(find.bySemanticsLabel(l10n.qtyIncrease));

        // Assert
        expect(opened, 0);
      });
    });

    group('semantics', () {
      testWidgets('should read as one button with the name and the price', (
        tester,
      ) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(tester);

        // Assert
        expect(
          tester.getSemantics(find.bySemanticsLabel(label)),
          isSemantics(label: label, isButton: true, hasTapAction: true),
        );
        semantics.dispose();
      });

      testWidgets('should keep plus as its own node', (tester) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(tester);

        // Assert
        expect(
          tester.getSemantics(plus()),
          isSemantics(
            label: l10n.menuAddItem(_name),
            isButton: true,
            hasTapAction: true,
          ),
        );
        semantics.dispose();
      });
    });

    group('size', () {
      // The test font is wider than Readex: two digits at 130 % do not fit it.
      for (final (qty, scale) in [(maxLineQty, 1.0), (9, 1.3)]) {
        testWidgets('should keep the stepper inside the photo when the '
            'quantity is $qty at font scale $scale', (tester) async {
          // Arrange + Act
          await pump(
            tester,
            cartBloc: mockCartBloc(initial: _cartWith([_line.withQty(qty)])),
            textScale: scale,
          );

          // Assert
          final box = tester.getRect(photo());
          final stepper = tester.getRect(find.byType(QtyStepper));
          expect(box.expandToInclude(stepper), box);
        });
      }

      testWidgets('should cut a long name after two lines', (tester) async {
        // Arrange + Act
        await pump(tester, item: _item(name: _longName));

        // Assert
        final name = tester.widget<Text>(title(_longName));
        expect((name.maxLines, name.overflow), (2, TextOverflow.ellipsis));
      });
    });
  });
}
