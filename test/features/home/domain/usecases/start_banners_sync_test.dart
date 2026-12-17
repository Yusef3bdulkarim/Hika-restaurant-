import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/home/domain/repositories/banners_repository.dart';
import 'package:hika_app/features/home/domain/usecases/start_banners_sync.dart';
import 'package:mocktail/mocktail.dart';

class _MockBannersRepository extends Mock implements BannersRepository {}

void main() {
  late _MockBannersRepository mockRepository;
  late StartBannersSync useCase;

  setUp(() {
    mockRepository = _MockBannersRepository();
    useCase = StartBannersSync(mockRepository);
  });

  group('StartBannersSync', () {
    test('should call startSync on the repository when called', () {
      // Arrange
      when(() => mockRepository.startSync()).thenReturn(null);

      // Act
      useCase();

      // Assert
      verify(() => mockRepository.startSync()).called(1);
      verifyNoMoreInteractions(mockRepository);
    });
  });
}
