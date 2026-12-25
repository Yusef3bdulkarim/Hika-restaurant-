import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_icon.dart';

/// Which words, icons and times the permission sheet shows (plan 09 F9).
enum PushPromptKind {
  delivery,
  pickup,

  /// A transfer under review, for delivery and pickup.
  transfer,
}

/// One card. [minute] counts from midnight, part of the drawing and not the
/// time of the order (F10).
typedef _Sample = ({HikaIcons icon, String title, String line, int minute});

/// The two sample notifications of the permission sheet (design
/// `M5-19-PermStory`), placed inside its red panel.
///
/// They come once the sheet is fully open: the back card drops to its place,
/// then the front one, each over half of [duration] (F11). With reduced motion
/// both are at rest from the first frame.
///
/// A drawing: silent for screen readers. Only inside a sheet, whose slide it
/// waits for.
class PushSampleCards extends StatefulWidget {
  const PushSampleCards({required this.kind, super.key});

  final PushPromptKind kind;

  /// From the open sheet to both cards at rest.
  static const duration = Duration(milliseconds: 500);

  @override
  State<PushSampleCards> createState() => _PushSampleCardsState();
}

class _PushSampleCardsState extends State<PushSampleCards>
    with SingleTickerProviderStateMixin {
  // Design values (`M5-19-Confirm`, `permcash`).
  static const _backTop = 38.0;
  static const _backSide = 32.0;
  static const _backOpacity = 0.78;
  static const _frontTop = 104.0;
  static const _frontSide = 16.0;
  static const _backShadow = [
    BoxShadow(color: Color(0x5228060A), offset: Offset(0, 12), blurRadius: 28),
  ];
  static const _frontShadow = [
    BoxShadow(color: Color(0x6B28060A), offset: Offset(0, 18), blurRadius: 40),
    BoxShadow(color: Color(0x3828060A), offset: Offset(0, 4), blurRadius: 10),
  ];

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: PushSampleCards.duration,
  );
  late final CurvedAnimation _back = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0, 0.5, curve: Curves.easeOut),
  );
  late final CurvedAnimation _front = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.5, 1, curve: Curves.easeOut),
  );

  /// The slide of the sheet.
  Animation<double>? _sheet;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Set up once: a later change of the setting must not replay the cards.
    if (_sheet != null) return;
    final sheet = _sheet = ModalRoute.of(context)!.animation!;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
      return;
    }
    sheet.addStatusListener(_onSheetStatus);
  }

  void _onSheetStatus(AnimationStatus status) {
    if (!status.isCompleted) return;
    _sheet?.removeStatusListener(_onSheetStatus);
    _controller.forward();
  }

  @override
  void dispose() {
    _sheet?.removeStatusListener(_onSheetStatus);
    _back.dispose();
    _front.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (back, front) = _samplesOf(AppLocalizations.of(context), widget.kind);
    return ExcludeSemantics(
      child: Stack(
        children: [
          Positioned(
            top: _backTop,
            left: _backSide,
            right: _backSide,
            child: _Drop(
              animation: _back,
              opacity: _backOpacity,
              child: _SampleCard(sample: back, shadow: _backShadow),
            ),
          ),
          Positioned(
            top: _frontTop,
            left: _frontSide,
            right: _frontSide,
            child: _Drop(
              animation: _front,
              opacity: 1,
              child: _SampleCard(sample: front, shadow: _frontShadow),
            ),
          ),
        ],
      ),
    );
  }
}

/// The back and the front card of [kind].
(_Sample, _Sample) _samplesOf(AppLocalizations l10n, PushPromptKind kind) {
  final confirmed = (
    icon: HikaIcons.success,
    title: l10n.pushSampleConfirmed,
    line: l10n.pushSampleCooking,
    minute: 21 * 60 + 2,
  );
  return switch (kind) {
    PushPromptKind.delivery => (
      confirmed,
      (
        icon: HikaIcons.delivery,
        title: l10n.pushSampleOnWay,
        line: l10n.pushSampleOnWayLine,
        minute: 21 * 60 + 28,
      ),
    ),
    PushPromptKind.pickup => (
      confirmed,
      (
        icon: HikaIcons.orderBag,
        title: l10n.pushSampleReady,
        line: l10n.pushSampleReadyLine,
        minute: 21 * 60 + 20,
      ),
    ),
    PushPromptKind.transfer => (
      (
        icon: HikaIcons.receipt,
        title: l10n.placedReceipt,
        line: l10n.pushSampleReview,
        minute: 21 * 60 + 7,
      ),
      (
        icon: HikaIcons.success,
        title: l10n.pushSamplePaid,
        line: l10n.pushSampleCooking,
        minute: 21 * 60 + 12,
      ),
    ),
  };
}

/// Drops [child] to its place from [_from] above it, while it fades in to
/// [opacity].
class _Drop extends StatelessWidget {
  const _Drop({
    required this.animation,
    required this.opacity,
    required this.child,
  });

  final Animation<double> animation;
  final double opacity;
  final Widget child;

  // Design value (`M5-19-Confirm`, stage `open`).
  static const _from = 28.0;

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: animation.drive(Tween(begin: 0, end: opacity)),
    child: AnimatedBuilder(
      animation: animation,
      builder: (_, child) => Transform.translate(
        offset: Offset(0, -_from * (1 - animation.value)),
        child: child,
      ),
      child: child,
    ),
  );
}

class _SampleCard extends StatelessWidget {
  const _SampleCard({required this.sample, required this.shadow});

  final _Sample sample;
  final List<BoxShadow> shadow;

  // Design values.
  static const _radius = 18.0;
  static const _sidePadding = 14.0;
  static const _iconBox = 40.0;
  static const _iconRadius = 11.0;
  static const _iconSize = 22.0;
  static const _deliveryIconSize = 24.0;
  static const _timeSize = 12.0;
  static const _lineHeight = 1.45;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final line = t.caption.copyWith(
      height: _lineHeight,
      color: c.textSecondary,
    );
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: _sidePadding,
        vertical: HikaSpacing.md,
      ),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(_radius),
        boxShadow: shadow,
      ),
      child: Row(
        spacing: HikaSpacing.md,
        children: [
          Container(
            width: _iconBox,
            height: _iconBox,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: c.primary,
              borderRadius: BorderRadius.circular(_iconRadius),
            ),
            child: HikaIcon(
              sample.icon,
              filled: true,
              size: sample.icon == HikaIcons.delivery
                  ? _deliveryIconSize
                  : _iconSize,
              color: c.onPrimary,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  spacing: HikaSpacing.sm,
                  children: [
                    Expanded(
                      child: Text(
                        sample.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.labelStrong.copyWith(
                          fontWeight: FontWeight.w700,
                          height: _lineHeight,
                          color: c.textPrimary,
                        ),
                      ),
                    ),
                    Text(
                      AppLocalizations.of(context).minuteOfDay(sample.minute),
                      style: line.copyWith(fontSize: _timeSize),
                    ),
                  ],
                ),
                Text(
                  sample.line,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: line,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
