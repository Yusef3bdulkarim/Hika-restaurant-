import 'package:equatable/equatable.dart';

import '../entities/menu_item.dart';

/// The price a card shows: [oldPrice] is the price before an active discount,
/// [startsFrom] marks the lowest of several sizes.
typedef PriceTag = ({int price, int? oldPrice, bool startsFrom});

/// [price] after [percent] off, rounded down to a whole pound (E1).
int discountedPrice(int price, int percent) => price * (100 - percent) ~/ 100;

/// The one badge a card shows.
sealed class ItemBadge extends Equatable {
  const ItemBadge();

  @override
  List<Object> get props => [];
}

final class DiscountBadge extends ItemBadge {
  const DiscountBadge(this.percent);

  final int percent;

  @override
  List<Object> get props => [percent];
}

final class NewBadge extends ItemBadge {
  const NewBadge();
}

final class BestSellerBadge extends ItemBadge {
  const BestSellerBadge();
}

extension MenuItemDisplay on MenuItem {
  /// The discount while `now` is before its end, else null.
  ItemDiscount? discountAt(DateTime now) {
    final d = discount;
    return d != null && now.isBefore(d.endsAt) ? d : null;
  }

  /// The fixed price, or the lowest available size. When every size is sold
  /// out, the lowest size (the card shows sold out anyway).
  PriceTag priceAt(DateTime now) {
    final available = sizes.where((s) => !s.soldOut);
    final pool = available.isEmpty ? sizes : available;
    final base = sizes.isEmpty
        ? price!
        : pool.map((s) => s.price).reduce((a, b) => a < b ? a : b);
    final active = discountAt(now);
    return (
      price: active == null ? base : discountedPrice(base, active.percent),
      oldPrice: active == null ? null : base,
      startsFrom: sizes.length > 1,
    );
  }

  /// Priority: discount, then new, then best seller.
  ItemBadge? badgeAt(DateTime now) {
    final active = discountAt(now);
    if (active != null) return DiscountBadge(active.percent);
    if (isNew) return const NewBadge();
    if (isBestSeller) return const BestSellerBadge();
    return null;
  }

  bool get isSoldOut =>
      soldOut || (sizes.isNotEmpty && sizes.every((s) => s.soldOut));

  /// Whether the Menu `+` opens the details page instead of adding (P2).
  /// Add-ons alone do not.
  bool get opensDetails => sizes.length > 1 || flavors != null;
}

/// Available items first, sold out last; order kept inside each group.
List<MenuItem> soldOutLast(List<MenuItem> items) => [
  ...items.where((i) => !i.isSoldOut),
  ...items.where((i) => i.isSoldOut),
];
