import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/menu/domain/repositories/recent_searches_repository.dart';
import 'package:hika_app/features/menu/domain/usecases/remove_recent_search.dart';
import 'package:mocktail/mocktail.dart';

class _MockRecentSearchesRepository extends Mock
    implements RecentSearchesRepository {}

void main() {
  late _MockRecentSearchesRepository mockRepository;
  late RemoveRecentSearch useCase;

  setUpAll(() => registerFallbackValue(<String>[]));

  setUp(() {
    mockRepository = _MockRecentSearchesRepository();
    useCase = RemoveRecentSearch(mockRepository);
  });

  group('RemoveRecentSearch', () {
    test(
      'should save and return the list without the entry when it succeeds',
      () async {
        // Arrange
        when(() => mockRepository.save(any()))
            .thenAnswer((_) async => const ApiSuccess<void>(null));

        // Act
        final update = await useCase((
          recent: const ['بيتزا', 'فطير', 'حلو'],
          entry: 'فطير',
        ));

        // Assert
        final saved = verify(() => mockRepository.save(captureAny()))
            .captured
            .single;
        expect(saved, ['بيتزا', 'حلو']);
        expect(update.recent, ['بيتزا', 'حلو']);
        expect(update.saved, const ApiSuccess<void>(null));
      },
    );

    test(
      'should keep an entry when it only matches the normalized form',
      () async {
        // Arrange
        when(() => mockRepository.save(any()))
            .thenAnswer((_) async => const ApiSuccess<void>(null));

        // Act
        final update = await useCase((
          recent: const ['آيس كريم', 'بيتزا فراخ'],
          entry: 'ايس كريم',
        ));

        // Assert
        expect(update.recent, ['آيس كريم', 'بيتزا فراخ']);
      },
    );

    test('should keep the new list when the save fails', () async {
      // Arrange
      when(() => mockRepository.save(any()))
          .thenAnswer((_) async => const ApiFailure(CacheFailure()));

      // Act
      final update = await useCase((
        recent: const ['بيتزا', 'فطير'],
        entry: 'بيتزا',
      ));

      // Assert
      expect(update.recent, ['فطير']);
      expect(update.saved, const ApiFailure<void>(CacheFailure()));
    });
  });
}
