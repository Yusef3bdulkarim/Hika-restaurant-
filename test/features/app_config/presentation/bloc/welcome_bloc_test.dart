import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/core/usecase/usecase.dart';
import 'package:hika_app/features/app_config/domain/usecases/mark_first_launch_done.dart';
import 'package:hika_app/features/app_config/presentation/bloc/welcome_bloc.dart';
import 'package:mocktail/mocktail.dart';

class _MockMarkFirstLaunchDone extends Mock implements MarkFirstLaunchDone {}

void main() {
  late _MockMarkFirstLaunchDone mockMarkFirstLaunchDone;

  setUp(() {
    mockMarkFirstLaunchDone = _MockMarkFirstLaunchDone();
  });

  setUpAll(() {
    registerFallbackValue(const NoParams());
  });

  group('WelcomeBloc', () {
    test('should have WelcomeInitial as initial state', () {
      final bloc = WelcomeBloc(mockMarkFirstLaunchDone);
      expect(bloc.state, const WelcomeInitial());
      bloc.close();
    });

    blocTest<WelcomeBloc, WelcomeState>(
      'should mark first launch done and navigate home when start is pressed',
      build: () {
        when(() => mockMarkFirstLaunchDone(any()))
            .thenAnswer((_) async => const ApiSuccess<void>(null));
        return WelcomeBloc(mockMarkFirstLaunchDone);
      },
      act: (bloc) => bloc.add(const StartApp()),
      expect: () => [const WelcomeNavigateHome()],
      verify: (_) {
        verify(() => mockMarkFirstLaunchDone(const NoParams())).called(1);
      },
    );

    blocTest<WelcomeBloc, WelcomeState>(
      'should navigate home when marking first launch fails',
      build: () {
        when(() => mockMarkFirstLaunchDone(any()))
            .thenAnswer((_) async => const ApiFailure<void>(CacheFailure()));
        return WelcomeBloc(mockMarkFirstLaunchDone);
      },
      act: (bloc) => bloc.add(const StartApp()),
      expect: () => [const WelcomeNavigateHome()],
      verify: (_) {
        verify(() => mockMarkFirstLaunchDone(const NoParams())).called(1);
      },
    );
  });
}
