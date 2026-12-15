import '../../../../core/utils/json_readers.dart';
import '../../domain/entities/promo_code.dart';

/// A `promo_codes` doc, its id is the code. Throws [FormatException] or
/// [TypeError] on any bad or missing required field.
PromoCode promoCodeFromJson(String id, Map<String, dynamic> json) {
  return PromoCode(
    code: id,
    value: _value(json),
    minOrder: _optionalAmount(json, 'minOrder'),
    // The data source turns the Firestore Timestamp into a DateTime.
    endsAt: json['endsAt'] as DateTime,
  );
}

PromoValue _value(Map<String, dynamic> json) {
  return switch (json['type'] as String) {
    'percent' => PercentOff(
      _percent(json),
      maxDiscount: _optionalAmount(json, 'maxDiscount'),
    ),
    'amount' => AmountOff(_amount(json, 'value')),
    final type => throw FormatException('Unknown promo code type', type),
  };
}

int _percent(Map<String, dynamic> json) {
  final percent = readInt(json, 'value');
  if (percent < 1 || percent > 99) {
    throw FormatException('Promo code percent out of 1-99', percent);
  }
  return percent;
}

/// Whole pounds, 1 or more.
int _amount(Map<String, dynamic> json, String key) {
  final amount = readInt(json, key);
  if (amount < 1) throw FormatException('Below 1: $key', amount);
  return amount;
}

int? _optionalAmount(Map<String, dynamic> json, String key) =>
    json[key] == null ? null : _amount(json, key);
