import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_network_image.dart';
import '../../domain/entities/menu_item.dart';

/// The cream stage at the top of the item page (design `M4-12`): the item
/// photo over a soft floor shadow and the «الصورة للتوضيح» line, drawn under
/// the status bar. The sheet of the page overlaps its bottom by
/// [sheetOverlap].
class ItemStageHero extends StatelessWidget {
  const ItemStageHero({required this.item, super.key});

  final MenuItem item;

  /// Off the spacing scale, from the design.
  static const height = 384.0;
  static const sheetOverlap = 28.0;
  static const _photoSize = 260.0;
  static const _photoTop = 62.0;
  static const _floorTop = 300.0;
  static const _floorWidth = 230.0;
  static const _floorHeight = 34.0;
  static const _noteTop = 330.0;

  /// textPrimary at 20 %, from the design.
  static const _floorColor = Color(0x332B2523);

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: context.colors.surfaceMuted,
      child: SizedBox(
        height: height,
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            const Positioned(
              top: _floorTop,
              width: _floorWidth,
              height: _floorHeight,
              child: ExcludeSemantics(
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                    shape: OvalBorder(),
                    gradient: RadialGradient(
                      colors: [_floorColor, Color(0x002B2523)],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: _photoTop,
              width: _photoSize,
              height: _photoSize,
              child: HikaNetworkImage(
                url: item.imageUrl,
                name: item.name,
                shape: const HikaImageRounded(HikaRadii.lg),
              ),
            ),
            PositionedDirectional(
              top: _noteTop,
              start: HikaSpacing.xl,
              end: HikaSpacing.xl,
              child: Text(
                AppLocalizations.of(context).itemPhotoNote,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.textStyles.micro.copyWith(
                  fontWeight: FontWeight.w400,
                  color: context.colors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
