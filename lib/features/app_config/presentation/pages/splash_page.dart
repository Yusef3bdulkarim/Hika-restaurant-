import 'dart:async' show unawaited;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/launcher/url_launcher_service.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/hika_system_bars.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_bottom_sheet.dart';
import '../../../../core/widgets/hika_button.dart';
import '../../../../core/widgets/hika_illustration.dart';
import '../../../../core/widgets/hika_logo.dart';
import '../../../../core/widgets/hika_spinner.dart';
import '../bloc/splash_bloc.dart';
import '../utils/open_store.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key, required this.launcher});

  /// Opens the store from the optional update sheet.
  final UrlLauncherService launcher;

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    context.read<SplashBloc>().add(const StartSplash());
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<SplashBloc, SplashState>(
      listener: (context, state) {
        if (state is SplashNavigate) {
          _navigate(context, state.route);
        }
      },
      // A navigate state keeps the last look until the next page shows.
      child: BlocBuilder<SplashBloc, SplashState>(
        buildWhen: (_, state) => state is! SplashNavigate,
        builder: (context, state) => switch (state) {
          SplashLoading(:final isSlow) => _SplashBrand(isSlow: isSlow),
          SplashNavigate() => const _SplashBrand(isSlow: false),
          SplashProblem(:final kind) => _SplashProblemView(kind: kind),
        },
      ),
    );
  }

  void _navigate(BuildContext context, SplashRoute route) {
    switch (route) {
      case SplashRoute.home:
        context.go(AppRoutes.home);
      case SplashRoute.welcome:
        context.go(AppRoutes.welcome);
      case SplashRoute.forceUpdate:
        context.go(AppRoutes.forceUpdate);
      case SplashRoute.maintenance:
        context.go(AppRoutes.maintenance);
      case SplashRoute.optionalUpdate:
        unawaited(_showOptionalUpdateSheet(context));
    }
  }

  /// Every way out of the sheet (later, back, drag down, scrim) continues
  /// the gate checks; update keeps it open.
  Future<void> _showOptionalUpdateSheet(BuildContext context) async {
    await showHikaBottomSheet<void>(
      context,
      child: _OptionalUpdateSheet(launcher: widget.launcher),
    );
    if (!context.mounted) return;
    context.read<SplashBloc>().add(const DismissOptionalUpdate());
  }
}

/// `M8-33-General` optional variant: update opens the store and keeps the
/// sheet open; a failure shows a line under the buttons.
class _OptionalUpdateSheet extends StatefulWidget {
  const _OptionalUpdateSheet({required this.launcher});

  final UrlLauncherService launcher;

  @override
  State<_OptionalUpdateSheet> createState() => _OptionalUpdateSheetState();
}

class _OptionalUpdateSheetState extends State<_OptionalUpdateSheet> {
  bool _openFailed = false;

  Future<void> _update() async {
    final opened = await openStore(context, widget.launcher);
    if (!mounted) return;
    setState(() => _openFailed = !opened);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textStyles = context.textStyles;
    return Padding(
      padding: const EdgeInsets.all(HikaSpacing.lg),
      child: Column(
        children: [
          const HikaIllustration(
            HikaIllustrations.appUpdate,
            size: HikaIllustrationSize.sheet,
          ),
          const SizedBox(height: HikaSpacing.md),
          Semantics(
            header: true,
            namesRoute: true,
            child: Text(
              l10n.optionalUpdateTitle,
              style: textStyles.h2,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: HikaSpacing.md),
          Text(
            l10n.optionalUpdateMessage,
            style: textStyles.body.copyWith(color: colors.textSecondary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: HikaSpacing.lg),
          HikaButton.primary(
            label: l10n.optionalUpdateButton,
            size: HikaButtonSize.large,
            onPressed: _update,
          ),
          const SizedBox(height: HikaSpacing.sm),
          HikaButton.text(
            label: l10n.optionalUpdateLater,
            onPressed: () => Navigator.of(context).pop(),
          ),
          Semantics(
            liveRegion: true,
            child: _openFailed
                ? Padding(
                    padding: const EdgeInsets.only(top: HikaSpacing.sm),
                    child: Text(
                      l10n.storeOpenFailed,
                      style: textStyles.bodySmall.copyWith(
                        color: colors.errorFg,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

/// `M2-01-Splash` normal + slow: white logo on `primary`.
class _SplashBrand extends StatelessWidget {
  const _SplashBrand({required this.isSlow});

  final bool isSlow;

  static const _logoWidth = 148.0;

  /// Design: the logo sits 40 above the center.
  static const _logoLift = 40.0;

  /// Design: the slow line starts at 520 of 812.
  static const _slowAlignment = Alignment(0, 0.39);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AnnotatedRegion(
      value: HikaSystemBars.onPrimary,
      child: Scaffold(
        backgroundColor: colors.primary,
        body: Stack(
          children: [
            Center(
              child: Padding(
                padding: const EdgeInsets.only(bottom: _logoLift),
                child: HikaLogo(
                  width: _logoWidth,
                  color: colors.onPrimary,
                  semanticLabel: AppLocalizations.of(context).appTitle,
                ),
              ),
            ),
            if (isSlow)
              const Align(alignment: _slowAlignment, child: _SlowLine()),
          ],
        ),
      ),
    );
  }
}

class _SlowLine extends StatelessWidget {
  const _SlowLine();

  @override
  Widget build(BuildContext context) {
    final color = context.colors.onPrimary;
    return Semantics(
      liveRegion: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: HikaSpinner(size: 28, color: color, trackOpacity: 0.3),
          ),
          const SizedBox(height: HikaSpacing.md),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: HikaSpacing.xl),
            child: Text(
              AppLocalizations.of(context).splashSlow,
              style: context.textStyles.bodyStrong.copyWith(color: color),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}

/// `M2-01-Splash-Offline` / `-Error`: first launch could not load the config.
class _SplashProblemView extends StatelessWidget {
  const _SplashProblemView({required this.kind});

  final SplashProblemKind kind;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textStyles = context.textStyles;
    final (illustration, title, message) = switch (kind) {
      SplashProblemKind.offline => (
        HikaIllustrations.offline,
        l10n.offlineTitle,
        l10n.splashOfflineMessage,
      ),
      SplashProblemKind.error => (
        HikaIllustrations.serverError,
        l10n.splashErrorTitle,
        l10n.errorScreenMessage,
      ),
    };

    return AnnotatedRegion(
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
                const HikaLogoBadge(),
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      child: Semantics(
                        liveRegion: true,
                        child: Column(
                          children: [
                            HikaIllustration(illustration),
                            const SizedBox(height: HikaSpacing.md),
                            Semantics(
                              header: true,
                              child: Text(
                                title,
                                style: textStyles.h1,
                                textAlign: TextAlign.center,
                              ),
                            ),
                            const SizedBox(height: HikaSpacing.md),
                            Text(
                              message,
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
                ),
                HikaButton.primary(
                  label: l10n.retry,
                  onPressed: () =>
                      context.read<SplashBloc>().add(const RetrySplash()),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
