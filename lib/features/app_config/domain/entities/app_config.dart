import 'package:equatable/equatable.dart';

import '../../../../core/utils/json_readers.dart';
import 'branch.dart';
import 'opening_hours.dart';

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
    this.openingHours,
    this.closedNow = false,
    this.kitchenBusy = false,
    this.freeDeliveryMinOrder,
    this.maxAddresses,
    this.branch,
    this.pickupMinutes,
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
      openingHours: _openingHours(json['openingHours'] as Map?),
      closedNow: json['closedNow'] as bool? ?? false,
      kitchenBusy: json['kitchenBusy'] as bool? ?? false,
      freeDeliveryMinOrder: _freeDeliveryMinOrder(json['freeDelivery'] as Map?),
      maxAddresses: _maxAddresses(json),
      branch: _branch(json['branch'] as Map?),
      pickupMinutes: _pickupMinutes(json),
    );
  }

  /// `{opens, closes, lastOrder?}` as `HH:mm`. A missing map means "no hours
  /// set"; a map with bad or equal times, or a `lastOrder` that is not strictly
  /// between the other two, fails the whole config loudly.
  static OpeningHours? _openingHours(Map<dynamic, dynamic>? json) {
    if (json == null) return null;
    final opens = _minuteOfDay(json['opens'] as String, 'opens');
    final closes = _minuteOfDay(json['closes'] as String, 'closes');
    if (opens == closes) {
      throw FormatException('openingHours opens equals closes', json);
    }
    final lastOrderValue = json['lastOrder'] as String?;
    if (lastOrderValue == null) {
      return OpeningHours(opens: opens, closes: closes);
    }
    final lastOrder = _minuteOfDay(lastOrderValue, 'lastOrder');
    // Counted from the opening, so hours that cross midnight compare the same.
    final lastOrderAfter = (lastOrder - opens) % Duration.minutesPerDay;
    final closesAfter = (closes - opens) % Duration.minutesPerDay;
    if (lastOrderAfter == 0 || lastOrderAfter >= closesAfter) {
      throw FormatException(
        'openingHours lastOrder is outside the hours',
        json,
      );
    }
    return OpeningHours(opens: opens, closes: closes, lastOrder: lastOrder);
  }

  /// `{enabled, minOrder}`. A missing map or `enabled: false` means "off", and
  /// `minOrder` is not read then. When it is on, a bad `minOrder` fails the
  /// whole config loudly.
  static int? _freeDeliveryMinOrder(Map<dynamic, dynamic>? json) {
    if (json == null) return null;
    final enabled = json['enabled'] as bool;
    if (!enabled) return null;
    final minOrder = readInt(Map<String, dynamic>.from(json), 'minOrder');
    if (minOrder < 1) {
      throw FormatException('Invalid freeDelivery.minOrder', minOrder);
    }
    return minOrder;
  }

  /// A missing value means "no limit known". A bad one fails the whole config
  /// loudly.
  static int? _maxAddresses(Map<String, dynamic> json) {
    if (json['maxAddresses'] == null) return null;
    final maxAddresses = readInt(json, 'maxAddresses');
    if (maxAddresses < 1) {
      throw FormatException('Invalid maxAddresses', maxAddresses);
    }
    return maxAddresses;
  }

  /// `{name, address, mapsUrl}`. A missing map means "no branch set". Blank
  /// text, a missing key or a link that is not an `https` URL with a host fails
  /// the whole config loudly.
  static Branch? _branch(Map<dynamic, dynamic>? json) {
    if (json == null) return null;
    final map = Map<String, dynamic>.from(json);
    final mapsUrl = readNonEmptyString(map, 'mapsUrl');
    final uri = Uri.tryParse(mapsUrl);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      throw FormatException('Invalid branch.mapsUrl', mapsUrl);
    }
    return Branch(
      name: readNonEmptyString(map, 'name'),
      address: readNonEmptyString(map, 'address'),
      mapsUrl: mapsUrl,
    );
  }

  /// A missing value means "not set". A bad one fails the whole config loudly.
  static int? _pickupMinutes(Map<String, dynamic> json) {
    if (json['pickupMinutes'] == null) return null;
    final pickupMinutes = readInt(json, 'pickupMinutes');
    if (pickupMinutes < 1) {
      throw FormatException('Invalid pickupMinutes', pickupMinutes);
    }
    return pickupMinutes;
  }

  /// Strict `HH:mm`: two digits each, hour 0-23, minute 0-59.
  static int _minuteOfDay(String value, String key) {
    final match = _clockPattern.firstMatch(value);
    if (match != null) {
      final hour = int.parse(match[1]!);
      final minute = int.parse(match[2]!);
      if (hour <= 23 && minute <= 59) return hour * 60 + minute;
    }
    throw FormatException('Invalid openingHours.$key', value);
  }

  static final _clockPattern = RegExp(r'^(\d{2}):(\d{2})$');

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

  /// Daily hours; `null` when the config has none set.
  final OpeningHours? openingHours;

  /// Manual "closed now" switch, on top of [openingHours].
  final bool closedNow;

  /// Manual "kitchen is busy" switch: orders go on but take longer.
  final bool kitchenBusy;

  /// Smallest order with free delivery, in EGP; `null` when the offer is off.
  final int? freeDeliveryMinOrder;

  /// Most addresses a customer can save; `null` when the config has none set,
  /// and then only the server checks the limit.
  final int? maxAddresses;

  /// The branch for pickup; `null` when the config has none set.
  final Branch? branch;

  /// How long an order takes until its pickup; `null` when the config has none
  /// set.
  final int? pickupMinutes;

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
    openingHours,
    closedNow,
    kitchenBusy,
    freeDeliveryMinOrder,
    maxAddresses,
    branch,
    pickupMinutes,
  ];
}
