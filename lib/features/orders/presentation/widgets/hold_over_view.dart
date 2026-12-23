import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_colors.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_button.dart';
import '../../../../core/widgets/hika_link_button.dart';
import '../bloc/waiting_transfer_bloc.dart';

/// The body of the transfer page once the hold is over (designs
/// `M5-18-Expired`, `-ExpiredCart`, plan 08 P1, P4, X27, X28): the clock,
/// «انتهت مدة الحجز», a line that follows [items], its buttons, then
/// «إذا تم التحويل بالفعل اتصل بالمطعم» with «الاتصال بالمطعم».
///
/// - [HoldOverItems.returned]: «العودة إلى السلة».
/// - [HoldOverItems.cartBusy] and [HoldOverItems.failed]: «إضافة الأصناف إلى
///   السلة» and «العودة إلى الرئيسية».
/// - [HoldOverItems.pending]: as `failed`, with a spinner on «إضافة الأصناف
///   إلى السلة» while the items go back.
///
/// The line is read by screen readers when it appears or changes. The call
/// line is always there; with no [restaurantPhone] it has no button. The page
/// gives the app bar. Scrolls when big text does not fit.
class HoldOverView extends StatelessWidget {
  const HoldOverView({
    required this.items,
    required this.restaurantPhone,
    required this.onBackToCart,
    required this.onAddToCart,
    required this.onHome,
    required this.onCall,
    super.key,
  });

  final HoldOverItems items;

  /// The restaurant phone, null when the config has none.
  final String? restaurantPhone;

  /// «العودة إلى السلة», when the items are back.
  final VoidCallback onBackToCart;

  /// «إضافة الأصناف إلى السلة», when the cart had other items or the items
  /// could not be put back.
  final VoidCallback onAddToCart;

  /// «العودة إلى الرئيسية».
  final VoidCallback onHome;

  /// «الاتصال بالمطعم».
  final VoidCallback onCall;

  // Design values: the space above the clock, and between the title and
  // the line.
  static const _top = 96.0;
  static const _titleGap = HikaSpacing.inline;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.textStyles;
    final line = switch (items) {
      HoldOverItems.returned => l10n.holdOverReturned,
      HoldOverItems.cartBusy => l10n.holdOverCart,
      HoldOverItems.pending || HoldOverItems.failed => l10n.holdOverFailed,
    };
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        HikaSpacing.xl,
        _top,
        HikaSpacing.xl,
        HikaSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: HikaSpacing.lg,
        children: [
          const Center(child: _Clock()),
          Column(
            spacing: _titleGap,
            children: [
              Semantics(
                header: true,
                child: Text(
                  l10n.holdOverTitle,
                  style: t.h2,
                  textAlign: TextAlign.center,
                ),
              ),
              Semantics(
                container: true,
                liveRegion: true,
                child: Text(
                  line,
                  style: t.body.copyWith(color: c.textSecondary),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
          _Actions(
            items: items,
            onBackToCart: onBackToCart,
            onAddToCart: onAddToCart,
            onHome: onHome,
          ),
          _CallLine(hasPhone: restaurantPhone != null, onCall: onCall),
        ],
      ),
    );
  }
}

/// The buttons of [items], centered, the main one hugging its label.
class _Actions extends StatelessWidget {
  const _Actions({
    required this.items,
    required this.onBackToCart,
    required this.onAddToCart,
    required this.onHome,
  });

  final HoldOverItems items;
  final VoidCallback onBackToCart;
  final VoidCallback onAddToCart;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isReturned = items == HoldOverItems.returned;
    return Column(
      spacing: HikaSpacing.xs,
      children: [
        // Hugs its label (the primary button fills the width otherwise).
        IntrinsicWidth(
          child: isReturned
              ? HikaButton.primary(
                  label: l10n.checkoutBackToCart,
                  size: HikaButtonSize.large,
                  onPressed: onBackToCart,
                )
              : HikaButton.primary(
                  label: l10n.holdOverAdd,
                  size: HikaButtonSize.large,
                  isLoading: items == HoldOverItems.pending,
                  onPressed: onAddToCart,
                ),
        ),
        if (!isReturned)
          HikaLinkButton(label: l10n.placedHome, onPressed: onHome),
      ],
    );
  }
}

/// «إذا تم التحويل بالفعل اتصل بالمطعم», then «الاتصال بالمطعم» when the
/// restaurant has a phone (P1).
class _CallLine extends StatelessWidget {
  const _CallLine({required this.hasPhone, required this.onCall});

  final bool hasPhone;
  final VoidCallback onCall;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      children: [
        Text(
          l10n.holdOverPaid,
          style: context.textStyles.bodySmall.copyWith(
            color: context.colors.textSecondary,
          ),
          textAlign: TextAlign.center,
        ),
        if (hasPhone)
          HikaLinkButton(label: l10n.maintenanceCall, onPressed: onCall),
      ],
    );
  }
}

/// The 120 clock of the design: a `primaryTint` disc, a white face with a
/// `primaryDeep` rim, hands and button. Decorative: the title says it.
class _Clock extends StatelessWidget {
  const _Clock();

  static const _size = 120.0;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size.square(_size),
      painter: _ClockPainter(context.colors),
    );
  }
}

/// Draws the clock in the 120 box of the design, never mirrored.
class _ClockPainter extends CustomPainter {
  const _ClockPainter(this.colors);

  final HikaColors colors;

  // Design value, off the 4 scale.
  static const _stroke = 2.5;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / _Clock._size;
    canvas.scale(scale);
    final ink = Paint()
      ..color = colors.primaryDeep
      ..style = PaintingStyle.stroke
      ..strokeWidth = _stroke
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawCircle(
        const Offset(60, 60),
        56,
        Paint()..color = colors.primaryTint,
      )
      ..drawCircle(const Offset(60, 62), 28, Paint()..color = colors.surface)
      ..drawCircle(const Offset(60, 62), 28, ink)
      ..drawPath(
        Path()
          ..moveTo(60, 46)
          ..lineTo(60, 63)
          ..lineTo(70, 69),
        ink,
      )
      ..drawLine(const Offset(50, 28), const Offset(70, 28), ink);
  }

  @override
  bool shouldRepaint(_ClockPainter oldDelegate) => oldDelegate.colors != colors;
}
