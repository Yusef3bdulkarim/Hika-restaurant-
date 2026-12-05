import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_colors.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../domain/signup/signup_rules.dart';

/// Three 4 high segments and a label under the password field
/// (design `M2-04-Signup`). [PasswordStrength.none] shows empty segments and
/// no label. Screen readers hear one label, e.g. «قوة كلمة المرور ضعيف».
class PasswordStrengthMeter extends StatelessWidget {
  const PasswordStrengthMeter({required this.strength, super.key});

  final PasswordStrength strength;

  static const segmentCount = 3;
  static const segmentHeight = 4.0;
  static const labelMinWidth = 48.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    final level = _level(l10n);
    final filled = _filledCount;
    final fill = _fillColor(colors);
    final meter = Row(
      children: [
        Expanded(
          child: Row(
            spacing: HikaSpacing.xs,
            children: [
              for (var i = 0; i < segmentCount; i++)
                Expanded(
                  child: SizedBox(
                    height: segmentHeight,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: i < filled ? fill : colors.border,
                        borderRadius: BorderRadius.circular(HikaRadii.full),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: HikaSpacing.sm),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: labelMinWidth),
          child: Text(
            level ?? '',
            style: context.textStyles.captionStrong.copyWith(color: fill),
          ),
        ),
      ],
    );
    if (level == null) return ExcludeSemantics(child: meter);
    return Semantics(
      label: l10n.passwordStrength(level),
      excludeSemantics: true,
      child: meter,
    );
  }

  String? _level(AppLocalizations l10n) => switch (strength) {
    PasswordStrength.none => null,
    PasswordStrength.weak => l10n.passwordStrengthWeak,
    PasswordStrength.medium => l10n.passwordStrengthMedium,
    PasswordStrength.strong => l10n.passwordStrengthStrong,
  };

  int get _filledCount => switch (strength) {
    PasswordStrength.none => 0,
    PasswordStrength.weak => 1,
    PasswordStrength.medium => 2,
    PasswordStrength.strong => 3,
  };

  Color _fillColor(HikaColors colors) => switch (strength) {
    PasswordStrength.weak => colors.errorFg,
    PasswordStrength.none ||
    PasswordStrength.medium ||
    PasswordStrength.strong => colors.textPrimary,
  };
}
