import '../../../../core/utils/json_readers.dart';
import '../../domain/entities/home_banner.dart';

/// A `banners` doc, with its `order` kept for sorting. Throws
/// [FormatException] or [TypeError] on any bad or missing required field.
({HomeBanner banner, int order}) homeBannerFromJson(
  String id,
  Map<String, dynamic> json,
) {
  final banner = HomeBanner(
    id: id,
    title: readNonEmptyString(json, 'title'),
    target: _target(Map<String, dynamic>.from(json['target'] as Map)),
    imageUrl: json['imageUrl'] as String?,
  );
  return (banner: banner, order: readInt(json, 'order'));
}

BannerTarget _target(Map<String, dynamic> json) {
  return switch (json['type'] as String) {
    'item' => ItemBannerTarget(readNonEmptyString(json, 'id')),
    'meal' => MealBannerTarget(readNonEmptyString(json, 'id')),
    'category' => CategoryBannerTarget(readNonEmptyString(json, 'id')),
    'offers' => const OffersBannerTarget(),
    final type => throw FormatException('Unknown banner target type', type),
  };
}
