import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

import '../error/failure.dart';
import '../result/api_result.dart';

/// Same shape as `launchUrl` from `url_launcher`; a seam for tests.
typedef LaunchUrl = Future<bool> Function(Uri url, {LaunchMode mode});

/// Opens external apps: the store page for this platform, the dialer and
/// web pages.
/// Targets come from remote config, so they are validated before launch.
class UrlLauncherService {
  const UrlLauncherService({required this.platform, this.launch = launchUrl});

  final TargetPlatform platform;
  final LaunchUrl launch;

  /// Opens [androidUrl] on Android and [iosUrl] on iOS.
  /// Only `https` links to the platform's official store host are accepted,
  /// so a tampered config cannot send users to another site.
  Future<ApiResult<void>> openStore({
    required String? androidUrl,
    required String? iosUrl,
  }) {
    final (raw, hosts) = switch (platform) {
      TargetPlatform.android => (androidUrl, _androidStoreHosts),
      TargetPlatform.iOS => (iosUrl, _iosStoreHosts),
      _ => (null, const <String>{}),
    };
    final uri = raw == null ? null : Uri.tryParse(raw.trim());
    if (uri == null || uri.scheme != 'https' || !hosts.contains(uri.host)) {
      return Future.value(const ApiFailure(LaunchFailure()));
    }
    return _open(uri);
  }

  // Exact host match: `endsWith` / `contains` would let look-alike hosts in.
  static const _androidStoreHosts = {'play.google.com'};
  static const _iosStoreHosts = {'apps.apple.com', 'itunes.apple.com'};

  /// Opens the dialer with [phone]. Digits with an optional leading `+`;
  /// spaces, `-`, `(` and `)` are stripped first.
  Future<ApiResult<void>> dial(String? phone) {
    final number = phone?.replaceAll(_phoneSeparators, '');
    if (number == null || !_phonePattern.hasMatch(number)) {
      return Future.value(const ApiFailure(LaunchFailure()));
    }
    return _open(Uri(scheme: 'tel', path: number));
  }

  /// Opens [url] in the browser. Only `https` links with a host are
  /// accepted, so a tampered config cannot open other schemes.
  Future<ApiResult<void>> openWebPage(String? url) {
    final uri = url == null ? null : Uri.tryParse(url.trim());
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      return Future.value(const ApiFailure(LaunchFailure()));
    }
    return _open(uri);
  }

  /// Opens the settings of this app, on iOS only (`app-settings:`), where a
  /// permission that was refused is given again. Android has no such link:
  /// it fails with no launch.
  Future<ApiResult<void>> openAppSettings() {
    if (platform != TargetPlatform.iOS) {
      return Future.value(const ApiFailure(LaunchFailure()));
    }
    return _open(Uri.parse('app-settings:'));
  }

  static final _phoneSeparators = RegExp(r'[ ()-]');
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
