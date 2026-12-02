import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/connectivity/domain/usecases/observe_connectivity.dart';
import 'package:hika_app/features/connectivity/presentation/bloc/connectivity_bloc.dart';
import 'package:mocktail/mocktail.dart';

class _MockObserveConnectivity extends Mock implements ObserveConnectivity {}

void main() {
  late _MockObserveConnectivity mockObserveConnectivity;
  late StreamController<bool> streamController;

  setUp(() {
    mockObserveConnectivity = _MockObserveConnectivity();
    streamController = StreamController<bool>();
    when(() => mockObserveConnectivity())
        .thenAnswer((_) => streamController.stream);
  });

  tearDown(() {
    streamController.close();
  });

  group('ConnectivityBloc', () {
    test('should have ConnectivityInitial as initial state', () {
      final bloc = ConnectivityBloc(mockObserveConnectivity);
      expect(bloc.state, const ConnectivityInitial());
      bloc.close();
    });

    blocTest<ConnectivityBloc, ConnectivityState>(
      'should emit Online when stream says connected',
      build: () => ConnectivityBloc(mockObserveConnectivity),
      act: (bloc) {
        bloc.add(const StartListening());
        streamController.add(true);
      },
      expect: () => [const ConnectivityOnline()],
    );

    blocTest<ConnectivityBloc, ConnectivityState>(
      'should emit Offline when stream says disconnected',
      build: () => ConnectivityBloc(mockObserveConnectivity),
      act: (bloc) {
        bloc.add(const StartListening());
        streamController.add(false);
      },
      expect: () => [const ConnectivityOffline()],
    );

    blocTest<ConnectivityBloc, ConnectivityState>(
      'should follow stream changes in order',
      build: () => ConnectivityBloc(mockObserveConnectivity),
      act: (bloc) {
        bloc.add(const StartListening());
        streamController
          ..add(true)
          ..add(false)
          ..add(true);
      },
      expect: () => [
        const ConnectivityOnline(),
        const ConnectivityOffline(),
        const ConnectivityOnline(),
      ],
    );

    blocTest<ConnectivityBloc, ConnectivityState>(
      'should emit Offline when stream errors',
      build: () => ConnectivityBloc(mockObserveConnectivity),
      act: (bloc) {
        bloc.add(const StartListening());
        streamController.addError(Exception('platform error'));
      },
      expect: () => [const ConnectivityOffline()],
    );

    blocTest<ConnectivityBloc, ConnectivityState>(
      'should not emit duplicate state when value repeats',
      build: () => ConnectivityBloc(mockObserveConnectivity),
      act: (bloc) {
        bloc.add(const StartListening());
        streamController
          ..add(true)
          ..add(true);
      },
      expect: () => [const ConnectivityOnline()],
    );

    blocTest<ConnectivityBloc, ConnectivityState>(
      'should restart subscription when StartListening sent again',
      setUp: () {
        var callCount = 0;
        when(() => mockObserveConnectivity()).thenAnswer((_) {
          callCount++;
          if (callCount == 1) {
            return Stream.value(true);
          }
          return streamController.stream;
        });
      },
      build: () => ConnectivityBloc(mockObserveConnectivity),
      act: (bloc) async {
        bloc.add(const StartListening());
        await Future<void>.delayed(Duration.zero);
        bloc.add(const StartListening());
        streamController.add(false);
      },
      expect: () => [
        const ConnectivityOnline(),
        const ConnectivityOffline(),
      ],
    );
  });
}
