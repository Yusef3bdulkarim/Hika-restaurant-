import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_badge.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_pressable.dart';
import '../../domain/entities/menu_item.dart';

/// «النكهات» with «اختيار N», the progress box and one counter row per
/// flavor (design `M4-12`). [counts] holds how many of each flavor are
/// picked and [missing] how many are still to pick. While some are missing
/// the title, the «مطلوب» tag and the box turn red. At the max every `+`
/// looks off but still reports taps, so the page can say why.
///
/// [ItemFlavorsSectionState.flash] pulses the box, through a
/// `GlobalKey<ItemFlavorsSectionState>` held by the page.
class ItemFlavorsSection extends StatefulWidget {
  const ItemFlavorsSection({
    required this.group,
    required this.counts,
    required this.missing,
    required this.onAdded,
    required this.onRemoved,
    super.key,
  });

  final FlavorGroup group;
  final Map<String, int> counts;
  final int missing;

  /// Gets the flavor id of a tapped `+`, also at the max.
  final ValueChanged<String> onAdded;

  /// Gets the flavor id of a tapped `−`.
  final ValueChanged<String> onRemoved;

  /// Two pulses of the progress box, off the motion scale, chosen by the
  /// user (the design has none).
  static const flashDuration = Duration(milliseconds: 600);

  @override
  State<ItemFlavorsSection> createState() => ItemFlavorsSectionState();
}

class ItemFlavorsSectionState extends State<ItemFlavorsSection>
    with SingleTickerProviderStateMixin {
  late final _flash = AnimationController(
    vsync: this,
    duration: ItemFlavorsSection.flashDuration,
  );

  /// 1 → 1.04 → 1, twice.
  late final _scale = TweenSequence<double>([
    for (var i = 0; i < 2; i++) ...[
      TweenSequenceItem(tween: Tween(begin: 1, end: _flashScale), weight: 1),
      TweenSequenceItem(tween: Tween(begin: _flashScale, end: 1), weight: 1),
    ],
  ]).animate(CurvedAnimation(parent: _flash, curve: Curves.easeInOut));

  static const _flashScale = 1.04;

  /// Off the spacing scale, from the design.
  static const _titleMinHeight = 28.0;

  @override
  void dispose() {
    _flash.dispose();
    super.dispose();
  }

  /// Pulses the progress box to point at it. Nothing with reduced motion.
  void flash() {
    if (MediaQuery.disableAnimationsOf(context)) return;
    _flash.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.textStyles;
    final c = context.colors;
    final l10n = AppLocalizations.of(context);
    final group = widget.group;
    final missing = widget.missing > 0;
    final atMax = !missing;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: HikaSpacing.md,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: _titleMinHeight),
          child: Wrap(
            spacing: HikaSpacing.sm,
            runSpacing: HikaSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Semantics(
                header: true,
                child: Text(
                  l10n.itemFlavorsTitle,
                  style: t.h3.copyWith(
                    color: missing ? c.errorFg : c.textPrimary,
                  ),
                ),
              ),
              Text(
                l10n.itemFlavorsPick(group.count),
                style: t.caption.copyWith(color: c.textSecondary),
              ),
              HikaBadge(
                label: l10n.itemRequired,
                tone: missing ? HikaBadgeTone.error : HikaBadgeTone.neutral,
              ),
            ],
          ),
        ),
        ScaleTransition(
          scale: _scale,
          child: _ProgressBox(count: group.count, missing: widget.missing),
        ),
        ClipRRect(
          borderRadius: BorderRadius.circular(HikaRadii.lg),
          child: ColoredBox(
            color: c.surfaceMuted,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, flavor) in group.options.indexed)
                  _FlavorRow(
                    name: flavor.name,
                    count: widget.counts[flavor.id] ?? 0,
                    max: group.count,
                    atMax: atMax,
                    divided: i > 0,
                    onAdd: () => widget.onAdded(flavor.id),
                    onRemove: () => widget.onRemoved(flavor.id),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// The pie, «picked من count» and the hint: red with what is left while
/// [missing] is above 0, else the line that a flavor may repeat.
class _ProgressBox extends StatelessWidget {
  const _ProgressBox({required this.count, required this.missing});

  final int count;
  final int missing;

  /// Off the spacing scale, from the design.
  static const _paddingX = 14.0;

  @override
  Widget build(BuildContext context) {
    final t = context.textStyles;
    final c = context.colors;
    final l10n = AppLocalizations.of(context);
    final isMissing = missing > 0;
    final picked = count - missing;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: _paddingX,
        vertical: HikaSpacing.md,
      ),
      decoration: BoxDecoration(
        color: isMissing ? c.errorBg : c.primaryTint,
        borderRadius: BorderRadius.circular(HikaRadii.lg),
      ),
      child: Row(
        spacing: _paddingX,
        children: [
          ExcludeSemantics(
            child: CustomPaint(
              size: const Size.square(_FlavorPiePainter.size),
              painter: _FlavorPiePainter(
                count: count,
                picked: picked,
                filled: c.primary,
                filledEdge: c.background,
                empty: c.surface,
                emptyEdge: c.borderStrong,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.itemFlavorsProgress(picked, count),
                  style: t.h3.copyWith(
                    color: isMissing ? c.errorFg : c.primaryDeep,
                  ),
                ),
                Text(
                  isMissing
                      ? l10n.itemFlavorsMissing(missing)
                      : l10n.itemFlavorsRepeat,
                  style: t.caption.copyWith(
                    color: isMissing ? c.errorFg : c.textSecondary,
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

/// A circle cut in [count] slices from the top, clockwise: [picked] filled,
/// the rest empty. The design draws the empty edge dashed; Flutter has no
/// dashed stroke, so it is solid (user decision).
class _FlavorPiePainter extends CustomPainter {
  _FlavorPiePainter({
    required this.count,
    required this.picked,
    required this.filled,
    required this.filledEdge,
    required this.empty,
    required this.emptyEdge,
  });

  final int count;
  final int picked;
  final Color filled;
  final Color filledEdge;
  final Color empty;
  final Color emptyEdge;

  static const size = 56.0;
  static const _filledEdgeWidth = 2.0;
  static const _emptyEdgeWidth = 1.5;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final circle = rect.deflate(_filledEdgeWidth);
    final sweep = 2 * math.pi / count;

    void slice(int i, Color fill, Color edge, double edgeWidth) {
      final start = -math.pi / 2 + i * sweep;
      final fillPaint = Paint()..color = fill;
      final edgePaint = Paint()
        ..color = edge
        ..style = PaintingStyle.stroke
        ..strokeWidth = edgeWidth;
      if (count == 1) {
        canvas
          ..drawOval(circle, fillPaint)
          ..drawOval(circle, edgePaint);
      } else {
        canvas
          ..drawArc(circle, start, sweep, true, fillPaint)
          ..drawArc(circle, start, sweep, true, edgePaint);
      }
    }

    // Empty first, so the filled edges sit on top where they meet.
    for (var i = picked; i < count; i++) {
      slice(i, empty, emptyEdge, _emptyEdgeWidth);
    }
    for (var i = 0; i < picked; i++) {
      slice(i, filled, filledEdge, _filledEdgeWidth);
    }
  }

  @override
  bool shouldRepaint(_FlavorPiePainter old) =>
      old.count != count ||
      old.picked != picked ||
      old.filled != filled ||
      old.filledEdge != filledEdge ||
      old.empty != empty ||
      old.emptyEdge != emptyEdge;
}

/// One flavor: name with a dot per pick, then `+`, and once picked the
/// count and `−`. Tinted while picked.
class _FlavorRow extends StatelessWidget {
  const _FlavorRow({
    required this.name,
    required this.count,
    required this.max,
    required this.atMax,
    required this.divided,
    required this.onAdd,
    required this.onRemove,
  });

  final String name;
  final int count;
  final int max;
  final bool atMax;

  /// Draws a 1 px line above the row.
  final bool divided;
  final VoidCallback onAdd;
  final VoidCallback onRemove;

  /// Off the spacing scale, from the design.
  static const _minHeight = 60.0;
  static const _paddingStart = 14.0;
  static const _dot = 8.0;
  static const _dotGap = 3.0;
  static const _countMinWidth = 20.0;

  @override
  Widget build(BuildContext context) {
    final t = context.textStyles;
    final c = context.colors;
    final l10n = AppLocalizations.of(context);
    final picked = count > 0;

    return Container(
      constraints: const BoxConstraints(minHeight: _minHeight),
      padding: const EdgeInsetsDirectional.fromSTEB(
        _paddingStart,
        HikaSpacing.inline,
        HikaSpacing.inline,
        HikaSpacing.inline,
      ),
      decoration: BoxDecoration(
        color: picked ? c.primaryTint : null,
        border: divided ? Border(top: BorderSide(color: c.border)) : null,
      ),
      child: Row(
        spacing: HikaSpacing.sm,
        children: [
          Expanded(
            child: Wrap(
              spacing: HikaSpacing.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  name,
                  style: (picked ? t.bodySemibold : t.body).copyWith(
                    color: atMax && !picked ? c.textSecondary : c.textPrimary,
                  ),
                ),
                if (picked)
                  ExcludeSemantics(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: _dotGap,
                      children: [
                        for (var i = 0; i < count; i++)
                          Container(
                            width: _dot,
                            height: _dot,
                            decoration: BoxDecoration(
                              color: c.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          _RoundButton(
            icon: HikaIcons.plus,
            label: l10n.itemFlavorIncrease(name),
            // At the max a screen reader hears why the tap does nothing.
            hint: atMax ? l10n.itemFlavorsMax(max) : null,
            off: atMax,
            onTap: onAdd,
          ),
          if (picked) ...[
            Semantics(
              liveRegion: true,
              label: l10n.itemFlavorCount(name, count),
              excludeSemantics: true,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: _countMinWidth),
                child: Text(
                  formatNumber(count),
                  textAlign: TextAlign.center,
                  style: t.price.copyWith(color: c.primaryDeep),
                ),
              ),
            ),
            _RoundButton(
              icon: HikaIcons.minus,
              label: l10n.itemFlavorDecrease(name),
              off: false,
              onTap: onRemove,
            ),
          ],
        ],
      ),
    );
  }
}

/// A 34 white circle in a 48 touch square. [off] draws it faded but keeps
/// [onTap].
class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.label,
    required this.off,
    required this.onTap,
    this.hint,
  });

  final HikaIcons icon;
  final String label;
  final String? hint;
  final bool off;
  final VoidCallback onTap;

  /// Off the spacing scale, from the design.
  static const _circle = 34.0;
  static const _edgeWidth = 1.5;
  static const _icon = 18.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return HikaPressable(
      onTap: onTap,
      semanticLabel: label,
      semanticHint: hint,
      builder: (context, _) => SizedBox.square(
        dimension: HikaSpacing.minTouchTarget,
        child: Center(
          child: Container(
            width: _circle,
            height: _circle,
            decoration: BoxDecoration(
              color: c.surface,
              shape: BoxShape.circle,
              border: Border.all(
                color: off ? c.border : c.borderStrong,
                width: _edgeWidth,
              ),
            ),
            child: Center(
              child: HikaIcon(
                icon,
                size: _icon,
                color: off ? c.borderStrong : c.primaryDeep,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
