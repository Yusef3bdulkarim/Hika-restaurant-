import 'package:equatable/equatable.dart';

/// A Home banner as the restaurant set it up. The price, the badge and the
/// fallback photo are not here: they come from the live menu.
final class HomeBanner extends Equatable {
  const HomeBanner({
    required this.id,
    required this.title,
    required this.target,
    this.imageUrl,
  });

  final String id;
  final String title;
  final BannerTarget target;

  /// The banner's own photo, null when it uses the photo of its target.
  final String? imageUrl;

  @override
  List<Object?> get props => [id, title, target, imageUrl];
}

/// What a banner opens.
sealed class BannerTarget extends Equatable {
  const BannerTarget();
}

final class ItemBannerTarget extends BannerTarget {
  const ItemBannerTarget(this.itemId);

  final String itemId;

  @override
  List<Object> get props => [itemId];
}

final class MealBannerTarget extends BannerTarget {
  const MealBannerTarget(this.mealId);

  final String mealId;

  @override
  List<Object> get props => [mealId];
}

final class CategoryBannerTarget extends BannerTarget {
  const CategoryBannerTarget(this.categoryId);

  final String categoryId;

  @override
  List<Object> get props => [categoryId];
}

/// The Offers page.
final class OffersBannerTarget extends BannerTarget {
  const OffersBannerTarget();

  @override
  List<Object> get props => [];
}
