import '../../../menu/domain/utils/menu_item_display.dart';
import '../entities/offers.dart';

/// The one offer the empty cart shows (J11): the code that ends first, or
/// with no code the available item that ends first. Null when there is neither.
///
/// [offers] holds every running offer, each group already sorted by end time.
Offer? featuredOffer(Offers offers) {
  final byEnd = [...offers.endingSoon, ...offers.all];
  return byEnd.whereType<CodeOffer>().firstOrNull ??
      byEnd.whereType<ItemOffer>().where((o) => !o.item.isSoldOut).firstOrNull;
}
