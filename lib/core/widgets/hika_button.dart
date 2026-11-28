import 'package:flutter/material.dart';

import '../theme/hika_colors.dart';
import '../theme/hika_spacing.dart';
import '../theme/theme_context.dart';
import 'hika_icon.dart';
import 'hika_pressable.dart';

enum HikaButtonVariant { primary, secondary, text, danger }

/// Height: [large] 52 for fixed bottom buttons, [medium] 48 everywhere else.
enum HikaButtonSize {
  large(52),
  medium(48);

  const HikaButtonSize(this.height);

  final double height;
}

/// The app's text button (design `M1-Buttons`).
///
/// - [HikaButton.primary] and [HikaButton.secondary] fill the width they get.
/// - [HikaButton.text] and [HikaButton.danger] hug their label and are always 48.
///
/// A null `onPressed` disables it. A [disabledReason] is then shown under it
/// and read by screen readers as the button's hint.
class HikaButton extends StatelessWidget {
  const HikaButton.primary({
    required this.label,
    required this.onPressed,
    this.size = HikaButtonSize.medium,
    this.disabledReason,
    super.key,
  }) : variant = HikaButtonVariant.primary,
       icon = null;

  const HikaButton.secondary({
    required this.label,
    required this.onPressed,
    this.size = HikaButtonSize.medium,
    this.disabledReason,
    super.key,
  }) : variant = HikaButtonVariant.secondary,
       icon = null;

  const HikaButton.text({
    required this.label,
    required this.onPressed,
    this.disabledReason,
    super.key,
  }) : variant = HikaButtonVariant.text,
       size = HikaButtonSize.medium,
       icon = null;

  const HikaButton.danger({
    required this.label,
    required this.onPressed,
    this.icon,
    this.disabledReason,
    super.key,
  }) : variant = HikaButtonVariant.danger,
       size = HikaButtonSize.medium;

  final String label;
  final VoidCallback? onPressed;
  final HikaButtonVariant variant;
  final HikaButtonSize size;
  final HikaIcons? icon;
  final String? disabledReason;

  // Design values with no spacing token: label ↔ reason, icon ↔ label.
  static const _gap = 6.0;
  static const _iconSize = 20.0;

  bool get _fillsWidth =>
      variant == HikaButtonVariant.primary ||
      variant == HikaButtonVariant.secondary;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final reason = enabled ? null : disabledReason;

    final button = HikaPressable(
      onTap: onPressed,
      semanticHint: reason,
      builder: (context, pressed) => _ButtonBody(
        label: label,
        icon: icon,
        height: size.height,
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
        const SizedBox(height: _gap),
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
    required this.icon,
    required this.height,
    required this.style,
  });

  final String label;
  final HikaIcons? icon;
  final double height;
  final _ButtonStyle style;

  @override
  Widget build(BuildContext context) {
    final icon = this.icon;
    return Container(
      // minHeight, not height: a long label at a large font scale wraps instead of overflowing.
      constraints: BoxConstraints(minHeight: height),
      padding: const EdgeInsets.symmetric(horizontal: HikaSpacing.lg),
      decoration: ShapeDecoration(
        color: style.background,
        shape: StadiumBorder(
          side: style.border == null
              ? BorderSide.none
              : BorderSide(color: style.border!),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            HikaIcon(icon, size: HikaButton._iconSize, color: style.foreground),
            const SizedBox(width: HikaButton._gap),
          ],
          Flexible(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: context.textStyles.bodyStrong.copyWith(
                fontWeight: FontWeight.w600,
                color: style.foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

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
    };
  }

  final Color background;
  final Color foreground;
  final Color? border;
}
