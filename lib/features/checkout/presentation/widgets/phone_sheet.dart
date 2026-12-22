import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/phone_rules.dart';
import '../../../../core/widgets/hika_bottom_sheet.dart';
import '../../../../core/widgets/hika_button.dart';
import '../../../../core/widgets/hika_link_button.dart';
import '../../../../core/widgets/hika_text_field.dart';

/// Lets the customer change the phone of this order (design `M5-16-Checkout`:
/// phonesheet, phoneerror; Q19-Q21, Q30): a small sheet with «رقم الحساب لن
/// يتغير», one phone field filled with [phone] (else [accountPhone]), «حفظ»
/// and «استخدام رقم الحساب».
///
/// «حفظ» returns the number as plain ASCII digits when it is a valid mobile
/// number (`01` + 9 digits), else shows «اكتب رقم موبايل صحيح» under the
/// field until the next keystroke. «استخدام رقم الحساب» returns
/// [accountPhone], and is not there when it is null. Null when the sheet was
/// closed without a choice.
Future<String?> showPhoneSheet(
  BuildContext context, {
  String? phone,
  String? accountPhone,
}) => showHikaBottomSheet<String>(
  // Over the bottom nav too, which is outside the navigator of the tab, and
  // where the keyboard is seen.
  Navigator.of(context, rootNavigator: true).context,
  title: AppLocalizations.of(context).checkoutPhoneTitle,
  child: _PhoneSheetBody(
    initial: phone ?? accountPhone ?? '',
    accountPhone: accountPhone,
  ),
);

/// The note, the field, «حفظ» and «استخدام رقم الحساب». Owns the field's
/// controller and focus, and whether the error shows.
class _PhoneSheetBody extends StatefulWidget {
  const _PhoneSheetBody({required this.initial, required this.accountPhone});

  final String initial;
  final String? accountPhone;

  @override
  State<_PhoneSheetBody> createState() => _PhoneSheetBodyState();
}

class _PhoneSheetBodyState extends State<_PhoneSheetBody> {
  /// `01` + 9 digits (`phone_rules.dart`).
  static const _maxLength = 11;
  static final _digits = RegExp('[0-9٠-٩۰-۹]');

  // Design values.
  static const _gap = 14.0;

  late final TextEditingController _controller;
  final _focusNode = FocusNode();
  var _hasError = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initial);
    // The sheet's route owns the focus once it is on the screen.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  /// Closes the sheet with [result]. A second quick tap does nothing: it
  /// would pop the page under the sheet.
  void _close(String result) {
    if (ModalRoute.isCurrentOf(context) != true) return;
    Navigator.of(context).pop(result);
  }

  void _save() {
    final raw = _controller.text;
    if (!isValidPhone(raw)) {
      setState(() => _hasError = true);
      return;
    }
    _close(normalizePhone(raw));
  }

  void _onChanged(String _) {
    if (_hasError) setState(() => _hasError = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final accountPhone = widget.accountPhone;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        HikaSpacing.lg,
        0,
        HikaSpacing.lg,
        HikaSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.checkoutPhoneKept,
            style: context.textStyles.bodySmall.copyWith(
              color: context.colors.textSecondary,
            ),
          ),
          const SizedBox(height: _gap),
          HikaTextField(
            label: l10n.phoneLabel,
            controller: _controller,
            focusNode: _focusNode,
            ltr: true,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.telephoneNumber],
            inputFormatters: [
              FilteringTextInputFormatter.allow(_digits),
              LengthLimitingTextInputFormatter(_maxLength),
            ],
            errorText: _hasError ? l10n.checkoutPhoneInvalid : null,
            onChanged: _onChanged,
            onSubmitted: (_) => _save(),
          ),
          const SizedBox(height: _gap),
          HikaButton.primary(
            label: l10n.checkoutPhoneSave,
            size: HikaButtonSize.large,
            onPressed: _save,
          ),
          if (accountPhone != null) ...[
            const SizedBox(height: HikaSpacing.xs),
            Center(
              child: HikaLinkButton(
                label: l10n.checkoutPhoneAccount,
                onPressed: () => _close(accountPhone),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
