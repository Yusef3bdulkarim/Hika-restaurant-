import '../../../../core/utils/json_readers.dart';
import '../../domain/entities/cart.dart';
import '../../domain/entities/cart_bill.dart';
import '../../domain/entities/cart_line.dart';
import '../../domain/entities/cart_preview.dart';
import 'cart_model.dart';

/// The `previewCart` request for [cart]. The server refuses unknown keys and a
/// missing `size`, so the name and the note are left out and an absent size is
/// sent as null.
Map<String, dynamic> previewRequestToJson(
  Cart cart, {
  required bool useBalance,
  required String? areaId,
}) => {
  'lines': [for (final line in cart.lines) _requestLine(line)],
  'promoCode': cart.promoCode,
  'useBalance': useBalance,
  'areaId': areaId,
};

/// The bill in a `previewCart` answer. Every field must be there, null only
/// where the contract allows it. A missing nullable field, an unknown code or
/// delivery state, a line whose values do not fit its status, a delivery fee
/// that does not fit the delivery, a repeated line key, a fraction or a bad
/// date throws [FormatException]; any other missing or wrongly typed field
/// throws [TypeError].
CartPreview cartPreviewFromJson(Object? json) {
  final map = _map(json);
  final deliveryFee = _nullableInt(map, 'deliveryFee');
  final delivery = _nullable(map, 'delivery', _delivery);
  if (deliveryFee != _feeToPay(delivery)) {
    throw FormatException(
      'Delivery fee that does not fit the delivery',
      deliveryFee,
    );
  }
  return CartPreview(
    lines: _lines(map['lines'] as List<Object?>),
    subtotal: readInt(map, 'subtotal'),
    code: _nullable(map, 'code', _code),
    freeDelivery: _nullable(map, 'freeDelivery', _freeDelivery),
    balance: _nullable(map, 'balance', _balance),
    points: _nullable(map, 'points', _points),
    deliveryFee: deliveryFee,
    delivery: delivery,
    savings: readInt(map, 'savings'),
    total: readInt(map, 'total'),
  );
}

/// The stored form of the last preview: the raw server [response] with the
/// [cart], [useBalance] and [areaId] it priced.
Map<String, dynamic> pricedCartToJson(
  Cart cart,
  bool useBalance,
  String? areaId,
  Object? response,
) => {
  'cart': cartToJson(cart),
  'useBalance': useBalance,
  'areaId': areaId,
  'response': response,
};

/// A stored preview read back from [json]. Throws as [cartFromJson]
/// ([ArgumentError] too) and [cartPreviewFromJson] do.
PricedCart pricedCartFromJson(Object? json) {
  final map = _map(json);
  return PricedCart(
    cart: cartFromJson(map['cart']),
    useBalance: map['useBalance'] as bool,
    areaId: _present(map, 'areaId') as String?,
    preview: cartPreviewFromJson(map['response']),
  );
}

Map<String, dynamic> _requestLine(CartLine line) => switch (line) {
  ItemLine() => {
    'key': line.key,
    'type': 'item',
    'itemId': line.itemId,
    'size': line.size?.name,
    'addonIds': line.addonIds,
    'flavors': line.flavorCounts,
    'qty': line.qty,
    'unitPrice': line.unitPrice,
  },
  MealLine() => {
    'key': line.key,
    'type': 'meal',
    'mealId': line.mealId,
    'picks': [
      for (final pick in line.picks)
        {'itemId': pick.itemId, 'size': pick.size?.name},
    ],
    'qty': line.qty,
    'unitPrice': line.unitPrice,
  },
};

Map<String, LineStatus> _lines(List<Object?> json) {
  final lines = <String, LineStatus>{};
  for (final value in json) {
    final line = _map(value);
    final key = line['key'] as String;
    if (lines.containsKey(key)) {
      throw const FormatException('Repeated cart line key');
    }
    lines[key] = _lineStatus(line);
  }
  return lines;
}

LineStatus _lineStatus(Map<String, dynamic> json) {
  final status = json['status'] as String;
  final unitPrice = _nullableInt(json, 'unitPrice');
  final oldUnitPrice = _nullableInt(json, 'oldUnitPrice');
  final outItemId = _present(json, 'outItemId') as String?;
  return switch ((status, unitPrice, oldUnitPrice, outItemId)) {
    ('ok', final price?, null, null) => LineOk(unitPrice: price),
    ('priceChanged', final price?, final oldPrice?, null) => LinePriceChanged(
      unitPrice: price,
      oldUnitPrice: oldPrice,
    ),
    ('soldOut', final price?, null, null) => LineSoldOut(unitPrice: price),
    ('mealPartOut', final price?, null, final itemId?) => LineMealPartOut(
      unitPrice: price,
      outItemId: itemId,
    ),
    ('removed', null, null, null) => const LineRemoved(),
    _ => throw FormatException(
      'Unknown line status, or values that do not fit it',
      status,
    ),
  };
}

CodeState _code(Map<String, dynamic> json) {
  final code = json['code'] as String;
  return switch (json['state'] as String) {
    'applied' => CodeApplied(code: code, discount: readInt(json, 'discount')),
    'belowMin' => CodeBelowMin(
      code: code,
      minOrder: readInt(json, 'minOrder'),
      left: readInt(json, 'left'),
    ),
    'notFound' => CodeNotFound(code: code),
    'expired' => CodeExpired(
      code: code,
      // UTC in the answer, the phone's time zone in the app.
      endsAt: DateTime.parse(json['endsAt'] as String).toLocal(),
    ),
    'used' => CodeUsed(code: code),
    final state => throw FormatException('Unknown promo code state', state),
  };
}

FreeDelivery _freeDelivery(Map<String, dynamic> json) => FreeDelivery(
  minOrder: readInt(json, 'minOrder'),
  left: readInt(json, 'left'),
);

BalanceState _balance(Map<String, dynamic> json) => BalanceState(
  available: readInt(json, 'available'),
  minUse: readInt(json, 'minUse'),
  applied: readInt(json, 'applied'),
  left: readInt(json, 'left'),
);

Points _points(Map<String, dynamic> json) =>
    Points(points: readInt(json, 'points'), value: readInt(json, 'value'));

CartDelivery _delivery(Map<String, dynamic> json) {
  final areaId = json['areaId'] as String;
  return switch (json['state'] as String) {
    'ok' => DeliveryPriced(
      areaId: areaId,
      fee: readInt(json, 'fee'),
      isFree: json['free'] as bool,
    ),
    'byPhone' => DeliveryByPhone(areaId: areaId),
    'closed' => DeliveryClosed(areaId: areaId),
    'missing' => DeliveryAreaMissing(areaId: areaId),
    final state => throw FormatException('Unknown delivery state', state),
  };
}

/// The `deliveryFee` that goes with [delivery], null when there is none to add.
int? _feeToPay(CartDelivery? delivery) => switch (delivery) {
  DeliveryPriced(:final fee, :final isFree) => isFree ? 0 : fee,
  DeliveryByPhone() ||
  DeliveryClosed() ||
  DeliveryAreaMissing() ||
  null => null,
};

/// The callable plugin gives nested maps as `Map<Object?, Object?>`.
Map<String, dynamic> _map(Object? json) =>
    Map<String, dynamic>.from(json as Map<Object?, Object?>);

T? _nullable<T>(
  Map<String, dynamic> json,
  String key,
  T Function(Map<String, dynamic> json) read,
) => switch (_present(json, key)) {
  null => null,
  final value => read(_map(value)),
};

int? _nullableInt(Map<String, dynamic> json, String key) =>
    _present(json, key) == null ? null : readInt(json, key);

/// The value of a field that can be null but must be there.
Object? _present(Map<String, dynamic> json, String key) {
  if (!json.containsKey(key)) throw FormatException('Missing $key');
  return json[key];
}
