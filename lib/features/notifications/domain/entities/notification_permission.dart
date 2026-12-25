/// Whether the phone lets the app show notifications.
enum NotificationPermission {
  /// They are on.
  granted,

  /// Off, and the phone was never asked.
  notAsked,

  /// Off after a refusal, and the system dialog can still show.
  refused,

  /// Off, and only the phone settings can change it.
  blocked,
}
