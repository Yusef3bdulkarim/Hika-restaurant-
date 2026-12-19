import 'package:equatable/equatable.dart';
import 'package:hika_app/features/address/domain/entities/geo_location.dart';

enum AreaGroup { city, village }

/// What the delivery to an area costs.
sealed class AreaFee extends Equatable {
  const AreaFee();
}

/// [amount] whole pounds, in about [minutes].
final class FixedFee extends AreaFee {
  const FixedFee({required this.amount, required this.minutes});

  final int amount;
  final int minutes;

  @override
  List<Object?> get props => [amount, minutes];
}

/// The restaurant tells the customer the fee by phone.
final class FeeByPhone extends AreaFee {
  const FeeByPhone({required this.minutes});

  /// Null when the time is not known either.
  final int? minutes;

  @override
  List<Object?> get props => [minutes];
}

/// A place the restaurant delivers to. The data layer checks every range.
final class DeliveryArea extends Equatable {
  const DeliveryArea({
    required this.id,
    required this.name,
    required this.group,
    required this.fee,
    required this.isOpen,
    required this.center,
    required this.limitKm,
  });

  final String id;
  final String name;
  final AreaGroup group;
  final AreaFee fee;

  /// Whether the restaurant delivers here now.
  final bool isOpen;
  final GeoLocation center;

  /// How far from [center] a location can be before it counts as far.
  final double limitKm;

  @override
  List<Object?> get props => [id, name, group, fee, isOpen, center, limitKm];
}
