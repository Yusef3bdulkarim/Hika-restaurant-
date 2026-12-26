import 'package:equatable/equatable.dart';

import 'cart_preview.dart';

/// The bill to show when the server cannot price the cart now. A hint: the
/// server decides at checkout.
sealed class CartBill extends Equatable {
  const CartBill();
}

/// The last preview, still right for the cart.
final class FullBill extends CartBill {
  const FullBill({required this.preview});

  final CartPreview preview;

  @override
  List<Object?> get props => [preview];
}

/// The items total alone, from the prices on the device.
final class LocalBill extends CartBill {
  LocalBill({
    required this.subtotal,
    required Map<String, LineStatus> unavailable,
  }) : unavailable = Map.unmodifiable(unavailable);

  /// The cart lines that are not in [unavailable].
  final int subtotal;

  /// Cart line key → its status in the last preview, for each line it did not
  /// bill, in cart order.
  final Map<String, LineStatus> unavailable;

  @override
  List<Object?> get props => [subtotal, unavailable];
}
