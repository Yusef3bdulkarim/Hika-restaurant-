import 'package:flutter/material.dart';

import '../theme/hika_motion.dart';
import '../theme/hika_radii.dart';
import '../theme/hika_spacing.dart';
import '../theme/theme_context.dart';
import 'hika_icon.dart';
import 'hika_pressable.dart';

/// One option of a [HikaSegmented].
class HikaSegment<T> {
  const HikaSegment({required this.value, required this.label, this.icon});

  final T value;
  final String label;
  final HikaIcons? icon;
}

/// Pick-one segmented control (design `M1-Selections`): delivery / pickup.
///
/// Equal columns on a muted pill track. A white thumb marks [selected] and
/// slides to a new choice over [HikaMotion.base] (no slide with reduced motion).
/// The caller owns the selection; [onChanged] gets a newly tapped value only.
/// The first segment sits on the start (right in RTL).
class HikaSegmented<T> extends StatelessWidget {
  const HikaSegmented({
    required this.segments,
    required this.selected,
    required this.onChanged,
    super.key,
  }) : assert(segments.length >= 2, 'A segmented control needs 2+ options');

  final List<HikaSegment<T>> segments;
  final T selected;
  final ValueChanged<T> onChanged;

  static const _trackPadding = HikaSpacing.xs;

  // Thumb 44 + track padding 4 above and below.
  static const _minHeight = 52.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final index = segments.indexWhere((s) => s.value == selected);
    // Fail loudly in release too: a missing value would hide the thumb.
    if (index == -1) {
      throw ArgumentError.value(
        selected,
        'selected',
        'must be one of the segment values',
      );
    }
    final n = segments.length;

    return Container(
      decoration: BoxDecoration(
        color: c.surfaceMuted,
        borderRadius: BorderRadius.circular(HikaRadii.full),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.all(_trackPadding),
              child: AnimatedAlign(
                // -1 = start, 1 = end, spread evenly between.
                alignment: AlignmentDirectional(-1 + 2 * index / (n - 1), 0),
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : HikaMotion.base,
                curve: Curves.easeInOut,
                child: FractionallySizedBox(
                  widthFactor: 1 / n,
                  heightFactor: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: c.surface,
                      borderRadius: BorderRadius.circular(HikaRadii.full),
                      border: Border.all(color: c.borderStrong),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: _trackPadding),
            child: Row(
              children: [
                for (final segment in segments)
                  Expanded(
                    child: _SegmentButton(
                      segment: segment,
                      selected: segment.value == selected,
                      onTap: () {
                        if (segment.value != selected) onChanged(segment.value);
                      },
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Label (and icon) of one segment. Its tap area is the full track height.
class _SegmentButton<T> extends StatelessWidget {
  const _SegmentButton({
    required this.segment,
    required this.selected,
    required this.onTap,
  });

  final HikaSegment<T> segment;
  final bool selected;
  final VoidCallback onTap;

  static const _iconSize = 20.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final color = selected ? c.textPrimary : c.textSecondary;
    final icon = segment.icon;

    return HikaPressable(
      onTap: onTap,
      checked: selected,
      inMutuallyExclusiveGroup: true,
      builder: (context, _) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: HikaSegmented._minHeight),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: HikaSpacing.sm),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: HikaSpacing.inline,
            children: [
              if (icon != null) HikaIcon(icon, size: _iconSize, color: color),
              Flexible(
                child: Text(
                  segment.label,
                  textAlign: TextAlign.center,
                  style: (selected ? t.bodySemibold : t.bodyStrong).copyWith(
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
