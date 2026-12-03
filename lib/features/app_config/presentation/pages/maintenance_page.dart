import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/hika_system_bars.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_button.dart';
import '../../../../core/widgets/hika_illustration.dart';
import '../../../../core/widgets/hika_link_button.dart';
import '../bloc/app_config_bloc.dart';

class MaintenancePage extends StatelessWidget {
  const MaintenancePage({super.key});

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
              return Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: HikaSpacing.xl,
                    vertical: HikaSpacing.xxl,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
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
                      if (config?.maintenanceMessage != null) ...[
                        const SizedBox(height: HikaSpacing.lg),
                        Text(
                          config!.maintenanceMessage!,
                          style: context.textStyles.body.copyWith(
                            color: context.colors.textSecondary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                      if (config?.maintenanceReturnTime != null) ...[
                        const SizedBox(height: HikaSpacing.sm),
                        Text(
                          l10n.maintenanceReturnTime(
                            l10n.time(config!.maintenanceReturnTime!),
                          ),
                          style: context.textStyles.bodySmall.copyWith(
                            color: context.colors.textSecondary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                      const SizedBox(height: HikaSpacing.xl),
                      IntrinsicWidth(
                        child: HikaButton.primary(
                          label: l10n.retry,
                          onPressed: () => context.go(AppRoutes.splash),
                        ),
                      ),
                      const SizedBox(height: HikaSpacing.sm),
                      HikaLinkButton(
                        label: l10n.maintenanceCall,
                        onPressed: () {},
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
