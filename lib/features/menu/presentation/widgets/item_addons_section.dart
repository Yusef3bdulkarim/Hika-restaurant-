import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_check_row.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_pressable.dart';
import '../../domain/entities/menu_item.dart';

/// «إضافات» with one checkbox row per add-on on a warm surface (design
/// `M4-12`). Only the first [collapsedCount] show until «N إضافات أخرى»
/// opens the rest in place, or from the start when one of the rest is already
/// checked (E5 of cart/05). [selected] holds the checked add-on ids. The
/// caller hides the section when the item has no add-ons.
class ItemAddonsSection extends StatefulWidget {
  const ItemAddonsSection({
    required this.addons,
    required this.selected,
    required this.onToggled,
    super.key,
  });

  final List<Addon> addons;
  final Set<String> selected;

  /// Gets the tapped add-on's id.
  final ValueChanged<String> onToggled;

  /// Rows shown before the expand row.
  static const collapsedCount = 4;

  @override
  State<ItemAddonsSection> createState() => _ItemAddonsSectionState();
}

class _ItemAddonsSectionState extends State<ItemAddonsSection> {
  late bool _expanded;

  /// Off the spacing scale, from the design.
  static const _titleMinHeight = 28.0;

  @override
  void initState() {
    super.initState();
    _expanded = widget.addons
        .skip(ItemAddonsSection.collapsedCount)
        .any((addon) => widget.selected.contains(addon.id));
  }

  @override
  Widget build(BuildContext context) {
    final t = context.textStyles;
    final c = context.colors;
    final l10n = AppLocalizations.of(context);
    final addons = widget.addons;
    final hidden = _expanded
        ? 0
        : addons.length - ItemAddonsSection.collapsedCount;
    final shown = hidden > 0
        ? addons.take(ItemAddonsSection.collapsedCount)
        : addons;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: HikaSpacing.md,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: _titleMinHeight),
          child: Row(
            spacing: HikaSpacing.sm,
            children: [
              Semantics(
                header: true,
                child: Text(
                  l10n.itemAddonsTitle,
                  style: t.h3.copyWith(color: c.textPrimary),
                ),
              ),
              Text(
                l10n.itemOptional,
                style: t.caption.copyWith(color: c.textSecondary),
              ),
            ],
          ),
        ),
        ClipRRect(
          borderRadius: BorderRadius.circular(HikaRadii.lg),
          child: ColoredBox(
            color: c.surfaceMuted,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, addon) in shown.indexed)
                  _divided(
                    divided: i > 0,
                    child: HikaCheckRow(
                      title: addon.name,
                      trailing: l10n.itemAddonPrice(l10n.money(addon.price)),
                      value: widget.selected.contains(addon.id),
                      onChanged: (_) => widget.onToggled(addon.id),
                    ),
                  ),
                if (hidden > 0)
                  _divided(
                    divided: true,
                    child: _MoreRow(
                      label: l10n.itemAddonsMore(hidden),
                      onTap: () => setState(() => _expanded = true),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// A 1 px line above every row but the first.
  Widget _divided({required bool divided, required Widget child}) {
    if (!divided) return child;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: context.colors.border)),
      ),
      child: child,
    );
  }
}

/// «N إضافات أخرى» with a chevron: shows the hidden rows, then goes away.
class _MoreRow extends StatelessWidget {
  const _MoreRow({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  static const _minHeight = 56.0;
  static const _chevron = 20.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return HikaPressable(
      onTap: onTap,
      // Merged into the pressable's node, so the button reads collapsed.
      builder: (context, _) => Semantics(
        expanded: false,
        child: Container(
          constraints: const BoxConstraints(minHeight: _minHeight),
          padding: const EdgeInsets.symmetric(horizontal: HikaSpacing.md),
          child: Row(
            spacing: HikaSpacing.sm,
            children: [
              Flexible(
                child: Text(
                  label,
                  style: context.textStyles.bodySemibold.copyWith(
                    color: c.primaryDeep,
                  ),
                ),
              ),
              HikaIcon(
                HikaIcons.chevronDown,
                size: _chevron,
                color: c.primaryDeep,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
