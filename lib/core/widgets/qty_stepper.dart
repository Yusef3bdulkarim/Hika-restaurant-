import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../theme/hika_radii.dart';
import '../theme/hika_spacing.dart';
import '../theme/theme_context.dart';
import '../utils/formatters.dart';
import 'hika_icon.dart';
import 'hika_pressable.dart';

/// `[+] count [−]` pill (design `HO-C-Controls`): cart rows, item sheet.
///
/// The caller owns [quantity]. A null callback disables its button.
/// At 1, [onRemove] turns minus into a red trash («حذف من السلة»);
/// without it, minus is disabled. At the maximum ([onIncrement] null),
/// [onMaxTap] keeps plus answering taps while it looks off.
/// Plus sits on the start (right in RTL).
/// The count is a live region, so screen readers hear «الكمية n» on change.
class QtyStepper extends StatelessWidget {
  /// 40 pill, each button 48 high to touch (cart row).
  const QtyStepper.compact({
    required this.quantity,
    required this.onIncrement,
    required this.onDecrement,
    this.onRemove,
    this.onMaxTap,
    super.key,
  }) : _size = _StepperSize.compact,
       assert(quantity >= 1, 'A stepper starts at 1');

  /// 52 pill, next to the fixed bottom button (item sheet).
  const QtyStepper.large({
    required this.quantity,
    required this.onIncrement,
    required this.onDecrement,
    this.onRemove,
    super.key,
  }) : _size = _StepperSize.large,
       onMaxTap = null,
       assert(quantity >= 1, 'A stepper starts at 1');

  /// 1 or more (asserted). When the last one is removed, the caller drops
  /// the stepper instead of passing 0.
  final int quantity;
  final VoidCallback? onIncrement;

  /// Used above 1.
  final VoidCallback? onDecrement;

  /// Used at 1, in place of minus.
  final VoidCallback? onRemove;

  /// Used when [onIncrement] is null, to say why plus is off.
  final VoidCallback? onMaxTap;
  final _StepperSize _size;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final count = formatNumber(quantity);
    final removing = quantity == 1 && onRemove != null;
    // The pill is drawn this much inside the touch height (4 when compact).
    final inset = (_size.touchHeight - _size.pillHeight) / 2;

    return Stack(
      children: [
        Positioned.fill(
          top: inset,
          bottom: inset,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(HikaRadii.full),
              border: Border.all(color: c.borderStrong),
            ),
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _StepButton(
              icon: HikaIcons.plus,
              label: l10n.qtyIncrease,
              color: onIncrement == null ? c.textDisabled : c.textPrimary,
              size: _size,
              onTap: onIncrement ?? onMaxTap,
            ),
            Semantics(
              liveRegion: true,
              label: l10n.qtyValue(count),
              excludeSemantics: true,
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: _size.countMinWidth),
                child: Text(
                  count,
                  textAlign: TextAlign.center,
                  style: context.textStyles.title.copyWith(
                    color: c.textPrimary,
                  ),
                ),
              ),
            ),
            if (removing)
              _StepButton(
                icon: HikaIcons.trash,
                label: l10n.qtyRemove,
                color: c.errorFg,
                size: _size,
                onTap: onRemove,
              )
            else
              _StepButton(
                icon: HikaIcons.minus,
                label: l10n.qtyDecrease,
                color: c.textPrimary,
                size: _size,
                onTap: quantity > 1 ? onDecrement : null,
              ),
          ],
        ),
      ],
    );
  }
}

/// One end of the pill. Disabled = null [onTap], drawn in `textDisabled`.
class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.size,
    required this.onTap,
  });

  final HikaIcons icon;
  final String label;
  final Color color;
  final _StepperSize size;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return HikaPressable(
      onTap: onTap,
      semanticLabel: label,
      builder: (context, _) => SizedBox(
        width: size.buttonWidth,
        height: size.touchHeight,
        child: Center(
          child: HikaIcon(
            icon,
            size: size.iconSize,
            color: onTap == null ? context.colors.textDisabled : color,
          ),
        ),
      ),
    );
  }
}

/// Sizes from `HO-C-Controls`.
enum _StepperSize {
  compact(
    pillHeight: 40,
    touchHeight: HikaSpacing.minTouchTarget,
    buttonWidth: 40,
    iconSize: 18,
    countMinWidth: 24,
  ),
  large(
    pillHeight: 52,
    touchHeight: 52,
    buttonWidth: 44,
    iconSize: 20,
    countMinWidth: 28,
  );

  const _StepperSize({
    required this.pillHeight,
    required this.touchHeight,
    required this.buttonWidth,
    required this.iconSize,
    required this.countMinWidth,
  });

  final double pillHeight;
  final double touchHeight;
  final double buttonWidth;
  final double iconSize;
  final double countMinWidth;
}
