import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/launcher/url_launcher_service.dart';
import '../../../../core/result/api_result.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/hika_system_bars.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_logo.dart';
import '../../../../core/widgets/hika_pressable.dart';
import '../../../../core/widgets/hika_snackbar.dart';
import '../../../app_config/domain/entities/app_config.dart';
import '../../../app_config/presentation/bloc/app_config_bloc.dart';
import '../../domain/entities/auth_reason.dart';

/// Sign-in screen (`M2-07-Auth`): a card on a deep red page. The subtitle
/// follows [reason]; X closes it with `false`.
class AuthPage extends StatelessWidget {
  const AuthPage({super.key, required this.reason, required this.launcher});

  final AuthReason reason;
  final UrlLauncherService launcher;

  /// Design values (360 × 800), measured from the safe area top.
  static const _sideMargin = 20.0;
  static const _contentTop = 64.0;
  static const _closeTop = 4.0;
  static const _closeStart = 8.0;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion(
      value: HikaSystemBars.onPrimary,
      child: Scaffold(
        backgroundColor: context.colors.primaryDeep,
        body: Stack(
          children: [
            const Positioned.fill(child: _Backdrop()),
            SafeArea(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: LayoutBuilder(
                      builder: (context, constraints) => SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(
                          _sideMargin,
                          _contentTop,
                          _sideMargin,
                          HikaSpacing.xxl,
                        ),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight:
                                constraints.maxHeight -
                                _contentTop -
                                HikaSpacing.xxl,
                          ),
                          child: Center(
                            child: _Card(reason: reason, launcher: launcher),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const PositionedDirectional(
                    top: _closeTop,
                    start: _closeStart,
                    child: _CloseButton(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Two circle groups from the design: top start and bottom end.
class _Backdrop extends StatelessWidget {
  const _Backdrop();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ExcludeSemantics(
      child: CustomPaint(
        painter: _CirclesPainter(
          outer: colors.primaryPressed,
          inner: colors.primary,
        ),
      ),
    );
  }
}

class _CirclesPainter extends CustomPainter {
  const _CirclesPainter({required this.outer, required this.inner});

  final Color outer;
  final Color inner;

  /// Design values (360 × 800). Radii stay fixed; each group keeps its
  /// distance from its own corner (top right, bottom left).
  static const _topFromRight = 30.0;
  static const _topY = 96.0;
  static const _topOuterRadius = 190.0;
  static const _topInnerRadius = 118.0;
  static const _bottomX = 20.0;
  static const _bottomFromBottom = 80.0;
  static const _bottomRadius = 210.0;
  static const _bottomRingRadius = 290.0;
  static const _ringWidth = 2.0;

  @override
  void paint(Canvas canvas, Size size) {
    final top = Offset(size.width - _topFromRight, _topY);
    final bottom = Offset(_bottomX, size.height - _bottomFromBottom);
    final fill = Paint()..color = outer;
    canvas
      ..drawCircle(top, _topOuterRadius, fill)
      ..drawCircle(top, _topInnerRadius, Paint()..color = inner)
      ..drawCircle(bottom, _bottomRadius, fill)
      ..drawCircle(
        bottom,
        _bottomRingRadius,
        Paint()
          ..color = outer
          ..style = PaintingStyle.stroke
          ..strokeWidth = _ringWidth,
      );
  }

  @override
  bool shouldRepaint(_CirclesPainter oldDelegate) =>
      oldDelegate.outer != outer || oldDelegate.inner != inner;
}

/// White X, 48 × 48: closes the screen with `false`.
class _CloseButton extends StatelessWidget {
  const _CloseButton();

  @override
  Widget build(BuildContext context) {
    return HikaPressable(
      semanticLabel: AppLocalizations.of(context).sheetClose,
      onTap: () => Navigator.of(context).pop(false),
      builder: (context, _) => SizedBox.square(
        dimension: HikaSpacing.minTouchTarget,
        child: Center(
          child: HikaIcon(HikaIcons.close, color: context.colors.onPrimary),
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.reason, required this.launcher});

  final AuthReason reason;
  final UrlLauncherService launcher;

  /// Design values, kept local (no matching tokens).
  static const _padding = EdgeInsets.fromLTRB(24, 28, 24, 24);
  static const _borderAlpha = 0.18;
  static const _logoGap = 18.0;
  static const _subtitleGap = 6.0;
  static const _termsGap = 20.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.primaryPressed,
        borderRadius: BorderRadius.circular(HikaRadii.lg),
        border: Border.all(
          color: colors.background.withValues(alpha: _borderAlpha),
        ),
      ),
      child: Padding(
        padding: _padding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(child: _LogoRing()),
            const SizedBox(height: _logoGap),
            const _Title(),
            const SizedBox(height: _subtitleGap),
            _Subtitle(reason: reason),
            const SizedBox(height: HikaSpacing.xl),
            // Wired to SignInBloc in task 06.
            _GoogleButton(onPressed: () {}),
            const SizedBox(height: _termsGap),
            _TermsLine(launcher: launcher),
            const _SecureLine(),
          ],
        ),
      ),
    );
  }
}

/// 72 logo badge with a 6 dp `primaryDeep` ring that takes no layout space.
class _LogoRing extends StatelessWidget {
  const _LogoRing();

  static const _size = 72.0;
  static const _ringWidth = 6.0;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(color: context.colors.primaryDeep, spreadRadius: _ringWidth),
        ],
      ),
      child: const HikaLogoBadge(size: _size),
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

/// Google's own button look (white, gray border, dark text, color «G»), so
/// its colors are fixed here instead of theme tokens.
class _GoogleButton extends StatelessWidget {
  const _GoogleButton({required this.onPressed});

  final VoidCallback onPressed;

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
    return HikaPressable(
      onTap: onPressed,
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
