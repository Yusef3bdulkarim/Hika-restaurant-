import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/core/usecase/usecase.dart';
import 'package:hika_app/features/notifications/domain/usecases/open_push_prompt.dart';
import 'package:hika_app/features/notifications/domain/usecases/turn_on_notifications.dart';
import 'package:hika_app/features/notifications/presentation/bloc/push_prompt_bloc.dart';
import 'package:mocktail/mocktail.dart';

class _MockOpenPushPrompt extends Mock implements OpenPushPrompt {}

class _MockTurnOnNotifications extends Mock implements TurnOnNotifications {}

const _orderId = 'o1';
const _due = PushPromptDue(_orderId);
const _accepted = PushPromptAccepted();

const _open = ApiSuccess(true);
const _stayClosed = ApiSuccess(false);
const _answered = ApiSuccess<void>(null);

void main() {
  late _MockOpenPushPrompt openPushPrompt;
  late _MockTurnOnNotifications turnOnNotifications;

  setUpAll(() => registerFallbackValue(const NoParams()));

  setUp(() {
    openPushPrompt = _MockOpenPushPrompt();
    turnOnNotifications = _MockTurnOnNotifications();
    when(() => openPushPrompt(any())).thenAnswer((_) async => _open);
    when(() => turnOnNotifications(any())).thenAnswer((_) async => _answered);
  });

  PushPromptBloc build() => PushPromptBloc(openPushPrompt, turnOnNotifications);

  void openAnswers(ApiResult<bool> result) =>
      when(() => openPushPrompt(any())).thenAnswer((_) async => result);

  void turnOnAnswers(ApiResult<void> result) =>
      when(() => turnOnNotifications(any())).thenAnswer((_) async => result);

  group('PushPromptBloc', () {
    test('should start idle when created', () {
      // Arrange
      final bloc = build();
      addTearDown(bloc.close);

      // Assert
      expect(bloc.state, const PushPromptIdle());
    });
  });

  group('PushPromptDue', () {
    blocTest<PushPromptBloc, PushPromptState>(
      'should emit ready when the sheet may open',
      build: build,
      act: (bloc) => bloc.add(_due),
      expect: () => const [PushPromptReady()],
      verify: (_) => verify(() => openPushPrompt(_orderId)).called(1),
    );

    blocTest<PushPromptBloc, PushPromptState>(
      'should stay idle when the sheet may not open',
      setUp: () => openAnswers(_stayClosed),
      build: build,
      act: (bloc) => bloc.add(_due),
      expect: () => const <PushPromptState>[],
      verify: (_) => verify(() => openPushPrompt(_orderId)).called(1),
    );

    for (final failure in const <Failure>[CacheFailure(), ServerFailure()]) {
      blocTest<PushPromptBloc, PushPromptState>(
        'should stay idle when the question fails with ${failure.runtimeType}',
        setUp: () => openAnswers(ApiFailure(failure)),
        build: build,
        act: (bloc) => bloc.add(_due),
        expect: () => const <PushPromptState>[],
        errors: () => isEmpty,
        verify: (_) => verify(() => openPushPrompt(_orderId)).called(1),
      );
    }

    blocTest<PushPromptBloc, PushPromptState>(
      'should ask once when due again while the first question runs',
      build: build,
      act: (bloc) async {
        final answer = Completer<ApiResult<bool>>();
        when(() => openPushPrompt(any())).thenAnswer((_) => answer.future);
        bloc
          ..add(_due)
          ..add(_due);
        await pumpEventQueue();
        answer.complete(_open);
      },
      expect: () => const [PushPromptReady()],
      verify: (_) => verify(() => openPushPrompt(any())).called(1),
    );

    // Each state after idle.
    for (final state in const <PushPromptState>[
      PushPromptReady(),
      PushPromptAsking(),
      PushPromptDone(),
      PushPromptFailed(),
    ]) {
      blocTest<PushPromptBloc, PushPromptState>(
        'should do nothing when due again after ${state.runtimeType}',
        build: build,
        seed: () => state,
        act: (bloc) => bloc.add(_due),
        expect: () => const <PushPromptState>[],
        verify: (_) => verifyNever(() => openPushPrompt(any())),
      );
    }

    blocTest<PushPromptBloc, PushPromptState>(
      'should ask again when due after a question that opened nothing',
      setUp: () => openAnswers(_stayClosed),
      build: build,
      act: (bloc) async {
        bloc.add(_due);
        await pumpEventQueue();
        openAnswers(_open);
        bloc.add(_due);
      },
      expect: () => const [PushPromptReady()],
    );

    test('should end with no error when closed while the question '
        'runs', () async {
      // Arrange
      final answer = Completer<ApiResult<bool>>();
      when(() => openPushPrompt(any())).thenAnswer((_) => answer.future);
      final bloc = build()..add(_due);
      await pumpEventQueue();

      // Act
      await bloc.close();
      answer.complete(_open);
      await pumpEventQueue();

      // Assert
      expect(bloc.state, const PushPromptIdle());
    });
  });

  group('PushPromptAccepted', () {
    blocTest<PushPromptBloc, PushPromptState>(
      'should emit asking then done when the customer answered',
      build: build,
      seed: () => const PushPromptReady(),
      act: (bloc) => bloc.add(_accepted),
      expect: () => const [PushPromptAsking(), PushPromptDone()],
    );

    for (final failure in const <Failure>[ServerFailure(), LaunchFailure()]) {
      blocTest<PushPromptBloc, PushPromptState>(
        'should emit asking then failed when turning on fails with '
        '${failure.runtimeType}',
        setUp: () => turnOnAnswers(ApiFailure(failure)),
        build: build,
        seed: () => const PushPromptReady(),
        act: (bloc) => bloc.add(_accepted),
        expect: () => const [PushPromptAsking(), PushPromptFailed()],
      );
    }

    blocTest<PushPromptBloc, PushPromptState>(
      'should open one system dialog when tapped twice',
      build: build,
      seed: () => const PushPromptReady(),
      act: (bloc) async {
        final answer = Completer<ApiResult<void>>();
        when(() => turnOnNotifications(any())).thenAnswer((_) => answer.future);
        bloc
          ..add(_accepted)
          ..add(_accepted);
        await pumpEventQueue();
        answer.complete(_answered);
      },
      expect: () => const [PushPromptAsking(), PushPromptDone()],
      verify: (_) => verify(() => turnOnNotifications(any())).called(1),
    );

    // Each state with no open question.
    for (final state in const <PushPromptState>[
      PushPromptIdle(),
      PushPromptDone(),
      PushPromptFailed(),
    ]) {
      blocTest<PushPromptBloc, PushPromptState>(
        'should do nothing when accepted in ${state.runtimeType}',
        build: build,
        seed: () => state,
        act: (bloc) => bloc.add(_accepted),
        expect: () => const <PushPromptState>[],
        verify: (_) => verifyNever(() => turnOnNotifications(any())),
      );
    }

    test('should end with no error when closed while the dialog '
        'is open', () async {
      // Arrange
      final answer = Completer<ApiResult<void>>();
      when(() => turnOnNotifications(any())).thenAnswer((_) => answer.future);
      final bloc = build()..add(_due);
      await pumpEventQueue();
      bloc.add(_accepted);
      await pumpEventQueue();

      // Act
      await bloc.close();
      answer.complete(_answered);
      await pumpEventQueue();

      // Assert
      expect(bloc.state, const PushPromptAsking());
    });
  });
}
