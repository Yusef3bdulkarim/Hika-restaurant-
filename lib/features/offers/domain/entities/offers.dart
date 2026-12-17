import 'package:equatable/equatable.dart';

import '../../../menu/domain/entities/menu_item.dart';
import 'promo_code.dart';

enum OfferFilter { all, codes, items }

/// One running offer.
sealed class Offer extends Equatable {
  const Offer({required this.lastDay, required this.daysLeft});

  /// The last day it runs, as a date only.
  final DateTime lastDay;

  /// Calendar days until [lastDay], 0 = ends today.
  final int daysLeft;
}

final class CodeOffer extends Offer {
  const CodeOffer({
    required this.code,
    required super.lastDay,
    required super.daysLeft,
  });

  final PromoCode code;

  @override
  List<Object> get props => [code, lastDay, daysLeft];
}

/// An [item] with an active discount. It may be sold out.
final class ItemOffer extends Offer {
  const ItemOffer({
    required this.item,
    required super.lastDay,
    required super.daysLeft,
  });

  final MenuItem item;

  @override
  List<Object> get props => [item, lastDay, daysLeft];
}

/// The offers in screen order. An offer is in one group only.
final class Offers extends Equatable {
  const Offers({required this.endingSoon, required this.all});

  /// «ينتهي قريبا»: available offers with few days left.
  final List<Offer> endingSoon;

  /// «كل العروض»: the rest, sold-out items last.
  final List<Offer> all;

  bool get isEmpty => endingSoon.isEmpty && all.isEmpty;

  @override
  List<Object> get props => [endingSoon, all];
}
