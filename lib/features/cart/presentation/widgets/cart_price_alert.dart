import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../menu/domain/entities/menu.dart';
import '../../../menu/presentation/widgets/meal_pick_labels.dart';
import '../../domain/entities/cart_line.dart';
import '../../domain/entities/cart_preview.dart';
import '../../domain/utils/line_details.dart';

/// Tells that prices changed since the lines were added (design `M5-15-Cart`,
/// alerts): one change names the line and both prices of one piece, more only
/// say how many. No change → nothing.
class CartPriceAlert extends StatelessWidget {
  const CartPriceAlert({
    required this.lines,
    required this.statuses,
    required this.menu,
    super.key,
  });

  final List<CartLine> lines;

  /// Cart line key → its status. A line may have none yet.
  final Map<String, LineStatus> statuses;

  /// The live menu, null until it is loaded.
  final Menu? menu;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final changes = [
      for (final line in lines)
        if (statuses[line.key] case final LinePriceChanged change)
          (line: line, change: change),
    ];

    final title = switch (changes) {
      [] => null,
      [(:final line, :final change)] => l10n.cartPriceChanged(
        _nameOf(l10n, line),
        l10n.money(change.unitPrice),
        l10n.money(change.oldUnitPrice),
      ),
      _ => l10n.cartPricesChanged(changes.length),
    };
    if (title == null) return const SizedBox.shrink();
    return InlineAlert(tone: InlineAlertTone.neutral, title: title);
  }

  /// «بيتزا سجق متوسط»: the size only when the item has more than one.
  String _nameOf(AppLocalizations l10n, CartLine line) =>
      switch (lineDetails(line, menu).size) {
        final size? => l10n.mealPickWithSize(line.name, sizeName(l10n, size)),
        null => line.name,
      };
}
