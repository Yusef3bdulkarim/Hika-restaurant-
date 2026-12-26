import 'package:equatable/equatable.dart';

import '../../../offers/domain/entities/promo_code.dart';
import 'cart_preview.dart';

/// What the phone cannot know by itself and takes from the last answer of the
/// server, to work the bill out with (P2, P3).
final class BillRules extends Equatable {
  const BillRules({
    required this.balance,
    required this.earn,
    required this.code,
  });

  /// The rules in [answer], a bill from the server (a `changed` one too). A
  /// bill worked out on the phone does not fit: there a code can be unknown.
  factory BillRules.fromAnswer(CartPreview answer) => BillRules(
    balance: switch (answer.balance) {
      null => null,
      BalanceState(:final available, :final minUse) => BalanceRule(
        available: available,
        minUse: minUse,
      ),
    },
    earn: answer.earn,
    code: switch (answer.code) {
      null => null,
      final CodeRefusal refusal => RefusedCode(refusal),
      // An answer always has the rule of such a code.
      CodeApplied(:final code) ||
      CodeBelowMin(:final code) => GoodCode(code: code, rule: answer.codeRule!),
    },
  );

  /// Null when the customer has no balance.
  final BalanceRule? balance;

  /// Null when the points are paused.
  final EarnRate? earn;

  /// Null when the server was asked with no code.
  final CheckedCode? code;

  @override
  List<Object?> get props => [balance, earn, code];
}

/// The balance of the customer, and the least balance that can be used.
final class BalanceRule extends Equatable {
  const BalanceRule({required this.available, required this.minUse});

  final int available;
  final int minUse;

  @override
  List<Object?> get props => [available, minUse];
}

/// The points an order earns: [rate] percent of its items in pounds, each
/// pound [pointsPerPound] points.
final class EarnRate extends Equatable {
  const EarnRate({required this.rate, required this.pointsPerPound});

  final int rate;
  final int pointsPerPound;

  @override
  List<Object?> get props => [rate, pointsPerPound];
}

/// What a code gives and until when.
final class CodeRule extends Equatable {
  const CodeRule({
    required this.value,
    required this.minOrder,
    required this.endsAt,
  });

  final PromoValue value;

  /// The lowest subtotal the code works on, null when there is none.
  final int? minOrder;
  final DateTime endsAt;

  @override
  List<Object?> get props => [value, minOrder, endsAt];
}

/// A code the server was asked about.
sealed class CheckedCode extends Equatable {
  const CheckedCode();

  String get code;
}

/// The customer can use the code, as long as the cart fits its [rule].
final class GoodCode extends CheckedCode {
  const GoodCode({required this.code, required this.rule});

  @override
  final String code;
  final CodeRule rule;

  @override
  List<Object?> get props => [code, rule];
}

/// The code gives nothing, whatever is in the cart.
final class RefusedCode extends CheckedCode {
  const RefusedCode(this.refusal);

  final CodeRefusal refusal;

  @override
  String get code => refusal.code;

  @override
  List<Object?> get props => [refusal];
}
