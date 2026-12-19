import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_pressable.dart';
import '../../../../core/widgets/hika_spinner.dart';
import '../code_input_formatter.dart';

// The two faces of the promo code box (design `M5-15-Parts`): a field with
// «تطبيق», or the code on the cart with «إزالة». Both are one box with a dark
// button joined to its end.

/// Between the edge of the box and its text. Design value, off the 4 scale.
const _textPadding = 14.0;

/// The field for a code, and «تطبيق». Red when [isRefused].
class CartCodeField extends StatelessWidget {
  const CartCodeField({
    required this.controller,
    required this.focusNode,
    required this.isRefused,
    required this.isChecking,
    required this.onEdited,
    required this.onSubmit,
    super.key,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool isRefused;

  /// The answer is on its way: a spinner in the button, and no typing.
  final bool isChecking;
  final VoidCallback onEdited;

  /// «تطبيق», or the done key of the keyboard.
  final VoidCallback onSubmit;

  /// (48 box − 24 line height) / 2.
  static const _verticalPadding = 12.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    return _Box(
      borderColor: isRefused ? c.errorFg : c.borderInput,
      borderWidth: isRefused ? 1.5 : 1,
      button: _BoxButton(
        label: l10n.cartCodeApply,
        semanticLabel: isChecking
            ? l10n.buttonLoading(l10n.cartCodeApply)
            : null,
        isLoading: isChecking,
        onTap: isChecking ? null : onSubmit,
      ),
      // A tap would still focus a read-only field.
      child: IgnorePointer(
        ignoring: isChecking,
        child: Semantics(
          label: l10n.cartCodeLabel,
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            readOnly: isChecking,
            textInputAction: TextInputAction.done,
            textCapitalization: TextCapitalization.characters,
            inputFormatters: const [CodeInputFormatter()],
            onChanged: (_) => onEdited(),
            // Checking needs no test: a read-only field has no keyboard.
            onSubmitted: (_) => onSubmit(),
            // The code reads left to right, on the side the Arabic starts.
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.right,
            style: _codeStyle(context),
            cursorColor: c.primary,
            cursorWidth: 1.5,
            // The box around it draws the border and the background.
            decoration: InputDecoration(
              // A widget, so it keeps the reading order of the page.
              hint: Text(
                l10n.cartCodeHint,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.textStyles.body.copyWith(color: c.textDisabled),
              ),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: _textPadding,
                vertical: _verticalPadding,
              ),
              border: InputBorder.none,
            ),
          ),
        ),
      ),
    );
  }
}

/// The code that is on the cart, and «إزالة». Green when [isApplied].
class CartCodeOnCart extends StatelessWidget {
  const CartCodeOnCart({
    required this.code,
    required this.isApplied,
    required this.discount,
    required this.onRemove,
    super.key,
  });

  final String code;
  final bool isApplied;

  /// What the code takes off. Null shows no amount.
  final int? discount;
  final VoidCallback onRemove;

  // Design value, off the 4 scale.
  static const _gap = 10.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.textStyles;
    final discount = this.discount;
    return _Box(
      color: isApplied ? c.positiveTint : c.surface,
      borderColor: isApplied ? c.positive : c.borderInput,
      button: _BoxButton(
        label: l10n.cartRemoveLine,
        semanticLabel: l10n.cartCodeRemove(code),
        onTap: onRemove,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: _textPadding,
          vertical: HikaSpacing.xs,
        ),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: MergeSemantics(
            // The amount goes under a long code.
            child: Wrap(
              spacing: _gap,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                // A long code shrinks to the space, so every letter shows.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    code,
                    textDirection: TextDirection.ltr,
                    maxLines: 1,
                    style: isApplied
                        ? t.bodySemibold.copyWith(
                            fontWeight: FontWeight.w700,
                            letterSpacing: _codeLetterSpacing,
                            color: c.positiveDeep,
                          )
                        : _codeStyle(context),
                  ),
                ),
                if (discount != null)
                  Text(
                    l10n.offerAmountOff(l10n.money(discount)),
                    style: t.labelStrong.copyWith(color: c.positiveDeep),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Design value.
const _codeLetterSpacing = 1.0;

TextStyle _codeStyle(BuildContext context) => context.textStyles.title.copyWith(
  fontWeight: FontWeight.w500,
  letterSpacing: _codeLetterSpacing,
  color: context.colors.textPrimary,
);

/// [child], then [button] as high as the box and cut to its corners.
class _Box extends StatelessWidget {
  const _Box({
    required this.borderColor,
    required this.button,
    required this.child,
    this.borderWidth = 1,
    this.color,
  });

  final Color borderColor;
  final double borderWidth;

  /// Null = `surface`.
  final Color? color;
  final Widget button;
  final Widget child;

  static const _radius = BorderRadius.all(Radius.circular(HikaRadii.md));

  @override
  Widget build(BuildContext context) => DecoratedBox(
    // The button covers the border, with no gap between them.
    decoration: BoxDecoration(
      color: color ?? context.colors.surface,
      border: Border.all(color: borderColor, width: borderWidth),
      borderRadius: _radius,
    ),
    child: ClipRRect(
      borderRadius: _radius,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: HikaSpacing.minTouchTarget,
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: child),
              button,
            ],
          ),
        ),
      ),
    ),
  );
}

class _BoxButton extends StatelessWidget {
  const _BoxButton({
    required this.label,
    required this.onTap,
    this.semanticLabel,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onTap;

  /// Read in place of [label].
  final String? semanticLabel;
  final bool isLoading;

  // Design values.
  static const _minWidth = 84.0;
  static const _spinnerSize = 20.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // Outside the pressable: its press scale would open a gap in the box.
    return ColoredBox(
      color: c.textPrimary,
      child: HikaPressable(
        onTap: onTap,
        semanticLabel: semanticLabel,
        builder: (context, _) => ConstrainedBox(
          constraints: const BoxConstraints(minWidth: _minWidth),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: HikaSpacing.lg),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Keeps its space, so the width does not jump while loading.
                Opacity(
                  opacity: isLoading ? 0 : 1,
                  child: Text(
                    label,
                    style: context.textStyles.bodySemibold.copyWith(
                      color: c.onPrimary,
                    ),
                  ),
                ),
                if (isLoading)
                  HikaSpinner(
                    size: _spinnerSize,
                    color: c.onPrimary,
                    trackOpacity: 0.3,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
