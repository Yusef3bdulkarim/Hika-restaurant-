import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/hika_system_bars.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_button.dart';
import '../../../../core/widgets/hika_logo.dart';
import '../bloc/welcome_bloc.dart';

/// First-launch welcome (`M2-02-Welcome-C`, direction ج text 1).
class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context) {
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
          body: const SafeArea(
            // Scrolls only when the content is taller than the screen
            // (small phones, large font); otherwise the buttons sit at the bottom.
            child: CustomScrollView(
              slivers: [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Intro(),
                      Spacer(),
                      SizedBox(height: HikaSpacing.xl),
                      _Actions(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Intro extends StatelessWidget {
  const _Intro();

  /// Design size 72 / 82: a one-off hero size, kept local (not a token).
  static const _headlineSize = 72.0;
  static const _headlineHeight = 82.0;
  static const _barWidth = 48.0;
  static const _barHeight = 4.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textStyles = context.textStyles;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        HikaSpacing.xl,
        HikaSpacing.lg,
        HikaSpacing.xl,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const HikaLogoBadge(),
          const SizedBox(height: HikaSpacing.xxl),
          Semantics(
            header: true,
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: '${l10n.welcomeHeadlineLine1}\n'),
                  TextSpan(text: '${l10n.welcomeHeadlineLine2}\n'),
                  TextSpan(
                    text: l10n.welcomeHeadlineLine3,
                    style: TextStyle(color: colors.textPrimary),
                  ),
                ],
              ),
              style: textStyles.display.copyWith(
                fontSize: _headlineSize,
                height: _headlineHeight / _headlineSize,
                color: colors.primary,
              ),
            ),
          ),
          const SizedBox(height: HikaSpacing.lg + HikaSpacing.xs),
          Container(
            width: _barWidth,
            height: _barHeight,
            decoration: BoxDecoration(
              color: colors.primary,
              borderRadius: BorderRadius.circular(HikaRadii.full),
            ),
          ),
          const SizedBox(height: HikaSpacing.md),
          Text(
            l10n.welcomeLine,
            style: textStyles.body.copyWith(color: colors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        HikaSpacing.screenMargin,
        0,
        HikaSpacing.screenMargin,
        HikaSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HikaButton.primary(
            label: l10n.welcomeCreateAccount,
            onPressed: () => context.push(AppRoutes.register),
          ),
          const SizedBox(height: HikaSpacing.sm),
          HikaButton.secondary(
            label: l10n.welcomeLogin,
            onPressed: () => context.push(AppRoutes.login),
          ),
          const SizedBox(height: HikaSpacing.sm),
          Center(
            child: HikaButton.text(
              label: l10n.welcomeGuest,
              onPressed: () =>
                  context.read<WelcomeBloc>().add(const StartApp()),
            ),
          ),
        ],
      ),
    );
  }
}
