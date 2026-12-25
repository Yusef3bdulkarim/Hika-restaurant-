import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_motion.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_shadows.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_button.dart';
import '../../../../core/widgets/hika_logo.dart';
import '../bloc/push_prompt_bloc.dart';
import 'push_sample_cards.dart';

/// The permission sheet (designs `M5-19-PermCash`, `-PermTransfer`): what the
/// notifications look like, «تفعيل الإشعارات» and «ليس الآن». Open it when
/// [bloc] is [PushPromptReady]. The future completes once it is closed.
///
/// «ليس الآن», back, a drag down and a scrim tap close it with no event (F2).
/// «تفعيل الإشعارات» sends [PushPromptAccepted]: from there the sheet stays,
/// and nothing the customer does closes it, until [PushPromptDone] or
/// [PushPromptFailed] does. The message of a failure is the caller's.
///
/// Its own sheet, not `showHikaBottomSheet`: a panel up to the edges and other
/// corners. The scrim, the shadow, the motion and the 90 % are the same.
Future<void> showPushPromptSheet(
  BuildContext context, {
  required PushPromptKind kind,
  required PushPromptBloc bloc,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  // Drops the 640 max width of Material.
  constraints: const BoxConstraints(),
  barrierColor: context.colors.scrim,
  // The box, corners and shadow are drawn by the body; no clip so the shadow
  // shows.
  backgroundColor: Colors.transparent,
  elevation: 0,
  clipBehavior: Clip.none,
  sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
      ? AnimationStyle.noAnimation
      : const AnimationStyle(
          duration: HikaMotion.slowIn,
          reverseDuration: HikaMotion.slowOut,
        ),
  builder: (_) => _PushPromptSheet(kind: kind, bloc: bloc),
);

/// Closes the sheet of [context]. Does nothing once it is closing: it would
/// pop the page under it.
void _close(BuildContext context) {
  if (ModalRoute.isCurrentOf(context) != true) return;
  Navigator.of(context).pop();
}

/// Closes the sheet of [context] on the answer, also from under a route over
/// it: the answer comes once. A route that is closing is no longer active.
void _closeOnAnswer(BuildContext context) {
  final route = ModalRoute.of(context);
  if (route == null || !route.isActive) return;
  final navigator = Navigator.of(context);
  route.isCurrent ? navigator.pop() : navigator.removeRoute(route);
}

class _PushPromptSheet extends StatelessWidget {
  const _PushPromptSheet({required this.kind, required this.bloc});

  final PushPromptKind kind;
  final PushPromptBloc bloc;

  static const _maxHeightRatio = 0.9;

  // Design value.
  static const _corners = BorderRadius.vertical(top: Radius.circular(28));

  @override
  Widget build(BuildContext context) {
    final sheet = Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * _maxHeightRatio,
      ),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: _corners,
        boxShadow: HikaShadows.elevation2,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: _corners,
            child: _Panel(kind: kind),
          ),
          Flexible(
            child: SingleChildScrollView(
              child: _Body(kind: kind, bloc: bloc),
            ),
          ),
        ],
      ),
    );

    return BlocListener<PushPromptBloc, PushPromptState>(
      bloc: bloc,
      listenWhen: (_, state) =>
          state is PushPromptDone || state is PushPromptFailed,
      listener: (context, _) => _closeOnAnswer(context),
      child: BlocSelector<PushPromptBloc, PushPromptState, bool>(
        bloc: bloc,
        selector: (state) => state is PushPromptAsking,
        builder: (_, isAsking) => PopScope(
          canPop: !isAsking,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            // Takes the vertical drag from the sheet while asking.
            onVerticalDragStart: isAsking ? (_) {} : null,
            child: IgnorePointer(ignoring: isAsking, child: sheet),
          ),
        ),
      ),
    );
  }
}

/// The red panel: three logo rings, the sample cards and the handle.
class _Panel extends StatelessWidget {
  const _Panel({required this.kind});

  final PushPromptKind kind;

  // Design values.
  static const _height = 220.0;
  static const _gradientStart = Color(0xFFA8232F);
  static const _handleWidth = 36.0;
  static const _handleHeight = 4.0;
  static const _handleAlpha = 0.45;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      height: _height,
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: Alignment.topCenter,
          radius: 1,
          transform: const _PanelEllipse(),
          colors: [_gradientStart, c.primary, c.primaryDeep],
          stops: const [0, 0.48, 1],
        ),
      ),
      child: Stack(
        children: [
          // Physical sides: the drawing does not turn with the language.
          Positioned(
            top: -150,
            left: -120,
            child: _Rings(size: 420, color: c.onPrimary, alpha: 0.11),
          ),
          Positioned(
            top: 30,
            right: -140,
            child: _Rings(size: 300, color: c.onPrimary, alpha: 0.09),
          ),
          Positioned(
            top: 150,
            left: 150,
            child: _Rings(size: 160, color: c.onPrimary, alpha: 0.07),
          ),
          Positioned.fill(child: PushSampleCards(kind: kind)),
          // Decorative: drag works on the whole sheet, and screen readers use
          // «ليس الآن» or back.
          Positioned(
            top: HikaSpacing.sm,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                width: _handleWidth,
                height: _handleHeight,
                decoration: BoxDecoration(
                  color: c.onPrimary.withValues(alpha: _handleAlpha),
                  borderRadius: BorderRadius.circular(HikaRadii.full),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Turns the circle of a [RadialGradient] with a radius of 1 (the shortest
/// side) into the ellipse of the design: 120 % of the width by 100 % of the
/// height, from the middle of the top.
class _PanelEllipse extends GradientTransform {
  const _PanelEllipse();

  static const _widthRatio = 1.2;

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) {
    final center = bounds.topCenter;
    final radius = bounds.shortestSide;
    return Matrix4.translationValues(center.dx, center.dy, 0)
      ..multiply(
        Matrix4.diagonal3Values(
          bounds.width * _widthRatio / radius,
          bounds.height / radius,
          1,
        ),
      )
      ..multiply(Matrix4.translationValues(-center.dx, -center.dy, 0));
  }
}

class _Rings extends StatelessWidget {
  const _Rings({required this.size, required this.color, required this.alpha});

  final double size;
  final Color color;
  final double alpha;

  @override
  Widget build(BuildContext context) => HikaLogo(
    width: size,
    variant: HikaLogoVariant.rings,
    color: color.withValues(alpha: alpha),
  );
}

/// The title, the line and the two buttons.
class _Body extends StatelessWidget {
  const _Body({required this.kind, required this.bloc});

  final PushPromptKind kind;
  final PushPromptBloc bloc;

  // Design values. The bottom one covers the home indicator.
  static const _top = 22.0;
  static const _bottom = 34.0;
  static const _titleSize = 22.0;
  static const _aboveButtons = 20.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.textStyles;
    final (title, line) = switch (kind) {
      PushPromptKind.delivery => (l10n.pushTitle, l10n.pushLine),
      PushPromptKind.pickup => (l10n.pushTitle, l10n.pushLinePickup),
      PushPromptKind.transfer => (
        l10n.pushTitleTransfer,
        l10n.pushLineTransfer,
      ),
    };

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(
        HikaSpacing.xl,
        _top,
        HikaSpacing.xl,
        _bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            header: true,
            namesRoute: true,
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: t.h2.copyWith(fontSize: _titleSize),
            ),
          ),
          const SizedBox(height: HikaSpacing.inline),
          Text(
            line,
            textAlign: TextAlign.center,
            style: t.body.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: _aboveButtons),
          BlocSelector<PushPromptBloc, PushPromptState, bool>(
            bloc: bloc,
            // Also while the sheet slides out after the answer.
            selector: (state) => state is! PushPromptReady,
            builder: (_, isLoading) => HikaButton.primary(
              label: l10n.pushAllow,
              size: HikaButtonSize.large,
              isLoading: isLoading,
              onPressed: () => bloc.add(const PushPromptAccepted()),
            ),
          ),
          const SizedBox(height: HikaSpacing.inline),
          HikaButton.text(
            label: l10n.pushLater,
            onPressed: () => _close(context),
          ),
        ],
      ),
    );
  }
}
