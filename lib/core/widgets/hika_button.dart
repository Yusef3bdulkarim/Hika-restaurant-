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
/// [HikaButton.primary], [HikaButton.secondary] and [HikaButton.danger] can lead
/// with an [icon], but not next to a price.
///
/// [isLoading] swaps the label for a spinner at the same width and ignores taps.
/// On [HikaButton.primary] and [HikaButton.secondary] a [loadingLabel] («جار
/// الحفظ») is then shown next to the spinner and read in place of the label.
/// It is centered and a [price] is hidden with the label (design
/// `M5-16-Checkout` `sending`).
/// [HikaButton.primary] can show a [price] (already formatted with `l10n.money`):
/// the label then sits at the start and the price at the end. A price change
/// fades over [HikaMotion.base]. While the price is not known yet,
/// [priceLoading] keeps the label at the start with nothing at the end.
class HikaButton extends StatelessWidget {
  const HikaButton.primary({
    required this.label,
    required this.onPressed,
    this.size = HikaButtonSize.medium,
    this.icon,
    this.isLoading = false,
    this.loadingLabel,
    this.price,
    this.priceLoading = false,
    this.disabledReason,
    super.key,
  }) : assert(price == null || !priceLoading, 'A loading price is null'),
       assert(
         icon == null || (price == null && !priceLoading),
         'No icon next to a price',
       ),
       variant = HikaButtonVariant.primary;

  const HikaButton.secondary({
    required this.label,
    required this.onPressed,
    this.size = HikaButtonSize.medium,
    this.icon,
    this.isLoading = false,
    this.loadingLabel,
    this.disabledReason,
    super.key,
  }) : variant = HikaButtonVariant.secondary,
       price = null,
       priceLoading = false;

  const HikaButton.text({
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.disabledReason,
    super.key,
  }) : variant = HikaButtonVariant.text,
       loadingLabel = null,
       size = HikaButtonSize.medium,
       icon = null,
       price = null,
       priceLoading = false;

  const HikaButton.danger({
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.disabledReason,
    super.key,
  }) : variant = HikaButtonVariant.danger,
       loadingLabel = null,
       size = HikaButtonSize.medium,
       price = null,
       priceLoading = false;

  const HikaButton.dangerTonal({
    required this.label,
    required this.onPressed,
    this.size = HikaButtonSize.medium,
    this.isLoading = false,
    this.disabledReason,
    super.key,
  }) : variant = HikaButtonVariant.dangerTonal,
       loadingLabel = null,
       icon = null,
       price = null,
       priceLoading = false;

  const HikaButton.inverse({
    required this.label,
    required this.onPressed,
    this.size = HikaButtonSize.medium,
    this.isLoading = false,
    super.key,
  }) : variant = HikaButtonVariant.inverse,
       loadingLabel = null,
       icon = null,
       price = null,
       priceLoading = false,
       // The reason text is textSecondary, unreadable on a primary page.
       disabledReason = null;

  final String label;
  final VoidCallback? onPressed;
  final HikaButtonVariant variant;
  final HikaButtonSize size;
  final HikaIcons? icon;
  final bool isLoading;
  final String? loadingLabel;
  final String? price;
  final bool priceLoading;
  final String? disabledReason;

  static const _iconSize = 20.0;

  /// Side padding with a price, off the 4 scale (design `M4-12`): next to the
  /// stepper on a 360 wide screen, the label and a 3 digit price fit one line.
  static const _pricePadding = 14.0;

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
    final l10n = AppLocalizations.of(context);

    final button = HikaPressable(
      onTap: isLoading ? null : onPressed,
      semanticLabel: isLoading
          ? loadingLabel ?? l10n.buttonLoading(label)
          : price == null
          ? null
          : l10n.buttonWithPrice(label, price),
      semanticHint: reason,
      builder: (context, pressed) => _ButtonBody(
        label: label,
        price: price,
        priceAtEnd: price != null || priceLoading,
        icon: icon,
        size: size,
        isLoading: isLoading,
        loadingLabel: loadingLabel,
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
    required this.label,
    required this.price,
    required this.priceAtEnd,
    required this.icon,
    required this.size,
    required this.isLoading,
    required this.loadingLabel,
    required this.spinnerTrackOpacity,
    required this.style,
  });

  final String label;
  final String? price;

  /// Label at the start and [price] (null = empty place) at the end,
  /// instead of a centered label.
  final bool priceAtEnd;
  final HikaIcons? icon;
  final HikaButtonSize size;
  final bool isLoading;
  final String? loadingLabel;
  final double spinnerTrackOpacity;
  final _ButtonStyle style;

  @override
  Widget build(BuildContext context) {
    final icon = this.icon;
    final price = this.price;
    final loadingLabel = this.loadingLabel;
    final content = Row(
      mainAxisSize: priceAtEnd ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: priceAtEnd
          ? MainAxisAlignment.spaceBetween
          : MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          HikaIcon(icon, size: HikaButton._iconSize, color: style.foreground),
          const SizedBox(width: HikaSpacing.inline),
        ],
        Flexible(
          child: _FadingText(
            label,
            color: style.foreground,
            textAlign: priceAtEnd ? TextAlign.start : TextAlign.center,
            alignment: priceAtEnd
                ? AlignmentDirectional.centerStart
                : Alignment.center,
          ),
        ),
        if (price != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(
              start: HikaSpacing.inline,
            ),
            child: _FadingText(
              price,
              color: style.foreground,
              textAlign: TextAlign.end,
              alignment: AlignmentDirectional.centerEnd,
            ),
          ),
      ],
    );

    return Container(
      // minHeight, not height: a long label at a large font scale wraps instead of overflowing.
      constraints: BoxConstraints(minHeight: size.height),
      padding: EdgeInsets.symmetric(
        horizontal: priceAtEnd ? HikaButton._pricePadding : HikaSpacing.lg,
      ),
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
          if (isLoading && loadingLabel != null)
            _LoadingLabel(
              loadingLabel,
              color: style.loadingLabel ?? style.foreground,
              spinnerColor: style.loadingSpinner ?? style.foreground,
              spinnerTrackOpacity: spinnerTrackOpacity,
            )
          else if (isLoading)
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

/// The spinner with a text next to it (design `M2-07C-Address`). The spinner
/// takes the place of a leading icon, so it has the icon's size.
class _LoadingLabel extends StatelessWidget {
  const _LoadingLabel(
    this.text, {
    required this.color,
    required this.spinnerColor,
    required this.spinnerTrackOpacity,
  });

  final String text;
  final Color color;
  final Color spinnerColor;
  final double spinnerTrackOpacity;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: HikaSpacing.sm,
      children: [
        HikaSpinner(
          size: HikaButton._iconSize,
          color: spinnerColor,
          trackOpacity: spinnerTrackOpacity,
        ),
        Flexible(
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: context.textStyles.bodySemibold.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}

/// A button text that fades to its new value, staying on its [alignment] side.
class _FadingText extends StatelessWidget {
  const _FadingText(
    this.text, {
    required this.color,
    required this.textAlign,
    required this.alignment,
  });

  final String text;
  final Color color;
  final TextAlign textAlign;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : HikaMotion.base,
      layoutBuilder: (current, previous) =>
          Stack(alignment: alignment, children: [...previous, ?current]),
      child: Text(
        text,
        // A new key per text, so a change fades instead of snapping.
        key: ValueKey(text),
        textAlign: textAlign,
        style: context.textStyles.bodySemibold.copyWith(color: color),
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
    this.loadingLabel,
    this.loadingSpinner,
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
        loadingLabel: c.textSecondary,
        loadingSpinner: c.primary,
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

  /// Colors of the loading label and its spinner, null = [foreground].
  final Color? loadingLabel;
  final Color? loadingSpinner;
}
