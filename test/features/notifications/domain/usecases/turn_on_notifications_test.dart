import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/core/usecase/usecase.dart';
import 'package:hika_app/features/notifications/domain/entities/notification_permission.dart';
import 'package:hika_app/features/notifications/domain/repositories/notification_permission_repository.dart';
import 'package:hika_app/features/notifications/domain/usecases/turn_on_notifications.dart';
import 'package:mocktail/mocktail.dart';

class _MockNotificationPermissionRepository extends Mock
    implements NotificationPermissionRepository {}

void main() {
  late _MockNotificationPermissionRepository mockRepository;
  late TurnOnNotifications useCase;

  setUp(() {
    mockRepository = _MockNotificationPermissionRepository();
    useCase = TurnOnNotifications(mockRepository);
    when(
      () => mockRepository.request(),
    ).thenAnswer((_) async => const ApiSuccess(NotificationPermission.granted));
    when(() => mockRepository.openSettings())
        .thenAnswer((_) async => const ApiSuccess(null));
  });

  void arrangeStatus(NotificationPermission permission) =>
      when(() => mockRepository.status())
          .thenAnswer((_) async => ApiSuccess(permission));

  group('TurnOnNotifications', () {
    test('should open neither when the permission is granted', () async {
      // Arrange
      arrangeStatus(NotificationPermission.granted);

      // Act
      final result = await useCase(const NoParams());

      // Assert
      expect(result, const ApiSuccess<void>(null));
      verifyNever(() => mockRepository.request());
      verifyNever(() => mockRepository.openSettings());
    });

    for (final permission in [
      NotificationPermission.notAsked,
      NotificationPermission.refused,
    ]) {
      for (final answer in NotificationPermission.values) {
        test(
          'should show only the system dialog when ${permission.name} and the '
          'answer is ${answer.name}',
          () async {
            // Arrange
            arrangeStatus(permission);
            when(() => mockRepository.request())
                .thenAnswer((_) async => ApiSuccess(answer));

            // Act
            final result = await useCase(const NoParams());

            // Assert
            expect(result, const ApiSuccess<void>(null));
            verify(() => mockRepository.request()).called(1);
            verifyNever(() => mockRepository.openSettings());
          },
        );
      }
    }

    test('should open only the settings when blocked', () async {
      // Arrange
      arrangeStatus(NotificationPermission.blocked);

      // Act
      final result = await useCase(const NoParams());

      // Assert
      expect(result, const ApiSuccess<void>(null));
      verify(() => mockRepository.openSettings()).called(1);
      verifyNever(() => mockRepository.request());
    });

    test('should pass the failure through when the status fails', () async {
      // Arrange
      when(() => mockRepository.status())
          .thenAnswer((_) async => const ApiFailure(ServerFailure()));

      // Act
      final result = await useCase(const NoParams());

      // Assert
      expect(result, const ApiFailure<void>(ServerFailure()));
      verifyNever(() => mockRepository.request());
      verifyNever(() => mockRepository.openSettings());
    });

    test('should pass the failure through when the dialog fails', () async {
      // Arrange
      arrangeStatus(NotificationPermission.notAsked);
      when(() => mockRepository.request())
          .thenAnswer((_) async => const ApiFailure(ServerFailure()));

      // Act
      final result = await useCase(const NoParams());

      // Assert
      expect(result, const ApiFailure<void>(ServerFailure()));
      verifyNever(() => mockRepository.openSettings());
    });

    test('should pass the failure through when the settings fail', () async {
      // Arrange
      arrangeStatus(NotificationPermission.blocked);
      when(() => mockRepository.openSettings())
          .thenAnswer((_) async => const ApiFailure(LaunchFailure()));

      // Act
      final result = await useCase(const NoParams());

      // Assert
      expect(result, const ApiFailure<void>(LaunchFailure()));
    });
  });
}
