import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_bloc.dart';
import 'package:hika_app/features/checkout/domain/entities/sent_order.dart';
import 'package:hika_app/features/checkout/presentation/bloc/order_send_bloc.dart';
import 'package:hika_app/features/checkout/presentation/sent_order_listener.dart';
import 'package:hika_app/features/connectivity/presentation/bloc/connectivity_bloc.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/mock_cart_bloc.dart';
import '../../../helpers/mock_order_send_bloc.dart';

class _MockConnectivityBloc
    extends MockBloc<ConnectivityEvent, ConnectivityState>
    implements ConnectivityBloc {}

final _sauce = ItemLine(
  itemId: 'ranch',
  name: 'صوص رانش',
  qty: 2,
  unitPrice: 30,
);

final _cart = Cart(lines: [_sauce]);

final _otherCart = Cart(lines: [_sauce.withQty(3)]);

OrderSendArrived _arrived({bool isWatched = false}) => OrderSendArrived(
  sent: SentOrder(id: 'o1', cart: _cart),
  number: 1024,
  isWatched: isWatched,
);

void main() {
  group('SentOrderListener', () {
    late StreamController<CartState> cartChanges;
    late StreamController<OrderSendState> sendChanges;
    late StreamController<ConnectivityState> connectionChanges;
    late MockCartBloc cartBloc;
    late MockOrderSendBloc sendBloc;
    late _MockConnectivityBloc connectivityBloc;

    setUpAll(() {
      registerFallbackValue(const CartOrdered(''));
      registerFallbackValue(const OrderSendIdle());
      registerFallbackValue(const OrderSendLeft());
    });

    setUp(() {
      cartChanges = StreamController<CartState>();
      sendChanges = StreamController<OrderSendState>();
      connectionChanges = StreamController<ConnectivityState>();
      addTearDown(() {
        unawaited(cartChanges.close());
        unawaited(sendChanges.close());
        unawaited(connectionChanges.close());
      });
      connectivityBloc = _MockConnectivityBloc();
      whenListen(
        connectivityBloc,
        connectionChanges.stream,
        initialState: const ConnectivityInitial(),
      );
      sendBloc = mockOrderSendBloc(changes: sendChanges.stream);
    });

    /// Pumps the listener over a cart that starts as [cart].
    Future<void> pump(
      WidgetTester tester, {
      CartState cart = const CartState(),
    }) async {
      cartBloc = mockCartBloc(initial: cart, changes: cartChanges.stream);
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<CartBloc>.value(value: cartBloc),
            BlocProvider<OrderSendBloc>.value(value: sendBloc),
            BlocProvider<ConnectivityBloc>.value(value: connectivityBloc),
          ],
          child: const SentOrderListener(child: SizedBox()),
        ),
      );
    }

    /// The bloc emits [state], with the cart as it is now.
    Future<void> emitSend(WidgetTester tester, OrderSendState state) async {
      sendChanges.add(state);
      await tester.pump();
    }

    group('account', () {
      testWidgets('should send the account when its cart is loaded', (
        tester,
      ) async {
        // Arrange
        await pump(tester);

        // Act
        cartChanges.add(CartState(uid: 'u1', cart: _cart));
        await tester.pump();

        // Assert
        verify(() => sendBloc.add(const OrderSendAccountChanged('u1')))
            .called(1);
      });

      testWidgets('should send no account when the cart has none any more', (
        tester,
      ) async {
        // Arrange
        await pump(
          tester,
          cart: CartState(uid: 'u1', cart: _cart),
        );

        // Act
        cartChanges.add(const CartState());
        await tester.pump();

        // Assert
        verify(() => sendBloc.add(const OrderSendAccountChanged(null)))
            .called(1);
      });

      testWidgets('should send nothing when the cart of the account could not '
          'be read', (tester) async {
        // Arrange
        await pump(tester);

        // Act
        cartChanges.add(const CartState(uid: 'u1', loadFailed: true));
        await tester.pump();

        // Assert
        verifyNever(() => sendBloc.add(any()));
      });

      testWidgets('should send the account when its cart is read after it '
          'could not be', (tester) async {
        // Arrange
        await pump(tester, cart: const CartState(uid: 'u1', loadFailed: true));

        // Act
        cartChanges.add(CartState(uid: 'u1', cart: _cart));
        await tester.pump();

        // Assert
        verify(() => sendBloc.add(const OrderSendAccountChanged('u1')))
            .called(1);
      });

      testWidgets('should send nothing when only the cart of the account '
          'changes', (tester) async {
        // Arrange
        await pump(
          tester,
          cart: CartState(uid: 'u1', cart: _cart),
        );

        // Act
        cartChanges.add(CartState(uid: 'u1', cart: _otherCart));
        await tester.pump();

        // Assert
        verifyNever(() => sendBloc.add(any()));
      });
    });

    group('arrived', () {
      testWidgets('should empty the cart for the order when its food is still '
          'in it', (tester) async {
        // Arrange
        await pump(
          tester,
          cart: CartState(uid: 'u1', cart: _cart),
        );

        // Act
        await emitSend(tester, _arrived());

        // Assert
        verify(() => cartBloc.add(const CartOrdered('o1'))).called(1);
        verifyNever(() => sendBloc.add(any()));
      });

      testWidgets('should settle the order once the cart says it is emptied '
          'for it', (tester) async {
        // Arrange
        await pump(
          tester,
          cart: CartState(uid: 'u1', cart: _cart),
        );
        await emitSend(tester, _arrived());

        // Act
        cartChanges.add(
          const CartState(uid: 'u1', notice: CartOrderedNotice(1, 'o1')),
        );
        await tester.pump();

        // Assert
        verify(() => sendBloc.add(const OrderSendSettled('o1'))).called(1);
      });

      testWidgets('should not settle the order when the cart could not be '
          'saved as empty', (tester) async {
        // Arrange
        await pump(
          tester,
          cart: CartState(uid: 'u1', cart: _cart),
        );
        await emitSend(tester, _arrived());

        // Act
        cartChanges.add(const CartState(uid: 'u1'));
        await tester.pump();

        // Assert
        verifyNever(() => sendBloc.add(any()));
      });

      testWidgets('should settle the order at once and keep the cart when it '
          'is another one', (tester) async {
        // Arrange
        await pump(
          tester,
          cart: CartState(uid: 'u1', cart: _otherCart),
        );

        // Act
        await emitSend(tester, _arrived(isWatched: true));

        // Assert
        verify(() => sendBloc.add(const OrderSendSettled('o1'))).called(1);
        verifyNever(() => cartBloc.add(any()));
      });

      testWidgets('should empty nothing and settle nothing when the cart '
          'could not be read', (tester) async {
        // Arrange
        await pump(tester, cart: const CartState(uid: 'u1', loadFailed: true));

        // Act
        await emitSend(tester, _arrived());

        // Assert
        verifyNever(() => cartBloc.add(any()));
        verifyNever(() => sendBloc.add(any()));
      });

      testWidgets('should do nothing when the order did not arrive', (
        tester,
      ) async {
        // Arrange
        await pump(
          tester,
          cart: CartState(uid: 'u1', cart: _cart),
        );

        // Act
        await emitSend(tester, const OrderSendMissing(isWatched: false));

        // Assert
        verifyNever(() => cartBloc.add(any()));
        verifyNever(() => sendBloc.add(any()));
      });
    });

    group('connection', () {
      testWidgets('should say offline when the connection goes', (
        tester,
      ) async {
        // Arrange
        await pump(tester);

        // Act
        connectionChanges.add(const ConnectivityOffline());
        await tester.pump();

        // Assert
        verify(() => sendBloc.add(const OrderSendOnlineChanged(false)))
            .called(1);
      });

      testWidgets('should say online when the connection comes back', (
        tester,
      ) async {
        // Arrange
        await pump(tester);
        connectionChanges.add(const ConnectivityOffline());
        await tester.pump();

        // Act
        connectionChanges.add(const ConnectivityOnline());
        await tester.pump();

        // Assert
        verify(() => sendBloc.add(const OrderSendOnlineChanged(true)))
            .called(1);
      });

      testWidgets('should say nothing when the first known connection is '
          'online', (tester) async {
        // Arrange
        await pump(tester);

        // Act
        connectionChanges.add(const ConnectivityOnline());
        await tester.pump();

        // Assert
        verifyNever(() => sendBloc.add(any()));
      });
    });
  });
}
