import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/launcher/url_launcher_service.dart';
import '../../../../core/result/api_result.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/hika_system_bars.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_button.dart';
import '../../../../core/widgets/hika_illustration.dart';
import '../../../../core/widgets/hika_snackbar.dart';
import '../bloc/app_config_bloc.dart';

/// `M8-33-General` force variant: the installed version is no longer
/// supported, so the only way forward is the store.
class ForceUpdatePage extends StatelessWidget {
  const ForceUpdatePage({super.key, required this.launcher});

  final UrlLauncherService launcher;

  Future<void> _openStore(BuildContext context) async {
    final state = context.read<AppConfigBloc>().state;
    final config = state is AppConfigLoaded ? state.config : null;
    final result = await launcher.openStore(
      androidUrl: config?.androidStoreUrl,
      iosUrl: config?.iosStoreUrl,
    );
    if (result is ApiFailure && context.mounted) {
      showHikaSnackbar(
        context,
        AppLocalizations.of(context).storeOpenFailed,
        tone: HikaSnackbarTone.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textStyles = context.textStyles;
    return PopScope(
      canPop: false,
      child: AnnotatedRegion(
        value: HikaSystemBars.onLight,
        child: Scaffold(
          backgroundColor: colors.background,
          body: SafeArea(
            child: Padding(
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
                        child: Column(
                          children: [
                            const HikaIllustration(HikaIllustrations.appUpdate),
                            const SizedBox(height: HikaSpacing.lg),
                            Semantics(
                              header: true,
                              child: Text(
                                l10n.forceUpdateTitle,
                                style: textStyles.h1,
                                textAlign: TextAlign.center,
                              ),
                            ),
                            const SizedBox(height: HikaSpacing.lg),
                            Text(
                              l10n.forceUpdateMessage,
                              style: textStyles.body.copyWith(
                                color: colors.textSecondary,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  HikaButton.primary(
                    label: l10n.forceUpdateButton,
                    onPressed: () => _openStore(context),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
