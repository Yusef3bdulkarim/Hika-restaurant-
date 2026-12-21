import '../../../cart/data/models/cart_model.dart';
import '../../domain/entities/sent_order.dart';

/// The stored form of [sent]: only the id and the cart (U23).
Map<String, dynamic> sentOrderToJson(SentOrder sent) => {
  'id': sent.id,
  'cart': cartToJson(sent.cart),
};

/// A sent order read back from [json]. A missing or wrongly typed field
/// throws [TypeError], an empty id throws [ArgumentError], a bad cart throws
/// as [cartFromJson] does.
SentOrder sentOrderFromJson(Object? json) {
  final map = json as Map<String, dynamic>;
  final id = map['id'] as String;
  if (id.isEmpty) {
    throw ArgumentError.value(id, 'id', 'must not be empty');
  }
  return SentOrder(id: id, cart: cartFromJson(map['cart']));
}
