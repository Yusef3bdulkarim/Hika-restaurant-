import 'package:flutter/material.dart';

import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';

/// The title of one Menu section (design `M4-11`): the name, an optional
/// [count] after it on the same baseline, and an optional [note] box under
/// it (e.g. «نفدت أصناف هذا القسم اليوم»).
///
/// Screen readers hear the name and the count as one heading.
class MenuSectionHeader extends StatelessWidget {
  const MenuSectionHeader({
    required this.title,
    this.count,
    this.note,
    super.key,
  });

  final String title;
  final String? count;
  final String? note;

  static const _topPadding = HikaSpacing.lg + HikaSpacing.xs;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final count = this.count;
    final note = this.note;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MergeSemantics(
          child: Semantics(
            header: true,
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                HikaSpacing.screenMargin,
                _topPadding,
                HikaSpacing.screenMargin,
                HikaSpacing.sm,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Flexible(
                    child: Text(
                      title,
                      style: t.h2.copyWith(color: c.textPrimary),
                    ),
                  ),
                  if (count != null) ...[
                    const SizedBox(width: HikaSpacing.sm),
                    Text(
                      count,
                      style: t.caption.copyWith(color: c.textSecondary),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        if (note != null)
          Container(
            margin: const EdgeInsetsDirectional.fromSTEB(
              HikaSpacing.screenMargin,
              0,
              HikaSpacing.screenMargin,
              HikaSpacing.md,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: HikaSpacing.md,
              vertical: HikaSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: c.surfaceMuted,
              borderRadius: BorderRadius.circular(HikaRadii.md),
            ),
            child: Text(note, style: t.label.copyWith(color: c.textSecondary)),
          ),
      ],
    );
  }
}
