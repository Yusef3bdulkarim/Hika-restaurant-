import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../domain/entities/menu_item.dart';
import 'similar_item_card.dart';

/// What a sold out item shows under its info block (design `M4-12`): the
/// line «نفد اليوم ويعود غدا», then «أصناف مشابهة» with one card per item of
/// [similar] (I4, at most 3). No row when [similar] is empty.
class ItemSoldOutBlock extends StatelessWidget {
  const ItemSoldOutBlock({
    required this.similar,
    required this.now,
    required this.onSimilarTap,
    super.key,
  });

  final List<MenuItem> similar;

  /// Decides the discounted prices.
  final DateTime now;
  final ValueChanged<MenuItem> onSimilarTap;

  /// The row keeps this many slots, so one or two cards keep their width.
  static const _slots = 3;

  // Off the spacing scale, from the design.
  static const _sectionGap = 28.0;
  static const _titleMinHeight = 28.0;
  static const _cardGap = 10.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final l10n = AppLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: HikaSpacing.lg),
          child: _SoldOutLine(),
        ),
        if (similar.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: _sectionGap),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: HikaSpacing.md,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: _titleMinHeight),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Semantics(
                      header: true,
                      child: Text(
                        l10n.itemSimilarTitle,
                        style: t.h3.copyWith(color: c.textPrimary),
                      ),
                    ),
                  ),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: _cardGap,
                  children: [
                    for (var i = 0; i < _slots; i++)
                      Expanded(
                        child: i < similar.length
                            ? SimilarItemCard(
                                item: similar[i],
                                now: now,
                                onTap: () => onSimilarTap(similar[i]),
                              )
                            : const SizedBox.shrink(),
                      ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// «نفد اليوم ويعود غدا» with a clock, on a warm box; read out as a status.
class _SoldOutLine extends StatelessWidget {
  const _SoldOutLine();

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
                AppLocalizations.of(context).itemSoldOutLine,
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
