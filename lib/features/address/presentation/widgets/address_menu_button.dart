import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_icon_button.dart';
import '../../domain/entities/address.dart';
import 'address_card.dart';

/// The ••• button of an `AddressCard`, for its `trailing`. Opens «تعديل» and
/// «حذف» under it (design `M7-27-Menu`).
///
/// The callback runs once, after the menu closed. Nothing runs when the button
/// left the page while its menu was open: give each card a key of its address,
/// so it never stays there for another one.
class AddressMenuButton extends StatelessWidget {
  const AddressMenuButton({
    required this.label,
    required this.onEdit,
    required this.onDelete,
    super.key,
  });

  /// Says which address, to screen readers.
  final AddressLabel label;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  // Design values.
  static const _minWidth = 168.0;
  static const _rowPadding = EdgeInsets.symmetric(horizontal: HikaSpacing.lg);

  // `showMenu` takes no box shadow: the nearest to `HikaShadows.elevation1`.
  static const _elevation = 8.0;
  static const _shadowOpacity = 0.35;

  /// From the button to the side of the card: the menu starts there.
  static const _cardInset = HikaSpacing.xs;

  @override
  Widget build(BuildContext context) => HikaIconButton.bare(
    icon: HikaIcons.more,
    semanticLabel: _name(context),
    onPressed: () => _open(context),
  );

  String _name(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return l10n.addressOptions(l10n.addressLabelText(label));
  }

  Future<void> _open(BuildContext context) async {
    final c = context.colors;
    final l10n = AppLocalizations.of(context);
    final picked = await showMenu<VoidCallback>(
      context: context,
      position: _underButton(context),
      semanticLabel: _name(context),
      constraints: const BoxConstraints(minWidth: _minWidth),
      menuPadding: const EdgeInsets.symmetric(vertical: HikaSpacing.xs),
      color: c.surface,
      elevation: _elevation,
      shadowColor: c.textPrimary.withValues(alpha: _shadowOpacity),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(HikaRadii.md),
        side: BorderSide(color: c.border),
      ),
      // Keeps the touch color inside the corners.
      clipBehavior: Clip.antiAlias,
      popUpAnimationStyle: MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : null,
      items: [
        PopupMenuItem(
          value: onEdit,
          padding: _rowPadding,
          child: _Row(
            icon: HikaIcons.edit,
            iconColor: c.textSecondary,
            text: l10n.addressMenuEdit,
            textColor: c.textPrimary,
          ),
        ),
        PopupMenuItem(
          value: onDelete,
          padding: _rowPadding,
          child: _Row(
            icon: HikaIcons.trash,
            iconColor: c.errorFg,
            text: l10n.addressMenuDelete,
            textColor: c.errorFg,
          ),
        ),
      ],
    );
    if (picked == null || !context.mounted) return;
    picked();
  }

  /// `showMenu` grows from the near side, and moves in from the screen edges.
  static RelativeRect _underButton(BuildContext context) {
    final button = context.findRenderObject()! as RenderBox;
    final overlay =
        Navigator.of(context).overlay!.context.findRenderObject()! as RenderBox;
    final rect =
        button.localToGlobal(Offset.zero, ancestor: overlay) & button.size;
    return RelativeRect.fromSize(
      Rect.fromLTRB(
        rect.left - _cardInset,
        rect.bottom,
        rect.right + _cardInset,
        rect.bottom,
      ),
      overlay.size,
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.iconColor,
    required this.text,
    required this.textColor,
  });

  final HikaIcons icon;
  final Color iconColor;
  final String text;
  final Color textColor;

  // Design values.
  static const _iconSize = 20.0;
  static const _gap = 10.0;

  @override
  Widget build(BuildContext context) => Row(
    spacing: _gap,
    children: [
      HikaIcon(icon, size: _iconSize, color: iconColor),
      Flexible(
        child: Text(
          text,
          style: context.textStyles.body.copyWith(color: textColor),
        ),
      ),
    ],
  );
}
