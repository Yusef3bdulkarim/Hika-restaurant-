import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_bottom_sheet.dart';
import '../../../../core/widgets/hika_button.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../domain/entities/auth_reason.dart';
import '../account_gate.dart';

/// Shows the session lost sheet (`M8-33-Session`): Firebase signed the user
/// out on its own while the app was open.
///
/// «تسجيل الدخول» closes the sheet, then opens the account gate
/// ([AuthReason.general]). «لاحقا», a drag down, a scrim tap or back only
/// close it.
Future<void> showSessionLostSheet(BuildContext context) async {
  final signIn = await showHikaBottomSheet<bool>(
    context,
    child: const _SessionLostSheet(),
  );
  if (signIn != true || !context.mounted) return;
  await requireAccount(context, AuthReason.general);
}

class _SessionLostSheet extends StatelessWidget {
  const _SessionLostSheet();

  static const _circleSize = 72.0;
  static const _iconSize = 32.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textStyles = context.textStyles;
    return Padding(
      padding: const EdgeInsets.all(HikaSpacing.lg),
      child: Column(
        children: [
          Container(
            width: _circleSize,
            height: _circleSize,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.primaryTint,
              borderRadius: BorderRadius.circular(HikaRadii.full),
            ),
            child: HikaIcon(
              HikaIcons.lock,
              size: _iconSize,
              color: colors.primary,
            ),
          ),
          const SizedBox(height: HikaSpacing.md),
          Semantics(
            header: true,
            namesRoute: true,
            child: Text(
              l10n.sessionLostTitle,
              style: textStyles.h2,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: HikaSpacing.md),
          Text(
            l10n.sessionLostBody,
            style: textStyles.body.copyWith(color: colors.textSecondary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: HikaSpacing.lg),
          HikaButton.primary(
            label: l10n.sessionLostSignIn,
            size: HikaButtonSize.large,
            onPressed: () => Navigator.of(context).pop(true),
          ),
          const SizedBox(height: HikaSpacing.sm),
          HikaButton.text(
            label: l10n.sessionLostLater,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}
