import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/utils/formatters.dart';
import 'package:hika_app/core/widgets/hika_illustration.dart';
import 'package:hika_app/features/auth/domain/entities/app_user.dart';
import 'package:hika_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_bloc.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_empty_view.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/presentation/widgets/best_sellers_row.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/mock_cart_bloc.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

const _title = 'السلة فارغة';
const _message = 'اختر من القائمة وابدأ طلبك';
const _browse = 'تصفح القائمة';
const _bestSellers = 'الأكثر طلبا';
const _offers = 'تصفح العروض وأكواد الخصم';

const _simple = MenuItem(
  id: 'b1',
  categoryId: 'cat',
  name: 'بطاطس',
  price: 30,
  isBestSeller: true,
  isNew: false,
  soldOut: false,
);

const _sized = MenuItem(
  id: 'b2',
  categoryId: 'cat',
  name: 'بيتزا',
  sizes: [
    ItemSize(key: SizeKey.small, price: 100, soldOut: false),
    ItemSize(key: SizeKey.large, price: 140, soldOut: false),
  ],
  isBestSeller: true,
  isNew: false,
  soldOut: false,
);

final _simpleLine = ItemLine(
  itemId: 'b1',
  name: 'بطاطس',
  qty: 1,
  unitPrice: 30,
);

void main() {
  final l10n = lookupAppLocalizations(const Locale('ar'));
  final now = DateTime(2026, 12, 19, 13);

  setUpAll(() => registerFallbackValue(CartLineAdded(_simpleLine)));

  late MockCartBloc cartBloc;
  late List<MenuItem> opened;
  late int browsed;
  late int offersOpened;

  setUp(() {
    cartBloc = mockCartBloc();
    opened = [];
    browsed = 0;
    offersOpened = 0;
  });

  Future<void> pump(
    WidgetTester tester, {
    List<MenuItem> bestSellers = const [_simple, _sized],
    bool hasOffers = true,
    double textScale = 1,
  }) async {
    tester.view
      ..physicalSize = const Size(360, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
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
            body: CartEmptyView(
              bestSellers: bestSellers,
              hasOffers: hasOffers,
              now: now,
              onBrowseMenu: () => browsed++,
              onOpenItem: opened.add,
              onOpenOffers: () => offersOpened++,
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
          BlocProvider<CartBloc>.value(value: cartBloc),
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

  group('CartEmptyView', () {
    group('top', () {
      testWidgets('should show the empty pizza box when shown', (tester) async {
        // Arrange + Act
        await pump(tester);

        // Assert
        final art = tester.widget<HikaIllustration>(
          find.byType(HikaIllustration),
        );
        expect(art.illustration, HikaIllustrations.emptyPizzaBox);
        expect(
          tester.getSize(find.byType(HikaIllustration)),
          const Size(120, 96),
        );
      });

      testWidgets('should show the title and the line when shown', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester);

        // Assert
        expect(find.text(_title), findsOneWidget);
        expect(find.text(_message), findsOneWidget);
      });

      testWidgets('should ask for the menu when the button is tapped', (
        tester,
      ) async {
        // Arrange
        await pump(tester);

        // Act
        await tester.tap(find.text(_browse));

        // Assert
        expect(browsed, 1);
      });
    });

    group('best sellers', () {
      testWidgets('should show the row under its title when there are items', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester);

        // Assert
        final row = tester.widget<BestSellersRow>(find.byType(BestSellersRow));
        expect(row.items, [_simple, _sized]);
        expect(find.text(_bestSellers), findsOneWidget);
      });

      testWidgets('should leave out the row and its title when there are no '
          'items', (tester) async {
        // Arrange + Act
        await pump(tester, bestSellers: const []);

        // Assert
        expect(find.byType(BestSellersRow), findsNothing);
        expect(find.text(_bestSellers), findsNothing);
      });

      testWidgets('should open the item when its card is tapped', (
        tester,
      ) async {
        // Arrange
        await pump(tester);

        // Act
        await tester.tap(find.text(l10n.money(30)));

        // Assert
        expect(opened, [_simple]);
      });

      testWidgets('should open the item when the plus of a sized item is '
          'tapped', (tester) async {
        // Arrange
        await pump(tester);

        // Act
        await tester.tap(
          find.bySemanticsLabel(l10n.menuChooseSize(_sized.name)),
        );

        // Assert
        expect(opened, [_sized]);
      });

      testWidgets('should add the item when the plus of a simple item is '
          'tapped', (tester) async {
        // Arrange
        await pump(tester);

        // Act
        await tester.tap(find.bySemanticsLabel(l10n.menuAddItem(_simple.name)));
        await tester.pump();

        // Assert
        verify(() => cartBloc.add(CartLineAdded(_simpleLine))).called(1);
        expect(opened, isEmpty);
      });
    });

    group('offers line', () {
      testWidgets('should ask for the offers when it is tapped', (
        tester,
      ) async {
        // Arrange
        await pump(tester);

        // Act
        await tester.tap(find.text(_offers));

        // Assert
        expect(offersOpened, 1);
      });

      testWidgets('should be left out when no offer runs', (tester) async {
        // Arrange + Act
        await pump(tester, hasOffers: false);

        // Assert
        expect(find.text(_offers), findsNothing);
      });

      testWidgets('should show without best sellers when an offer runs', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, bestSellers: const []);

        // Assert
        expect(find.text(_offers), findsOneWidget);
      });
    });

    testWidgets('should scroll to the offers line when the font is 200 % on '
        '360 × 640', (tester) async {
      // Arrange
      await pump(tester, textScale: 2);
      expect(tester.getRect(find.text(_offers)).bottom, greaterThan(640));

      // Act
      await tester.ensureVisible(find.text(_offers));
      await tester.pump();

      // Assert: an overflow would fail the test by itself.
      expect(tester.getRect(find.text(_offers)).bottom, lessThanOrEqualTo(640));
    });
  });
}
