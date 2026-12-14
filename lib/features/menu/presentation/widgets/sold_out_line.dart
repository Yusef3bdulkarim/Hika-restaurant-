import 'package:flutter/material.dart';

import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_icon.dart';

/// [text] («نفد اليوم ويعود غدا») with a clock, on a warm box; read out as a
/// status. Shared by the sold out item and the meal out pages.
class SoldOutLine extends StatelessWidget {
  const SoldOutLine({required this.text, super.key});

  final String text;

  // Off the spacing scale, from the design.
  static const _minHeight = 52.0;
  static const _padding = EdgeInsets.symmetric(horizontal: 14, vertical: 12);
  static const _gap = 10.0;
  static const _icon = 20.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: _minHeight),
        padding: _padding,
        decoration: BoxDecoration(
          color: c.surfaceMuted,
          borderRadius: BorderRadius.circular(HikaRadii.md),
        ),
        child: Row(
          spacing: _gap,
          children: [
            HikaIcon(HikaIcons.clock, size: _icon, color: c.textSecondary),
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
