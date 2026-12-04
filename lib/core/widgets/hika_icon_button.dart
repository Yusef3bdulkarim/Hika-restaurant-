import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../theme/hika_colors.dart';
import '../theme/hika_spacing.dart';
import '../theme/theme_context.dart';
import 'hika_icon.dart';
import 'hika_pressable.dart';
import 'hika_spinner.dart';

/// A round icon button (design `M1-Buttons`): a 40 circle in a 48 touch area.
///
/// - [HikaIconButton.neutral]: white with a border (back, close).
/// - [HikaIconButton.tint]: primary tint, filled primary when pressed (add to cart).
/// - [HikaIconButton.bare]: a 24 icon with nothing behind it (app bar, sheet
///   close, design `M1-Navigation`).
///
/// [semanticLabel] is required: the icon alone says nothing to a screen reader.
/// A null `onPressed` disables it. [isLoading] shows a spinner and ignores taps.
class HikaIconButton extends StatelessWidget {
  const HikaIconButton.neutral({
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    this.isLoading = false,
    super.key,
  }) : _look = _Look.neutral;

  const HikaIconButton.tint({
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    this.isLoading = false,
    super.key,
  }) : _look = _Look.tint;

  const HikaIconButton.bare({
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    super.key,
  }) : isLoading = false,
       _look = _Look.bare;

  final HikaIcons icon;
  final String semanticLabel;
  final VoidCallback? onPressed;
  final bool isLoading;
  final _Look _look;

  static const _circle = 40.0;
  static const _iconSize = 20.0;
  static const _spinnerSize = 18.0;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return HikaPressable(
      onTap: isLoading ? null : onPressed,
      semanticLabel: isLoading
          ? AppLocalizations.of(context).buttonLoading(semanticLabel)
          : semanticLabel,
      builder: (context, pressed) {
        final c = context.colors;
        if (_look == _Look.bare) {
          return SizedBox.square(
            dimension: HikaSpacing.minTouchTarget,
            child: Center(
              child: HikaIcon(
                icon,
                color: enabled ? c.textPrimary : c.textDisabled,
              ),
            ),
          );
        }
        final style = _IconButtonStyle.of(
          c,
          tint: _look == _Look.tint,
          enabled: enabled,
          pressed: pressed,
        );
        return SizedBox.square(
          dimension: HikaSpacing.minTouchTarget,
          child: Center(
            child: Container(
              width: _circle,
              height: _circle,
              alignment: Alignment.center,
              decoration: ShapeDecoration(
                color: style.background,
                shape: CircleBorder(
                  side: style.border == null
                      ? BorderSide.none
                      : BorderSide(color: style.border!),
                ),
              ),
              child: isLoading
                  ? HikaSpinner(size: _spinnerSize, color: style.foreground)
                  : HikaIcon(icon, size: _iconSize, color: style.foreground),
            ),
          ),
        );
      },
    );
  }
}

enum _Look { neutral, tint, bare }

/// Colors for one look in one state (table in `04-buttons_inputs.md`).
class _IconButtonStyle {
  const _IconButtonStyle({
    required this.background,
    required this.foreground,
    this.border,
  });

  factory _IconButtonStyle.of(
    HikaColors c, {
    required bool tint,
    required bool enabled,
    required bool pressed,
  }) {
    return switch ((tint: tint, enabled: enabled)) {
      (tint: _, enabled: false) => _IconButtonStyle(
        background: c.surfaceMuted,
        foreground: c.textDisabled,
      ),
      (tint: false, enabled: true) => _IconButtonStyle(
        background: pressed ? c.surfaceMuted : c.surface,
        foreground: c.textPrimary,
        border: c.border,
      ),
      (tint: true, enabled: true) => _IconButtonStyle(
        background: pressed ? c.primary : c.primaryTint,
        foreground: pressed ? c.onPrimary : c.primaryDeep,
      ),
    };
  }

  final Color background;
  final Color foreground;
  final Color? border;
}
