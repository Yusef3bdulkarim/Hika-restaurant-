import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/menu/domain/repositories/recent_searches_repository.dart';
import 'package:hika_app/features/menu/domain/usecases/clear_recent_searches.dart';
import 'package:mocktail/mocktail.dart';

class _MockRecentSearchesRepository extends Mock
    implements RecentSearchesRepository {}

void main() {
  late _MockRecentSearchesRepository mockRepository;
  late ClearRecentSearches useCase;

  setUpAll(() => registerFallbackValue(<String>[]));

  setUp(() {
    mockRepository = _MockRecentSearchesRepository();
    useCase = ClearRecentSearches(mockRepository);
  });

  group('ClearRecentSearches', () {
    test(
      'should save and return an empty list when the save succeeds',
      () async {
        // Arrange
        when(() => mockRepository.save(any()))
            .thenAnswer((_) async => const ApiSuccess<void>(null));

        // Act
        final update = await useCase();

        // Assert
        final saved = verify(() => mockRepository.save(captureAny()))
            .captured
            .single;
        expect(saved, isEmpty);
        expect(update.recent, isEmpty);
        expect(update.saved, const ApiSuccess<void>(null));
      },
    );

    test('should keep the empty list when the save fails', () async {
      // Arrange
      when(() => mockRepository.save(any()))
          .thenAnswer((_) async => const ApiFailure(CacheFailure()));

      // Act
      final update = await useCase();

      // Assert
      expect(update.recent, isEmpty);
      expect(update.saved, const ApiFailure<void>(CacheFailure()));
    });
  });
}
