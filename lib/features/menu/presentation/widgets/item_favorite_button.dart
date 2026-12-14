import 'package:flutter/widgets.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_pressable.dart';

/// The favorite heart of the item page (design `M4-12`), in a 48 touch area:
/// filled in the primary color when [isFavorite], an outline otherwise. Its
/// label says what a tap does: add to or remove from the favorites.
///
/// - [ItemFavoriteButton.stage]: a 40 circle with a border, like the back
///   button over the stage.
/// - [ItemFavoriteButton.bar]: a 24 icon with nothing behind it, for the
///   collapsed bar.
class ItemFavoriteButton extends StatelessWidget {
  const ItemFavoriteButton.stage({
    required this.isFavorite,
    required this.onPressed,
    super.key,
  }) : _onStage = true;

  const ItemFavoriteButton.bar({
    required this.isFavorite,
    required this.onPressed,
    super.key,
  }) : _onStage = false;

  final bool isFavorite;
  final VoidCallback onPressed;
  final bool _onStage;

  static const _circle = 40.0;

  /// Off the icon scale, from the design.
  static const _stageIconSize = 22.0;
  static const _barIconSize = 24.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return HikaPressable(
      onTap: onPressed,
      semanticLabel: isFavorite
          ? l10n.itemFavoriteRemove
          : l10n.itemFavoriteAdd,
      builder: (context, pressed) {
        final c = context.colors;
        final icon = HikaIcon(
          HikaIcons.heart,
          filled: isFavorite,
          size: _onStage ? _stageIconSize : _barIconSize,
          color: isFavorite ? c.primary : c.textPrimary,
        );
        return SizedBox.square(
          dimension: HikaSpacing.minTouchTarget,
          child: Center(
            child: _onStage
                ? Container(
                    width: _circle,
                    height: _circle,
                    alignment: Alignment.center,
                    decoration: ShapeDecoration(
                      color: pressed ? c.surfaceMuted : c.surface,
                      shape: CircleBorder(side: BorderSide(color: c.border)),
                    ),
                    child: icon,
                  )
                : icon,
          ),
        );
      },
    );
  }
}
