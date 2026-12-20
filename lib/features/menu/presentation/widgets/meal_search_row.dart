import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/search_text.dart';
import '../../../../core/widgets/hika_badge.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_icon_button.dart';
import '../../../../core/widgets/hika_network_image.dart';
import '../../domain/entities/meal.dart';
import '../../domain/entities/search_results.dart';
import '../../domain/utils/meal_display.dart';
import 'highlighted_text.dart';
import 'menu_item_row.dart';

/// One meal in the Search results (design `M3-09`, review V4): a list row
/// like [MenuItemRow] with a square thumb, the name, «توفير» beside it, the
/// components joined with «و» and the price with the struck old price. The
/// name and the components show where they match the query in the brand red.
///
/// A meal has parts to pick, so the `+` on the thumb's bottom end corner
/// opens the meal page, like a tap on the row ([onTap]). A meal out (`isOut`)
/// fades its thumb, shows «نفدت اليوم» in place of the price and has no `+`;
/// the row still opens the page. Screen readers hear the row as one label;
/// the `+` stays its own node.
class MealSearchRow extends StatelessWidget {
  const MealSearchRow({required this.hit, required this.onTap, super.key});

  /// The meal and where its name and components match.
  final MealHit hit;

  /// Opens the meal page.
  final VoidCallback onTap;

  /// How far the `+` reaches past the thumb; also the thumb to text gap.
  static const _overhang = HikaSpacing.md;
  static const _soldOutOpacity = 0.5;
  static const _lineGap = 2.0;

  Meal get _meal => hit.meal;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = AppLocalizations.of(context);
    final soldOut = _meal.isOut;
    final saving = soldOut ? null : _meal.saving;
    final oldPrice = _meal.oldPrice;
    final price = l10n.money(_meal.price);
    final components = _components(l10n);

    final label = [
      _meal.name,
      if (saving != null) l10n.menuMealSaving(l10n.money(saving)),
      ?components?.text,
      if (soldOut) l10n.menuMealSoldOutToday else price,
      if (!soldOut && oldPrice != null)
        l10n.menuOldPriceLabel(l10n.money(oldPrice)),
    ].join('\n');

    return Semantics(
      container: true,
      // Keeps the `+` out of the label, as its own node.
      explicitChildNodes: true,
      label: label,
      button: true,
      onTap: onTap,
      child: GestureDetector(
        // The tap action comes from the Semantics above.
        excludeFromSemantics: true,
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.surface,
            border: Border(bottom: BorderSide(color: c.border)),
          ),
          child: Padding(
            // The bottom padding gives way to the overhang under the thumb.
            padding: const EdgeInsetsDirectional.fromSTEB(
              HikaSpacing.lg,
              HikaSpacing.lg,
              HikaSpacing.lg,
              HikaSpacing.lg - _overhang,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _thumb(l10n),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: _overhang),
                    child: ExcludeSemantics(
                      child: _details(
                        context,
                        saving: saving,
                        components: components,
                        price: price,
                        oldPrice: oldPrice,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The components joined with «و» in one line, with each component's
  /// matches moved to where its name sits in that line. Null with no slots.
  ({String text, List<MatchRange> matches})? _components(
    AppLocalizations l10n,
  ) {
    final names = _meal.componentNames;
    if (names.isEmpty) return null;

    var text = names.first;
    final matches = [...hit.componentRanges.first];
    for (var i = 1; i < names.length; i++) {
      final joined = l10n.menuMealComponentsJoin(text, names[i]);
      // The join keeps the line so far at its start and ends with the name.
      final shift = joined.length - names[i].length;
      for (final match in hit.componentRanges[i]) {
        matches.add((start: match.start + shift, end: match.end + shift));
      }
      text = joined;
    }
    return (text: text, matches: matches);
  }

  /// The thumb in a box [_overhang] bigger on the end and bottom sides, so
  /// the `+` can reach past the thumb and still get taps.
  Widget _thumb(AppLocalizations l10n) {
    // A meal photo is a square on the Hika background: it fills the thumb.
    Widget image = HikaNetworkImage(url: _meal.imageUrl, name: _meal.name);
    if (_meal.isOut) image = Opacity(opacity: _soldOutOpacity, child: image);

    return SizedBox.square(
      dimension: MenuItemRow.thumbSize + _overhang,
      child: Stack(
        children: [
          PositionedDirectional(
            start: 0,
            top: 0,
            width: MenuItemRow.thumbSize,
            height: MenuItemRow.thumbSize,
            child: ExcludeSemantics(child: image),
          ),
          if (!_meal.isOut)
            Align(
              alignment: AlignmentDirectional.bottomEnd,
              child: HikaIconButton.tint(
                icon: HikaIcons.plus,
                semanticLabel: l10n.menuChooseMealParts(_meal.name),
                onPressed: onTap,
              ),
            ),
        ],
      ),
    );
  }

  Widget _details(
    BuildContext context, {
    required int? saving,
    required ({String text, List<MatchRange> matches})? components,
    required String price,
    required int? oldPrice,
  }) {
    final c = context.colors;
    final t = context.textStyles;
    final l10n = AppLocalizations.of(context);
    final soldOut = _meal.isOut;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: MenuItemRow.thumbSize),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: _lineGap,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: HikaSpacing.sm,
                children: [
                  Flexible(
                    child: HighlightedText(
                      _meal.name,
                      matches: hit.nameRanges,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: t.title.copyWith(
                        color: soldOut ? c.textSecondary : c.textPrimary,
                      ),
                    ),
                  ),
                  if (saving != null)
                    HikaBadge(
                      label: l10n.menuMealSaving(l10n.money(saving)),
                      tone: HikaBadgeTone.positive,
                    ),
                ],
              ),
              if (components != null)
                HighlightedText(
                  components.text,
                  matches: components.matches,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.caption.copyWith(color: c.textSecondary),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: HikaSpacing.xs),
            child: soldOut
                ? Text(
                    l10n.menuMealSoldOutToday,
                    style: t.labelStrong.copyWith(color: c.textSecondary),
                  )
                : Wrap(
                    spacing: HikaSpacing.inline,
                    crossAxisAlignment: WrapCrossAlignment.end,
                    children: [
                      Text(
                        price,
                        style: t.price.copyWith(
                          color: oldPrice == null
                              ? c.textPrimary
                              : c.positiveDeep,
                        ),
                      ),
                      if (oldPrice != null)
                        Text(
                          l10n.money(oldPrice),
                          style: t.caption.copyWith(
                            color: c.textSecondary,
                            decoration: TextDecoration.lineThrough,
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
