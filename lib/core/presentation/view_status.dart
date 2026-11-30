/// Where a data screen (list / details) is, shared by every feature. The Bloc
/// state holds one [ViewStatus] next to nullable data; `HikaStatusView`
/// picks the state widget for it.
enum ViewStatus {
  initial,
  loading,
  success,

  /// Reloading with the old data still on screen.
  refreshing,

  /// Loaded, nothing to show.
  empty,

  /// No internet, the saved data is shown.
  offlineCached,

  /// No internet and nothing saved.
  offlineEmpty,
  error;

  /// True when the screen shows its data, so the Bloc state must hold it.
  bool get hasContent => switch (this) {
    success || refreshing || offlineCached => true,
    initial || loading || empty || offlineEmpty || error => false,
  };
}
