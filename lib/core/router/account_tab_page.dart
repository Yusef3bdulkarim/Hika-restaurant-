import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/domain/entities/auth_reason.dart';
import '../../features/auth/presentation/account_gate.dart';
import '../l10n/generated/app_localizations.dart';
import '../theme/hika_radii.dart';
import '../theme/hika_spacing.dart';
import '../theme/theme_context.dart';
import '../widgets/hika_app_bar.dart';
import '../widgets/hika_icon.dart';
import '../widgets/hika_pressable.dart';
import 'app_routes.dart';

/// The account tab until the real one is built (E10): only the row «عناويني» of
/// the design `M7-26-Account`.
///
/// The row asks for the account itself: the session can end while the tab is
/// open.
class AccountTabPage extends StatefulWidget {
  const AccountTabPage({super.key});

  @override
  State<AccountTabPage> createState() => _AccountTabPageState();
}

class _AccountTabPageState extends State<AccountTabPage> {
  /// From the tap until the page closes, so a double tap opens one page.
  bool _isAddressesOpen = false;

  Future<void> _openAddresses() async {
    if (_isAddressesOpen) return;
    _isAddressesOpen = true;
    try {
      if (!await requireAccount(context, AuthReason.general)) return;
      if (!mounted) return;
      await context.push(AppRoutes.addresses);
    } finally {
      _isAddressesOpen = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      appBar: HikaAppBar(title: AppLocalizations.of(context).navAccount),
      body: Padding(
        padding: const EdgeInsets.all(HikaSpacing.screenMargin),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.surface,
            border: Border.all(color: c.border),
            borderRadius: BorderRadius.circular(HikaRadii.lg),
          ),
          child: _AddressesRow(onTap: _openAddresses),
        ),
      ),
    );
  }
}

class _AddressesRow extends StatelessWidget {
  const _AddressesRow({required this.onTap});

  final VoidCallback onTap;

  // Design values.
  static const _minHeight = 56.0;
  static const _iconSize = 22.0;
  static const _chevronSize = 20.0;
  static const _padding = EdgeInsetsDirectional.only(
    start: HikaSpacing.lg,
    end: HikaSpacing.md,
  );

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return HikaPressable(
      onTap: onTap,
      builder: (context, _) => Container(
        constraints: const BoxConstraints(minHeight: _minHeight),
        padding: _padding,
        child: Row(
          spacing: HikaSpacing.md,
          children: [
            HikaIcon(HikaIcons.pin, size: _iconSize, color: c.textSecondary),
            Expanded(
              child: Text(
                AppLocalizations.of(context).addressesTitle,
                style: context.textStyles.bodyStrong.copyWith(
                  color: c.textPrimary,
                ),
              ),
            ),
            HikaIcon(
              HikaIcons.seeAll,
              size: _chevronSize,
              color: c.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
