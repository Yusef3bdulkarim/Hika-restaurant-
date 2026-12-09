import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/theme_context.dart';

/// Parts of the logo, one color each (vectorized from the design's masks).
enum HikaLogoVariant {
  /// Rings + word: splash, welcome.
  full,

  /// Rings only: the stamp's outline.
  rings,

  /// Word only: inside the stamp.
  word;

  String get asset => 'assets/logo/logo_$name.svg';
}

/// The Hika logo in one color, `primary` by default. The height follows the
/// variant's aspect ratio. Decorative unless [semanticLabel] is given.
class HikaLogo extends StatelessWidget {
  const HikaLogo({
    required this.width,
    this.variant = HikaLogoVariant.full,
    this.color,
    this.semanticLabel,
    super.key,
  });

  final double width;
  final HikaLogoVariant variant;
  final Color? color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      variant.asset,
      width: width,
      colorFilter: ColorFilter.mode(
        color ?? context.colors.primary,
        BlendMode.srcIn,
      ),
      semanticsLabel: semanticLabel,
      excludeFromSemantics: semanticLabel == null,
    );
  }
}

/// The app icon look: the white [HikaLogoVariant.full] logo on a `primary`
/// circle (design `M2-01-Splash` problem states, `M2-02-Welcome`). Decorative
/// unless [semanticLabel] is given.
class HikaLogoBadge extends StatelessWidget {
  const HikaLogoBadge({
    this.size = 56,
    this.ring,
    this.semanticLabel,
    super.key,
  });

  /// Diameter of the circle.
  final double size;

  /// Ring around the circle (design `M2-02-Welcome`, `M2-07-Auth`). It takes
  /// no layout space. No ring when null.
  final ({double width, Color color})? ring;

  final String? semanticLabel;

  /// Logo width ÷ circle size: the logo stays inside the app icon's safe zone.
  static const logoRatio = 0.7;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.primary,
        shape: BoxShape.circle,
        boxShadow: switch (ring) {
          null => null,
          (:final width, :final color) => [
            BoxShadow(color: color, spreadRadius: width),
          ],
        },
      ),
      child: HikaLogo(
        width: size * logoRatio,
        color: colors.onPrimary,
        semanticLabel: semanticLabel,
      ),
    );
  }
}
