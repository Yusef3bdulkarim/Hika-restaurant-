import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/menu/domain/utils/recent_searches.dart';

// Marks are escaped so no test literal carries tashkeel.
const _shadda = 'ّ';
const _fatha = 'َ';

const _full = [
  'بيتزا',
  'فطير',
  'حلو',
  'سلطه',
  'مشروبات',
  'كريب',
  'باستا',
  'برجر',
];

void main() {
  group('addRecent', () {
    test('should hold only the query when the list is empty', () {
      // Act
      final result = addRecent(const [], 'بيتزا');

      // Assert
      expect(result, ['بيتزا']);
    });

    test('should put the query first when older entries exist', () {
      // Act
      final result = addRecent(const ['فطير', 'حلو'], 'بيتزا');

      // Assert
      expect(result, ['بيتزا', 'فطير', 'حلو']);
    });

    test('should trim the query and keep its inner spaces when saved', () {
      // Act
      final result = addRecent(const [], '  بيتزا   فراخ ');

      // Assert
      expect(result, ['بيتزا   فراخ']);
    });

    test('should drop the older entry when only the hamza differs', () {
      // Act
      final result = addRecent(const ['فطير', 'ايس كريم'], 'آيس كريم');

      // Assert
      expect(result, ['آيس كريم', 'فطير']);
    });

    test('should drop the older entry when only ة and ه differ', () {
      // Act
      final result = addRecent(const ['بيتزا خضره', 'فطير'], 'بيتزا خضرة');

      // Assert
      expect(result, ['بيتزا خضرة', 'فطير']);
    });

    test('should drop the oldest entry when the list is full', () {
      // Act
      final result = addRecent(_full, 'كشري');

      // Assert
      expect(result, hasLength(8));
      expect(result, ['كشري', ..._full.take(7)]);
    });

    test('should keep the oldest entry when a full list repeats the query', () {
      // Act
      final result = addRecent(_full, 'مشروبات');

      // Assert
      expect(result, [
        'مشروبات',
        'بيتزا',
        'فطير',
        'حلو',
        'سلطه',
        'كريب',
        'باستا',
        'برجر',
      ]);
    });

    test('should add the query when it has exactly two chars', () {
      // Act
      final result = addRecent(const ['فطير'], 'شي');

      // Assert
      expect(result, ['شي', 'فطير']);
    });

    test('should return the same list when the query has one char', () {
      // Arrange
      const recent = ['فطير'];

      // Act
      final result = addRecent(recent, 'ب');

      // Assert
      expect(result, same(recent));
    });

    test('should return the same list when the query is only spaces', () {
      // Arrange
      const recent = ['فطير'];

      // Act
      final result = addRecent(recent, '   ');

      // Assert
      expect(result, same(recent));
    });

    test('should return the same list when one letter carries tashkeel', () {
      // Arrange
      const recent = ['فطير'];

      // Act
      final result = addRecent(recent, 'ب$_shadda$_fatha');

      // Assert
      expect(result, same(recent));
    });

    test('should leave the input list unchanged when the query is added', () {
      // Arrange
      final recent = ['فطير', 'حلو'];

      // Act
      addRecent(recent, 'حلو');

      // Assert
      expect(recent, ['فطير', 'حلو']);
    });
  });
}
