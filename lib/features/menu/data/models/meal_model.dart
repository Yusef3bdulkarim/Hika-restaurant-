import '../../../../core/utils/json_readers.dart';
import '../../domain/entities/menu_item.dart';
import 'json_readers.dart';

/// A meal slot option before its item is resolved.
typedef MealOptionRow = ({String itemId, SizeKey? sizeKey, int priceDiff});

/// A meal slot before its items are resolved. [defaultItemId] is one of the
/// option item ids.
typedef MealSlotRow = ({
  String name,
  bool fixed,
  String defaultItemId,
  List<MealOptionRow> options,
});

/// A `combos` doc before its items are resolved, with its `order` kept for
/// sorting.
typedef MealRow = ({
  String id,
  String name,
  String? imageUrl,
  int price,
  int? oldPrice,
  int order,
  bool soldOut,
  List<MealSlotRow> slots,
});

/// A `combos` doc. Throws [FormatException] or [TypeError] on any bad or
/// missing required field.
MealRow mealFromJson(String id, Map<String, dynamic> json) {
  final price = readInt(json, 'price');
  final oldPrice = json['oldPrice'] == null ? null : readInt(json, 'oldPrice');
  if (oldPrice != null && oldPrice <= price) {
    throw FormatException('oldPrice not above price', oldPrice);
  }

  final slots = [
    for (final slot in readOptionalList(json, 'slots')) _slot(slot),
  ];
  if (slots.isEmpty) throw const FormatException('Empty slots');

  return (
    id: id,
    name: readNonEmptyString(json, 'name'),
    imageUrl: json['imageUrl'] as String?,
    price: price,
    oldPrice: oldPrice,
    order: readInt(json, 'order'),
    soldOut: json['soldOut'] as bool,
    slots: slots,
  );
}

MealSlotRow _slot(Map<String, dynamic> json) {
  final fixed = json['fixed'] as bool;
  final defaultItemId = readNonEmptyString(json, 'defaultItemId');
  final options = [
    for (final option in readOptionalList(json, 'options')) _option(option),
  ];

  if (options.isEmpty) throw const FormatException('Empty slot options');
  if (fixed && options.length != 1) {
    throw FormatException('Fixed slot needs 1 option', options.length);
  }
  requireUnique(options.map((option) => option.itemId), 'slot item id');

  final defaultOption = options.where(
    (option) => option.itemId == defaultItemId,
  );
  if (defaultOption.isEmpty) {
    throw FormatException('Default item not in options', defaultItemId);
  }
  if (defaultOption.single.priceDiff != 0) {
    throw FormatException('Default option priceDiff not 0', defaultItemId);
  }

  return (
    name: readNonEmptyString(json, 'name'),
    fixed: fixed,
    defaultItemId: defaultItemId,
    options: options,
  );
}

MealOptionRow _option(Map<String, dynamic> json) {
  final priceDiff = readInt(json, 'priceDiff');
  if (priceDiff < 0) throw FormatException('Negative priceDiff', priceDiff);
  return (
    itemId: readNonEmptyString(json, 'itemId'),
    sizeKey: json['sizeKey'] == null ? null : readSizeKey(json, 'sizeKey'),
    priceDiff: priceDiff,
  );
}
