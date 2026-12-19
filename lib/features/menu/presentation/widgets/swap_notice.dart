import 'package:flutter/material.dart';

import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_icon.dart';

/// Tells the user a choice was out and another one was picked in its place
/// (design `M4-13` defaultout, W4). A live region, so a screen reader reads
/// [text] when it shows.
class SwapNotice extends StatelessWidget {
  const SwapNotice({required this.text, super.key});

  final String text;

  /// Off the spacing scale, from the design.
  static const _minHeight = 52.0;
  static const _iconSize = 20.0;
  static const _gap = 10.0;
  static const _paddingH = 14.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: _minHeight),
        padding: const EdgeInsets.symmetric(
          horizontal: _paddingH,
          vertical: HikaSpacing.md,
        ),
        decoration: BoxDecoration(
          color: c.surfaceMuted,
          borderRadius: BorderRadius.circular(HikaRadii.md),
        ),
        child: Row(
          spacing: _gap,
          children: [
            HikaIcon(HikaIcons.info, size: _iconSize, color: c.textSecondary),
            Expanded(
              child: Text(
                text,
                style: context.textStyles.bodyStrong.copyWith(
                  color: c.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
