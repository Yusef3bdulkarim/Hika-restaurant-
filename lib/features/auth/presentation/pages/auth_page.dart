import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/launcher/url_launcher_service.dart';
import '../../../../core/result/api_result.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_logo.dart';
import '../../../../core/widgets/hika_pressable.dart';
import '../../../../core/widgets/hika_snackbar.dart';
import '../../../../core/widgets/hika_spinner.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../app_config/domain/entities/app_config.dart';
import '../../../app_config/presentation/bloc/app_config_bloc.dart';
import '../../domain/entities/auth_reason.dart';
import '../bloc/sign_in_bloc.dart';
import '../widgets/auth_dark_frame.dart';

/// Sign-in screen (`M2-07-Auth`): a card on a deep red page. The subtitle
/// follows [reason]; X closes it with `false`, a sign-in with `true`.
/// While [SignInBloc] is loading the page cannot close, so it never closes
/// under a running sign-in. Needs a [SignInBloc] above it.
class AuthPage extends StatelessWidget {
  const AuthPage({super.key, required this.reason, required this.launcher});

  final AuthReason reason;
  final UrlLauncherService launcher;

  @override
  Widget build(BuildContext context) {
    return BlocListener<SignInBloc, SignInState>(
      listenWhen: (_, state) => state is SignInSucceeded,
      listener: (context, _) => Navigator.of(context).pop(true),
      child: _CloseGuard(
        child: AuthDarkFrame(
          topButton: const _CloseButton(),
          card: _Card(reason: reason, launcher: launcher),
        ),
      ),
    );
  }
}

bool _isLoading(SignInState state) => state is SignInLoading;

/// Blocks system back while a sign-in runs.
class _CloseGuard extends StatelessWidget {
  const _CloseGuard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<SignInBloc, SignInState, bool>(
      selector: _isLoading,
      // System back pops `false` like the X (route contract), never `null`.
      builder: (context, loading) => PopScope<bool>(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop || loading) return;
          Navigator.of(context).pop(false);
        },
        child: child,
      ),
    );
  }
}

/// White X, 48 × 48: closes the screen with `false`. Off while loading.
class _CloseButton extends StatelessWidget {
  const _CloseButton();

  @override
  Widget build(BuildContext context) {
    final loading = context.select((SignInBloc bloc) => _isLoading(bloc.state));
    return AuthDarkIconButton(
      icon: HikaIcons.close,
      semanticLabel: AppLocalizations.of(context).sheetClose,
      onTap: loading ? null : () => Navigator.of(context).pop(false),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.reason, required this.launcher});

  final AuthReason reason;
  final UrlLauncherService launcher;

  /// Design values, kept local (no matching tokens).
  static const _logoSize = 72.0;
  static const _logoRingWidth = 6.0;
  static const _logoGap = 18.0;
  static const _subtitleGap = 6.0;
  static const _termsGap = 20.0;

  @override
  Widget build(BuildContext context) {
    return AuthDarkCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: HikaLogoBadge(
              size: _logoSize,
              ring: (width: _logoRingWidth, color: context.colors.primaryDeep),
            ),
          ),
          const SizedBox(height: _logoGap),
          const _Title(),
          const SizedBox(height: _subtitleGap),
          _Subtitle(reason: reason),
          const SizedBox(height: HikaSpacing.xl),
          const _SignInAlert(),
          const _GoogleButton(),
          const SizedBox(height: _termsGap),
          _TermsLine(launcher: launcher),
          const _SecureLine(),
        ],
      ),
    );
  }
}

/// `h1` font at the design's 28 / 38. Names the route for screen readers.
class _Title extends StatelessWidget {
  const _Title();

  static const _fontSize = 28.0;
  static const _lineHeight = 38.0;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      namesRoute: true,
      child: Text(
        AppLocalizations.of(context).authTitle,
        textAlign: TextAlign.center,
        style: context.textStyles.h1.copyWith(
          fontSize: _fontSize,
          height: _lineHeight / _fontSize,
          color: context.colors.onPrimary,
        ),
      ),
    );
  }
}

class _Subtitle extends StatelessWidget {
  const _Subtitle({required this.reason});

  final AuthReason reason;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = switch (reason) {
      AuthReason.general => l10n.authSubtitleGeneral,
      AuthReason.checkout => l10n.authSubtitleCheckout,
      AuthReason.favorites => l10n.authSubtitleFavorites,
      AuthReason.orders => l10n.authSubtitleOrders,
      AuthReason.loyalty => l10n.authSubtitleLoyalty,
    };
    return Text(
      text,
      textAlign: TextAlign.center,
      style: context.textStyles.body.copyWith(
        color: context.colors.onPrimaryMuted,
      ),
    );
  }
}

/// Offline (warning) or error alert above the Google button after a failed
/// sign-in. Nothing in any other state.
class _SignInAlert extends StatelessWidget {
  const _SignInAlert();

  @override
  Widget build(BuildContext context) {
    final error = context.select(
      (SignInBloc bloc) => switch (bloc.state) {
        SignInFailed(:final error) => error,
        _ => null,
      },
    );
    if (error == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: HikaSpacing.md),
      child: switch (error) {
        SignInError.offline => InlineAlert(
          tone: InlineAlertTone.warning,
          icon: HikaIcons.offline,
          title: l10n.authOffline,
        ),
        SignInError.error => InlineAlert(
          tone: InlineAlertTone.error,
          title: l10n.authError,
        ),
      },
    );
  }
}

/// Google's own button look (white, gray border, dark text, color «G»), so
/// its colors are fixed here instead of theme tokens. While loading, the «G»
/// turns into a spinner and taps are ignored.
class _GoogleButton extends StatelessWidget {
  const _GoogleButton();

  static const _background = Color(0xFFFFFFFF);
  static const _border = Color(0xFF747775);
  static const _foreground = Color(0xFF1F1F1F);
  static const _minHeight = 52.0;
  static const _logoSize = 20.0;
  static const _gap = 10.0;
  static const _lineHeight = 22.0;

  @override
  Widget build(BuildContext context) {
    final style = context.textStyles.bodySemibold;
    final loading = context.select((SignInBloc bloc) => _isLoading(bloc.state));
    return HikaPressable(
      onTap: loading
          ? null
          : () =>
                context.read<SignInBloc>().add(const SignInWithGooglePressed()),
      semanticLabel: loading
          ? AppLocalizations.of(context).authSigningIn
          : null,
      builder: (context, _) => Container(
        constraints: const BoxConstraints(minHeight: _minHeight),
        padding: const EdgeInsets.symmetric(
          horizontal: HikaSpacing.lg,
          vertical: HikaSpacing.md,
        ),
        decoration: const ShapeDecoration(
          color: _background,
          shape: StadiumBorder(side: BorderSide(color: _border)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (loading)
              const HikaSpinner(size: _logoSize, color: _foreground)
            else
              SvgPicture.asset(
                'assets/brand/google_g.svg',
                width: _logoSize,
                height: _logoSize,
                excludeFromSemantics: true,
              ),
            const SizedBox(width: _gap),
            Flexible(
              child: Text(
                AppLocalizations.of(context).authGoogleButton,
                textAlign: TextAlign.center,
                style: style.copyWith(
                  height: _lineHeight / style.fontSize!,
                  color: _foreground,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// «بالمتابعة أنت توافق على الشروط والأحكام وسياسة الخصوصية»; each link opens
/// its page from the loaded config, or shows a snackbar when it cannot.
class _TermsLine extends StatelessWidget {
  const _TermsLine({required this.launcher});

  final UrlLauncherService launcher;

  Future<void> _open(
    BuildContext context,
    String? Function(AppConfig config) pickUrl,
  ) async {
    final state = context.read<AppConfigBloc>().state;
    final url = state is AppConfigLoaded ? pickUrl(state.config) : null;
    final result = await launcher.openWebPage(url);
    switch (result) {
      case ApiSuccess():
        return;
      case ApiFailure():
        if (!context.mounted) return;
        showHikaSnackbar(
          context,
          AppLocalizations.of(context).authLinkOpenFailed,
          tone: HikaSnackbarTone.error,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = context.textStyles.caption.copyWith(
      color: context.colors.borderStrong,
    );
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: HikaSpacing.xs,
      children: [
        Text(l10n.authTermsPrefix, textAlign: TextAlign.center, style: style),
        _TermsLink(
          label: l10n.authTermsLink,
          onTap: () => _open(context, (config) => config.termsUrl),
        ),
        // «و» is written joined to the link after it.
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.authTermsJoin, style: style),
            _TermsLink(
              label: l10n.authPrivacyLink,
              onTap: () => _open(context, (config) => config.privacyUrl),
            ),
          ],
        ),
      ],
    );
  }
}

/// White underlined link, 48 high so it is easy to tap.
class _TermsLink extends StatelessWidget {
  const _TermsLink({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  static const _underlineThickness = 1.5;

  @override
  Widget build(BuildContext context) {
    final color = context.colors.onPrimary;
    return HikaPressable(
      onTap: onTap,
      builder: (context, _) => ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: HikaSpacing.minTouchTarget,
        ),
        child: Align(
          widthFactor: 1,
          heightFactor: 1,
          child: Text(
            label,
            style: context.textStyles.captionSemibold.copyWith(
              color: color,
              decoration: TextDecoration.underline,
              decorationColor: color,
              decorationThickness: _underlineThickness,
            ),
          ),
        ),
      ),
    );
  }
}

/// Shield + «تسجيل الدخول آمن» under a thin divider.
class _SecureLine extends StatelessWidget {
  const _SecureLine();

  static const _gap = 14.0;
  static const _dividerAlpha = 0.14;
  static const _iconSize = 18.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      margin: const EdgeInsets.only(top: _gap),
      padding: const EdgeInsets.only(top: _gap),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: colors.background.withValues(alpha: _dividerAlpha),
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          HikaIcon(
            HikaIcons.shieldCheck,
            size: _iconSize,
            color: colors.borderStrong,
          ),
          const SizedBox(width: HikaSpacing.inline),
          Flexible(
            child: Text(
              AppLocalizations.of(context).authSecure,
              style: context.textStyles.caption.copyWith(
                color: colors.borderStrong,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
