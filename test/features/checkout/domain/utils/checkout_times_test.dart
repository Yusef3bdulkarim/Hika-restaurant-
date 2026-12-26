import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/address/domain/entities/delivery_area.dart';
import 'package:hika_app/features/address/domain/entities/geo_location.dart';
import 'package:hika_app/features/app_config/domain/entities/app_config.dart';
import 'package:hika_app/features/app_config/domain/entities/opening_hours.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_draft.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_options.dart';
import 'package:hika_app/features/checkout/domain/utils/checkout_times.dart';

typedef _Json = Map<String, dynamic>;

// The cases the server runs too (functions/test/unit/checkout/times.test.ts).
// The expected times are written once, in the file, in the form of the server
// (`functions/src/checkout/times.ts`).
final _cases = [
  for (final json in jsonDecode(
    File('functions/test/fixtures/times-cases.json').readAsStringSync(),
  ) as List<Object?>)
    json! as _Json,
];

const _hours = OpeningHours(opens: 660, closes: 180, lastOrder: 150);

AppConfig _config({
  OpeningHours? hours = _hours,
  bool closedNow = false,
  int? pickupMinutes = 20,
}) => AppConfig(
  minSupportedVersion: '1.0.0',
  latestVersion: '1.0.0',
  isUnderMaintenance: false,
  openingHours: hours,
  closedNow: closedNow,
  pickupMinutes: pickupMinutes,
);

DeliveryArea _area(AreaFee fee, {bool isOpen = true}) => DeliveryArea(
  id: 'city-a',
  name: 'وسط البلد',
  group: AreaGroup.city,
  fee: fee,
  isOpen: isOpen,
  center: const GeoLocation(lat: 30, lng: 31),
  limitKm: 3,
);

({String areaId, DeliveryArea? area}) _to(DeliveryArea? area) =>
    (areaId: 'city-a', area: area);

/// The options of a case: a place with no minutes is a by phone area.
CheckoutOptions? _optionsOf(_Json input) {
  final hours = input['hours'] as _Json;
  return checkoutOptionsOf(
    config: _config(
      hours: OpeningHours(
        opens: hours['opens'] as int,
        closes: hours['closes'] as int,
        lastOrder: hours['lastOrder'] as int?,
      ),
      closedNow: hours['closedByHand'] as bool,
    ),
    method: CheckoutMethod.delivery,
    delivery: _to(
      _area(switch (input['minutes'] as int?) {
        null => const FeeByPhone(minutes: null),
        final minutes => FixedFee(amount: 25, minutes: minutes),
      }),
    ),
    now: DateTime.parse(input['now'] as String),
  );
}

/// The times of [options] in the form of the file, to compare them with it
/// whole.
_Json _answerOf(CheckoutOptions options) => {
  'asap': switch (options.asap) {
    AsapOk(:final minutes) => {'state': 'ok', 'minutes': minutes},
    AsapEnded() => {'state': 'ended'},
    AsapClosed(:final opensAt) => {'state': 'closed', 'opensAt': opensAt},
  },
  'days': [
    for (final SlotDay(:day, :date, :slots) in options.days)
      {
        'day': day.name,
        'date': date.toIso8601String().split('T').first,
        'slots': [
          for (final TimeSlot(:start, :from, :to) in slots)
            {'start': start.toIso8601String(), 'from': from, 'to': to},
        ],
      },
  ],
};

void main() {
  group('checkoutOptionsOf', () {
    group('the cases shared with the server', () {
      for (final {
            'name': String name,
            'input': _Json input,
            'asap': _Json asap,
            'days': List<Object?> days,
          }
          in _cases) {
        test('should give the times of the file when the case is: $name', () {
          // Act
          final result = _optionsOf(input);

          // Assert
          expect(_answerOf(result!), {'asap': asap, 'days': days});
        });
      }
    });

    // 9:00 pm on Thursday and 4:00 am on Friday in Cairo, in winter.
    final open = DateTime.utc(2026, 1, 15, 19);
    final closed = DateTime.utc(2026, 1, 16, 2);

    CheckoutOptions? optionsAt(
      DateTime now, {
      AppConfig? config,
      CheckoutMethod method = CheckoutMethod.delivery,
      ({String areaId, DeliveryArea? area})? delivery,
    }) => checkoutOptionsOf(
      config: config ?? _config(),
      method: method,
      delivery: delivery,
      now: now,
    );

    const fixedFee = FixedFee(amount: 25, minutes: 45);
    const byPhone = FeeByPhone(minutes: 60);

    group('the place', () {
      test('should be ok with the pickup minutes and two days when it is '
          'pickup', () {
        // Act
        final result = optionsAt(open, method: CheckoutMethod.pickup)!;

        // Assert
        expect(
          (result.place, result.asap, result.days.length),
          (PlaceState.ok, const AsapOk(minutes: 20), 2),
        );
      });

      test('should not look at the area when it is pickup', () {
        // Act
        final result = optionsAt(
          open,
          method: CheckoutMethod.pickup,
          delivery: _to(_area(byPhone, isOpen: false)),
        );

        // Assert
        expect(result, optionsAt(open, method: CheckoutMethod.pickup));
      });

      test('should be ok with the area minutes and two days when the fee is '
          'fixed', () {
        // Act
        final result = optionsAt(open, delivery: _to(_area(fixedFee)))!;

        // Assert
        expect(
          (result.place, result.asap, result.days.length),
          (PlaceState.ok, const AsapOk(minutes: 45), 2),
        );
      });

      for (final (name, delivery, place) in [
        ('the area is by phone', _to(_area(byPhone)), PlaceState.byPhone),
        (
          'the area is closed',
          _to(_area(fixedFee, isOpen: false)),
          PlaceState.closed,
        ),
        (
          'the area is by phone and closed',
          _to(_area(byPhone, isOpen: false)),
          PlaceState.closed,
        ),
        ('the area is not there any more', _to(null), PlaceState.missing),
        ('no area is chosen', null, PlaceState.none),
      ]) {
        test('should be ${place.name} with no minutes and no days when '
            '$name', () {
          // Act
          final result = optionsAt(open, delivery: delivery);

          // Assert
          expect(
            result,
            CheckoutOptions(
              place: place,
              asap: const AsapOk(minutes: null),
              days: const [],
            ),
          );
        });
      }

      test('should be by phone and closed with the opening when the area is by '
          'phone and the restaurant is closed', () {
        // Act
        final result = optionsAt(closed, delivery: _to(_area(byPhone)));

        // Assert
        expect(
          result,
          CheckoutOptions(
            place: PlaceState.byPhone,
            asap: const AsapClosed(opensAt: 660),
            days: const [],
          ),
        );
      });
    });

    group('a config that lacks something', () {
      test('should be null when it has no hours', () {
        // Act
        final result = optionsAt(
          open,
          config: _config(hours: null),
          delivery: _to(_area(fixedFee)),
        );

        // Assert
        expect(result, isNull);
      });

      test('should be null when a pickup has no minutes', () {
        // Act
        final result = optionsAt(
          open,
          config: _config(pickupMinutes: null),
          method: CheckoutMethod.pickup,
        );

        // Assert
        expect(result, isNull);
      });

      test('should give the times of a delivery when there are no pickup '
          'minutes', () {
        // Arrange
        final delivery = _to(_area(fixedFee));

        // Act
        final result = optionsAt(
          open,
          config: _config(pickupMinutes: null),
          delivery: delivery,
        );

        // Assert
        expect(result, optionsAt(open, delivery: delivery));
      });
    });

    group('the instants', () {
      final delivery = _to(_area(fixedFee));

      test('should give an equal slot when it is worked out at another '
          'moment', () {
        // Arrange
        final last = optionsAt(open, delivery: delivery)!.days.first.slots.last;

        // Act
        final later = optionsAt(
          open.add(const Duration(minutes: 61, seconds: 7, microseconds: 3)),
          delivery: delivery,
        )!;

        // Assert
        expect(later.days.first.slots.last, last);
      });

      test('should give the same options when now is a local time', () {
        // Act
        final result = optionsAt(open.toLocal(), delivery: delivery);

        // Assert
        expect(result, optionsAt(open, delivery: delivery));
      });

      test('should date the days at midnight in UTC', () {
        // Act
        final result = optionsAt(open, delivery: delivery)!;

        // Assert
        expect(
          [for (final day in result.days) day.date],
          [DateTime.utc(2026, 1, 15), DateTime.utc(2026, 1, 16)],
        );
      });
    });
  });
}
