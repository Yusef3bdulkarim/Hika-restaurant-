import '../../../menu/domain/entities/menu_item.dart';
import '../../../menu/domain/utils/menu_item_display.dart';
import '../entities/offers.dart';
import '../entities/promo_code.dart';
import 'days_left.dart';

/// The most days left for an offer to be «ينتهي قريبا» (assumption 8).
const endingSoonDays = 3;

/// The offers running at [now] (assumptions 7-10). [items] is the whole
/// menu in menu order: items with no active discount are left out.
///
/// Each group is sorted by end time; same end → codes first, then the given
/// order. Sold-out items go to the end of [Offers.all] whatever their end.
Offers buildOffers({
  required List<PromoCode> codes,
  required List<MenuItem> items,
  required DateTime now,
  required OfferFilter filter,
}) {
  final running = <_Running>[
    if (filter != OfferFilter.items)
      for (final code in codes)
        if (now.isBefore(code.endsAt))
          (
            offer: CodeOffer(
              code: code,
              lastDay: lastDayOf(code.endsAt),
              daysLeft: daysLeft(endsAt: code.endsAt, now: now),
            ),
            endsAt: code.endsAt,
            soldOut: false,
          ),
    if (filter != OfferFilter.codes)
      for (final item in items)
        if (item.discountAt(now) case final discount?)
          (
            offer: ItemOffer(
              item: item,
              lastDay: lastDayOf(discount.endsAt),
              daysLeft: daysLeft(endsAt: discount.endsAt, now: now),
            ),
            endsAt: discount.endsAt,
            soldOut: item.isSoldOut,
          ),
  ];

  final endingSoon = <Offer>[];
  final later = <Offer>[];
  final soldOut = <Offer>[];
  for (final entry in _byEnd(running)) {
    final group = entry.soldOut
        ? soldOut
        : entry.offer.daysLeft <= endingSoonDays
        ? endingSoon
        : later;
    group.add(entry.offer);
  }
  return Offers(endingSoon: endingSoon, all: [...later, ...soldOut]);
}

typedef _Running = ({Offer offer, DateTime endsAt, bool soldOut});

/// `List.sort` is not stable, so the index keeps the order on a tie.
List<_Running> _byEnd(List<_Running> running) {
  final indexed = running.indexed.toList()
    ..sort((a, b) {
      final byEnd = a.$2.endsAt.compareTo(b.$2.endsAt);
      return byEnd != 0 ? byEnd : a.$1.compareTo(b.$1);
    });
  return [for (final (_, entry) in indexed) entry];
}
