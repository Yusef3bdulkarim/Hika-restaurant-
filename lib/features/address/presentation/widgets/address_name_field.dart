import 'dart:math' as math;
import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_field_parts.dart';
import '../../../../core/widgets/hika_text_field.dart';
import '../../../../core/widgets/hika_toggle_chip.dart';
import '../../domain/utils/address_rules.dart';
import '../bloc/address_form_bloc.dart';

/// Part 4 of the address form (design `M2-07C-Address`: empty, filled,
/// othername, nametaken, missing): the names to choose from, and the field of a
/// typed one while «آخر» is chosen.
///
/// The [error] shows under the field when there is one, else under the names.
class AddressNameField extends StatelessWidget {
  const AddressNameField({
    required this.offered,
    required this.choice,
    required this.otherController,
    required this.error,
    required this.onChosen,
    required this.onOtherChanged,
    super.key,
  });

  /// The names to show, in this order.
  final List<AddressLabelChoice> offered;

  final AddressLabelChoice? choice;

  /// The typed name. The caller owns and disposes it, so the text stays while
  /// another name is chosen (M2).
  final TextEditingController otherController;

  final NameError? error;
  final ValueChanged<AddressLabelChoice> onChosen;
  final ValueChanged<String> onOtherChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isOther = choice == AddressLabelChoice.other;
    final errorText = switch (error) {
      NameError.notChosen => l10n.addressNameMissing,
      NameError.empty => l10n.addressNameEmpty,
      NameError.taken => l10n.addressNameTaken,
      null => null,
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: HikaSpacing.sm,
      children: [
        // Read as the name of the group under it.
        ExcludeSemantics(
          child: Text(
            l10n.addressName,
            style: context.textStyles.label.copyWith(
              color: context.colors.textPrimary,
            ),
          ),
        ),
        HikaFieldFrame(
          errorText: isOther ? null : errorText,
          helperText: null,
          field: _Names(offered: offered, choice: choice, onChosen: onChosen),
        ),
        if (isOther)
          HikaTextField(
            label: l10n.addressName,
            hintText: l10n.addressNameExample,
            controller: otherController,
            errorText: errorText,
            inputFormatters: const [_NameLimitFormatter()],
            onChanged: onOtherChanged,
          ),
      ],
    );
  }
}

class _Names extends StatelessWidget {
  const _Names({
    required this.offered,
    required this.choice,
    required this.onChosen,
  });

  final List<AddressLabelChoice> offered;
  final AddressLabelChoice? choice;
  final ValueChanged<AddressLabelChoice> onChosen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      role: SemanticsRole.radioGroup,
      label: l10n.addressName,
      container: true,
      explicitChildNodes: true,
      child: Wrap(
        spacing: HikaSpacing.sm,
        runSpacing: HikaSpacing.sm,
        children: [
          for (final name in offered)
            HikaToggleChip(
              label: switch (name) {
                AddressLabelChoice.home => l10n.addressHome,
                AddressLabelChoice.work => l10n.addressWork,
                AddressLabelChoice.other => l10n.addressOther,
              },
              selected: name == choice,
              exclusive: true,
              onTap: () => onChosen(name),
            ),
        ],
      ),
    );
  }
}

/// Stops the name at 20 UTF-16 units, as the server counts. The limit of
/// Flutter counts visible characters, so a name with emoji would pass it and be
/// refused. A character is never cut in half.
class _NameLimitFormatter extends TextInputFormatter {
  const _NameLimitFormatter();

  static const _maxLength = 20;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.length <= _maxLength) return newValue;
    // Typing inside a full name must not push its last letters out.
    if (oldValue.text.length == _maxLength && oldValue.selection.isCollapsed) {
      return oldValue;
    }
    var text = '';
    for (final character in newValue.text.characters) {
      if (text.length + character.length > _maxLength) break;
      text += character;
    }
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(
        offset: math.min(newValue.selection.end, text.length),
      ),
    );
  }
}
