import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/exceptions.dart';
import 'package:hika_app/features/app_config/data/data_sources/first_launch_local_data_source.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockPrefs extends Mock implements SharedPreferencesAsync {}

void main() {
  late _MockPrefs prefs;
  late FirstLaunchLocalDataSource dataSource;

  setUp(() {
    prefs = _MockPrefs();
    dataSource = FirstLaunchLocalDataSource(prefs);
  });

  group('isFirstLaunch', () {
    test('should return true when no value stored', () async {
      when(() => prefs.getBool('is_first_launch'))
          .thenAnswer((_) async => null);

      final result = await dataSource.isFirstLaunch();

      expect(result, isTrue);
    });

    test('should return false after markFirstLaunchDone', () async {
      when(() => prefs.setBool('is_first_launch', false))
          .thenAnswer((_) async {});
      when(() => prefs.getBool('is_first_launch'))
          .thenAnswer((_) async => false);

      await dataSource.markFirstLaunchDone();
      final result = await dataSource.isFirstLaunch();

      expect(result, isFalse);
    });

    test('should throw CacheException when storage read throws', () async {
      when(() => prefs.getBool('is_first_launch'))
          .thenThrow(Exception('io error'));

      expect(dataSource.isFirstLaunch(), throwsA(isA<CacheException>()));
    });
  });

  group('markFirstLaunchDone', () {
    test('should throw CacheException when storage write throws', () async {
      when(() => prefs.setBool('is_first_launch', false))
          .thenThrow(Exception('io error'));

      expect(
        dataSource.markFirstLaunchDone(),
        throwsA(isA<CacheException>()),
      );
    });
  });
}
