import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/connectivity/data/data_sources/connectivity_data_source.dart';
import 'package:mocktail/mocktail.dart';

class _MockConnectivity extends Mock implements Connectivity {}

void main() {
  late _MockConnectivity mockConnectivity;
  late ConnectivityDataSource dataSource;

  setUp(() {
    mockConnectivity = _MockConnectivity();
    dataSource = ConnectivityDataSource(mockConnectivity);
  });

  group('ConnectivityDataSource', () {
    test('should emit true when connectivity has wifi', () {
      final controller = StreamController<List<ConnectivityResult>>();
      when(() => mockConnectivity.onConnectivityChanged)
          .thenAnswer((_) => controller.stream);

      expect(dataSource.onlineStream, emits(true));

      controller.add([ConnectivityResult.wifi]);
      controller.close();
    });

    test('should emit false when connectivity has none', () {
      final controller = StreamController<List<ConnectivityResult>>();
      when(() => mockConnectivity.onConnectivityChanged)
          .thenAnswer((_) => controller.stream);

      expect(dataSource.onlineStream, emits(false));

      controller.add([ConnectivityResult.none]);
      controller.close();
    });

    test('should emit true when connectivity has mobile', () {
      final controller = StreamController<List<ConnectivityResult>>();
      when(() => mockConnectivity.onConnectivityChanged)
          .thenAnswer((_) => controller.stream);

      expect(dataSource.onlineStream, emits(true));

      controller.add([ConnectivityResult.mobile]);
      controller.close();
    });

    test('should emit true when results contain none and wifi', () {
      final controller = StreamController<List<ConnectivityResult>>();
      when(() => mockConnectivity.onConnectivityChanged)
          .thenAnswer((_) => controller.stream);

      expect(dataSource.onlineStream, emits(true));

      controller.add([ConnectivityResult.none, ConnectivityResult.wifi]);
      controller.close();
    });

    test('should emit true when connectivity has ethernet', () {
      final controller = StreamController<List<ConnectivityResult>>();
      when(() => mockConnectivity.onConnectivityChanged)
          .thenAnswer((_) => controller.stream);

      expect(dataSource.onlineStream, emits(true));

      controller.add([ConnectivityResult.ethernet]);
      controller.close();
    });

    test('should follow connectivity changes in order', () {
      final controller = StreamController<List<ConnectivityResult>>();
      when(() => mockConnectivity.onConnectivityChanged)
          .thenAnswer((_) => controller.stream);

      expect(
        dataSource.onlineStream,
        emitsInOrder([true, false, true]),
      );

      controller
        ..add([ConnectivityResult.wifi])
        ..add([ConnectivityResult.none])
        ..add([ConnectivityResult.mobile]);
      controller.close();
    });
  });
}
