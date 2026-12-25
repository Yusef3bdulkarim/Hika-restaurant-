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
import 'package:hika_app/features/connectivity/presentation/bloc/connectivity_bloc.dart';
import 'package:hika_app/features/orders/domain/entities/order.dart';
import 'package:hika_app/features/orders/domain/entities/order_payment.dart';
import 'package:hika_app/features/orders/presentation/bloc/waiting_transfer_bloc.dart';
import 'package:hika_app/features/orders/presentation/waiting_transfer_listener.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/mock_cart_bloc.dart';
import '../../../helpers/mock_order_send_bloc.dart';
import '../../../helpers/mock_waiting_transfer_bloc.dart';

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

OrderSendArrived _arrived({bool? isTransfer}) => OrderSendArrived(
  sent: SentOrder(id: 'o1', cart: _cart),
  number: null,
  isWatched: false,
  isTransfer: isTransfer,
);

/// The order `o1`, cancelled by its hold.
final _cancelled = Order(
  id: 'o1',
  number: 1024,
  status: OrderStatus.cancelled,
  createdAt: DateTime(2026, 12, 24, 21),
  place: const PickedUp(),
  time: null,
  lines: [_sauce],
  promoCode: 'HIKA10',
  total: 60,
  deliveryFee: null,
  points: null,
  payment: const CashPayment(),
  cancelledBy: CancelledBy.hold,
);

/// `o1` of [uid] waits for its transfer.
WaitingTransferState _waiting({String uid = 'u1'}) =>
    WaitingTransferState(uid: uid, orderId: 'o1', load: TransferLoad.ready);

/// The hold of `o1` of [uid] ended, its items as [items] says.
WaitingTransferState _ended(HoldOverItems items, {String uid = 'u1'}) =>
    WaitingTransferState(
      uid: uid,
      orderId: 'o1',
      order: _cancelled,
      load: TransferLoad.ready,
      end: TransferHoldOver(_cancelled, items),
    );

const _returnedLines = CartOrderReturned(
  orderId: 'o1',
  lines: [],
  promoCode: 'HIKA10',
  onlyIfEmpty: true,
);

void main() {
  group('WaitingTransferListener', () {
    late StreamController<CartState> cartChanges;
    late StreamController<OrderSendState> sendChanges;
    late StreamController<WaitingTransferState> transferChanges;
    late StreamController<ConnectivityState> connectionChanges;
    late MockCartBloc cartBloc;
    late MockWaitingTransferBloc transferBloc;
    late _MockConnectivityBloc connectivityBloc;

    setUpAll(() {
      registerFallbackValue(const TransferAccountChanged(null));
      registerFallbackValue(_returnedLines);
    });

    setUp(() {
      cartChanges = StreamController<CartState>();
      sendChanges = StreamController<OrderSendState>();
      transferChanges = StreamController<WaitingTransferState>();
      connectionChanges = StreamController<ConnectivityState>();
      addTearDown(() {
        unawaited(cartChanges.close());
        unawaited(sendChanges.close());
        unawaited(transferChanges.close());
        unawaited(connectionChanges.close());
      });
      connectivityBloc = _MockConnectivityBloc();
      whenListen(
        connectivityBloc,
        connectionChanges.stream,
        initialState: const ConnectivityInitial(),
      );
    });

    /// Pumps the listener over a cart that starts as [cart] and a waiting
    /// transfer that starts as [transfer].
    Future<void> pump(
      WidgetTester tester, {
      CartState cart = const CartState(),
      WaitingTransferState transfer = const WaitingTransferState(),
    }) async {
      cartBloc = mockCartBloc(initial: cart, changes: cartChanges.stream);
      transferBloc = mockWaitingTransferBloc(
        initial: transfer,
        changes: transferChanges.stream,
      );
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<CartBloc>.value(value: cartBloc),
            BlocProvider<OrderSendBloc>.value(
              value: mockOrderSendBloc(changes: sendChanges.stream),
            ),
            BlocProvider<WaitingTransferBloc>.value(value: transferBloc),
            BlocProvider<ConnectivityBloc>.value(value: connectivityBloc),
          ],
          child: const WaitingTransferListener(child: SizedBox()),
        ),
      );
    }

    Future<void> emit<T>(
      WidgetTester tester,
      StreamController<T> changes,
      T state,
    ) async {
      changes.add(state);
      await tester.pump();
    }

    group('account', () {
      testWidgets('should send the account when its cart is loaded', (
        tester,
      ) async {
        // Arrange
        await pump(tester);

        // Act
        await emit(tester, cartChanges, CartState(uid: 'u1', cart: _cart));

        // Assert
        verify(() => transferBloc.add(const TransferAccountChanged('u1')))
            .called(1);
      });

      testWidgets('should send the account when the cart of the account '
          'could not be read', (tester) async {
        // Arrange
        await pump(tester);

        // Act
        await emit(
          tester,
          cartChanges,
          const CartState(uid: 'u1', loadFailed: true),
        );

        // Assert
        verify(() => transferBloc.add(const TransferAccountChanged('u1')))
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
        await emit(tester, cartChanges, const CartState());

        // Assert
        verify(() => transferBloc.add(const TransferAccountChanged(null)))
            .called(1);
      });

      testWidgets('should send nothing when only the cart of the account '
          'changes', (tester) async {
        // Arrange
        await pump(tester, cart: const CartState(uid: 'u1', loadFailed: true));

        // Act
        await emit(tester, cartChanges, CartState(uid: 'u1', cart: _cart));

        // Assert
        verifyNever(
          () => transferBloc.add(any(that: isA<TransferAccountChanged>())),
        );
      });
    });

    group('arrived', () {
      for (final (name, isTransfer) in [
        ('a transfer', true),
        ('found by a check after a restart', null),
      ]) {
        testWidgets('should follow the order with what is known of it when '
            'it arrived and is $name', (tester) async {
          // Arrange
          await pump(tester);

          // Act
          await emit(tester, sendChanges, _arrived(isTransfer: isTransfer));

          // Assert
          verify(
            () => transferBloc.add(
              TransferFollowed('o1', isTransfer: isTransfer),
            ),
          ).called(1);
        });
      }

      testWidgets('should follow nothing when a cash order arrived', (
        tester,
      ) async {
        // Arrange
        await pump(tester);

        // Act
        await emit(tester, sendChanges, _arrived(isTransfer: false));

        // Assert
        verifyNever(() => transferBloc.add(any(that: isA<TransferFollowed>())));
      });
    });

    group('hold over', () {
      testWidgets('should return the items into an empty cart only when the '
          'hold ended', (tester) async {
        // Arrange
        await pump(
          tester,
          cart: const CartState(uid: 'u1'),
          transfer: _waiting(),
        );

        // Act
        await emit(tester, transferChanges, _ended(HoldOverItems.pending));

        // Assert
        verify(
          () => cartBloc.add(
            CartOrderReturned(
              orderId: 'o1',
              lines: [_sauce],
              promoCode: 'HIKA10',
              onlyIfEmpty: true,
            ),
          ),
        ).called(1);
      });

      testWidgets('should return nothing again when the items were handled', (
        tester,
      ) async {
        // Arrange
        await pump(
          tester,
          cart: const CartState(uid: 'u1'),
          transfer: _ended(HoldOverItems.pending),
        );

        // Act
        await emit(tester, transferChanges, _ended(HoldOverItems.failed));

        // Assert
        verifyNever(() => cartBloc.add(any(that: isA<CartOrderReturned>())));
      });

      testWidgets('should return nothing into the cart of another account', (
        tester,
      ) async {
        // Arrange
        await pump(
          tester,
          cart: const CartState(uid: 'u2'),
          transfer: _waiting(),
        );

        // Act
        await emit(tester, transferChanges, _ended(HoldOverItems.pending));

        // Assert
        verifyNever(() => cartBloc.add(any(that: isA<CartOrderReturned>())));
      });

      for (final (result, items) in [
        (CartReturnResult.returned, HoldOverItems.returned),
        (CartReturnResult.cartBusy, HoldOverItems.cartBusy),
        (CartReturnResult.failed, HoldOverItems.failed),
      ]) {
        testWidgets('should tell the bloc ${items.name} when the cart answers '
            '${result.name}', (tester) async {
          // Arrange
          await pump(tester, cart: const CartState(uid: 'u1'));

          // Act
          await emit(
            tester,
            cartChanges,
            CartState(uid: 'u1', notice: CartReturnedNotice(1, 'o1', result)),
          );

          // Assert
          verify(() => transferBloc.add(TransferItemsHandled('o1', items)))
              .called(1);
        });
      }
    });

    group('connection', () {
      testWidgets('should say offline when the connection goes', (
        tester,
      ) async {
        // Arrange
        await pump(tester);

        // Act
        await emit(tester, connectionChanges, const ConnectivityOffline());

        // Assert
        verify(() => transferBloc.add(const TransferOnlineChanged(false)))
            .called(1);
      });

      testWidgets('should say online when the connection comes back', (
        tester,
      ) async {
        // Arrange
        await pump(tester);
        await emit(tester, connectionChanges, const ConnectivityOffline());

        // Act
        await emit(tester, connectionChanges, const ConnectivityOnline());

        // Assert
        verify(() => transferBloc.add(const TransferOnlineChanged(true)))
            .called(1);
      });

      testWidgets('should say nothing when the first known connection is '
          'online', (tester) async {
        // Arrange
        await pump(tester);

        // Act
        await emit(tester, connectionChanges, const ConnectivityOnline());

        // Assert
        verifyNever(
          () => transferBloc.add(any(that: isA<TransferOnlineChanged>())),
        );
      });
    });
  });
}
