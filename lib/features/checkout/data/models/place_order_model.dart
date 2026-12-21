import '../../../../core/utils/json_readers.dart';
import '../../../cart/data/models/cart_preview_model.dart';
import '../../../cart/domain/entities/cart_preview.dart';
import '../../../orders/domain/entities/order.dart';
import '../../domain/entities/checkout_draft.dart';
import '../../domain/entities/order_request.dart';
import '../../domain/entities/place_order_result.dart';
import '../../domain/utils/draft_rules.dart';

/// The `placeOrder` request for [request] (02 § Request and response). Every
/// key is sent, null where the contract allows it: the server refuses a
/// missing one. A line is its `previewCart` form plus the note. `start` goes
/// back as `checkoutOptions` gave it: a UTC instant.
///
/// A [NoTime] cannot be sent and throws [ArgumentError]: a draft without a
/// time cannot be confirmed, so reaching here is a bug.
Map<String, dynamic> placeOrderRequestToJson(
  OrderRequest request, {
  required String appVersion,
}) => {
  'id': request.id,
  'lines': [
    for (final line in request.lines)
      {...cartLineToRequest(line), 'note': line.note},
  ],
  'promoCode': request.promoCode,
  'useBalance': request.useBalance,
  'type': request.method.name,
  'addressId': request.addressId,
  'time': _time(request.time),
  'phone': request.phone,
  'payment': request.payment.name,
  'seen': {
    'discount': request.seen.discount,
    'deliveryFee': request.seen.deliveryFee,
    'balance': request.seen.balance,
  },
  'appVersion': appVersion,
};

Map<String, dynamic> _time(TimeChoice time) => switch (time) {
  AsapChoice() => {'kind': 'asap'},
  SlotChoice(:final slot) => {
    'kind': 'slot',
    'start': slot.start.toUtc().toIso8601String(),
  },
  NoTime() => throw ArgumentError.value(
    time,
    'time',
    'an order without a time cannot be sent',
  ),
};

/// The answer of `placeOrder`: the order is made or something changed. The
/// refusals come as errors and are not read here.
///
/// Strict: an unknown `result`, status, time or transfer reason throws
/// [FormatException], as does a bill whose lines are not exactly the
/// [sentKeys] (a key more or less): such an answer cannot be about the order
/// that was sent. A missing or wrongly typed field throws [TypeError] or
/// [FormatException] as the readers do.
PlaceOrderResult placeOrderResultFromJson(
  Object? json, {
  required List<String> sentKeys,
}) {
  final map = asJsonMap(json);
  return switch (map['result'] as String) {
    'placed' => OrderPlaced(
      number: readInt(map, 'number'),
      status: _named(OrderStatus.values, map['status'], 'status'),
    ),
    'changed' => OrderChanged(
      preview: _bill(map['bill'], sentKeys),
      time: _nullableNamed(_timeReasons, readPresent(map, 'time'), 'time'),
      transferOff: _nullableNamed(
        _transferReasons,
        readPresent(map, 'transferOff'),
        'transferOff',
      ),
    ),
    final result => throw FormatException('Unknown placeOrder result', result),
  };
}

/// The server names of [TimeLostReason].
const _timeReasons = {
  'ended': TimeLostReason.asapEnded,
  'closed': TimeLostReason.closed,
  'slotGone': TimeLostReason.slotGone,
};

/// The server names of [TransferLostReason].
const _transferReasons = {
  'time': TransferLostReason.time,
  'byPhone': TransferLostReason.byPhone,
  'methodOff': TransferLostReason.methodOff,
};

/// The bill of a `changed` answer, which must price exactly the sent lines.
CartPreview _bill(Object? json, List<String> sentKeys) {
  final preview = cartPreviewFromJson(json);
  final billKeys = preview.lines.keys.toSet();
  final sent = sentKeys.toSet();
  if (billKeys.length != sent.length || !billKeys.containsAll(sent)) {
    throw const FormatException('Bill with other lines than the ones sent');
  }
  return preview;
}

/// The value of [values] whose name is [json], else [FormatException].
T _named<T extends Enum>(List<T> values, Object? json, String what) {
  for (final value in values) {
    if (value.name == json) return value;
  }
  throw FormatException('Unknown $what', json);
}

/// Null for null, else the value of [names] for [json], else [FormatException].
T? _nullableNamed<T>(Map<String, T> names, Object? json, String what) {
  if (json == null) return null;
  return names[json] ?? (throw FormatException('Unknown $what', json));
}
