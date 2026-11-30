import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../theme/hika_radii.dart';
import '../theme/hika_spacing.dart';
import '../theme/theme_context.dart';
import 'hika_icon.dart';
import 'hika_link_button.dart';

/// One part of a working screen failed to load (design `M1-Feedback`): error
/// icon, [message] and a «إعادة المحاولة» link that calls [onRetry].
class InlineErrorBlock extends StatelessWidget {
  const InlineErrorBlock({
    required this.message,
    required this.onRetry,
    super.key,
  });

  final String message;
  final VoidCallback onRetry;

  static const _iconSize = 22.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(HikaSpacing.lg),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.border),
        borderRadius: BorderRadius.circular(HikaRadii.md),
      ),
      child: Row(
        spacing: HikaSpacing.md,
        children: [
          HikaIcon(HikaIcons.error, size: _iconSize, color: c.errorFg),
          Expanded(
            // Message and link on one line (design); the link goes under the
            // message when both do not fit (long message or big font).
            child: OverflowBar(
              alignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  message,
                  style: context.textStyles.bodySmall.copyWith(
                    color: c.textPrimary,
                  ),
                ),
                HikaLinkButton(
                  label: AppLocalizations.of(context).retry,
                  onPressed: onRetry,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
