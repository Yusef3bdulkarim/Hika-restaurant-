import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/launcher/url_launcher_service.dart';
import '../../../../core/result/api_result.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/hika_system_bars.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_button.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_illustration.dart';
import '../../../../core/widgets/hika_snackbar.dart';
import '../../domain/entities/app_config.dart';
import '../bloc/app_config_bloc.dart';

/// `M8-33-General` maintenance variant: the admin closed the app for a while.
/// Retry goes back to the splash (it reloads the config); the call button
/// dials the restaurant and hides when the config has no phone.
class MaintenancePage extends StatelessWidget {
  const MaintenancePage({super.key, required this.launcher});

  final UrlLauncherService launcher;

  Future<void> _call(BuildContext context, String phone) async {
    final result = await launcher.dial(phone);
    if (result is ApiFailure && context.mounted) {
      showHikaSnackbar(
        context,
        AppLocalizations.of(context).callOpenFailed,
        tone: HikaSnackbarTone.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AnnotatedRegion(
      value: HikaSystemBars.onLight,
      child: Scaffold(
        backgroundColor: context.colors.background,
        body: SafeArea(
          child: BlocBuilder<AppConfigBloc, AppConfigState>(
            builder: (context, state) {
              final config = state is AppConfigLoaded ? state.config : null;
              final phone = config?.restaurantPhone;
              return Padding(
                padding: const EdgeInsets.fromLTRB(
                  HikaSpacing.xl,
                  HikaSpacing.lg,
                  HikaSpacing.xl,
                  HikaSpacing.xl,
                ),
                child: Column(
                  children: [
                    Expanded(
                      child: Center(
                        child: SingleChildScrollView(
                          child: _MaintenanceInfo(config: config),
                        ),
                      ),
                    ),
                    HikaButton.primary(
                      label: l10n.retry,
                      size: HikaButtonSize.large,
                      onPressed: () => context.go(AppRoutes.splash),
                    ),
                    if (phone != null) ...[
                      const SizedBox(height: HikaSpacing.sm),
                      HikaButton.secondary(
                        label: l10n.maintenanceCall,
                        size: HikaButtonSize.large,
                        icon: HikaIcons.phone,
                        onPressed: () => _call(context, phone),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _MaintenanceInfo extends StatelessWidget {
  const _MaintenanceInfo({required this.config});

  final AppConfig? config;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final message = config?.maintenanceMessage;
    final returnTime = config?.maintenanceReturnTime;
    return Column(
      children: [
        const HikaIllustration(HikaIllustrations.maintenance),
        const SizedBox(height: HikaSpacing.lg),
        Semantics(
          header: true,
          child: Text(
            l10n.maintenanceTitle,
            style: context.textStyles.h1,
            textAlign: TextAlign.center,
          ),
        ),
        if (message != null) ...[
          const SizedBox(height: HikaSpacing.lg),
          Text(
            message,
            style: context.textStyles.body.copyWith(
              color: context.colors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
        if (returnTime != null) ...[
          const SizedBox(height: HikaSpacing.lg),
          _ReturnTimeChip(
            label: l10n.maintenanceReturnTime(l10n.time(returnTime)),
          ),
        ],
      ],
    );
  }
}

/// Blue pill with a clock (`info` tokens: waiting).
class _ReturnTimeChip extends StatelessWidget {
  const _ReturnTimeChip({required this.label});

  final String label;

  static const _minHeight = 32.0;
  static const _iconSize = 16.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      // minHeight, not height: the text grows with the font scale.
      constraints: const BoxConstraints(minHeight: _minHeight),
      padding: const EdgeInsets.symmetric(
        horizontal: HikaSpacing.md,
        vertical: HikaSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: colors.infoBg,
        borderRadius: BorderRadius.circular(HikaRadii.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          HikaIcon(HikaIcons.clock, size: _iconSize, color: colors.infoFg),
          const SizedBox(width: HikaSpacing.inline),
          Flexible(
            child: Text(
              label,
              style: context.textStyles.label.copyWith(color: colors.infoFg),
            ),
          ),
        ],
      ),
    );
  }
}
