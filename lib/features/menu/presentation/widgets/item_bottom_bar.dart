import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_shadows.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_button.dart';
import '../../../../core/widgets/hika_pressable.dart';
import '../../../../core/widgets/qty_stepper.dart';
import '../../../cart/domain/entities/cart_line.dart';

/// The bar under the item page (design `M4-12`): the quantity stepper and
/// the add button with the live [total], «حفظ التعديل» when [isEdit]. While
/// flavors are [missing] the button turns soft, names what is left and calls
/// [onMissingTap] instead. At a large font the stepper sits above the button.
class ItemBottomBar extends StatelessWidget {
  const ItemBottomBar({
    required this.qty,
    required this.total,
    required this.missing,
    required this.onQtyChanged,
    required this.onAdd,
    required this.onMissingTap,
    this.isEdit = false,
    super.key,
  });

  /// 1 to [maxLineQty].
  final int qty;

  /// Already × [qty], in pounds.
  final int total;

  /// Flavors still to pick, 0 when none are missing.
  final int missing;

  /// Gets the new quantity.
  final ValueChanged<int> onQtyChanged;

  /// Null disables the button.
  final VoidCallback? onAdd;
  final VoidCallback onMissingTap;

  /// The page edits a cart line (design `M4-12-Edit`, `M4-13-Edit`).
  final bool isEdit;

  /// From this text scale up, the stepper goes above the button.
  static const stackedFromScale = 1.2;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final stacked =
        MediaQuery.textScalerOf(context).scale(1) >= stackedFromScale;
    final stepper = QtyStepper.large(
      quantity: qty,
      onIncrement: qty < maxLineQty ? () => onQtyChanged(qty + 1) : null,
      onDecrement: () => onQtyChanged(qty - 1),
    );
    final button = missing > 0
        ? _MissingButton(
            label: l10n.itemAddMissing(missing),
            onTap: onMissingTap,
          )
        : HikaButton.primary(
            label: isEdit ? l10n.itemSaveEdit : l10n.itemAddToCart,
            price: l10n.money(total),
            size: HikaButtonSize.large,
            onPressed: onAdd,
          );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.colors.background,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(HikaRadii.lg),
        ),
        boxShadow: HikaShadows.elevation2,
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          HikaSpacing.lg,
          HikaSpacing.md,
          HikaSpacing.lg,
          // The home indicator, or the design's 12 when there is none.
          MediaQuery.paddingOf(context).bottom
              .clamp(HikaSpacing.md, double.infinity),
        ),
        child: stacked
            ? Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: HikaSpacing.sm,
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: stepper,
                  ),
                  button,
                ],
              )
            : Row(
                spacing: HikaSpacing.md,
                children: [
                  stepper,
                  Expanded(child: button),
                ],
              ),
      ),
    );
  }
}

/// The add button while flavors are missing: soft, still tappable.
class _MissingButton extends StatelessWidget {
  const _MissingButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return HikaPressable(
      onTap: onTap,
      builder: (context, _) => Container(
        constraints: BoxConstraints(minHeight: HikaButtonSize.large.height),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: ShapeDecoration(
          color: c.primaryTint,
          shape: const StadiumBorder(),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: context.textStyles.bodySemibold.copyWith(color: c.primaryDeep),
        ),
      ),
    );
  }
}
