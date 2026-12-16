import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_button.dart';

/// Under the filter chips when the chosen filter has no offers but another
/// one has (design `M4-14`, variant `filterempty`): [message] and «عرض كل
/// العروض».
class OffersFilterEmpty extends StatelessWidget {
  const OffersFilterEmpty({
    required this.message,
    required this.onShowAll,
    super.key,
  });

  final String message;
  final VoidCallback onShowAll;

  /// Off the spacing scale, from the design.
  static const _top = 56.0;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        HikaSpacing.xl,
        _top,
        HikaSpacing.xl,
        HikaSpacing.xl,
      ),
      child: Column(
        spacing: HikaSpacing.md,
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: context.textStyles.body.copyWith(
              color: context.colors.textSecondary,
            ),
          ),
          // Hugs its label (the button fills the width otherwise).
          IntrinsicWidth(
            child: HikaButton.secondary(
              label: AppLocalizations.of(context).offersShowAll,
              onPressed: onShowAll,
            ),
          ),
        ],
      ),
    );
  }
}
