import '../../domain/entities/menu_item.dart';
import 'json_readers.dart';

/// A `menu_categories` doc. Items are attached later, in the menu assembly.
({String id, String name, int order, String? imageUrl}) categoryFromJson(
  String id,
  Map<String, dynamic> json,
) {
  return (
    id: id,
    name: readNonEmptyString(json, 'name'),
    order: readInt(json, 'order'),
    imageUrl: json['imageUrl'] as String?,
  );
}

/// A `menu_items` doc, with its `order` kept for sorting. Throws
/// [FormatException] or [TypeError] on any bad or missing required field.
({MenuItem item, int order}) menuItemFromJson(
  String id,
  Map<String, dynamic> json,
) {
  final hasPrice = json['price'] != null;
  final hasSizes = json['sizes'] != null;
  if (hasPrice == hasSizes) {
    throw const FormatException('Needs exactly one of price or sizes');
  }

  final item = MenuItem(
    id: id,
    categoryId: readNonEmptyString(json, 'categoryId'),
    name: readNonEmptyString(json, 'name'),
    description: json['description'] as String?,
    imageUrl: json['imageUrl'] as String?,
    price: hasPrice ? readInt(json, 'price') : null,
    sizes: hasSizes ? _sizes(json) : const [],
    addons: _addons(json),
    flavors: _flavors(json),
    discount: _discount(json),
    isBestSeller: json['isBestSeller'] as bool,
    isNew: json['isNew'] as bool,
    soldOut: json['soldOut'] as bool,
  );
  return (item: item, order: readInt(json, 'order'));
}

List<ItemSize> _sizes(Map<String, dynamic> json) {
  final sizes = [
    for (final size in readOptionalList(json, 'sizes'))
      ItemSize(
        key: _sizeKey(size['key'] as String),
        price: readInt(size, 'price'),
        soldOut: size['soldOut'] as bool,
      ),
  ];
  if (sizes.isEmpty) throw const FormatException('Empty sizes');
  _requireUnique(sizes.map((size) => size.key), 'size key');
  return sizes;
}

SizeKey _sizeKey(String value) {
  for (final key in SizeKey.values) {
    if (key.name == value) return key;
  }
  throw FormatException('Unknown size key', value);
}

List<Addon> _addons(Map<String, dynamic> json) {
  final addons = [
    for (final addon in readOptionalList(json, 'addons'))
      Addon(
        id: readNonEmptyString(addon, 'id'),
        name: readNonEmptyString(addon, 'name'),
        price: readInt(addon, 'price'),
      ),
  ];
  _requireUnique(addons.map((addon) => addon.id), 'addon id');
  return addons;
}

FlavorGroup? _flavors(Map<String, dynamic> json) {
  final value = json['flavors'] as Map?;
  if (value == null) return null;
  final flavors = Map<String, dynamic>.from(value);

  final count = readInt(flavors, 'count');
  if (count < 1) throw FormatException('Flavor count below 1', count);
  final options = [
    for (final option in readOptionalList(flavors, 'options'))
      FlavorOption(
        id: readNonEmptyString(option, 'id'),
        name: readNonEmptyString(option, 'name'),
      ),
  ];
  if (options.isEmpty) throw const FormatException('Empty flavor options');
  return FlavorGroup(count: count, options: options);
}

ItemDiscount? _discount(Map<String, dynamic> json) {
  final value = json['discount'] as Map?;
  if (value == null) return null;
  final discount = Map<String, dynamic>.from(value);

  final percent = readInt(discount, 'percent');
  if (percent < 1 || percent > 99) {
    throw FormatException('Discount percent out of 1-99', percent);
  }
  // The data source turns the Firestore Timestamp into a DateTime.
  return ItemDiscount(percent: percent, endsAt: discount['endsAt'] as DateTime);
}

void _requireUnique(Iterable<Object> values, String label) {
  final seen = <Object>{};
  for (final value in values) {
    if (!seen.add(value)) throw FormatException('Duplicate $label', value);
  }
}
