import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/checkout/data/models/checkout_options_model.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_draft.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_options.dart';
import 'package:hika_app/features/orders/domain/entities/order_payment.dart';

void main() {
  Map<String, dynamic> fixture() => jsonDecode(
    File('test/fixtures/checkout/options_response.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  /// [json] with every map as the callable plugin can give it.
  Object? asPluginValue(Object? json) => switch (json) {
    final Map<Object?, Object?> map => <Object?, Object?>{
      for (final MapEntry(:key, :value) in map.entries)
        key: asPluginValue(value),
    },
    final List<Object?> list => <Object?>[
      for (final value in list) asPluginValue(value),
    ],
    _ => json,
  };

  Map<String, dynamic> slotJson({
    String start = '2026-12-22T20:00:00.000Z',
    int from = 1320,
    int to = 1350,
    bool transfer = true,
  }) => {'start': start, 'from': from, 'to': to, 'transfer': transfer};

  Map<String, dynamic> dayJson({
    String day = 'today',
    String date = '2026-12-22',
    List<Map<String, dynamic>>? slots,
  }) => {
    'day': day,
    'date': date,
    'slots': slots ?? [slotJson()],
  };

  /// The fixture with [asap] in place of its asap.
  Map<String, dynamic> withAsap(Map<String, dynamic> asap) =>
      fixture()..['asap'] = asap;

  /// The fixture with [days] in place of its days.
  Map<String, dynamic> withDays(List<Map<String, dynamic>> days) =>
      fixture()..['days'] = days;

  /// The fixture with one day holding one [slot].
  Map<String, dynamic> withSlot(Map<String, dynamic> slot) => withDays([
    dayJson(slots: [slot]),
  ]);

  group('optionsRequestToJson', () {
    test('should send only the type when the method is pickup', () {
      // Act
      final json = optionsRequestToJson(method: CheckoutMethod.pickup);

      // Assert
      expect(json, {'type': 'pickup'});
    });

    test('should send the area when the method is delivery', () {
      // Act
      final json = optionsRequestToJson(
        method: CheckoutMethod.delivery,
        areaId: 'city-c',
      );

      // Assert
      expect(json, {'type': 'delivery', 'areaId': 'city-c'});
    });

    test('should send a null area when the method is delivery without one', () {
      // Act
      final json = optionsRequestToJson(method: CheckoutMethod.delivery);

      // Assert
      expect(json, {'type': 'delivery', 'areaId': null});
      expect(json.containsKey('areaId'), isTrue);
    });
  });

  group('checkoutOptionsFromJson', () {
    group('the fixture', () {
      test('should read the place, the asap and the transfers', () {
        // Act
        final options = checkoutOptionsFromJson(fixture());

        // Assert
        expect(options.place, PlaceState.ok);
        expect(options.asap, const AsapOk(minutes: 45, transfer: true));
        expect(options.transfers, [
          PaymentMethod.vodafoneCash,
          PaymentMethod.instapay,
        ]);
      });

      test('should read two days with their slots', () {
        // Act
        final options = checkoutOptionsFromJson(fixture());

        // Assert
        expect(options.days, hasLength(2));
        expect(options.days[0].day, SlotDayKind.today);
        expect(options.days[0].date, DateTime(2026, 12, 22));
        expect(options.days[0].slots, hasLength(4));
        expect(options.days[1].day, SlotDayKind.tomorrow);
        expect(options.days[1].date, DateTime(2026, 12, 23));
        expect(options.days[1].slots, hasLength(4));
        expect(
          options.days[1].slots.first,
          TimeSlot(
            start: DateTime.utc(2026, 12, 23, 10),
            from: 720,
            to: 750,
            transfer: true,
          ),
        );
      });

      test('should keep to as 0 when the slot ends at midnight', () {
        // Act
        final options = checkoutOptionsFromJson(fixture());

        // Assert
        expect(options.days[0].slots.last.from, 1410);
        expect(options.days[0].slots.last.to, 0);
        expect(options.days[1].slots.last.to, 0);
      });

      test('should keep start in UTC as the server gave it', () {
        // Act
        final options = checkoutOptionsFromJson(fixture());

        // Assert
        final start = options.days[0].slots.first.start;
        expect(start.isUtc, isTrue);
        expect(start, DateTime.utc(2026, 12, 22, 20));
      });

      test('should read nested maps as the plugin gives them', () {
        // Act
        final options = checkoutOptionsFromJson(asPluginValue(fixture()));

        // Assert
        expect(options, checkoutOptionsFromJson(fixture()));
      });
    });

    group('place', () {
      for (final (name, place) in [
        ('ok', PlaceState.ok),
        ('byPhone', PlaceState.byPhone),
        ('none', PlaceState.none),
        ('closed', PlaceState.closed),
        ('missing', PlaceState.missing),
      ]) {
        test('should read $place when the place is $name', () {
          // Act
          final options = checkoutOptionsFromJson(fixture()..['place'] = name);

          // Assert
          expect(options.place, place);
        });
      }

      test('should throw FormatException when the place is unknown', () {
        // Act + Assert
        expect(
          () => checkoutOptionsFromJson(fixture()..['place'] = 'open'),
          throwsFormatException,
        );
      });
    });

    group('asap', () {
      test('should read AsapOk with null minutes when they are null', () {
        // Act
        final options = checkoutOptionsFromJson(
          withAsap({'state': 'ok', 'minutes': null, 'transfer': false}),
        );

        // Assert
        expect(options.asap, const AsapOk(minutes: null, transfer: false));
      });

      test('should read AsapEnded when the state is ended', () {
        // Act
        final options = checkoutOptionsFromJson(withAsap({'state': 'ended'}));

        // Assert
        expect(options.asap, const AsapEnded());
      });

      test('should read AsapClosed with opensAt when the state is closed', () {
        // Act
        final options = checkoutOptionsFromJson(
          withAsap({'state': 'closed', 'opensAt': 720}),
        );

        // Assert
        expect(options.asap, const AsapClosed(opensAt: 720));
      });

      test('should read AsapClosed with null opensAt when it is null', () {
        // Act
        final options = checkoutOptionsFromJson(
          withAsap({'state': 'closed', 'opensAt': null}),
        );

        // Assert
        expect(options.asap, const AsapClosed(opensAt: null));
      });

      test('should throw FormatException when the state is unknown', () {
        // Act + Assert
        expect(
          () => checkoutOptionsFromJson(withAsap({'state': 'open'})),
          throwsFormatException,
        );
      });

      test('should throw FormatException when minutes is missing', () {
        // Act + Assert
        expect(
          () => checkoutOptionsFromJson(
            withAsap({'state': 'ok', 'transfer': true}),
          ),
          throwsFormatException,
        );
      });

      test('should throw FormatException when opensAt is missing', () {
        // Act + Assert
        expect(
          () => checkoutOptionsFromJson(withAsap({'state': 'closed'})),
          throwsFormatException,
        );
      });

      test('should throw FormatException when opensAt is 1440', () {
        // Act + Assert
        expect(
          () => checkoutOptionsFromJson(
            withAsap({'state': 'closed', 'opensAt': 1440}),
          ),
          throwsFormatException,
        );
      });
    });

    group('days', () {
      test('should read no days when the list is empty', () {
        // Act
        final options = checkoutOptionsFromJson(withDays([]));

        // Assert
        expect(options.days, isEmpty);
      });

      test('should read a day with no slots when its list is empty', () {
        // Act
        final options = checkoutOptionsFromJson(withDays([dayJson(slots: [])]));

        // Assert
        expect(options.days.single.slots, isEmpty);
      });

      test('should read tonight when the day is tonight', () {
        // Act
        final options = checkoutOptionsFromJson(
          withDays([dayJson(day: 'tonight')]),
        );

        // Assert
        expect(options.days.single.day, SlotDayKind.tonight);
      });

      test('should throw FormatException when the day is unknown', () {
        // Act + Assert
        expect(
          () => checkoutOptionsFromJson(withDays([dayJson(day: 'yesterday')])),
          throwsFormatException,
        );
      });

      test('should throw FormatException when the date is not a date', () {
        // Act + Assert
        expect(
          () =>
              checkoutOptionsFromJson(withDays([dayJson(date: '22/12/2026')])),
          throwsFormatException,
        );
      });

      test(
        'should throw FormatException when the date is not on the calendar',
        () {
          // Act + Assert
          expect(
            () => checkoutOptionsFromJson(
              withDays([dayJson(date: '2026-13-01')]),
            ),
            throwsFormatException,
          );
        },
      );
    });

    group('slots', () {
      test('should throw FormatException when a minute is 1440', () {
        // Act + Assert
        expect(
          () => checkoutOptionsFromJson(withSlot(slotJson(to: 1440))),
          throwsFormatException,
        );
      });

      test('should throw FormatException when a minute is negative', () {
        // Act + Assert
        expect(
          () => checkoutOptionsFromJson(withSlot(slotJson(from: -1))),
          throwsFormatException,
        );
      });

      test('should throw FormatException when start is not a date', () {
        // Act + Assert
        expect(
          () => checkoutOptionsFromJson(withSlot(slotJson(start: 'tonight'))),
          throwsFormatException,
        );
      });

      test('should throw FormatException when start is not in UTC', () {
        // Act + Assert
        expect(
          () => checkoutOptionsFromJson(
            withSlot(slotJson(start: '2026-12-22T22:00:00')),
          ),
          throwsFormatException,
        );
      });

      test('should throw TypeError when transfer is missing', () {
        // Arrange
        final slot = slotJson()..remove('transfer');

        // Act + Assert
        expect(
          () => checkoutOptionsFromJson(withSlot(slot)),
          throwsA(isA<TypeError>()),
        );
      });
    });

    group('transfers', () {
      test('should read no transfers when the list is empty', () {
        // Act
        final options = checkoutOptionsFromJson(
          fixture()..['transfers'] = <Object?>[],
        );

        // Assert
        expect(options.transfers, isEmpty);
      });

      test('should throw FormatException when a method is unknown', () {
        // Act + Assert
        expect(
          () => checkoutOptionsFromJson(fixture()..['transfers'] = ['paypal']),
          throwsFormatException,
        );
      });

      test('should throw FormatException when a method is cash', () {
        // Act + Assert
        expect(
          () => checkoutOptionsFromJson(fixture()..['transfers'] = ['cash']),
          throwsFormatException,
        );
      });
    });

    group('missing fields', () {
      test('should throw FormatException when place is missing', () {
        // Act + Assert
        expect(
          () => checkoutOptionsFromJson(fixture()..remove('place')),
          throwsFormatException,
        );
      });

      for (final key in ['asap', 'days', 'transfers']) {
        test('should throw TypeError when $key is missing', () {
          // Act + Assert
          expect(
            () => checkoutOptionsFromJson(fixture()..remove(key)),
            throwsA(isA<TypeError>()),
          );
        });
      }

      test('should throw TypeError when the answer is not a map', () {
        // Act + Assert
        expect(() => checkoutOptionsFromJson('ok'), throwsA(isA<TypeError>()));
      });
    });
  });
}
