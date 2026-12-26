import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../offers/domain/utils/days_left.dart';
import '../../domain/entities/cart_preview.dart';
import 'cart_code_box.dart';

/// The promo code part of the discounts card (design `M5-15-Parts`): one box,
/// always there. A field while no code is on the cart or the one on it is
/// refused, the code itself otherwise. Under it, why the code is refused, how
/// much is left to its lowest order, or that it could not be checked, read by
/// screen readers when it appears.
///
/// It has no background and no padding: the discounts card brings both.
class CartCodeSection extends StatefulWidget {
  const CartCodeSection({
    required this.promoCode,
    required this.codeState,
    required this.isPricing,
    required this.isUnchecked,
    required this.onApply,
    required this.onRetry,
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

  /// The server could not be asked about [promoCode].
  final bool isUnchecked;

  /// Gets the typed code, never empty.
  final ValueChanged<String> onApply;

  /// Checks [promoCode] again, when it [isUnchecked].
  final VoidCallback onRetry;
  final VoidCallback onRemove;

  /// Whether the field has the focus. Not called when the section itself goes.
  final ValueChanged<bool> onFocusChanged;

  @override
  State<CartCodeSection> createState() => _CartCodeSectionState();
}

class _CartCodeSectionState extends State<CartCodeSection> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();

  /// The field is shown, not the code on the cart.
  late bool _isField;

  /// The code sent from the field, or checked again, until it is accepted or
  /// another one takes its place. Only this one is checked in the field: a code
  /// from Offers is not.
  String? _sent;

  /// The text changed since the code on the cart was refused: no red.
  bool _isEdited = false;

  bool _reportedFocus = false;

  bool get _isChecking =>
      _isField && widget.promoCode != null && widget.codeState == null;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_reportFocus);
    _isField = _showsField();
    _followCart();
  }

  @override
  void didUpdateWidget(CartCodeSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    final wasField = _isField;
    final codeChanged = widget.promoCode != oldWidget.promoCode;
    if (codeChanged && widget.promoCode != _sent) _sent = null;
    _isField = _showsField();
    if (!_isField) _sent = null;
    if (codeChanged || !_isField) _followCart();
    if (wasField && !_isField) {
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

  /// Once the code on the cart shows, pricing it again keeps it.
  bool _showsField() => switch ((widget.promoCode, widget.codeState)) {
    (null, _) => true,
    (_, CodeNotFound() || CodeExpired() || CodeUsed()) => true,
    (_, CodeApplied() || CodeBelowMin()) => false,
    (final code, null) => code == _sent && widget.isPricing,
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
    _sent = code;
    // The same refused code: the cart does not change, so the red comes back
    // from here.
    if (code == widget.promoCode) setState(() => _isEdited = false);
    widget.onApply(code);
  }

  /// The check shows in the field, as after «تطبيق».
  void _retry() {
    _sent = widget.promoCode;
    widget.onRetry();
  }

  @override
  Widget build(BuildContext context) {
    final code = widget.promoCode;
    final (box, reason) = _isField || code == null
        ? _field(context)
        : _onCart(context, code);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: HikaSpacing.sm,
      children: [box, ?reason],
    );
  }

  (Widget, Widget?) _field(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final refused = _isEdited ? null : widget.codeState;
    final reason = switch (refused) {
      CodeNotFound() => l10n.cartCodeNotFound,
      CodeExpired(:final endsAt) => l10n.cartCodeExpired(
        l10n.dayMonth(lastDayOf(endsAt)),
      ),
      CodeUsed() => l10n.cartCodeUsed,
      CodeApplied() || CodeBelowMin() || null => null,
    };
    return (
      CartCodeField(
        controller: _controller,
        focusNode: _focusNode,
        isRefused: reason != null,
        isChecking: _isChecking,
        onEdited: _onEdited,
        onSubmit: _submit,
      ),
      reason == null
          ? null
          : _Reason(
              icon: HikaIcons.error,
              color: context.colors.errorFg,
              text: reason,
            ),
    );
  }

  (Widget, Widget?) _onCart(BuildContext context, String code) {
    final l10n = AppLocalizations.of(context);
    final state = widget.codeState;
    return (
      CartCodeOnCart(
        code: code,
        isApplied: state is CodeApplied,
        discount: switch (state) {
          CodeApplied(:final discount) when discount > 0 => discount,
          _ => null,
        },
        onRemove: widget.onRemove,
      ),
      switch (state) {
        CodeBelowMin(:final code, :final minOrder, :final left) => _Reason(
          icon: HikaIcons.info,
          color: context.colors.warningFg,
          text: l10n.cartCodeBelowMin(code, l10n.money(minOrder)),
          detail: l10n.cartCodeLeft(l10n.money(left)),
        ),
        null when widget.isUnchecked => InlineAlert(
          tone: InlineAlertTone.error,
          title: l10n.cartCodeUnchecked,
          actionLabel: l10n.retry,
          onAction: _retry,
        ),
        _ => null,
      },
    );
  }
}

/// What the box says about its code: [text] in [color], then [detail].
class _Reason extends StatelessWidget {
  const _Reason({
    required this.icon,
    required this.color,
    required this.text,
    this.detail,
  });

  final HikaIcons icon;
  final Color color;
  final String text;
  final String? detail;

  static const _iconSize = 16.0;

  /// Centers the icon on the first line.
  static const _iconTop = 2.0;

  @override
  Widget build(BuildContext context) {
    final caption = context.textStyles.caption;
    final detail = this.detail;
    return Semantics(
      container: true,
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: HikaSpacing.inline,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: _iconTop),
            child: HikaIcon(icon, size: _iconSize, color: color),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(text, style: caption.copyWith(color: color)),
                if (detail != null)
                  Text(
                    detail,
                    style: caption.copyWith(
                      color: context.colors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
