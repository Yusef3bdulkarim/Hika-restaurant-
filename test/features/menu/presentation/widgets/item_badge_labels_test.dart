import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/widgets/hika_badge.dart';
import 'package:hika_app/features/menu/domain/utils/menu_item_display.dart';
import 'package:hika_app/features/menu/presentation/widgets/item_badge_labels.dart';

void main() {
  group('itemBadgeTone', () {
    test('should be positive when the item is discounted', () {
      expect(itemBadgeTone(const DiscountBadge(20)), HikaBadgeTone.positive);
    });

    test('should be brand when the item is a best seller', () {
      expect(itemBadgeTone(const BestSellerBadge()), HikaBadgeTone.brand);
    });

    test('should be info when the item is new', () {
      expect(itemBadgeTone(const NewBadge()), HikaBadgeTone.info);
    });
  });
}
