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
  });

  factory AppConfig.fromJson(Map<String, dynamic> json) {
    return AppConfig(
      minSupportedVersion: json['minSupportedVersion'] as String,
      latestVersion: json['latestVersion'] as String,
      isUnderMaintenance: json['isUnderMaintenance'] as bool,
      maintenanceMessage: json['maintenanceMessage'] as String?,
      maintenanceReturnTime: json['maintenanceReturnTime'] as DateTime?,
      androidStoreUrl: json['androidStoreUrl'] as String?,
      iosStoreUrl: json['iosStoreUrl'] as String?,
      restaurantPhone: json['restaurantPhone'] as String?,
    );
  }

  final String minSupportedVersion;
  final String latestVersion;
  final bool isUnderMaintenance;
  final String? maintenanceMessage;
  final DateTime? maintenanceReturnTime;
  final String? androidStoreUrl;
  final String? iosStoreUrl;
  final String? restaurantPhone;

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
  ];
}
