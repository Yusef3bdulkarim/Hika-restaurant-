import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/home/domain/entities/home_banner.dart';
import 'package:hika_app/features/home/domain/repositories/banners_repository.dart';
import 'package:hika_app/features/home/domain/usecases/watch_banners.dart';
import 'package:mocktail/mocktail.dart';

class _MockBannersRepository extends Mock implements BannersRepository {}

void main() {
  late _MockBannersRepository mockRepository;
  late WatchBanners useCase;

  setUp(() {
    mockRepository = _MockBannersRepository();
    useCase = WatchBanners(mockRepository);
  });

  group('WatchBanners', () {
    test('should forward the repository stream when called', () async {
      // Arrange
      const results = <ApiResult<List<HomeBanner>>>[
        ApiSuccess([
          HomeBanner(
            id: 'offers',
            title: 'عروض الأسبوع',
            target: OffersBannerTarget(),
          ),
        ]),
        ApiFailure(NetworkFailure()),
      ];
      when(() => mockRepository.watchBanners())
          .thenAnswer((_) => Stream.fromIterable(results));

      // Act
      final values = await useCase().toList();

      // Assert
      expect(values, results);
      verify(() => mockRepository.watchBanners()).called(1);
    });
  });
}
