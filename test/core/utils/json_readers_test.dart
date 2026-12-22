import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/utils/json_readers.dart';

void main() {
  group('readInt', () {
    test('should return the value when it is an int', () {
      expect(readInt({'price': 130}, 'price'), 130);
    });

    test('should return an int when the value is a whole double', () {
      expect(readInt({'price': 130.0}, 'price'), isA<int>());
    });

    test('should throw FormatException when the value is a fraction', () {
      expect(() => readInt({'price': 130.5}, 'price'), throwsFormatException);
    });

    for (final value in [double.nan, double.infinity]) {
      test('should throw FormatException when the value is $value', () {
        expect(() => readInt({'price': value}, 'price'), throwsFormatException);
      });
    }

    test('should throw TypeError when the key is missing', () {
      expect(() => readInt({}, 'price'), throwsA(isA<TypeError>()));
    });

    test('should throw TypeError when the value is not a number', () {
      expect(
        () => readInt({'price': '130'}, 'price'),
        throwsA(isA<TypeError>()),
      );
    });
  });

  group('readNonEmptyString', () {
    test('should return the text as is when it has some', () {
      expect(readNonEmptyString({'name': ' بيتزا '}, 'name'), ' بيتزا ');
    });

    for (final value in ['', '  ']) {
      test('should throw FormatException when the value is "$value"', () {
        expect(
          () => readNonEmptyString({'name': value}, 'name'),
          throwsFormatException,
        );
      });
    }

    test('should throw TypeError when the key is missing', () {
      expect(() => readNonEmptyString({}, 'name'), throwsA(isA<TypeError>()));
    });

    test('should throw TypeError when the value is not a string', () {
      expect(
        () => readNonEmptyString({'name': 5}, 'name'),
        throwsA(isA<TypeError>()),
      );
    });
  });

  group('asJsonMap', () {
    test('should return a Map<String, dynamic> when given an untyped map', () {
      final Object json = <Object?, Object?>{'total': 130, 'code': null};

      final map = asJsonMap(json);

      expect(map, isA<Map<String, dynamic>>());
      expect(map, {'total': 130, 'code': null});
    });

    test('should throw TypeError when the value is not a map', () {
      expect(() => asJsonMap(['total']), throwsA(isA<TypeError>()));
    });
  });

  group('readPresent', () {
    test('should return the value when the key is there', () {
      expect(readPresent({'areaId': 'a1'}, 'areaId'), 'a1');
    });

    test('should return null when the key is there with null', () {
      expect(readPresent({'areaId': null}, 'areaId'), isNull);
    });

    test('should throw FormatException when the key is missing', () {
      expect(() => readPresent({}, 'areaId'), throwsFormatException);
    });
  });

  group('readNullableInt', () {
    test('should return the value when it is an int', () {
      expect(readNullableInt({'deliveryFee': 25}, 'deliveryFee'), 25);
    });

    test('should return null when the key is there with null', () {
      expect(readNullableInt({'deliveryFee': null}, 'deliveryFee'), isNull);
    });

    test('should throw FormatException when the key is missing', () {
      expect(() => readNullableInt({}, 'deliveryFee'), throwsFormatException);
    });

    test('should throw TypeError when the value is not a number', () {
      expect(
        () => readNullableInt({'deliveryFee': '25'}, 'deliveryFee'),
        throwsA(isA<TypeError>()),
      );
    });
  });

  group('readNamed', () {
    test('should return the value when the name matches', () {
      expect(readNamed(_Kind.values, 'two', 'kind'), _Kind.two);
    });

    test(
      'should throw FormatException naming what when the name is unknown',
      () {
        expect(
          () => readNamed(_Kind.values, 'three', 'kind'),
          throwsA(
            isA<FormatException>().having(
              (error) => error.message,
              'message',
              contains('kind'),
            ),
          ),
        );
      },
    );

    test('should throw FormatException when the value is not a string', () {
      expect(() => readNamed(_Kind.values, 1, 'kind'), throwsFormatException);
    });

    test('should throw FormatException when the value is null', () {
      expect(
        () => readNamed(_Kind.values, null, 'kind'),
        throwsFormatException,
      );
    });
  });
}

enum _Kind { one, two }
