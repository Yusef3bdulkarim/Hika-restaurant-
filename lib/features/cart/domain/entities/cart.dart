import 'dart:math';

import 'package:equatable/equatable.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';

/// The result of [Cart.add]: the new cart, and whether the line's quantity
/// was cut down to [maxLineQty].
typedef CartAdd = ({Cart cart, bool capped});

/// The cart: its lines in the order they were first added, and a promo code.
final class Cart extends Equatable {
  /// [promoCode] is trimmed and becomes null when empty.
  factory Cart({List<CartLine> lines = const [], String? promoCode}) =>
      Cart._(lines: List.unmodifiable(lines), promoCode: _normalize(promoCode));

  const Cart._({required this.lines, required this.promoCode});

  static const empty = Cart._(lines: [], promoCode: null);

  final List<CartLine> lines;

  /// Trimmed, null when empty. Not validated here.
  final String? promoCode;

  /// How many pieces in total.
  int get pieces => lines.fold(0, (sum, line) => sum + line.qty);

  bool get isEmpty => lines.isEmpty;

  /// The quantity of the line with [key], 0 when there is none.
  int qtyOf(String key) {
    final index = _indexOf(key);
    return index == -1 ? 0 : lines[index].qty;
  }

  /// Adds [line]. A line with the same key is merged in its position: the
  /// quantities are summed up to [maxLineQty] and the newer price is taken.
  CartAdd add(CartLine line) {
    final index = _indexOf(line.key);
    if (index == -1) {
      return (cart: _withLines([...lines, line]), capped: false);
    }
    final sum = lines[index].qty + line.qty;
    final merged = line.withQty(min(sum, maxLineQty));
    return (
      cart: _withLines([...lines]..[index] = merged),
      capped: sum > maxLineQty,
    );
  }

  /// Sets the quantity of the line with [key]: below 1 removes it, above
  /// [maxLineQty] is cut down. An unknown key gives the same cart.
  Cart withQty(String key, int qty) {
    final index = _indexOf(key);
    if (index == -1) return this;
    if (qty < 1) return _withLines([...lines]..removeAt(index));
    final line = lines[index].withQty(min(qty, maxLineQty));
    return _withLines([...lines]..[index] = line);
  }

  /// A copy with [code], trimmed, null when empty.
  Cart withPromoCode(String? code) => Cart(lines: lines, promoCode: code);

  int _indexOf(String key) => lines.indexWhere((line) => line.key == key);

  Cart _withLines(List<CartLine> next) =>
      Cart(lines: next, promoCode: promoCode);

  static String? _normalize(String? code) {
    final trimmed = code?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  @override
  List<Object?> get props => [lines, promoCode];
}
