import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/menu/domain/repositories/menu_repository.dart';
import 'package:hika_app/features/menu/domain/usecases/start_menu_sync.dart';
import 'package:mocktail/mocktail.dart';

class _MockMenuRepository extends Mock implements MenuRepository {}

void main() {
  late _MockMenuRepository mockRepository;
  late StartMenuSync useCase;

  setUp(() {
    mockRepository = _MockMenuRepository();
    useCase = StartMenuSync(mockRepository);
  });

  group('StartMenuSync', () {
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
