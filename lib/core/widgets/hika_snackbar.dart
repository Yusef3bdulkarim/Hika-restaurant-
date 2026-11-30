import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../theme/hika_motion.dart';
import '../theme/hika_radii.dart';
import '../theme/hika_shadows.dart';
import '../theme/hika_spacing.dart';
import '../theme/theme_context.dart';
import 'hika_icon.dart';
import 'hika_link_button.dart';

/// Snackbar kinds (design `HO-C-Feedback`): [plain] has no icon.
enum HikaSnackbarTone { plain, success, error }

/// Shows a short message floating above the bottom nav / fixed button bar
/// (design `HO-C-Feedback`). It replaces the current snackbar and hides after
/// 4 s, even with an action. Tapping the action hides it, then calls [onAction].
void showHikaSnackbar(
  BuildContext context,
  String message, {
  HikaSnackbarTone tone = HikaSnackbarTone.plain,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  assert(
    (actionLabel == null) == (onAction == null),
    'actionLabel and onAction go together',
  );
  _show(
    context,
    message,
    tone: tone,
    actionLabel: actionLabel,
    onAction: onAction,
    duration: const Duration(seconds: 4),
  );
}

/// [showHikaSnackbar] with a «تراجع» action, kept 6 s to give time to undo.
void showHikaUndoSnackbar(
  BuildContext context,
  String message,
  VoidCallback onUndo,
) => _show(
  context,
  message,
  tone: HikaSnackbarTone.plain,
  actionLabel: AppLocalizations.of(context).snackbarUndo,
  onAction: onUndo,
  duration: const Duration(seconds: 6),
);

void _show(
  BuildContext context,
  String message, {
  required HikaSnackbarTone tone,
  required String? actionLabel,
  required VoidCallback? onAction,
  required Duration duration,
}) {
  final messenger = ScaffoldMessenger.of(context);
  final reduceMotion = MediaQuery.disableAnimationsOf(context);
  // The action stays tappable while the snackbar animates out: fire once,
  // like Material's `SnackBarAction`.
  var fired = false;

  messenger
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        content: _HikaSnackbarBody(
          message: message,
          tone: tone,
          actionLabel: actionLabel,
          onAction: onAction == null
              ? null
              : () {
                  if (fired) return;
                  fired = true;
                  messenger.hideCurrentSnackBar(
                    reason: SnackBarClosedReason.action,
                  );
                  onAction();
                },
        ),
        duration: duration,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(
          HikaSpacing.screenMargin,
          0,
          HikaSpacing.screenMargin,
          HikaSpacing.sm,
        ),
        padding: EdgeInsets.zero,
        // The box, radius and shadow are drawn by the body; no clip so the
        // shadow shows.
        backgroundColor: Colors.transparent,
        elevation: 0,
        clipBehavior: Clip.none,
      ),
      snackBarAnimationStyle: reduceMotion
          ? AnimationStyle.noAnimation
          : const AnimationStyle(
              duration: HikaMotion.slowIn,
              reverseDuration: HikaMotion.slowOut,
            ),
    );
}

class _HikaSnackbarBody extends StatelessWidget {
  const _HikaSnackbarBody({
    required this.message,
    required this.tone,
    required this.actionLabel,
    required this.onAction,
  });

  final String message;
  final HikaSnackbarTone tone;
  final String? actionLabel;
  final VoidCallback? onAction;

  static const _minHeight = 56.0;
  static const _iconSize = 22.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final actionLabel = this.actionLabel;
    // Tint colors as the icon stroke, on the dark box.
    final icon = switch (tone) {
      HikaSnackbarTone.plain => null,
      HikaSnackbarTone.success => (
        glyph: HikaIcons.success,
        color: c.successBg,
      ),
      HikaSnackbarTone.error => (glyph: HikaIcons.error, color: c.errorBg),
    };

    return Container(
      constraints: const BoxConstraints(minHeight: _minHeight),
      padding: const EdgeInsetsDirectional.only(
        start: HikaSpacing.lg,
        end: HikaSpacing.xs,
        top: HikaSpacing.sm,
        bottom: HikaSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: c.textPrimary,
        borderRadius: BorderRadius.circular(HikaRadii.md),
        boxShadow: HikaShadows.elevation1,
      ),
      child: Row(
        spacing: HikaSpacing.sm,
        children: [
          if (icon != null)
            HikaIcon(icon.glyph, size: _iconSize, color: icon.color),
          Expanded(
            child: Text(
              message,
              style: context.textStyles.label.copyWith(color: c.onPrimary),
            ),
          ),
          if (actionLabel != null)
            HikaLinkButton(
              label: actionLabel,
              onPressed: onAction,
              onDark: true,
            ),
        ],
      ),
    );
  }
}
