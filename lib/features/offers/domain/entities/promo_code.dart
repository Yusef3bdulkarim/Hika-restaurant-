import 'package:equatable/equatable.dart';

/// A public promo code, active while `now` is before [endsAt]. Amounts are
/// whole pounds: the data layer checks every range.
final class PromoCode extends Equatable {
  const PromoCode({
    required this.code,
    required this.value,
    required this.endsAt,
    this.minOrder,
  });

  final String code;
  final PromoValue value;

  /// The lowest order total the code works on, null when there is none.
  final int? minOrder;
  final DateTime endsAt;

  @override
  List<Object?> get props => [code, value, minOrder, endsAt];
}

/// What a code takes off the whole order.
sealed class PromoValue extends Equatable {
  const PromoValue();
}

/// A percent off (1-99), never more than [maxDiscount] pounds if it is set.
final class PercentOff extends PromoValue {
  const PercentOff(this.percent, {this.maxDiscount});

  final int percent;
  final int? maxDiscount;

  @override
  List<Object?> get props => [percent, maxDiscount];
}

/// A fixed number of pounds off (1 or more).
final class AmountOff extends PromoValue {
  const AmountOff(this.amount);

  final int amount;

  @override
  List<Object> get props => [amount];
}
