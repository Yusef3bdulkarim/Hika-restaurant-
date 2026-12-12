import 'package:equatable/equatable.dart';

/// Daily opening hours in device local time, as minutes of the day
/// (0-1439). [closes] before [opens] means the hours cross midnight
/// (11:00 → 03:00). `AppConfig.fromJson` rejects equal times and values
/// out of range, so this class trusts its input.
final class OpeningHours extends Equatable {
  const OpeningHours({required this.opens, required this.closes});

  final int opens;
  final int closes;

  /// Open from [opens] up to, not including, [closes]. Seconds are ignored.
  OpeningStatus statusAt(DateTime now) {
    final minute = now.hour * 60 + now.minute;
    final isOpen = opens < closes
        ? minute >= opens && minute < closes
        : minute >= opens || minute < closes;
    return isOpen ? const OpenNow() : ClosedNow(opensAt: opens);
  }

  @override
  List<Object> get props => [opens, closes];
}

sealed class OpeningStatus extends Equatable {
  const OpeningStatus();
}

final class OpenNow extends OpeningStatus {
  const OpenNow();

  @override
  List<Object> get props => [];
}

final class ClosedNow extends OpeningStatus {
  const ClosedNow({required this.opensAt});

  /// Minute of the day the restaurant opens next.
  final int opensAt;

  @override
  List<Object> get props => [opensAt];
}
