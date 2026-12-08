import 'package:equatable/equatable.dart';

final class AppConfig extends Equatable {
  const AppConfig({
    required this.minSupportedVersion,
    required this.latestVersion,
    required this.isUnderMaintenance,
    this.maintenanceMessage,
    this.maintenanceReturnTime,
    this.androidStoreUrl,
    this.iosStoreUrl,
    this.restaurantPhone,
    this.termsUrl,
    this.privacyUrl,
  });

  factory AppConfig.fromJson(Map<String, dynamic> json) {
    return AppConfig(
      minSupportedVersion: _version(json, 'minSupportedVersion'),
      latestVersion: _version(json, 'latestVersion'),
      isUnderMaintenance: json['isUnderMaintenance'] as bool,
      maintenanceMessage: json['maintenanceMessage'] as String?,
      maintenanceReturnTime: json['maintenanceReturnTime'] as DateTime?,
      androidStoreUrl: json['androidStoreUrl'] as String?,
      iosStoreUrl: json['iosStoreUrl'] as String?,
      restaurantPhone: _nonBlank(json['restaurantPhone'] as String?),
      termsUrl: _nonBlank(json['termsUrl'] as String?),
      privacyUrl: _nonBlank(json['privacyUrl'] as String?),
    );
  }

  /// A blank value means "not set", so callers only check for `null`.
  static String? _nonBlank(String? value) =>
      value == null || value.trim().isEmpty ? null : value;

  /// Numeric parts only (`1`, `1.2`, `1.2.3`), so `compareVersions` can
  /// trust its input. Up to 9 digits per part, so `int.parse` never
  /// overflows. Anything else fails the whole config loudly.
  static String _version(Map<String, dynamic> json, String key) {
    final value = json[key] as String;
    if (!_versionPattern.hasMatch(value)) {
      throw FormatException('Invalid $key', value);
    }
    return value;
  }

  static final _versionPattern = RegExp(r'^\d{1,9}(\.\d{1,9})*$');

  final String minSupportedVersion;
  final String latestVersion;
  final bool isUnderMaintenance;
  final String? maintenanceMessage;
  final DateTime? maintenanceReturnTime;
  final String? androidStoreUrl;
  final String? iosStoreUrl;
  final String? restaurantPhone;
  final String? termsUrl;
  final String? privacyUrl;

  @override
  List<Object?> get props => [
    minSupportedVersion,
    latestVersion,
    isUnderMaintenance,
    maintenanceMessage,
    maintenanceReturnTime,
    androidStoreUrl,
    iosStoreUrl,
    restaurantPhone,
    termsUrl,
    privacyUrl,
  ];
}
