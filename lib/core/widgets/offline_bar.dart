import 'package:flutter/material.dart';

import '../theme/hika_radii.dart';
import '../theme/hika_spacing.dart';
import '../theme/theme_context.dart';
import 'hika_icon.dart';

/// "No internet, this is the saved copy" (design `HO-C-Feedback`). Sits under
/// the app bar, above content that still works. Read by screen readers when
/// it appears.
class OfflineBar extends StatelessWidget {
  const OfflineBar({required this.message, super.key});

  final String message;

  static const _iconSize = 18.0;

  // Design value, off the 4 scale (also local in the inline alert).
  static const _horizontalPadding = 14.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: _horizontalPadding,
          vertical: HikaSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: c.textPrimary,
          borderRadius: BorderRadius.circular(HikaRadii.md),
        ),
        child: Row(
          spacing: HikaSpacing.sm,
          children: [
            HikaIcon(HikaIcons.offline, size: _iconSize, color: c.onPrimary),
            Expanded(
              child: Text(
                message,
                // Design: 13 / 500, the one use of this weight on caption.
                style: context.textStyles.caption.copyWith(
                  fontWeight: FontWeight.w500,
                  color: c.onPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
