import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/hika_system_bars.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_button.dart';
import '../../../../core/widgets/hika_illustration.dart';

class ForceUpdatePage extends StatelessWidget {
  const ForceUpdatePage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PopScope(
      canPop: false,
      child: AnnotatedRegion(
        value: HikaSystemBars.onLight,
        child: Scaffold(
          backgroundColor: context.colors.background,
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: HikaSpacing.xl,
                  vertical: HikaSpacing.xxl,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const HikaIllustration(HikaIllustrations.appUpdate),
                    const SizedBox(height: HikaSpacing.lg),
                    Semantics(
                      header: true,
                      child: Text(
                        l10n.forceUpdateTitle,
                        style: context.textStyles.h1,
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: HikaSpacing.lg),
                    Text(
                      l10n.forceUpdateMessage,
                      style: context.textStyles.body.copyWith(
                        color: context.colors.textSecondary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: HikaSpacing.xl),
                    IntrinsicWidth(
                      child: HikaButton.primary(
                        label: l10n.forceUpdateButton,
                        onPressed: () {},
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
