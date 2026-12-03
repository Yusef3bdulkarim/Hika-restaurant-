import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/hika_system_bars.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_button.dart';
import '../../../../core/widgets/hika_logo.dart';
import '../bloc/welcome_bloc.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocListener<WelcomeBloc, WelcomeState>(
      listener: (context, state) {
        if (state is WelcomeNavigateHome) {
          context.go(AppRoutes.home);
        }
      },
      child: AnnotatedRegion(
        value: HikaSystemBars.onLight,
        child: Scaffold(
          backgroundColor: context.colors.background,
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: HikaSpacing.screenMargin,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Spacer(),
                  const Center(child: HikaLogo(width: 120)),
                  const SizedBox(height: HikaSpacing.xl),
                  Text(
                    l10n.welcomeTitle,
                    style: context.textStyles.h1,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: HikaSpacing.sm),
                  Text(
                    l10n.welcomeSubtitle,
                    style: context.textStyles.body,
                    textAlign: TextAlign.center,
                  ),
                  const Spacer(),
                  HikaButton.primary(
                    label: l10n.welcomeStart,
                    onPressed: () =>
                        context.read<WelcomeBloc>().add(const StartApp()),
                  ),
                  const SizedBox(height: HikaSpacing.lg),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
