import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../theme/hika_colors.dart';
import '../theme/hika_motion.dart';
import '../theme/hika_spacing.dart';
import '../theme/theme_context.dart';
import 'hika_icon.dart';
import 'hika_pressable.dart';
import 'hika_spinner.dart';

enum HikaButtonVariant {
  primary,
  secondary,
  text,
  danger,
  dangerTonal,
  inverse,
}

/// Height: [large] 52 for fixed bottom buttons, [medium] 48 everywhere else.
enum HikaButtonSize {
  large(52, spinner: 22),
  medium(48, spinner: 20);

  const HikaButtonSize(this.height, {required this.spinner});

  final double height;
  final double spinner;
}

/// The app's text button (design `M1-Buttons`).
///
/// - [HikaButton.primary], [HikaButton.secondary], [HikaButton.dangerTonal] and
///   [HikaButton.inverse] fill the width they get. [HikaButton.dangerTonal] is
///   the destructive action of a dialog (design `HO-C-Overlays`).
///   [HikaButton.inverse] is the main action on a `primary` page (design
///   `M2-02-Welcome-F`).
/// - [HikaButton.text] and [HikaButton.danger] hug their label and are always 48.
///
/// A null `onPressed` disables it. A [disabledReason] is then shown under it
/// and read by screen readers as the button's hint.
///
/// [HikaButton.secondary] and [HikaButton.danger] can lead with an [icon].
///
/// [isLoading] swaps the label for a spinner at the same width and ignores taps.
/// [HikaButton.primary] can show a [price] (already formatted with `l10n.money`)
/// after the label. A price change fades over [HikaMotion.base].
class HikaButton extends StatelessWidget {
  const HikaButton.primary({
    required this.label,
    required this.onPressed,
    this.size = HikaButtonSize.medium,
    this.isLoading = false,
    this.price,
    this.disabledReason,
    super.key,
  }) : variant = HikaButtonVariant.primary,
       icon = null;

  const HikaButton.secondary({
    required this.label,
    required this.onPressed,
    this.size = HikaButtonSize.medium,
    this.icon,
    this.isLoading = false,
    this.disabledReason,
    super.key,
  }) : variant = HikaButtonVariant.secondary,
       price = null;

  const HikaButton.text({
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.disabledReason,
    super.key,
  }) : variant = HikaButtonVariant.text,
       size = HikaButtonSize.medium,
       icon = null,
       price = null;

  const HikaButton.danger({
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.disabledReason,
    super.key,
  }) : variant = HikaButtonVariant.danger,
       size = HikaButtonSize.medium,
       price = null;

  const HikaButton.dangerTonal({
    required this.label,
    required this.onPressed,
    this.size = HikaButtonSize.medium,
    this.isLoading = false,
    this.disabledReason,
    super.key,
  }) : variant = HikaButtonVariant.dangerTonal,
       icon = null,
       price = null;

  const HikaButton.inverse({
    required this.label,
    required this.onPressed,
    this.size = HikaButtonSize.medium,
    this.isLoading = false,
    super.key,
  }) : variant = HikaButtonVariant.inverse,
       icon = null,
       price = null,
       // The reason text is textSecondary, unreadable on a primary page.
       disabledReason = null;

  final String label;
  final VoidCallback? onPressed;
  final HikaButtonVariant variant;
  final HikaButtonSize size;
  final HikaIcons? icon;
  final bool isLoading;
  final String? price;
  final String? disabledReason;

  static const _iconSize = 20.0;

  bool get _fillsWidth =>
      variant == HikaButtonVariant.primary ||
      variant == HikaButtonVariant.secondary ||
      variant == HikaButtonVariant.dangerTonal ||
      variant == HikaButtonVariant.inverse;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final reason = enabled || isLoading ? null : disabledReason;
    final price = this.price;
    final text = price == null
        ? label
        : AppLocalizations.of(context).buttonWithPrice(label, price);

    final button = HikaPressable(
      onTap: isLoading ? null : onPressed,
      semanticLabel: isLoading
          ? AppLocalizations.of(context).buttonLoading(label)
          : null,
      semanticHint: reason,
      builder: (context, pressed) => _ButtonBody(
        text: text,
        icon: icon,
        size: size,
        isLoading: isLoading,
        spinnerTrackOpacity: variant == HikaButtonVariant.primary ? 0.3 : 0.2,
        style: _ButtonStyle.of(context.colors, variant, enabled, pressed),
      ),
    );

    if (reason == null) return _fillsWidth ? _fullWidth(button) : button;

    final reasonText = ExcludeSemantics(
      // Already read as the button's hint.
      child: Padding(
        padding: _fillsWidth
            ? EdgeInsets.zero
            : const EdgeInsets.symmetric(horizontal: HikaSpacing.lg),
        child: Text(
          reason,
          textAlign: _fillsWidth ? TextAlign.center : TextAlign.start,
          style: context.textStyles.caption.copyWith(
            color: context.colors.textSecondary,
          ),
        ),
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: _fillsWidth
          ? CrossAxisAlignment.stretch
          : CrossAxisAlignment.start,
      children: [
        button,
        const SizedBox(height: HikaSpacing.inline),
        reasonText,
      ],
    );
  }

  Widget _fullWidth(Widget child) =>
      SizedBox(width: double.infinity, child: child);
}

class _ButtonBody extends StatelessWidget {
  const _ButtonBody({
    required this.text,
    required this.icon,
    required this.size,
    required this.isLoading,
    required this.spinnerTrackOpacity,
    required this.style,
  });

  final String text;
  final HikaIcons? icon;
  final HikaButtonSize size;
  final bool isLoading;
  final double spinnerTrackOpacity;
  final _ButtonStyle style;

  @override
  Widget build(BuildContext context) {
    final icon = this.icon;
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          HikaIcon(icon, size: HikaButton._iconSize, color: style.foreground),
          const SizedBox(width: HikaSpacing.inline),
        ],
        Flexible(
          child: AnimatedSwitcher(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : HikaMotion.base,
            child: Text(
              text,
              // A new key per text, so a price change fades instead of snapping.
              key: ValueKey(text),
              textAlign: TextAlign.center,
              style: context.textStyles.bodySemibold.copyWith(
                color: style.foreground,
              ),
            ),
          ),
        ),
      ],
    );

    return Container(
      // minHeight, not height: a long label at a large font scale wraps instead of overflowing.
      constraints: BoxConstraints(minHeight: size.height),
      padding: const EdgeInsets.symmetric(horizontal: HikaSpacing.lg),
      decoration: ShapeDecoration(
        color: style.background,
        shape: StadiumBorder(
          side: style.border == null
              ? BorderSide.none
              : BorderSide(color: style.border!),
        ),
      ),
      // The hidden label keeps its space, so the width doesn't jump while loading.
      child: Stack(
        alignment: Alignment.center,
        children: [
          Opacity(opacity: isLoading ? 0 : 1, child: content),
          if (isLoading)
            HikaSpinner(
              size: size.spinner,
              color: style.foreground,
              trackOpacity: spinnerTrackOpacity,
            ),
        ],
      ),
    );
  }
}

/// Border alpha of a disabled [HikaButton.inverse] (design `M2-08-Phone`).
const _inverseDisabledBorderAlpha = 0.18;

/// Colors for one variant in one state (table in `04-buttons_inputs.md`).
class _ButtonStyle {
  const _ButtonStyle({
    required this.background,
    required this.foreground,
    this.border,
  });

  factory _ButtonStyle.of(
    HikaColors c,
    HikaButtonVariant variant,
    bool enabled,
    bool pressed,
  ) {
    return switch (variant) {
      HikaButtonVariant.primary when !enabled => _ButtonStyle(
        background: c.surfaceMuted,
        foreground: c.textDisabled,
      ),
      HikaButtonVariant.primary => _ButtonStyle(
        background: pressed ? c.primaryPressed : c.primary,
        foreground: c.onPrimary,
      ),
      HikaButtonVariant.secondary when !enabled => _ButtonStyle(
        background: c.surface,
        foreground: c.textDisabled,
        border: c.border,
      ),
      HikaButtonVariant.secondary => _ButtonStyle(
        background: pressed ? c.surfaceMuted : c.surface,
        foreground: c.textPrimary,
        border: c.borderStrong,
      ),
      HikaButtonVariant.text when !enabled => _ButtonStyle(
        background: Colors.transparent,
        foreground: c.textDisabled,
      ),
      HikaButtonVariant.text => _ButtonStyle(
        background: pressed ? c.primaryTint : Colors.transparent,
        foreground: c.primaryDeep,
      ),
      HikaButtonVariant.danger when !enabled => _ButtonStyle(
        background: Colors.transparent,
        foreground: c.textDisabled,
      ),
      HikaButtonVariant.danger => _ButtonStyle(
        background: pressed ? c.errorBg : Colors.transparent,
        foreground: c.errorFg,
      ),
      HikaButtonVariant.dangerTonal when !enabled => _ButtonStyle(
        background: c.surfaceMuted,
        foreground: c.textDisabled,
      ),
      // No pressed color in the design: the press scale is the feedback.
      HikaButtonVariant.dangerTonal => _ButtonStyle(
        background: c.errorBg,
        foreground: c.errorFg,
      ),
      // Dark and outlined so it reads as off on the primary page (`M2-08`).
      HikaButtonVariant.inverse when !enabled => _ButtonStyle(
        background: c.primaryDeep,
        foreground: c.textDisabled,
        border: c.background.withValues(alpha: _inverseDisabledBorderAlpha),
      ),
      HikaButtonVariant.inverse => _ButtonStyle(
        background: pressed ? c.primaryTint : c.surface,
        foreground: c.primary,
      ),
    };
  }

  final Color background;
  final Color foreground;
  final Color? border;
}
