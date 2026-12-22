import 'package:flutter/material.dart';

import '../theme/hika_colors.dart';
import '../theme/hika_radii.dart';
import '../theme/hika_spacing.dart';
import '../theme/theme_context.dart';
import 'hika_icon.dart';
import 'hika_link_button.dart';

/// Alert kinds (design `HO-C-Feedback`): [info] is for waiting and
/// information only, [error] always comes with the way out (an action).
enum InlineAlertTone {
  success,
  info,
  warning,
  error,
  neutral;

  ({Color background, Color foreground, Color icon, HikaIcons glyph}) _style(
    HikaColors c,
  ) => switch (this) {
    success => (
      background: c.successBg,
      foreground: c.successFg,
      icon: c.successFg,
      glyph: HikaIcons.success,
    ),
    info => (
      background: c.infoBg,
      foreground: c.infoFg,
      icon: c.infoFg,
      glyph: HikaIcons.info,
    ),
    warning => (
      background: c.warningBg,
      foreground: c.warningFg,
      icon: c.warningIcon,
      glyph: HikaIcons.warning,
    ),
    error => (
      background: c.errorBg,
      foreground: c.errorFg,
      icon: c.errorFg,
      glyph: HikaIcons.error,
    ),
    neutral => (
      background: c.surfaceMuted,
      foreground: c.textPrimary,
      icon: c.textSecondary,
      glyph: HikaIcons.info,
    ),
  };
}

/// A message inside the page: tone icon, [title], optional [message] and an
/// optional action link under the text. A second action
/// ([secondaryActionLabel], design `M5-16 carea`) sits next to the first and
/// wraps under it when the line is full; it needs the first one.
/// [icon] replaces the tone icon (e.g. `moon` for "closed now").
/// Read by screen readers when it appears.
class InlineAlert extends StatelessWidget {
  const InlineAlert({
    required this.tone,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    this.secondaryActionLabel,
    this.onSecondaryAction,
    this.icon,
    super.key,
  }) : assert(
         (actionLabel == null) == (onAction == null),
         'actionLabel and onAction go together',
       ),
       assert(
         (secondaryActionLabel == null) == (onSecondaryAction == null),
         'secondaryActionLabel and onSecondaryAction go together',
       ),
       assert(
         secondaryActionLabel == null || actionLabel != null,
         'a second action needs the first one',
       );

  final InlineAlertTone tone;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? secondaryActionLabel;
  final VoidCallback? onSecondaryAction;
  final HikaIcons? icon;

  static const _iconSize = 20.0;

  // Design value, off the 4 scale (also local in the radio card).
  static const _horizontalPadding = 14.0;

  @override
  Widget build(BuildContext context) {
    final style = tone._style(context.colors);
    final t = context.textStyles;
    final message = this.message;
    final actionLabel = this.actionLabel;
    final secondaryActionLabel = this.secondaryActionLabel;

    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: _horizontalPadding,
          vertical: HikaSpacing.md,
        ),
        decoration: BoxDecoration(
          color: style.background,
          borderRadius: BorderRadius.circular(HikaRadii.md),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: HikaSpacing.md,
          children: [
            HikaIcon(icon ?? style.glyph, size: _iconSize, color: style.icon),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    // A title alone is lighter (design: one-line alerts are 500).
                    style: (message == null ? t.label : t.labelStrong).copyWith(
                      color: style.foreground,
                    ),
                  ),
                  if (message != null)
                    Text(
                      message,
                      style: t.bodySmall.copyWith(color: style.foreground),
                    ),
                  if (actionLabel != null)
                    Wrap(
                      spacing: HikaSpacing.lg,
                      children: [
                        HikaLinkButton(
                          label: actionLabel,
                          onPressed: onAction,
                          padding: 0,
                        ),
                        if (secondaryActionLabel != null)
                          HikaLinkButton(
                            label: secondaryActionLabel,
                            onPressed: onSecondaryAction,
                            padding: 0,
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
