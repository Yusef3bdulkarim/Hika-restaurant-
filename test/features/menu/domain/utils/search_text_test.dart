import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/menu/domain/utils/search_text.dart';

// Marks are escaped so no test literal carries tashkeel.
const _shadda = '\u0651';
const _fatha = '\u064E';
const _tanween = '\u064B';
const _tatweel = '\u0640';

void main() {
  group('normalizeSearch', () {
    test('should trim and collapse inner spaces when spaces repeat', () {
      // Arrange
      const input = '  بيتزا   فراخ ';

      // Act
      final result = normalizeSearch(input);

      // Assert
      expect(result.text, 'بيتزا فراخ');
      expect(result.toOriginal, [2, 3, 4, 5, 6, 7, 10, 11, 12, 13, 14]);
    });

    test('should collapse tabs and new lines when they sit between words', () {
      // Arrange
      const input = 'بيتزا\t\nفراخ';

      // Act
      final result = normalizeSearch(input);

      // Assert
      expect(result.text, 'بيتزا فراخ');
    });

    test('should drop tashkeel when the text has harakat and shadda', () {
      // Arrange
      const input = 'ب$_fathaيتز$_shaddaا';

      // Act
      final result = normalizeSearch(input);

      // Assert
      expect(result.text, 'بيتزا');
    });

    test('should drop tatweel when a word is stretched', () {
      // Arrange
      const input = 'فط$_tatweelير';

      // Act
      final result = normalizeSearch(input);

      // Assert
      expect(result.text, 'فطير');
    });

    test('should fold every alef form to a bare alef', () {
      // Arrange
      const input = 'أ إ آ ٱ';

      // Act
      final result = normalizeSearch(input);

      // Assert
      expect(result.text, 'ا ا ا ا');
    });

    test('should fold taa marbuta to haa when a word ends with it', () {
      // Arrange
      const input = 'فطيرة';

      // Act
      final result = normalizeSearch(input);

      // Assert
      expect(result.text, 'فطيره');
    });

    test('should fold alef maqsura to yaa when a word ends with it', () {
      // Arrange
      const input = 'حلوى';

      // Act
      final result = normalizeSearch(input);

      // Assert
      expect(result.text, 'حلوي');
    });

    test('should lower case Latin when the text has capitals', () {
      // Arrange
      const input = 'Pepsi COLA';

      // Act
      final result = normalizeSearch(input);

      // Assert
      expect(result.text, 'pepsi cola');
    });

    test('should map each kept char to its original index when marks are '
        'dropped', () {
      // Arrange
      const input = 'ب$_fathaيتز$_shaddaا';

      // Act
      final result = normalizeSearch(input);

      // Assert
      expect(result.toOriginal.sublist(0, 5), [0, 2, 3, 4, 6]);
    });

    test('should end the map after the last char and its marks when spaces '
        'trail', () {
      // Arrange
      const input = 'جدا$_tanween  ';

      // Act
      final result = normalizeSearch(input);

      // Assert
      expect(result.toOriginal.last, 4);
    });

    test('should return empty text and a zero end when the input is only '
        'spaces', () {
      // Arrange
      const input = '   ';

      // Act
      final result = normalizeSearch(input);

      // Assert
      expect(result.text, '');
      expect(result.toOriginal, [0]);
    });
  });

  group('matchWords', () {
    test('should return null when a word is missing', () {
      // Act
      final result = matchWords('بيتزا فراخ', ['بيتزا', 'لحم']);

      // Assert
      expect(result, isNull);
    });

    test(
      'should match every word in any order when the query order differs',
      () {
        // Act
        final result = matchWords('بيتزا فراخ باربكيو', ['باربكيو', 'بيتزا']);

        // Assert
        expect(result?.ranges, [(start: 0, end: 5), (start: 11, end: 18)]);
      },
    );

    test(
      'should match through folded letters when the name has taa marbuta',
      () {
        // Act
        final result = matchWords('فطيرة مشكل', ['فطيره']);

        // Assert
        expect(result?.ranges, [(start: 0, end: 5)]);
      },
    );

    test('should cover the last letter marks when the name has tashkeel', () {
      // Arrange
      const name = 'بيتز$_shaddaا مشكل';

      // Act
      final result = matchWords(name, ['بيتز']);

      // Assert
      expect(result?.ranges, [(start: 0, end: 5)]);
    });

    test('should start at the original char when tashkeel comes before the '
        'match', () {
      // Arrange
      const name = 'ب$_fathaيتزا';

      // Act
      final result = matchWords(name, ['يتز']);

      // Assert
      expect(result?.ranges, [(start: 2, end: 5)]);
    });

    test('should end before the space when the match ends a word', () {
      // Act
      final result = matchWords('بيتزا  فراخ', ['فراخ', 'بيتزا']);

      // Assert
      expect(result?.ranges, [(start: 0, end: 5), (start: 7, end: 11)]);
    });

    test('should merge ranges when words overlap', () {
      // Act
      final result = matchWords('بيتزا', ['بيت', 'تزا']);

      // Assert
      expect(result?.ranges, [(start: 0, end: 5)]);
    });

    test('should merge ranges when words touch', () {
      // Act
      final result = matchWords('بيتزا', ['زا', 'بيت']);

      // Assert
      expect(result?.ranges, [(start: 0, end: 5)]);
    });

    test('should mark every place a word appears when it repeats', () {
      // Act
      final result = matchWords('جبن وجبن', ['جبن']);

      // Assert
      expect(result?.ranges, [(start: 0, end: 3), (start: 5, end: 8)]);
    });

    test(
      'should flag starts word when a query word starts a later name word',
      () {
        // Act
        final result = matchWords('بيتزا فراخ', ['فرا']);

        // Assert
        expect(result?.startsWord, isTrue);
      },
    );

    test('should flag starts word when one of several words starts a name '
        'word', () {
      // Act
      final result = matchWords('بيتزا بالفراخ', ['بيتزا', 'فراخ']);

      // Assert
      expect(result?.startsWord, isTrue);
    });

    test('should not flag starts word when every match is inside a word', () {
      // Act
      final result = matchWords('بيتزا بالفراخ', ['فراخ']);

      // Assert
      expect(result?.startsWord, isFalse);
    });
  });
}
