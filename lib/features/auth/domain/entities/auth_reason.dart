/// Why the Auth screen was opened (`/auth?reason=`): picks its subtitle.
enum AuthReason {
  /// Default: no reason given, adding to cart, the account tab.
  general,
  checkout,
  favorites,
  orders,
  loyalty;

  /// Reads the `reason` query value. Missing or unknown → [general].
  static AuthReason fromQuery(String? value) {
    for (final reason in values) {
      if (reason.name == value) return reason;
    }
    return general;
  }
}
