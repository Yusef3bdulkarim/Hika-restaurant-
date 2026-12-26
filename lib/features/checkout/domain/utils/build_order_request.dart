import 'package:hika_app/core/utils/phone_rules.dart';
import 'package:hika_app/features/address/domain/entities/delivery_place.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_draft.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_options.dart';
import 'package:hika_app/features/checkout/domain/entities/order_request.dart';
import 'package:hika_app/features/checkout/domain/utils/draft_rules.dart';

/// The request of [draft] for [cart] as [preview] billed it (U6-U8).
///
/// A code that was not checked yet, which [preview] knows nothing about, is
/// sent with no discount seen: the server checks it (plan 11 B9).
///
/// Throws [ArgumentError] when the draft cannot be confirmed
/// ([confirmBlockOf]), when a delivery has no saved address, or when the
/// phone breaks the account phone rules.
OrderRequest buildOrderRequest({
  required String id,
  required Cart cart,
  required CartPreview preview,
  required CheckoutDraft draft,
  required CheckoutOptions options,
}) {
  final block = confirmBlockOf(
    draft: draft,
    options: options,
    preview: preview,
  );
  if (block != null) {
    throw ArgumentError.value(draft, 'draft', 'cannot be confirmed: $block');
  }
  final phone = normalizePhone(draft.phone!);
  if (!isValidPhone(phone)) {
    // Already stopped by the confirm rules; kept as a guard. The phone itself
    // is never put in the error (U23).
    throw ArgumentError('draft.phone breaks the phone rules');
  }
  final code = preview.code;
  final applied = preview.balance?.applied ?? 0;
  return OrderRequest(
    id: id,
    lines: _billedLines(cart, preview),
    promoCode: switch (code) {
      CodeApplied() || null => cart.promoCode,
      CodeBelowMin() || CodeRefusal() => null,
    },
    useBalance: applied > 0,
    method: draft.method,
    addressId: _addressIdOf(draft),
    time: _timeOf(draft.time, options),
    phone: phone,
    payment: draft.payment,
    seen: SeenBill(
      discount: code is CodeApplied ? code.discount : 0,
      deliveryFee: preview.deliveryFee,
      balance: applied,
    ),
  );
}

/// The cart lines the bill billed, in cart order, at the billed price (W4).
List<CartLine> _billedLines(Cart cart, CartPreview preview) => [
  for (final line in cart.lines)
    switch (preview.lines[line.key]) {
      LineOk(:final unitPrice) ||
      LinePriceChanged(:final unitPrice) => line.withUnitPrice(unitPrice),
      LineSoldOut() || LineMealPartOut() || LineRemoved() || null => null,
    },
].nonNulls.toList();

String? _addressIdOf(CheckoutDraft draft) => switch (draft.method) {
  CheckoutMethod.pickup => null,
  CheckoutMethod.delivery => switch (draft.place) {
    AddressPlace(:final addressId) => addressId,
    // Already stopped by the confirm rules; kept so the switch stays whole.
    NoPlace() || AreaPlace() => throw ArgumentError.value(
      draft.place,
      'draft',
      'a delivery needs a saved address',
    ),
  },
};

/// U7: a by phone area keeps no time, so as soon as possible is sent.
TimeChoice _timeOf(TimeChoice time, CheckoutOptions options) =>
    options.place == PlaceState.byPhone ? const AsapChoice() : time;
