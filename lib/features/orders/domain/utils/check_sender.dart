import 'package:equatable/equatable.dart';

import '../../../../core/utils/phone_rules.dart';
import '../../../address/domain/utils/address_rules.dart';
import '../entities/order_payment.dart';

/// In UTF-16 units after cleaning, as the server counts (`String.length`).
const _instapaySenderMax = 60;

/// What [checkSender] found.
///
/// [toString] never shows the sender: a printed state in a debug build must
/// not leak it.
sealed class SenderCheck extends Equatable {
  const SenderCheck();

  @override
  List<Object?> get props => const [];
}

/// The sender is good. [value] is what goes to the server, null when the
/// customer gave none (InstaPay only).
final class SenderOk extends SenderCheck {
  const SenderOk(this.value);

  final String? value;

  @override
  List<Object?> get props => [value];

  @override
  String toString() => 'SenderOk(hasValue: ${value != null})';
}

/// Vodafone Cash needs the number the money came from.
final class SenderMissing extends SenderCheck {
  const SenderMissing();
}

/// Not an Egyptian mobile number.
final class SenderInvalid extends SenderCheck {
  const SenderInvalid();
}

/// An InstaPay name or address over 60 characters.
final class SenderTooLong extends SenderCheck {
  const SenderTooLong();
}

/// The sender of a transfer by [method], as the server's `checkSender` takes
/// it (X20). Vodafone Cash: the number, Arabic digits and spaces cleaned.
/// InstaPay: any name or address, cleaned, 60 characters at most.
///
/// Throws an [ArgumentError] for [PaymentMethod.cash]: a cash order has no
/// sender.
SenderCheck checkSender(PaymentMethod method, String raw) => switch (method) {
  PaymentMethod.vodafoneCash => _checkNumber(raw),
  PaymentMethod.instapay => _checkName(raw),
  PaymentMethod.cash => throw ArgumentError.value(
    method,
    'method',
    'A cash order has no sender',
  ),
};

SenderCheck _checkNumber(String raw) {
  final number = normalizePhone(raw);
  if (number.isEmpty) return const SenderMissing();
  if (!isValidPhone(number)) return const SenderInvalid();
  return SenderOk(number);
}

SenderCheck _checkName(String raw) {
  final name = cleanAddressText(raw);
  if (name.length > _instapaySenderMax) return const SenderTooLong();
  return SenderOk(name.isEmpty ? null : name);
}
