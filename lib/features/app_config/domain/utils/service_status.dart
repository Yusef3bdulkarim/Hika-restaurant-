import 'package:equatable/equatable.dart';

import '../entities/app_config.dart';
import '../entities/opening_hours.dart';

/// What the restaurant can do for a new order right now.
sealed class ServiceStatus extends Equatable {
  const ServiceStatus();
}

final class ServiceClosed extends ServiceStatus {
  const ServiceClosed({this.opensAt});

  /// Minute of the day it opens next; `null` when closed by hand, because the
  /// reopen time is unknown then.
  final int? opensAt;

  @override
  List<Object?> get props => [opensAt];
}

/// Open, in the last hour before [lastOrder].
final class ServiceLastCall extends ServiceStatus {
  const ServiceLastCall({required this.lastOrder});

  /// Minute of the day orders stop.
  final int lastOrder;

  @override
  List<Object> get props => [lastOrder];
}

/// Open, but orders take longer than usual.
final class ServiceBusy extends ServiceStatus {
  const ServiceBusy();

  @override
  List<Object> get props => [];
}

final class ServiceOpen extends ServiceStatus {
  const ServiceOpen();

  @override
  List<Object> get props => [];
}

const _lastCallMinutes = 60;

/// The one status to show at [now]: closed (by hand or by hours) → last call →
/// busy → open. From `lastOrder` on it counts as closed. Seconds are ignored.
/// With no hours set, only the two manual switches matter.
ServiceStatus serviceStatusAt(AppConfig config, DateTime now) {
  if (config.closedNow) return const ServiceClosed();

  final hours = config.openingHours;
  if (hours != null) {
    if (hours.statusAt(now) case ClosedNow(:final opensAt)) {
      return ServiceClosed(opensAt: opensAt);
    }
    if (hours.lastOrder case final lastOrder?) {
      final minute = now.hour * 60 + now.minute;
      // Counted from the opening, so hours that cross midnight compare the
      // same and the last call never starts before the opening.
      final sinceOpening = (minute - hours.opens) % Duration.minutesPerDay;
      final ordersStop = (lastOrder - hours.opens) % Duration.minutesPerDay;
      if (sinceOpening >= ordersStop) {
        return ServiceClosed(opensAt: hours.opens);
      }
      if (sinceOpening >= ordersStop - _lastCallMinutes) {
        return ServiceLastCall(lastOrder: lastOrder);
      }
    }
  }

  return config.kitchenBusy ? const ServiceBusy() : const ServiceOpen();
}
