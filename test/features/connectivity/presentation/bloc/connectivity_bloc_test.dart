import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/connectivity/data/data_sources/connectivity_data_source.dart';
import 'package:hika_app/features/connectivity/presentation/bloc/connectivity_bloc.dart';
import 'package:mocktail/mocktail.dart';

class _MockConnectivityDataSource extends Mock
    implements ConnectivityDataSource {}

void main() {
  late _MockConnectivityDataSource mockDataSource;
  late StreamController<bool> streamController;

  setUp(() {
    mockDataSource = _MockConnectivityDataSource();
    streamController = StreamController<bool>();
    when(() => mockDataSource.onlineStream)
        .thenAnswer((_) => streamController.stream);
  });

  tearDown(() {
    streamController.close();
  });

  group('ConnectivityBloc', () {
    test('should have ConnectivityInitial as initial state', () {
      final bloc = ConnectivityBloc(mockDataSource);
      expect(bloc.state, const ConnectivityInitial());
      bloc.close();
    });

    blocTest<ConnectivityBloc, ConnectivityState>(
      'should emit Online when stream says connected',
      build: () => ConnectivityBloc(mockDataSource),
      act: (bloc) {
        bloc.add(const StartListening());
        streamController.add(true);
      },
      expect: () => [const ConnectivityOnline()],
    );

    blocTest<ConnectivityBloc, ConnectivityState>(
      'should emit Offline when stream says disconnected',
      build: () => ConnectivityBloc(mockDataSource),
      act: (bloc) {
        bloc.add(const StartListening());
        streamController.add(false);
      },
      expect: () => [const ConnectivityOffline()],
    );

    blocTest<ConnectivityBloc, ConnectivityState>(
      'should follow stream changes in order',
      build: () => ConnectivityBloc(mockDataSource),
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
  });
}
