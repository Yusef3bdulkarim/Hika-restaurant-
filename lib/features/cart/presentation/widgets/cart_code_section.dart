import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_button.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_pressable.dart';
import '../../../../core/widgets/hika_text_field.dart';
import '../../../offers/domain/utils/days_left.dart';
import '../../domain/entities/cart_preview.dart';
import '../code_input_formatter.dart';
import 'cart_code_chip.dart';

/// The promo code part of the discounts card (design `M5-15-Parts`): «هل لديك
/// كود خصم», the field it opens, or the [CartCodeChip] of the code on the cart.
/// A refused code stays in the field, in red with its reason.
///
/// It has no background: the discounts card draws it.
class CartCodeSection extends StatefulWidget {
  const CartCodeSection({
    required this.promoCode,
    required this.codeState,
    required this.isPricing,
    required this.showAmounts,
    required this.onApply,
    required this.onRemove,
    required this.onFocusChanged,
    super.key,
  });

  /// The code on the cart.
  final String? promoCode;

  /// Null until the server answers for [promoCode].
  final CodeState? codeState;

  /// The answer for [promoCode] is on its way.
  final bool isPricing;

  /// False with a `LocalBill`: the chip shows no amounts.
  final bool showAmounts;

  /// Gets the typed code, never empty.
  final ValueChanged<String> onApply;
  final VoidCallback onRemove;

  /// Whether the field has the focus. Not called when the section itself goes.
  final ValueChanged<bool> onFocusChanged;

  @override
  State<CartCodeSection> createState() => _CartCodeSectionState();
}

class _CartCodeSectionState extends State<CartCodeSection> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();

  /// The field is shown.
  bool _isOpen = false;

  /// The text changed since the code on the cart was refused: no red.
  bool _isEdited = false;

  bool _reportedFocus = false;

  bool get _isChecking =>
      _isOpen && widget.promoCode != null && widget.codeState == null;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_reportFocus);
    _isOpen = _showsField();
    _followCart();
  }

  @override
  void didUpdateWidget(CartCodeSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    final wasOpen = _isOpen;
    final codeChanged = widget.promoCode != oldWidget.promoCode;
    // A code that leaves the cart closes its field too.
    _isOpen = (widget.promoCode != null || !codeChanged) && _showsField();
    if (codeChanged || !_isOpen) _followCart();
    if (wasOpen && !_isOpen) {
      // A focus node that leaves the tree tells its listeners nothing.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _reportFocus();
      });
    }
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  /// Whether the field is next. Once the chip shows, pricing again keeps it.
  bool _showsField() => switch ((widget.promoCode, widget.codeState)) {
    (null, _) => _isOpen,
    (_, CodeNotFound() || CodeExpired() || CodeUsed()) => true,
    (_, CodeApplied() || CodeBelowMin()) => false,
    (_, null) => _isOpen && widget.isPricing,
  };

  void _followCart() {
    _isEdited = false;
    final text = widget.promoCode ?? '';
    if (_controller.text != text) _controller.text = text;
  }

  void _reportFocus() {
    final hasFocus = _focusNode.hasFocus;
    if (hasFocus == _reportedFocus) return;
    _reportedFocus = hasFocus;
    widget.onFocusChanged(hasFocus);
  }

  void _open() {
    setState(() => _isOpen = true);
    _focusNode.requestFocus();
  }

  void _onEdited() {
    if (!_isEdited) setState(() => _isEdited = true);
  }

  void _submit() {
    final code = _controller.text;
    if (code.isEmpty) {
      _focusNode.requestFocus();
      return;
    }
    _focusNode.unfocus();
    // The same refused code: the cart does not change, so the red comes back
    // from here.
    if (code == widget.promoCode) setState(() => _isEdited = false);
    widget.onApply(code);
  }

  @override
  Widget build(BuildContext context) {
    if (_isOpen) {
      return _CodeField(
        controller: _controller,
        focusNode: _focusNode,
        refused: _isEdited ? null : widget.codeState,
        isChecking: _isChecking,
        onEdited: _onEdited,
        onSubmit: _submit,
      );
    }
    final code = widget.promoCode;
    if (code == null) return _CollapsedRow(onTap: _open);
    return CartCodeChip(
      code: code,
      state: widget.codeState,
      showAmounts: widget.showAmounts,
      onRemove: widget.onRemove,
    );
  }
}

class _CollapsedRow extends StatelessWidget {
  const _CollapsedRow({required this.onTap});

  final VoidCallback onTap;

  // Design values.
  static const _minHeight = 56.0;
  static const _gap = 10.0;
  static const _iconSize = 22.0;
  static const _chevronSize = 20.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return HikaPressable(
      onTap: onTap,
      builder: (context, _) => Container(
        constraints: const BoxConstraints(minHeight: _minHeight),
        padding: const EdgeInsets.symmetric(horizontal: HikaSpacing.lg),
        child: Row(
          spacing: _gap,
          children: [
            HikaIcon(HikaIcons.offers, size: _iconSize, color: c.textSecondary),
            Expanded(
              child: Text(
                AppLocalizations.of(context).cartHaveCode,
                style: context.textStyles.bodyStrong.copyWith(
                  color: c.textPrimary,
                ),
              ),
            ),
            HikaIcon(
              HikaIcons.chevronDown,
              size: _chevronSize,
              color: c.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

/// The field and «تطبيق».
class _CodeField extends StatelessWidget {
  const _CodeField({
    required this.controller,
    required this.focusNode,
    required this.refused,
    required this.isChecking,
    required this.onEdited,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final FocusNode focusNode;

  /// Why the text is refused, null when it is not.
  final CodeState? refused;
  final bool isChecking;
  final VoidCallback onEdited;
  final VoidCallback onSubmit;

  // Design values. The top is off the 4 scale.
  static const _topPadding = 14.0;
  static const _buttonMinWidth = 88.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        HikaSpacing.lg,
        _topPadding,
        HikaSpacing.lg,
        HikaSpacing.lg,
      ),
      child: Row(
        // The reason under the field does not move the button.
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: HikaSpacing.sm,
        children: [
          Expanded(
            // A tap would still focus a read-only field.
            child: IgnorePointer(
              ignoring: isChecking,
              child: HikaTextField(
                label: l10n.cartCodeLabel,
                hintText: l10n.cartCodeExample,
                controller: controller,
                focusNode: focusNode,
                ltr: true,
                readOnly: isChecking,
                textInputAction: TextInputAction.done,
                textCapitalization: TextCapitalization.characters,
                inputFormatters: const [CodeInputFormatter()],
                errorText: switch (refused) {
                  CodeNotFound() => l10n.cartCodeNotFound,
                  CodeExpired(:final endsAt) => l10n.cartCodeExpired(
                    l10n.dayMonth(lastDayOf(endsAt)),
                  ),
                  CodeUsed() => l10n.cartCodeUsed,
                  CodeApplied() || CodeBelowMin() || null => null,
                },
                errorDetail: refused is CodeNotFound
                    ? l10n.cartCodeNotFoundHint
                    : null,
                onChanged: (_) => onEdited(),
                // Checking needs no test: a read-only field has no keyboard.
                onSubmitted: (_) => onSubmit(),
              ),
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: _buttonMinWidth),
            // The button fills the width it gets.
            child: IntrinsicWidth(
              child: HikaButton.secondary(
                label: l10n.cartCodeApply,
                size: HikaButtonSize.large,
                isLoading: isChecking,
                onPressed: onSubmit,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
