import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_bottom_sheet.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_icon_button.dart';
import '../../../../core/widgets/hika_network_image.dart';
import '../../../../core/widgets/hika_pressable.dart';
import '../../../../core/widgets/hika_radio_mark.dart';
import '../../domain/entities/meal.dart';
import '../../domain/utils/meal_display.dart';
import 'meal_pick_labels.dart';

/// Opens the swap sheet of [slot] (design `M4-13` sheet, A7): «اختيار» + the
/// slot name, the price line, a close button, then every option in data
/// order with [current] checked.
///
/// Returns the tapped option, or null when the sheet is closed without a
/// pick. A sold out option does not tap.
Future<MealOption?> showMealSwapSheet(
  BuildContext context, {
  required MealSlot slot,
  required MealOption current,
}) => showHikaBottomSheet<MealOption>(
  context,
  // No title: the header has a sub line under the title, so the body
  // draws it.
  child: _MealSwapSheetBody(slot: slot, current: current),
);

class _MealSwapSheetBody extends StatelessWidget {
  const _MealSwapSheetBody({required this.slot, required this.current});

  final MealSlot slot;
  final MealOption current;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Header(slotName: slot.name),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: HikaSpacing.screenMargin,
          ),
          child: Semantics(
            role: SemanticsRole.radioGroup,
            label: slot.name,
            container: true,
            explicitChildNodes: true,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(HikaRadii.lg),
              ),
              child: ColoredBox(
                color: c.surfaceMuted,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, option) in slot.options.indexed)
                      DecoratedBox(
                        decoration: BoxDecoration(
                          // A 1 px line above every row but the first.
                          border: i == 0
                              ? null
                              : Border(top: BorderSide(color: c.border)),
                        ),
                        child: _OptionRow(
                          option: option,
                          selected: option == current,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// «اختيار الصاروخ» with the price line under it, and the close button.
class _Header extends StatelessWidget {
  const _Header({required this.slotName});

  final String slotName;

  /// Off the spacing scale, from the design.
  static const _titleGap = 2.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final l10n = AppLocalizations.of(context);

    return Padding(
      padding: const EdgeInsetsDirectional.only(
        start: HikaSpacing.lg,
        end: HikaSpacing.xs,
        top: HikaSpacing.md,
        bottom: HikaSpacing.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: HikaSpacing.sm,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: _titleGap,
              children: [
                Semantics(
                  header: true,
                  namesRoute: true,
                  child: Text(
                    l10n.mealSwapTitle(slotName),
                    style: t.h2.copyWith(color: c.textPrimary),
                  ),
                ),
                Text(
                  l10n.mealSwapSubtitle,
                  style: t.caption.copyWith(color: c.textSecondary),
                ),
              ],
            ),
          ),
          HikaIconButton.bare(
            icon: HikaIcons.close,
            semanticLabel: l10n.sheetClose,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}

/// One option: thumb, name (with size), price sub label and the radio.
/// A tap pops the sheet with [option]; a sold out one does not tap.
class _OptionRow extends StatelessWidget {
  const _OptionRow({required this.option, required this.selected});

  final MealOption option;
  final bool selected;

  /// Off the spacing scale, from the design.
  static const _minHeight = 64.0;
  static const _thumbSize = 48.0;
  static const _thumbInset = 4.0;
  static const _paddingH = 14.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final l10n = AppLocalizations.of(context);
    final isOut = option.isOut;
    final name = mealPickText(l10n, option);
    final subLabel = isOut
        ? l10n.menuSoldOutToday
        : option.priceDiff == 0
        ? l10n.mealSwapNoExtra
        : l10n.mealSwapExtra(l10n.money(option.priceDiff));
    final nameStyle = selected ? t.bodySemibold : t.body;

    return HikaPressable(
      onTap: isOut ? null : () => Navigator.of(context).pop(option),
      checked: selected,
      inMutuallyExclusiveGroup: true,
      builder: (context, _) => Container(
        constraints: const BoxConstraints(minHeight: _minHeight),
        padding: const EdgeInsets.symmetric(
          horizontal: _paddingH,
          vertical: HikaSpacing.sm,
        ),
        color: selected ? c.primaryTint : null,
        child: Row(
          spacing: HikaSpacing.md,
          children: [
            SizedBox.square(
              dimension: _thumbSize,
              child: ExcludeSemantics(
                child: HikaNetworkImage(
                  url: option.item.imageUrl,
                  name: name,
                  shape: const HikaImageCircle(),
                  inset: _thumbInset,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: nameStyle.copyWith(
                      color: isOut ? c.textDisabled : c.textPrimary,
                    ),
                  ),
                  Text(
                    subLabel,
                    style: t.caption.copyWith(color: c.textSecondary),
                  ),
                ],
              ),
            ),
            HikaRadioMark(selected: selected, enabled: !isOut),
          ],
        ),
      ),
    );
  }
}
