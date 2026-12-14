import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_icon_button.dart';
import '../../../../core/widgets/hika_network_image.dart';
import '../../domain/entities/menu_item.dart';

/// The bar the item page shows once its stage has scrolled away (design
/// `M4-12` collapsed): back, a small thumb, the item name and [trailing] at
/// the end, in the stage color, under the status bar.
class ItemCollapsedBar extends StatelessWidget {
  const ItemCollapsedBar({required this.item, this.trailing, super.key});

  final MenuItem item;

  /// The action at the end of the bar (the favorite heart), if any.
  final Widget? trailing;

  /// The bar height below the status bar.
  static const toolbarHeight = 56.0;

  /// Off the spacing scale, from the design.
  static const _thumbSize = 36.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surfaceMuted,
        border: Border(bottom: BorderSide(color: c.border)),
      ),
      child: Padding(
        padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
        child: SizedBox(
          height: toolbarHeight,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: HikaSpacing.xs),
            child: Row(
              children: [
                HikaIconButton.bare(
                  icon: HikaIcons.back,
                  semanticLabel: AppLocalizations.of(context).appBarBack,
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
                const SizedBox(width: HikaSpacing.inline),
                SizedBox.square(
                  dimension: _thumbSize,
                  child: ExcludeSemantics(
                    child: HikaNetworkImage(
                      url: item.imageUrl,
                      name: item.name,
                      shape: const HikaImageRounded(HikaRadii.sm),
                    ),
                  ),
                ),
                const SizedBox(width: HikaSpacing.inline),
                Expanded(
                  child: Text(
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.textStyles.title.copyWith(
                      color: c.textPrimary,
                    ),
                  ),
                ),
                ?trailing,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
