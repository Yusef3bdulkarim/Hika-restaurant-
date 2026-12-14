import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/menu/domain/repositories/recent_searches_repository.dart';
import 'package:hika_app/features/menu/domain/usecases/save_recent_search.dart';
import 'package:mocktail/mocktail.dart';

class _MockRecentSearchesRepository extends Mock
    implements RecentSearchesRepository {}

void main() {
  late _MockRecentSearchesRepository mockRepository;
  late SaveRecentSearch useCase;

  setUpAll(() => registerFallbackValue(<String>[]));

  setUp(() {
    mockRepository = _MockRecentSearchesRepository();
    useCase = SaveRecentSearch(mockRepository);
  });

  group('SaveRecentSearch', () {
    test(
      'should save and return the new list when the save succeeds',
      () async {
        // Arrange
        when(() => mockRepository.save(any()))
            .thenAnswer((_) async => const ApiSuccess<void>(null));

        // Act
        final update = await useCase((
          recent: const ['فطير'],
          query: ' بيتزا ',
        ));

        // Assert
        final saved = verify(() => mockRepository.save(captureAny()))
            .captured
            .single;
        expect(saved, ['بيتزا', 'فطير']);
        expect(update.recent, ['بيتزا', 'فطير']);
        expect(update.saved, const ApiSuccess<void>(null));
      },
    );

    test('should keep the new list when the save fails', () async {
      // Arrange
      when(() => mockRepository.save(any()))
          .thenAnswer((_) async => const ApiFailure(CacheFailure()));

      // Act
      final update = await useCase((recent: const ['فطير'], query: 'بيتزا'));

      // Assert
      expect(update.recent, ['بيتزا', 'فطير']);
      expect(update.saved, const ApiFailure<void>(CacheFailure()));
    });

    test(
      'should still save the same list when the query is too short',
      () async {
        // Arrange
        const recent = ['فطير'];
        when(() => mockRepository.save(any()))
            .thenAnswer((_) async => const ApiSuccess<void>(null));

        // Act
        final update = await useCase((recent: recent, query: 'ب'));

        // Assert
        verify(() => mockRepository.save(recent)).called(1);
        expect(update.recent, same(recent));
      },
    );
  });
}
