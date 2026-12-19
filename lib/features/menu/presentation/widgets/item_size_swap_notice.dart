import 'package:flutter/widgets.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../domain/entities/item_selection.dart';
import 'swap_notice.dart';

/// The [SwapNotice] of a cart line's size that was out, with another size
/// picked in its place (P1 of cart/05).
class ItemSizeSwapNotice extends StatelessWidget {
  const ItemSizeSwapNotice({required this.swap, super.key});

  final SizeSwap swap;

  @override
  Widget build(BuildContext context) => SwapNotice(
    text: AppLocalizations.of(context)
        .itemSizeSwapNotice(swap.out.name, swap.picked.name),
  );
}
