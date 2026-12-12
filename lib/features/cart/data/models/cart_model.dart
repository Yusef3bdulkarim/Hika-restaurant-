import '../../../menu/domain/entities/menu_item.dart';
import '../../domain/entities/cart.dart';
import '../../domain/entities/cart_line.dart';

/// The stored form of [cart]. Absent optional values are left out.
Map<String, dynamic> cartToJson(Cart cart) => {
  'promoCode': ?cart.promoCode,
  'lines': [for (final line in cart.lines) _lineToJson(line)],
};

/// A cart read back from [json]. A missing or wrongly typed field throws
/// [TypeError], an unknown line `type` throws [FormatException], an unknown
/// size or a value the entities reject throws [ArgumentError].
Cart cartFromJson(Object? json) {
  final map = json as Map<String, dynamic>;
  return Cart(
    lines: [
      for (final line in map['lines'] as List<dynamic>)
        _lineFromJson(line as Map<String, dynamic>),
    ],
    promoCode: map['promoCode'] as String?,
  );
}

Map<String, dynamic> _lineToJson(CartLine line) => switch (line) {
  ItemLine() => {
    'type': 'item',
    'itemId': line.itemId,
    'name': line.name,
    'size': ?line.size?.name,
    'addonIds': line.addonIds,
    'flavors': line.flavorCounts,
    'note': ?line.note,
    'qty': line.qty,
    'unitPrice': line.unitPrice,
  },
  MealLine() => {
    'type': 'meal',
    'mealId': line.mealId,
    'name': line.name,
    'picks': [
      for (final pick in line.picks)
        {'itemId': pick.itemId, 'size': ?pick.size?.name},
    ],
    'note': ?line.note,
    'qty': line.qty,
    'unitPrice': line.unitPrice,
  },
};

CartLine _lineFromJson(Map<String, dynamic> json) {
  final type = json['type'] as String;
  return switch (type) {
    'item' => ItemLine(
      itemId: json['itemId'] as String,
      name: json['name'] as String,
      size: _size(json),
      addonIds: [
        for (final id in json['addonIds'] as List<dynamic>) id as String,
      ],
      flavorCounts: {
        for (final MapEntry(:key, :value)
            in (json['flavors'] as Map<String, dynamic>).entries)
          key: value as int,
      },
      note: json['note'] as String?,
      qty: json['qty'] as int,
      unitPrice: json['unitPrice'] as int,
    ),
    'meal' => MealLine(
      mealId: json['mealId'] as String,
      name: json['name'] as String,
      picks: [
        for (final pick in json['picks'] as List<dynamic>)
          _pick(pick as Map<String, dynamic>),
      ],
      note: json['note'] as String?,
      qty: json['qty'] as int,
      unitPrice: json['unitPrice'] as int,
    ),
    _ => throw FormatException('Unknown cart line type', type),
  };
}

MealPick _pick(Map<String, dynamic> json) =>
    MealPick(itemId: json['itemId'] as String, size: _size(json));

/// Null when absent, [ArgumentError] when not a [SizeKey] name.
SizeKey? _size(Map<String, dynamic> json) => switch (json['size'] as String?) {
  null => null,
  final name => SizeKey.values.byName(name),
};
