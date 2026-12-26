import '../../../../core/utils/json_readers.dart';
import '../../../cart/domain/entities/cart_line.dart';
import '../../../cart/domain/entities/cart_preview.dart';
import '../../../menu/domain/entities/menu_item.dart';
import '../../domain/entities/order.dart';
import '../../domain/entities/order_payment.dart';

/// An `orders/{id}` doc of the customer, read strictly: the server wrote it,
/// so nothing in it is guessed.
///
/// The data source turns every Firestore `Timestamp` into a `DateTime` first,
/// nested ones too: `createdAt`, `time.expectedAt`, `time.from`, `time.to`,
/// `payment.holdUntil`, `payment.receipt.sentAt`, `cancel.at` and
/// `waitsForOpening.opensAt` arrive as `DateTime`.
///
/// Absent means «not yet» only for `payment.uploadFile`, `payment.holdExtended`,
/// `payment.receipt` and `cancel`. An absent `waitsForOpening` is an order of
/// before that field, and reads as null. Every other nullable field must be
/// there, with an explicit null. The contact phone, the names of add-ons,
/// flavors and meal picks, the pictures and the rest of the bill are not read.
///
/// A missing nullable field, an unknown status, type, time kind, payment
/// method, size or cancel side, a `link` that is not `https`, a `holdExtended`
/// that is not `true`, a fraction, an empty list of lines or a repeated flavor
/// throws [FormatException]; any other missing or wrongly typed field throws
/// [TypeError]; a value the cart entities reject (quantity outside 1-20, empty
/// name, negative price, repeated add-on) throws [ArgumentError].
Order orderFromJson(String id, Object? json) {
  final map = asJsonMap(json);
  final bill = asJsonMap(map['bill']);
  return Order(
    id: id,
    number: readInt(map, 'number'),
    status: readNamed(OrderStatus.values, map['status'], 'status'),
    createdAt: map['createdAt'] as DateTime,
    place: _place(map),
    time: _time(readPresent(map, 'time')),
    lines: _lines(map['lines'] as List<Object?>),
    promoCode: _code(map),
    total: readInt(bill, 'total'),
    deliveryFee: readNullableInt(bill, 'deliveryFee'),
    points: _points(readPresent(map, 'points')),
    payment: _payment(asJsonMap(map['payment'])),
    cancelledBy: _cancelledBy(map),
    waitsForOpening: _waitsForOpening(map['waitsForOpening']),
  );
}

OrderPlace _place(Map<String, dynamic> json) => switch (json['type']) {
  'pickup' => const PickedUp(),
  'delivery' => _deliveredTo(asJsonMap(json['address'])),
  final type => throw FormatException('Unknown order type', type),
};

DeliveredTo _deliveredTo(Map<String, dynamic> address) => DeliveredTo(
  areaName: readNonEmptyString(address, 'areaName'),
  description: readNonEmptyString(address, 'description'),
);

/// Null means the time is told by phone.
OrderTime? _time(Object? json) {
  if (json == null) return null;
  final time = asJsonMap(json);
  return switch (time['kind']) {
    'asap' => ExpectedAt(at: time['expectedAt'] as DateTime),
    'slot' => BookedFor(
      from: time['from'] as DateTime,
      to: time['to'] as DateTime,
    ),
    final kind => throw FormatException('Unknown time kind', kind),
  };
}

/// At least one line, as the server writes it.
List<CartLine> _lines(List<Object?> json) {
  if (json.isEmpty) throw const FormatException('No lines');
  return [for (final line in json) _line(line)];
}

/// Only an explicit null means no code.
String? _code(Map<String, dynamic> json) =>
    readPresent(json, 'code') == null ? null : readNonEmptyString(json, 'code');

/// The stored line as the cart line the customer sent, so the keys match.
CartLine _line(Object? json) {
  final line = asJsonMap(json);
  final name = readNonEmptyString(line, 'name');
  final note = readPresent(line, 'note') as String?;
  final qty = readInt(line, 'qty');
  final unitPrice = readInt(line, 'unitPrice');
  return switch (line['type']) {
    'item' => ItemLine(
      itemId: readNonEmptyString(line, 'itemId'),
      name: name,
      size: _size(line),
      addonIds: [
        for (final addon in line['addons'] as List<Object?>)
          readNonEmptyString(asJsonMap(addon), 'id'),
      ],
      flavorCounts: _flavorCounts(line['flavors'] as List<Object?>),
      note: note,
      qty: qty,
      unitPrice: unitPrice,
    ),
    'meal' => MealLine(
      mealId: readNonEmptyString(line, 'mealId'),
      name: name,
      picks: [for (final pick in line['picks'] as List<Object?>) _pick(pick)],
      note: note,
      qty: qty,
      unitPrice: unitPrice,
    ),
    final type => throw FormatException('Unknown order line type', type),
  };
}

/// `[{ id, name, count }]` → flavor id → count. The server writes each flavor
/// once, so a repeat is a bad doc.
Map<String, int> _flavorCounts(List<Object?> json) {
  final counts = <String, int>{};
  for (final value in json) {
    final flavor = asJsonMap(value);
    final id = readNonEmptyString(flavor, 'id');
    if (counts.containsKey(id)) {
      throw FormatException('Repeated flavor', id);
    }
    counts[id] = readInt(flavor, 'count');
  }
  return counts;
}

MealPick _pick(Object? json) {
  final pick = asJsonMap(json);
  return MealPick(
    itemId: readNonEmptyString(pick, 'itemId'),
    size: _size(pick),
  );
}

/// Only an explicit null means no size.
SizeKey? _size(Map<String, dynamic> json) =>
    switch (readPresent(json, 'size')) {
      null => null,
      final size => readNamed(SizeKey.values, size, 'size'),
    };

Points? _points(Object? json) {
  if (json == null) return null;
  final points = asJsonMap(json);
  return Points(
    points: readInt(points, 'points'),
    value: readInt(points, 'value'),
  );
}

OrderPayment _payment(Map<String, dynamic> payment) =>
    switch (payment['method']) {
      'cash' => const CashPayment(),
      'vodafoneCash' => _transfer(
        payment,
        PaymentMethod.vodafoneCash,
        _vodafoneCash(asJsonMap(payment['to'])),
      ),
      'instapay' => _transfer(
        payment,
        PaymentMethod.instapay,
        _instapay(asJsonMap(payment['to'])),
      ),
      final method => throw FormatException('Unknown payment method', method),
    };

TransferPayment _transfer(
  Map<String, dynamic> payment,
  PaymentMethod method,
  TransferAccount account,
) => TransferPayment(
  method: method,
  account: account,
  holdUntil: payment['holdUntil'] as DateTime,
  reviewMinutes: readInt(payment, 'reviewMinutes'),
  isHoldExtended: _holdExtended(payment),
  uploadFile: payment.containsKey('uploadFile')
      ? readNonEmptyString(payment, 'uploadFile')
      : null,
  isReceiptSent: _receiptSent(payment),
);

/// Written as `true` only; absent = not extended.
bool _holdExtended(Map<String, dynamic> payment) {
  if (!payment.containsKey('holdExtended')) return false;
  final value = payment['holdExtended'];
  if (value != true) throw FormatException('Bad holdExtended', value);
  return true;
}

/// Absent until the receipt is sent; when there it must be a map.
bool _receiptSent(Map<String, dynamic> payment) {
  if (!payment.containsKey('receipt')) return false;
  asJsonMap(payment['receipt']);
  return true;
}

VodafoneCashAccount _vodafoneCash(Map<String, dynamic> to) =>
    VodafoneCashAccount(
      number: readNonEmptyString(to, 'number'),
      name: readNonEmptyString(to, 'name'),
    );

InstapayAccount _instapay(Map<String, dynamic> to) => InstapayAccount(
  address: readNonEmptyString(to, 'address'),
  name: readNonEmptyString(to, 'name'),
  link: _link(readPresent(to, 'link')),
);

/// Null, or an `https` link.
String? _link(Object? json) {
  if (json == null) return null;
  final link = json as String;
  if (Uri.tryParse(link)?.scheme != 'https') {
    throw FormatException('Account link is not https', link);
  }
  return link;
}

/// Absent until the order is cancelled.
CancelledBy? _cancelledBy(Map<String, dynamic> json) {
  if (!json.containsKey('cancel')) return null;
  final cancel = asJsonMap(json['cancel']);
  return readNamed(CancelledBy.values, cancel['by'], 'cancel by');
}

/// Null, or absent on an older order: it does not wait. A null `opensAt` means
/// closed by hand, but its key must be there.
WaitsForOpening? _waitsForOpening(Object? json) {
  if (json == null) return null;
  final waits = asJsonMap(json);
  return WaitsForOpening(opensAt: readPresent(waits, 'opensAt') as DateTime?);
}
