import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

import '../error/failure.dart';
import '../result/api_result.dart';

/// Same shape as `launchUrl` from `url_launcher`; a seam for tests.
typedef LaunchUrl = Future<bool> Function(Uri url, {LaunchMode mode});

/// Opens external apps: the store page for this platform and the dialer.
/// Targets come from remote config, so they are validated before launch.
class UrlLauncherService {
  const UrlLauncherService({required this.platform, this.launch = launchUrl});

  final TargetPlatform platform;
  final LaunchUrl launch;

  /// Opens [androidUrl] on Android and [iosUrl] on iOS.
  /// Only `https` links are accepted.
  Future<ApiResult<void>> openStore({
    required String? androidUrl,
    required String? iosUrl,
  }) {
    final raw = switch (platform) {
      TargetPlatform.android => androidUrl,
      TargetPlatform.iOS => iosUrl,
      _ => null,
    };
    final uri = raw == null ? null : Uri.tryParse(raw.trim());
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      return Future.value(const ApiFailure(LaunchFailure()));
    }
    return _open(uri);
  }

  /// Opens the dialer with [phone]. Digits with an optional leading `+`.
  Future<ApiResult<void>> dial(String? phone) {
    final number = phone?.replaceAll(' ', '');
    if (number == null || !_phonePattern.hasMatch(number)) {
      return Future.value(const ApiFailure(LaunchFailure()));
    }
    return _open(Uri(scheme: 'tel', path: number));
  }

  static final _phonePattern = RegExp(r'^\+?\d+$');

  Future<ApiResult<void>> _open(Uri uri) async {
    try {
      final opened = await launch(uri, mode: LaunchMode.externalApplication);
      return opened
          ? const ApiSuccess(null)
          : const ApiFailure(LaunchFailure());
    } on Exception {
      return const ApiFailure(LaunchFailure());
    }
  }
}
