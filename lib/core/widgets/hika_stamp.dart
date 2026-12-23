import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/generated/app_localizations.dart';
import '../theme/hika_motion.dart';
import '../theme/theme_context.dart';
import '../utils/formatters.dart';
import 'hika_icon.dart';
import 'hika_logo.dart';

enum _StampKind { order, delivered, placed }

/// The Hika stamp (design `M1-Stamp`): the logo rings in one ink color with
/// the order number or the added balance inside, 168 (120 for
/// [HikaStamp.placed]), turned −8°, at 0.94 opacity. Only on order confirmed
/// and order delivered; anywhere else the app uses the plain [HikaLogo].
/// Screen readers hear one label.
///
/// With [animate] it is stamped once on paper (`HO-00-Decisions`): after
/// [delay], 130 % turned −14° → 110 % → 96 % (the hit, one haptic) → 100 %
/// turned −8°, over `moment`. With reduced motion it only fades in over
/// `base`; the haptic still fires.
///
/// The turn and the 130 % frame paint outside the box: keep the stamp out of
/// a clipping parent, or give it room around it.
class HikaStamp extends StatefulWidget {
  /// Order confirmed: `primary` rings, the word logo and [number].
  const HikaStamp.order({required int number, this.animate = true, super.key})
    : _kind = _StampKind.order,
      _value = number,
      onDone = null,
      waiting = false;

  /// Order delivered: `positive` rings, a check and the [amount] added to
  /// the balance in `positiveDeep`.
  const HikaStamp.delivered({
    required num amount,
    this.animate = true,
    super.key,
  }) : _kind = _StampKind.delivered,
       _value = amount,
       onDone = null,
       waiting = false;

  /// Order confirmation page (`M5-19-Confirm`): [placedSize], `primary`
  /// rings, the word logo and `#`[number], no small text. [onDone] is called
  /// once when the moment (or the reduced motion fade) ends, after the first
  /// frame when [animate] is false, and never after the stamp is gone.
  /// [waiting] draws it all in `infoFg`, the blue of a transfer under review
  /// (`M5-19-Transfer`).
  const HikaStamp.placed({
    required int number,
    this.animate = true,
    this.onDone,
    this.waiting = false,
    super.key,
  }) : _kind = _StampKind.placed,
       _value = number;

  static const size = 168.0;

  /// The size of [HikaStamp.placed].
  static const placedSize = 120.0;

  /// −8°, the resting turn.
  static const angle = -8 * math.pi / 180;
  static const opacity = 0.94;

  /// Wait before stamping, so the page transition ends first (`M1-Stamp`).
  static const delay = Duration(milliseconds: 400);

  /// False = shown at rest at once, no haptic.
  final bool animate;

  /// Called once the stamp is at rest. Only on [HikaStamp.placed].
  final VoidCallback? onDone;

  /// Blue (`infoFg`) in place of `primary`. Only on [HikaStamp.placed].
  final bool waiting;

  final _StampKind _kind;
  final num _value;

  @override
  State<HikaStamp> createState() => _HikaStampState();
}

class _HikaStampState extends State<HikaStamp>
    with SingleTickerProviderStateMixin {
  static const _startAngle = -14 * math.pi / 180;

  /// The hit: end of the 2nd of 3 even steps, inside the motion part.
  static const _hitAt = 2 / 3;

  // Keyframes over the motion part (linear inside each step).
  static final _scale = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 1.3, end: 1.1), weight: 1),
    TweenSequenceItem(tween: Tween(begin: 1.1, end: 0.96), weight: 1),
    TweenSequenceItem(tween: Tween(begin: 0.96, end: 1), weight: 1),
  ]);
  static final _turn = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(begin: _startAngle, end: HikaStamp.angle),
      weight: 2,
    ),
    TweenSequenceItem(tween: ConstantTween(HikaStamp.angle), weight: 1),
  ]);
  static final _fadeIn = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 0, end: 1), weight: 1),
    TweenSequenceItem(tween: ConstantTween(1), weight: 2),
  ]);

  /// `preserve`: the phone's reduced motion is a fade of its own, not the
  /// stamp 20 times faster.
  late final AnimationController _controller = AnimationController(
    vsync: this,
    animationBehavior: AnimationBehavior.preserve,
  );

  /// The motion part of [_controller], after the delay.
  late final CurvedAnimation _motion;

  /// Reduced motion: a plain fade, the stamp already at rest.
  late final Animation<double> _fade;
  bool _reducedMotion = false;
  bool _hit = false;
  bool _done = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Set up once: a later change of the setting must not replay the stamp.
    if (_controller.duration != null) return;
    _reducedMotion = MediaQuery.disableAnimationsOf(context);
    final run = _reducedMotion ? HikaMotion.base : HikaMotion.moment;
    final total = HikaStamp.delay + run;
    _controller.duration = total;
    _motion = CurvedAnimation(
      parent: _controller,
      curve: Interval(HikaStamp.delay.inMicroseconds / total.inMicroseconds, 1),
    );
    _fade = _reducedMotion ? _motion : _fadeIn.animate(_motion);
    if (widget.animate) {
      _motion.addListener(_onTick);
      _controller
        ..addListener(_onProgress)
        ..forward();
    } else {
      _controller.value = 1;
      // After the frame: the caller may rebuild in onDone.
      WidgetsBinding.instance.addPostFrameCallback((_) => _finish());
    }
  }

  /// At rest on the frame that reaches the end: the controller only says
  /// `completed` one frame later.
  void _onProgress() {
    if (_controller.value == 1) _finish();
  }

  void _finish() {
    if (_done || !mounted) return;
    _done = true;
    widget.onDone?.call();
  }

  void _onTick() {
    if (_hit || _motion.value < _hitAt) return;
    _hit = true;
    HapticFeedback.mediumImpact();
  }

  @override
  void dispose() {
    _motion.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final l10n = AppLocalizations.of(context);
    final value = widget._value;
    final (ring, ink) = switch (widget._kind) {
      _StampKind.placed when widget.waiting => (c.infoFg, c.infoFg),
      _StampKind.order || _StampKind.placed => (c.primary, c.primary),
      _StampKind.delivered => (c.positive, c.positiveDeep),
    };
    final small = t.micro.copyWith(color: ink);
    // Stamp-only sizes, from `priceLarge` (20/700 Readex).
    final number = t.priceLarge.copyWith(
      fontSize: 32,
      height: 40 / 32,
      color: ink,
    );
    final amount = t.priceLarge.copyWith(
      fontSize: 24,
      height: 32 / 24,
      color: ink,
    );

    final (label, content) = switch (widget._kind) {
      _StampKind.order => (
        '${l10n.stampOrderNumber} $value',
        [
          HikaLogo(width: 64, variant: HikaLogoVariant.word, color: ink),
          Text('$value', textDirection: TextDirection.ltr, style: number),
          Text(l10n.stampOrderNumber, style: small),
        ],
      ),
      _StampKind.placed => (
        '${l10n.stampOrderNumber} $value',
        [
          HikaLogo(width: 46, variant: HikaLogoVariant.word, color: ink),
          Text(
            '#$value',
            textDirection: TextDirection.ltr,
            style: t.priceLarge.copyWith(fontSize: 23, height: 1.2, color: ink),
          ),
        ],
      ),
      _StampKind.delivered => (
        '${l10n.stampAddedToBalance} ${l10n.money(value)}',
        [
          HikaIcon(HikaIcons.check, size: 36, color: ink),
          Text('+${l10n.money(value)}', style: amount),
          Text(l10n.stampAddedToBalance, style: small),
        ],
      ),
    };

    final dimension = widget._kind == _StampKind.placed
        ? HikaStamp.placedSize
        : HikaStamp.size;

    return Semantics(
      container: true,
      label: label,
      excludeSemantics: true,
      child: FadeTransition(
        opacity: _fade,
        child: AnimatedBuilder(
          animation: _motion,
          builder: (context, child) {
            final (scale, turn) = _reducedMotion
                ? (1.0, HikaStamp.angle)
                : (_scale.evaluate(_motion), _turn.evaluate(_motion));
            return Transform(
              alignment: Alignment.center,
              transform: Matrix4.rotationZ(turn)
                ..multiply(Matrix4.diagonal3Values(scale, scale, 1)),
              child: child,
            );
          },
          child: Opacity(
            opacity: HikaStamp.opacity,
            child: SizedBox.square(
              dimension: dimension,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  HikaLogo(
                    width: dimension,
                    variant: HikaLogoVariant.rings,
                    color: ring,
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 2,
                    children: content,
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
