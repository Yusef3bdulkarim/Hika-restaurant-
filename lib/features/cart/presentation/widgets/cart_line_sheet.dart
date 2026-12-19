import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_bottom_sheet.dart';
import '../../../../core/widgets/hika_button.dart';
import '../../../../core/widgets/hika_network_image.dart';
import '../../../menu/presentation/widgets/meal_pick_labels.dart';
import '../../domain/entities/cart_line.dart';
import '../../domain/entities/cart_preview.dart';
import '../../domain/utils/line_breakdown.dart';
import '../../domain/utils/line_details.dart';
import '../bloc/cart_menu_bloc.dart';
import '../bloc/cart_page_bloc.dart';

/// Shows what one piece of [line] is made of (design `M5-15-Details`): photo,
/// name and unit price, a row for each choice, the note, and the buttons
/// «تعديل» and «إغلاق» under them.
///
/// Returns true for «تعديل»; the sheet is closed then. «إغلاق», a drag down, a
/// scrim tap or back return false. The rows follow the live menu while it is
/// open.
Future<bool> showCartLineSheet(BuildContext context, CartLine line) async {
  final edit = await showHikaBottomSheet<bool>(
    // Over the bottom nav too, which is outside the navigator of the tab.
    Navigator.of(context, rootNavigator: true).context,
    bottom: const _Buttons(),
    child: BlocProvider<CartMenuBloc>.value(
      value: context.read<CartMenuBloc>(),
      child: _Details(line),
    ),
  );
  return edit ?? false;
}

class _Buttons extends StatelessWidget {
  const _Buttons();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      spacing: HikaSpacing.md,
      children: [
        Expanded(
          child: HikaButton.primary(
            label: l10n.cartEditLine,
            size: HikaButtonSize.large,
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ),
        Expanded(
          child: HikaButton.secondary(
            label: l10n.cartDetailsClose,
            size: HikaButtonSize.large,
            onPressed: () => Navigator.of(context).pop(false),
          ),
        ),
      ],
    );
  }
}

class _Details extends StatelessWidget {
  const _Details(this.line);

  final CartLine line;

  // Design values, off the scales.
  static const _photoSize = 72.0;
  static const _photoRadius = 14.0;
  static const _gap = 14.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final l10n = AppLocalizations.of(context);
    final menu = context.select((CartMenuBloc bloc) => bloc.state.menu);
    final status = context.select(
      (CartPageBloc bloc) => bloc.state.statuses[line.key],
    );
    final breakdown = lineBreakdown(line, menu, DateTime.now());
    final unitPrice =
        breakdown.unitPrice ??
        switch (status) {
          LinePriceChanged(:final unitPrice) => unitPrice,
          null ||
          LineOk() ||
          LineSoldOut() ||
          LineMealPartOut() ||
          LineRemoved() => line.unitPrice,
        };

    final rows = [
      if (breakdown.size case (:final key, :final price)?)
        _Row(l10n.cartDetailsSize(sizeName(l10n, key)), price: price),
      for (final (:name, :count) in breakdown.flavors)
        _Row(l10n.itemFlavorCount(name, count)),
      for (final (:name, :price) in breakdown.addons) _Row(name, price: price),
      for (final (:name, :size) in breakdown.parts)
        _Row(
          size == null
              ? name
              : l10n.mealPickWithSize(name, sizeName(l10n, size)),
        ),
      if (hasNoExtras(line, menu)) _Row(l10n.cartDetailsNoExtras),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: HikaSpacing.screenMargin,
        vertical: _gap,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: _gap,
        children: [
          Row(
            spacing: HikaSpacing.md,
            children: [
              SizedBox.square(
                dimension: _photoSize,
                child: ExcludeSemantics(
                  child: HikaNetworkImage(
                    url: lineDetails(line, menu).imageUrl,
                    name: line.name,
                    shape: const HikaImageRounded(_photoRadius),
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      header: true,
                      namesRoute: true,
                      child: Text(
                        line.name,
                        style: t.h3.copyWith(color: c.textPrimary),
                      ),
                    ),
                    Text(
                      l10n.money(unitPrice),
                      style: t.price.copyWith(color: c.textPrimary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (rows.isNotEmpty)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: rows,
            ),
          if (breakdown.note case final note?) _Note(note),
        ],
      ),
    );
  }
}

/// One choice, with its [price] at the other end when it has one, under a thin
/// line.
class _Row extends StatelessWidget {
  const _Row(this.name, {this.price});

  final String name;
  final int? price;

  // Design value, off the 4 scale.
  static const _paddingV = 10.0;
  static const _minHeight = 48.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final price = this.price;
    return MergeSemantics(
      child: Container(
        constraints: const BoxConstraints(minHeight: _minHeight),
        padding: const EdgeInsets.symmetric(vertical: _paddingV),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: c.border)),
        ),
        child: Row(
          spacing: HikaSpacing.md,
          children: [
            Expanded(
              child: Text(name, style: t.body.copyWith(color: c.textPrimary)),
            ),
            if (price != null)
              Text(
                AppLocalizations.of(context).money(price),
                style: t.bodyStrong.copyWith(color: c.textPrimary),
              ),
          ],
        ),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.note);

  final String note;

  // Design value, off the 4 scale.
  static const _gap = 2.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    return Padding(
      padding: const EdgeInsets.only(top: HikaSpacing.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: _gap,
        children: [
          Text(
            AppLocalizations.of(context).cartDetailsNote,
            style: t.captionSemibold.copyWith(color: c.textSecondary),
          ),
          Text(note, style: t.body.copyWith(color: c.textPrimary)),
        ],
      ),
    );
  }
}
