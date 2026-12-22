import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_button.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/section_title.dart';
import '../../../app_config/domain/entities/branch.dart';
import '../../../app_config/domain/entities/opening_hours.dart';

/// Where a pickup order is collected, under its title (design `M5-16-Checkout`:
/// `pickup`, Q13).
///
/// The card holds the branch name, its address, the opening hours line and the
/// buttons «فتح في الخرائط» and «الاتصال بالفرع». Whatever is missing is not
/// drawn, its button too: no [branch] → «فرع هيكا» alone, with no map button ·
/// no [phone] → no call button · no [hours] → no line. One button alone fills
/// the width. The widget decides nothing: it draws what it is given.
class CheckoutBranchPart extends StatelessWidget {
  const CheckoutBranchPart({
    required this.branch,
    required this.hours,
    required this.phone,
    required this.onOpenMap,
    required this.onCall,
    super.key,
  });

  /// The branch of the config, null when it has none.
  final Branch? branch;

  /// The opening hours of the config, null when none are set.
  final OpeningHours? hours;

  /// The restaurant phone, null when the config has none.
  final String? phone;

  /// Opens the branch in a maps app.
  final VoidCallback onOpenMap;

  /// Calls the restaurant.
  final VoidCallback onCall;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(l10n.checkoutBranch),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: HikaSpacing.screenMargin,
          ),
          child: _BranchCard(
            branch: branch,
            hours: hours,
            hasPhone: phone != null,
            onOpenMap: onOpenMap,
            onCall: onCall,
          ),
        ),
      ],
    );
  }
}

/// The white card: the branch icon, the texts and the buttons under them.
class _BranchCard extends StatelessWidget {
  const _BranchCard({
    required this.branch,
    required this.hours,
    required this.hasPhone,
    required this.onOpenMap,
    required this.onCall,
  });

  final Branch? branch;
  final OpeningHours? hours;
  final bool hasPhone;
  final VoidCallback onOpenMap;
  final VoidCallback onCall;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = AppLocalizations.of(context);
    final branch = this.branch;
    final hours = this.hours;
    final buttons = [
      if (branch != null)
        HikaButton.secondary(
          label: l10n.checkoutBranchMap,
          icon: HikaIcons.pin,
          onPressed: onOpenMap,
        ),
      if (hasPhone)
        HikaButton.secondary(
          label: l10n.checkoutBranchCall,
          icon: HikaIcons.phone,
          onPressed: onCall,
        ),
    ];

    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(HikaRadii.lg),
        border: Border.all(color: c.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(HikaSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: HikaSpacing.md,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: HikaSpacing.md,
              children: [
                const _Circle(),
                Expanded(
                  child: _BranchTexts(
                    name: branch?.name ?? l10n.checkoutBranchName,
                    address: branch?.address,
                    hoursLine: hours == null
                        ? null
                        : l10n.checkoutBranchHours(
                            _clock(l10n, hours.opens),
                            _clock(l10n, hours.closes),
                          ),
                  ),
                ),
              ],
            ),
            // As high as the taller one when a label wraps at a large font.
            if (buttons.isNotEmpty)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: HikaSpacing.sm,
                  children: [
                    for (final button in buttons) Expanded(child: button),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// `660` → `11:00 ص`. Midnight is `12:00 ص`, with its minutes, as a time
/// slot writes it.
String _clock(AppLocalizations l10n, int minute) {
  final (:clock, :isAm) = formatClock(minute ~/ 60, minute % 60);
  final text = clock == '12' ? '12:00' : clock;
  return isAm ? l10n.timeAm(text) : l10n.timePm(text);
}

/// The tinted circle with the branch icon.
class _Circle extends StatelessWidget {
  const _Circle();

  // Design values.
  static const _size = 40.0;
  static const _iconSize = 22.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: _size,
      height: _size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: c.primaryTint, shape: BoxShape.circle),
      child: HikaIcon(HikaIcons.branch, size: _iconSize, color: c.primary),
    );
  }
}

/// The name, the address and the hours line; a null line is not drawn.
class _BranchTexts extends StatelessWidget {
  const _BranchTexts({
    required this.name,
    required this.address,
    required this.hoursLine,
  });

  final String name;
  final String? address;
  final String? hoursLine;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final address = this.address;
    final hoursLine = this.hoursLine;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(name, style: t.title.copyWith(color: c.textPrimary)),
        if (address != null)
          Text(address, style: t.label.copyWith(color: c.textPrimary)),
        if (hoursLine != null)
          Text(hoursLine, style: t.caption.copyWith(color: c.textSecondary)),
      ],
    );
  }
}
