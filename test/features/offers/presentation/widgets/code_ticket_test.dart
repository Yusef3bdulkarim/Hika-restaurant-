import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/dashed_border_painter.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/features/auth/domain/entities/app_user.dart';
import 'package:hika_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_bloc.dart';
import 'package:hika_app/features/offers/domain/entities/offers.dart';
import 'package:hika_app/features/offers/domain/entities/promo_code.dart';
import 'package:hika_app/features/offers/presentation/widgets/code_ticket.dart';
import 'package:hika_app/features/offers/presentation/widgets/offer_ticket.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/mock_cart_bloc.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

const _code = 'HIKA20';
const _use = 'استخدام';
const _inCart = 'سيطبق في السلة';
const _capped = PercentOff(20, maxDiscount: 50);

void main() {
  const colors = HikaColors.light;

  CartState cartWith(String? code) => CartState(
    uid: 'u1',
    cart: Cart(promoCode: code),
  );

  Future<void> pump(
    WidgetTester tester, {
    String code = _code,
    PromoValue value = _capped,
    int? minOrder = 200,
    CartBloc? cartBloc,
    double width = 343,
    double textScale = 1,
  }) {
    final authBloc = _MockAuthBloc();
    whenListen(
      authBloc,
      const Stream<AuthState>.empty(),
      initialState: const AuthSignedIn(AppUser(uid: 'u1', hasProfile: true)),
    );
    // The account gate reads the router.
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
            child: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: width,
                child: CodeTicket(
                  offer: CodeOffer(
                    code: PromoCode(
                      code: code,
                      value: value,
                      minOrder: minOrder,
                      endsAt: DateTime(2026, 11, 5, 23),
                    ),
                    lastDay: DateTime.utc(2026, 11, 5),
                    daysLeft: 1,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    return tester.pumpWidget(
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
          routerConfig: router,
        ),
      ),
    );
  }

  List<String> texts(WidgetTester tester) => [
    for (final text in tester.widgetList<Text>(find.byType(Text))) text.data!,
  ];

  OfferTicket ticket(WidgetTester tester) =>
      tester.widget<OfferTicket>(find.byType(OfferTicket));

  Finder codeBox() => find.byWidgetPredicate(
    (w) => w is CustomPaint && w.foregroundPainter is DashedBorderPainter,
  );

  group('CodeTicket lines', () {
    testWidgets('should show the cap, the min order and the end date of a '
        'percent code', (tester) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      expect(texts(tester), [
        'على كل الطلب',
        'خصم حتى 50\u00A0ج.م',
        'للطلبات من 200\u00A0ج.م',
        'ينتهي غدا',
        _code,
        _use,
        '20%',
        'خصم',
      ]);
    });

    testWidgets('should show the amount on the stub and in the body of a fixed '
        'amount code', (tester) async {
      // Arrange + Act
      await pump(tester, value: const AmountOff(1500));

      // Assert
      expect(texts(tester), contains('خصم 1,500\u00A0ج.م'));
      expect((ticket(tester).value, ticket(tester).unit), ('1,500', 'ج.م'));
    });

    testWidgets('should have no cap line when a percent code has no cap', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, value: const PercentOff(20));

      // Assert
      expect(find.textContaining('خصم حتى'), findsNothing);
      expect(ticket(tester).value, '20%');
    });

    testWidgets('should have no min order line when there is none', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, minOrder: null);

      // Assert
      expect(find.textContaining('للطلبات من'), findsNothing);
    });
  });

  group('CodeTicket code box', () {
    testWidgets('should show the code left to right in a 36 dashed box', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      expect(
        tester.widget<Text>(find.text(_code)).textDirection,
        TextDirection.ltr,
      );
      expect(tester.getSize(codeBox()).height, 36);
      final painter =
          tester.widget<CustomPaint>(codeBox()).foregroundPainter!
              as DashedBorderPainter;
      expect(
        (painter.color, painter.radius, painter.strokeWidth),
        (colors.borderStrong, 10, 1.5),
      );
    });

    testWidgets('should be on one line with the button at the stub side', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, code: 'HI');

      // Assert: RTL, so the box starts at the right and the button ends 14
      // before the 88 stub.
      expect(tester.getRect(codeBox()).right, 343 - 16);
      final button = tester.getRect(find.bySemanticsLabel('استخدام الكود HI'));
      expect(button.left, 88 + 14);
      expect(button.center.dy, tester.getRect(codeBox()).center.dy);
    });

    for (final inCart in [true, false]) {
      testWidgets(
        'should keep a long code inside a narrow ticket at 130 % font '
        'when in cart is $inCart',
        (tester) async {
          // Arrange
          const code = 'RAMADANKAREEM2026HIKA';

          // Act
          await pump(
            tester,
            code: code,
            cartBloc: mockCartBloc(initial: cartWith(inCart ? code : null)),
            width: 288,
            textScale: 1.3,
          );

          // Assert
          expect(tester.takeException(), isNull);
          final box = tester.getRect(codeBox());
          final text = tester.getRect(find.text(code));
          expect(box.left, greaterThanOrEqualTo(88 + 14));
          expect(text.left, greaterThanOrEqualTo(box.left + 10));
          expect(text.right, lessThanOrEqualTo(box.right - 10));
        },
      );
    }
  });

  group('CodeTicket use', () {
    testWidgets('should set the code on the cart when «استخدام» is tapped', (
      tester,
    ) async {
      // Arrange
      final cartBloc = mockCartBloc(initial: cartWith(null));
      await pump(tester, cartBloc: cartBloc);

      // Act
      await tester.tap(find.text(_use));
      await tester.pump();

      // Assert
      verify(() => cartBloc.add(const CartPromoCodeSet(_code))).called(1);
    });

    testWidgets('should show a green status and border with no button when the '
        'cart has this code', (tester) async {
      // Arrange + Act
      await pump(tester, cartBloc: mockCartBloc(initial: cartWith(_code)));

      // Assert
      expect(find.text(_use), findsNothing);
      expect(
        tester.widget<Text>(find.text(_inCart)).style!.color,
        colors.positiveDeep,
      );
      final check = tester.widget<HikaIcon>(
        find.byWidgetPredicate(
          (w) => w is HikaIcon && w.icon == HikaIcons.check,
        ),
      );
      expect(check.color, colors.positiveDeep);
      expect(ticket(tester).highlighted, isTrue);
    });

    for (final other in ['FETEER15', 'hika20']) {
      testWidgets('should keep the button when the cart code is $other', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, cartBloc: mockCartBloc(initial: cartWith(other)));

        // Assert
        expect(find.text(_use), findsOneWidget);
        expect(find.text(_inCart), findsNothing);
        expect(ticket(tester).highlighted, isFalse);
      });
    }

    testWidgets('should go back to the button when another code replaces it', (
      tester,
    ) async {
      // Arrange
      final changes = StreamController<CartState>();
      addTearDown(changes.close);
      await pump(
        tester,
        cartBloc: mockCartBloc(
          initial: cartWith(_code),
          changes: changes.stream,
        ),
      );

      // Act
      changes.add(cartWith('FETEER15'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(_use), findsOneWidget);
      expect(find.text(_inCart), findsNothing);
    });
  });

  group('CodeTicket semantics', () {
    for (final (value, discount, line) in [
      (_capped, 'خصم 20%', 'خصم حتى 50\u00A0ج.م'),
      (const AmountOff(15), 'خصم 15\u00A0ج.م', 'خصم 15\u00A0ج.م'),
    ]) {
      testWidgets(
        'should read the ticket as one text that starts with the code '
        'and «$discount»',
        (tester) async {
          // Arrange
          final semantics = tester.ensureSemantics();

          // Act
          await pump(tester, value: value);

          // Assert: the code is said once, the dashed box is skipped.
          expect(
            find.bySemanticsLabel(
              'كود $_code $discount\n'
              'على كل الطلب\n'
              '$line\n'
              'للطلبات من 200\u00A0ج.م\n'
              'ينتهي غدا',
            ),
            findsOneWidget,
          );
          semantics.dispose();
        },
      );
    }

    testWidgets('should name the code on the button', (tester) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(tester);

      // Assert
      expect(
        tester.getSemantics(find.bySemanticsLabel('استخدام الكود $_code')),
        isSemantics(isButton: true, hasTapAction: true),
      );
      semantics.dispose();
    });

    testWidgets('should read the status out when it appears', (tester) async {
      // Arrange
      final semantics = tester.ensureSemantics();
      final changes = StreamController<CartState>();
      addTearDown(changes.close);
      await pump(tester, cartBloc: mockCartBloc(changes: changes.stream));

      // Act
      changes.add(cartWith(_code));
      await tester.pumpAndSettle();

      // Assert
      expect(
        tester.getSemantics(find.text(_inCart)),
        isSemantics(label: _inCart, isLiveRegion: true),
      );
      semantics.dispose();
    });
  });
}
