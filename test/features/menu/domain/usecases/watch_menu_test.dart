import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/menu/domain/entities/menu.dart';
import 'package:hika_app/features/menu/domain/repositories/menu_repository.dart';
import 'package:hika_app/features/menu/domain/usecases/watch_menu.dart';
import 'package:mocktail/mocktail.dart';

class _MockMenuRepository extends Mock implements MenuRepository {}

void main() {
  late _MockMenuRepository mockRepository;
  late WatchMenu useCase;

  setUp(() {
    mockRepository = _MockMenuRepository();
    useCase = WatchMenu(mockRepository);
  });

  group('WatchMenu', () {
    test('should forward the repository stream when called', () async {
      // Arrange
      const menu = Menu(categories: [], meals: []);
      const results = <ApiResult<Menu>>[
        ApiSuccess(menu),
        ApiFailure(NetworkFailure()),
      ];
      when(() => mockRepository.watchMenu())
          .thenAnswer((_) => Stream.fromIterable(results));

      // Act
      final values = await useCase().toList();

      // Assert
      expect(values, results);
      verify(() => mockRepository.watchMenu()).called(1);
    });
  });
}
