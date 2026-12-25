import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/notifications/domain/entities/notification_permission.dart';
import 'package:hika_app/features/notifications/domain/entities/push_prompt.dart';
import 'package:hika_app/features/notifications/domain/repositories/notification_permission_repository.dart';
import 'package:hika_app/features/notifications/domain/repositories/push_prompt_repository.dart';
import 'package:hika_app/features/notifications/domain/usecases/open_push_prompt.dart';
import 'package:mocktail/mocktail.dart';

class _MockPushPromptRepository extends Mock implements PushPromptRepository {}

class _MockNotificationPermissionRepository extends Mock
    implements NotificationPermissionRepository {}

const _once = PushPrompt(times: 1, lastOrderId: 'order-1');
const _twice = PushPrompt(times: 2, lastOrderId: 'order-1');

void main() {
  late _MockPushPromptRepository mockPrompt;
  late _MockNotificationPermissionRepository mockPermission;
  late OpenPushPrompt useCase;

  setUpAll(() => registerFallbackValue(_once));

  setUp(() {
    mockPrompt = _MockPushPromptRepository();
    mockPermission = _MockNotificationPermissionRepository();
    useCase = OpenPushPrompt(mockPrompt, mockPermission);
    when(() => mockPrompt.save(any()))
        .thenAnswer((_) async => const ApiSuccess(null));
  });

  void arrange({
    required PushPrompt? prompt,
    NotificationPermission permission = NotificationPermission.notAsked,
  }) {
    when(() => mockPrompt.load()).thenAnswer((_) async => ApiSuccess(prompt));
    when(() => mockPermission.status())
        .thenAnswer((_) async => ApiSuccess(permission));
  }

  group('OpenPushPrompt', () {
    const allowed = <(String, PushPrompt?, NotificationPermission)>[
      ('never opened', null, NotificationPermission.notAsked),
      ('opened once', _once, NotificationPermission.notAsked),
      ('opened once', _once, NotificationPermission.refused),
      ('opened once', _once, NotificationPermission.blocked),
    ];
    for (final (name, prompt, permission) in allowed) {
      test('should return true when $name and ${permission.name}', () async {
        // Arrange
        arrange(prompt: prompt, permission: permission);

        // Act
        final result = await useCase('order-2');

        // Assert
        expect(result, const ApiSuccess<bool>(true));
      });
    }

    const denied = <(String, PushPrompt?, NotificationPermission)>[
      ('never opened', null, NotificationPermission.granted),
      ('never opened', null, NotificationPermission.refused),
      ('never opened', null, NotificationPermission.blocked),
      ('opened once', _once, NotificationPermission.granted),
    ];
    for (final (name, prompt, permission) in denied) {
      test('should return false and save nothing when $name and '
          '${permission.name}', () async {
        // Arrange
        arrange(prompt: prompt, permission: permission);

        // Act
        final result = await useCase('order-2');

        // Assert
        expect(result, const ApiSuccess<bool>(false));
        verifyNever(() => mockPrompt.save(any()));
      });
    }

    const countSaysNo = <(String, PushPrompt, String)>[
      ('opened twice', _twice, 'order-2'),
      ('opened once for the same order', _once, 'order-1'),
    ];
    for (final (name, prompt, orderId) in countSaysNo) {
      test('should return false and save nothing when $name', () async {
        // Arrange
        arrange(prompt: prompt);

        // Act
        final result = await useCase(orderId);

        // Assert
        expect(result, const ApiSuccess<bool>(false));
        verifyNever(() => mockPrompt.save(any()));
      });

      test('should not ask the phone for its status when $name', () async {
        // Arrange
        arrange(prompt: prompt);

        // Act
        await useCase(orderId);

        // Assert
        verifyNever(() => mockPermission.status());
      });
    }

    test('should save one time for the order when never opened', () async {
      // Arrange
      arrange(prompt: null);

      // Act
      await useCase('order-1');

      // Assert
      verify(() => mockPrompt.save(_once)).called(1);
    });

    test('should save two times for the new order when opened once', () async {
      // Arrange
      arrange(prompt: _once);

      // Act
      await useCase('order-2');

      // Assert
      verify(
        () =>
            mockPrompt.save(const PushPrompt(times: 2, lastOrderId: 'order-2')),
      ).called(1);
    });

    test('should wait for the save when the sheet can open', () async {
      // Arrange
      arrange(prompt: null);
      final save = Completer<ApiResult<void>>();
      when(() => mockPrompt.save(any())).thenAnswer((_) => save.future);
      ApiResult<bool>? result;

      // Act
      final call = useCase('order-1').then((value) => result = value);
      await pumpEventQueue();
      final beforeSave = result;
      save.complete(const ApiSuccess(null));
      await call;

      // Assert
      verify(() => mockPrompt.save(_once)).called(1);
      expect(beforeSave, isNull);
      expect(result, const ApiSuccess<bool>(true));
    });

    test('should pass the failure through when the load fails', () async {
      // Arrange
      when(() => mockPrompt.load())
          .thenAnswer((_) async => const ApiFailure(CacheFailure()));

      // Act
      final result = await useCase('order-1');

      // Assert
      expect(result, const ApiFailure<bool>(CacheFailure()));
      verifyNever(() => mockPermission.status());
      verifyNever(() => mockPrompt.save(any()));
    });

    test('should pass the failure through when the status fails', () async {
      // Arrange
      arrange(prompt: null);
      when(() => mockPermission.status())
          .thenAnswer((_) async => const ApiFailure(ServerFailure()));

      // Act
      final result = await useCase('order-1');

      // Assert
      expect(result, const ApiFailure<bool>(ServerFailure()));
      verifyNever(() => mockPrompt.save(any()));
    });

    test('should pass the failure through when the save fails', () async {
      // Arrange
      arrange(prompt: null);
      when(() => mockPrompt.save(any()))
          .thenAnswer((_) async => const ApiFailure(CacheFailure()));

      // Act
      final result = await useCase('order-1');

      // Assert
      expect(result, const ApiFailure<bool>(CacheFailure()));
    });
  });
}
