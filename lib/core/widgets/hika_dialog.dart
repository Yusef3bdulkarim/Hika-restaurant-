import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';

import '../theme/hika_radii.dart';
import '../theme/hika_shadows.dart';
import '../theme/hika_spacing.dart';
import '../theme/theme_context.dart';
import 'hika_button.dart';

/// Asks the user to confirm an irreversible action (design `HO-C-Overlays`).
///
/// [actionLabel] and [cancelLabel] are verbs, never «نعم / لا». The action is
/// on top: [HikaButton.dangerTonal] when [destructive], else
/// [HikaButton.primary]; cancel is [HikaButton.secondary] under it.
///
/// Returns `true` when the action is tapped and `false` on cancel. System back
/// returns [backResult]: `true` when the action is the safe choice. Tapping the
/// scrim does nothing.
Future<bool> showHikaDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String actionLabel,
  required String cancelLabel,
  bool destructive = false,
  bool backResult = false,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    barrierColor: context.colors.scrim,
    animationStyle: MediaQuery.disableAnimationsOf(context)
        ? AnimationStyle.noAnimation
        : null,
    builder: (_) => _HikaDialog(
      title: title,
      message: message,
      actionLabel: actionLabel,
      cancelLabel: cancelLabel,
      destructive: destructive,
    ),
  );
  return confirmed ?? backResult;
}

class _HikaDialog extends StatelessWidget {
  const _HikaDialog({
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.cancelLabel,
    required this.destructive,
  });

  final String title;
  final String message;
  final String actionLabel;
  final String cancelLabel;
  final bool destructive;

  /// Text to buttons (off the spacing scale, from the design).
  static const _textToButtons = 20.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final styles = context.textStyles;
    void close(bool confirmed) => Navigator.of(context).pop(confirmed);

    return Dialog(
      insetPadding: const EdgeInsets.all(HikaSpacing.xl),
      semanticsRole: SemanticsRole.alertDialog,
      // The box, radius and shadow are drawn below; no clip so the shadow shows.
      backgroundColor: Colors.transparent,
      elevation: 0,
      clipBehavior: Clip.none,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(HikaRadii.lg),
          boxShadow: HikaShadows.elevation2,
        ),
        // Scrolls only when big text does not fit the screen.
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(HikaSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                namesRoute: true,
                child: Text(title, style: styles.h2),
              ),
              const SizedBox(height: HikaSpacing.sm),
              Text(
                message,
                style: styles.body.copyWith(color: c.textSecondary),
              ),
              const SizedBox(height: _textToButtons),
              if (destructive)
                HikaButton.dangerTonal(
                  label: actionLabel,
                  onPressed: () => close(true),
                  size: HikaButtonSize.large,
                )
              else
                HikaButton.primary(
                  label: actionLabel,
                  onPressed: () => close(true),
                  size: HikaButtonSize.large,
                ),
              const SizedBox(height: HikaSpacing.sm),
              HikaButton.secondary(
                label: cancelLabel,
                onPressed: () => close(false),
                size: HikaButtonSize.large,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
