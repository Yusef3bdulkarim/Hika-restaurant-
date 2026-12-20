import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../theme/hika_motion.dart';
import '../theme/hika_radii.dart';
import '../theme/hika_shadows.dart';
import '../theme/hika_spacing.dart';
import '../theme/theme_context.dart';
import 'hika_icon.dart';
import 'hika_icon_button.dart';

/// Shows a modal sheet with a handle, a [title], a close button and a
/// scrolling [child] (design `HO-C-Overlays`).
///
/// Without a [title] there is no header row and no close button: [child]
/// draws its own title as a header (design `M8-33-Optional`).
///
/// [header] (a search field) stays fixed between the title and the body. Like
/// [child], it brings its own padding.
///
/// It is at most 90 % of the screen high, and always that high with
/// [fillHeight], so it keeps its place while a list in it gets shorter. An open
/// keyboard takes its space from the body, inside the 90 %: pass a [context] of
/// the root navigator for a sheet with a field, as the shell hides the keyboard
/// from its tabs.
///
/// [bottom] (usually a large `HikaButton`) stays fixed in a bar under the body.
/// The bar grows with it.
/// Closes by the close button, a drag down, a scrim tap or back, and returns
/// what the sheet pops.
Future<T?> showHikaBottomSheet<T>(
  BuildContext context, {
  String? title,
  Widget? header,
  required Widget child,
  Widget? bottom,
  bool fillHeight = false,
}) => showModalBottomSheet<T>(
  context: context,
  // The body sets the height, as the values here are fixed at open. The empty
  // constraints drop the 640 max width of Material.
  isScrollControlled: true,
  constraints: const BoxConstraints(),
  barrierColor: context.colors.scrim,
  // The box, radius and shadow are drawn by the body; no clip so the
  // shadow shows.
  backgroundColor: Colors.transparent,
  elevation: 0,
  clipBehavior: Clip.none,
  sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
      ? AnimationStyle.noAnimation
      : const AnimationStyle(
          duration: HikaMotion.slowIn,
          reverseDuration: HikaMotion.slowOut,
        ),
  builder: (_) => _HikaBottomSheet(
    title: title,
    header: header,
    bottom: bottom,
    fillHeight: fillHeight,
    child: child,
  ),
);

class _HikaBottomSheet extends StatelessWidget {
  const _HikaBottomSheet({
    required this.title,
    required this.header,
    required this.bottom,
    required this.fillHeight,
    required this.child,
  });

  final String? title;
  final Widget? header;
  final Widget? bottom;
  final bool fillHeight;
  final Widget child;

  static const _maxHeightRatio = 0.9;
  static const _handleWidth = 36.0;
  static const _handleHeight = 4.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final header = this.header;
    final bottom = this.bottom;
    final title = this.title;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * _maxHeightRatio,
      ),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(HikaRadii.lg),
        ),
        boxShadow: HikaShadows.elevation2,
      ),
      child: SafeArea(
        top: false,
        // The sheet goes on behind the keyboard, its content stays above it.
        minimum: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: HikaSpacing.sm),
            // Decorative: drag works on the whole sheet, and screen readers
            // use the close button or back.
            Center(
              child: Container(
                width: _handleWidth,
                height: _handleHeight,
                decoration: BoxDecoration(
                  color: c.borderStrong,
                  borderRadius: BorderRadius.circular(HikaRadii.full),
                ),
              ),
            ),
            if (title != null)
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  start: HikaSpacing.lg,
                  end: HikaSpacing.xs,
                  top: HikaSpacing.sm,
                  bottom: HikaSpacing.xs,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        namesRoute: true,
                        child: Text(title, style: context.textStyles.h2),
                      ),
                    ),
                    HikaIconButton.bare(
                      icon: HikaIcons.close,
                      semanticLabel: AppLocalizations.of(context).sheetClose,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
            ?header,
            Flexible(
              fit: fillHeight ? FlexFit.tight : FlexFit.loose,
              child: SingleChildScrollView(child: child),
            ),
            if (bottom != null)
              Container(
                constraints: const BoxConstraints(
                  minHeight: HikaSpacing.fixedBottomBarHeight,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: HikaSpacing.screenMargin,
                  vertical: HikaSpacing.sm,
                ),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: c.border)),
                ),
                child: bottom,
              ),
          ],
        ),
      ),
    );
  }
}
