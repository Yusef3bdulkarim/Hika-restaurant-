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

/// First-launch welcome (`M2-02-Welcome-F`): red page with rings.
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
        value: HikaSystemBars.onPrimary,
        child: Scaffold(
          backgroundColor: context.colors.primary,
          body: const Stack(
            children: [
              Positioned.fill(child: _Backdrop()),
              SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      // Scrolls only when the intro is taller than the space
                      // above the button (small phones, large font).
                      child: CustomScrollView(
                        slivers: [
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: _Intro(),
                          ),
                        ],
                      ),
                    ),
                    _Actions(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Decorative rings behind the whole page (status bar included).
class _Backdrop extends StatelessWidget {
  const _Backdrop();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ExcludeSemantics(
      child: CustomPaint(
        painter: _RingsPainter(
          fill: colors.primaryPressed,
          stroke: colors.background,
        ),
      ),
    );
  }
}

class _RingsPainter extends CustomPainter {
  const _RingsPainter({required this.fill, required this.stroke});

  final Color fill;
  final Color stroke;

  /// Design values (360 × 800). Radii stay fixed on every screen size; the
  /// center is the middle, at 46.5 % of the page height.
  static const _centerY = 0.465;
  static const _fillRadius = 206.0;
  static const _innerRingRadius = 262.0;
  static const _outerRingRadius = 318.0;
  static const _innerRingAlpha = 0.12;
  static const _outerRingAlpha = 0.07;
  static const _ringWidth = 1.5;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * _centerY);
    canvas.drawCircle(center, _fillRadius, Paint()..color = fill);
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _ringWidth;
    canvas
      ..drawCircle(
        center,
        _innerRingRadius,
        ring..color = stroke.withValues(alpha: _innerRingAlpha),
      )
      ..drawCircle(
        center,
        _outerRingRadius,
        ring..color = stroke.withValues(alpha: _outerRingAlpha),
      );
  }

  @override
  bool shouldRepaint(_RingsPainter oldDelegate) =>
      oldDelegate.fill != fill || oldDelegate.stroke != stroke;
}

class _Intro extends StatelessWidget {
  const _Intro();

  /// Smallest gap kept by each flexible spacer.
  static const _minGap = HikaSpacing.lg;

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.fromLTRB(
        HikaSpacing.xl,
        HikaSpacing.xxxl,
        HikaSpacing.xl,
        HikaSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _LogoRing(),
          SizedBox(height: _minGap),
          Spacer(),
          _Headline(),
          SizedBox(height: _minGap),
          Spacer(),
          _Line(),
        ],
      ),
    );
  }
}

/// Logo badge with a 4 dp `primaryPressed` ring that takes no layout space.
class _LogoRing extends StatelessWidget {
  const _LogoRing();

  static const _ringWidth = 4.0;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: context.colors.primaryPressed,
            spreadRadius: _ringWidth,
          ),
        ],
      ),
      child: const HikaLogoBadge(),
    );
  }
}

/// «ساخن سريع هيكا» on 3 staggered lines, read once as one header. Fixed size
/// at every font scale (design `-Font130`); a line shrinks only when the
/// screen is too narrow for it.
class _Headline extends StatelessWidget {
  const _Headline();

  /// One-off hero sizes from the design, kept local (not tokens).
  static const _size = 96.0;
  static const _height = 104.0;
  static const _lastSize = 120.0;
  static const _lastHeight = 128.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final style = context.textStyles.display.copyWith(
      fontSize: _size,
      height: _height / _size,
      color: colors.primaryTint,
    );
    return Semantics(
      header: true,
      label: [
        l10n.welcomeHeadlineLine1,
        l10n.welcomeHeadlineLine2,
        l10n.welcomeHeadlineLine3,
      ].join(' '),
      child: ExcludeSemantics(
        child: Column(
          children: [
            _HeadlineLine(
              text: l10n.welcomeHeadlineLine1,
              style: style,
              alignment: AlignmentDirectional.centerStart,
            ),
            _HeadlineLine(
              text: l10n.welcomeHeadlineLine2,
              style: style,
              alignment: Alignment.center,
            ),
            _HeadlineLine(
              text: l10n.welcomeHeadlineLine3,
              style: style.copyWith(
                fontSize: _lastSize,
                height: _lastHeight / _lastSize,
                color: colors.onPrimary,
              ),
              alignment: AlignmentDirectional.centerEnd,
            ),
          ],
        ),
      ),
    );
  }
}

class _HeadlineLine extends StatelessWidget {
  const _HeadlineLine({
    required this.text,
    required this.style,
    required this.alignment,
  });

  final String text;
  final TextStyle style;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          text,
          maxLines: 1,
          textScaler: TextScaler.noScaling,
          style: style,
        ),
      ),
    );
  }
}

/// Body line with a full-height bar at its start.
class _Line extends StatelessWidget {
  const _Line();

  /// Design size 17 / 28: kept local (no matching token).
  static const _fontSize = 17.0;
  static const _lineHeight = 28.0;
  static const _barWidth = 6.0;
  static const _gap = 14.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            width: _barWidth,
            decoration: BoxDecoration(
              color: colors.primaryTint,
              borderRadius: BorderRadius.circular(HikaRadii.full),
            ),
          ),
          const SizedBox(width: _gap),
          Expanded(
            child: Text(
              l10n.welcomeLine,
              style: context.textStyles.bodyStrong.copyWith(
                fontSize: _fontSize,
                height: _lineHeight / _fontSize,
                color: colors.onPrimaryMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// White pill button pinned under the scroll area: home as a guest.
class _Actions extends StatelessWidget {
  const _Actions();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        HikaSpacing.xl,
        HikaSpacing.md,
        HikaSpacing.xl,
        HikaSpacing.xl,
      ),
      child: HikaButton.inverse(
        label: l10n.welcomeGuest,
        size: HikaButtonSize.large,
        onPressed: () => context.read<WelcomeBloc>().add(const StartApp()),
      ),
    );
  }
}
