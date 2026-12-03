import 'package:flutter/services.dart';

/// Status bar styles for pages without a `HikaAppBar` (the app bar sets its
/// own). Status bar fields only, like Material `AppBar`, so the navigation bar
/// is left as it is.
abstract final class HikaSystemBars {
  /// Dark icons over a light page (`background`, `surface`).
  static const onLight = SystemUiOverlayStyle(
    statusBarColor: Color(0x00000000),
    statusBarIconBrightness: Brightness.dark, // Android
    statusBarBrightness: Brightness.light, // iOS
    systemStatusBarContrastEnforced: false,
  );

  /// Light icons over a `primary` page (splash brand).
  static const onPrimary = SystemUiOverlayStyle(
    statusBarColor: Color(0x00000000),
    statusBarIconBrightness: Brightness.light, // Android
    statusBarBrightness: Brightness.dark, // iOS
    systemStatusBarContrastEnforced: false,
  );
}
