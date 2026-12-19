import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_link_button.dart';
import '../../../../core/widgets/hika_pressable.dart';
import '../../../menu/domain/entities/menu.dart';
import '../../domain/entities/cart_line.dart';
import '../../domain/entities/cart_preview.dart';
import '../../domain/utils/line_edit.dart';

/// The warning box under a cart line that is not billed (design `M5-15-Cart`,
/// alerts): why, the [fix] when there is one, and «إزالة». Read by screen readers
/// when it appears.
///
/// A billed line gets nothing, but leave the `alert` of `CartLineRow` null
/// then: the row spaces itself for any widget it gets.
class CartLineAlert extends StatelessWidget {
  const CartLineAlert({
    required this.line,
    required this.status,
    required this.menu,
    required this.onRemove,
    this.fix,
    this.onFix,
    super.key,
  }) : assert(fix == null || onFix != null, 'A fix needs its onFix');

  final CartLine line;
  final LineStatus status;

  /// The live menu, null until it is loaded.
  final Menu? menu;
  final VoidCallback onRemove;

  /// What the customer can change to keep the line, null when it can only be
  /// removed.
  final LineFix? fix;

  /// Called by the button of [fix].
  final VoidCallback? onFix;

  static const _iconSize = 18.0;

  // Design value, off the 4 scale.
  static const _topPadding = 10.0;
  static const _gap = 2.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = _text(l10n);
    if (text == null) return const SizedBox.shrink();

    final fix = this.fix;
    final c = context.colors;
    final t = context.textStyles;
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.only(top: _topPadding, bottom: _gap),
        decoration: BoxDecoration(
          color: c.warningBg,
          borderRadius: BorderRadius.circular(HikaRadii.md),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: _gap,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: HikaSpacing.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: HikaSpacing.sm,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: _gap),
                    child: HikaIcon(
                      HikaIcons.warning,
                      size: _iconSize,
                      color: c.warningIcon,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      text,
                      style: t.label.copyWith(color: c.warningFg),
                    ),
                  ),
                ],
              ),
            ),
            // The touch area reaches the box edge, the text lines up with the
            // icon.
            Wrap(
              spacing: HikaSpacing.sm,
              children: [
                if (fix != null)
                  HikaLinkButton(label: _fixLabel(l10n, fix), onPressed: onFix),
                HikaPressable(
                  onTap: onRemove,
                  builder: (context, _) => ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: HikaSpacing.minTouchTarget,
                      minHeight: HikaSpacing.minTouchTarget,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: HikaSpacing.md,
                      ),
                      child: Align(
                        widthFactor: 1,
                        heightFactor: 1,
                        child: Text(
                          l10n.cartRemoveLine,
                          style: t.labelStrong.copyWith(color: c.textPrimary),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _fixLabel(AppLocalizations l10n, LineFix fix) => switch (fix) {
    ChangeSize() => l10n.cartChangeSize,
    ChangePart(:final slotName?) => l10n.mealSlotChangeLabel(slotName),
    ChangePart(slotName: null) => l10n.mealSlotChange,
  };

  /// Null when the line is billed.
  String? _text(AppLocalizations l10n) => switch (status) {
    LineOk() || LinePriceChanged() => null,
    LineSoldOut() => switch (fix) {
      ChangeSize(:final out) => l10n.cartSizeOut(out.name),
      ChangePart() || null => switch (line) {
        ItemLine() => l10n.cartItemSoldOut,
        MealLine() => l10n.cartMealSoldOut,
      },
    },
    LineMealPartOut(:final outItemId) => switch (menu?.itemById(outItemId)) {
      final item? => l10n.cartMealPartOut(item.name),
      null => l10n.cartMealPartOutUnknown,
    },
    LineRemoved() => l10n.cartLineGone,
  };
}
