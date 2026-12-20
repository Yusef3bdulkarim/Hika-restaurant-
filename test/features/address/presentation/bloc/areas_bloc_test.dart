import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/presentation/view_status.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/address/domain/entities/delivery_area.dart';
import 'package:hika_app/features/address/domain/entities/geo_location.dart';
import 'package:hika_app/features/address/domain/usecases/start_areas_sync.dart';
import 'package:hika_app/features/address/domain/usecases/watch_delivery_areas.dart';
import 'package:hika_app/features/address/domain/utils/area_sections.dart';
import 'package:hika_app/features/address/presentation/bloc/areas_bloc.dart';
import 'package:mocktail/mocktail.dart';

class _MockWatchDeliveryAreas extends Mock implements WatchDeliveryAreas {}

class _MockStartAreasSync extends Mock implements StartAreasSync {}

DeliveryArea _area(
  String name, {
  AreaGroup group = AreaGroup.city,
  bool isOpen = true,
}) => DeliveryArea(
  id: name,
  name: name,
  group: group,
  fee: const FixedFee(amount: 25, minutes: 45),
  isOpen: isOpen,
  center: const GeoLocation(lat: 30, lng: 31),
  limitKm: 1,
);

void main() {
  late _MockWatchDeliveryAreas mockWatch;
  late _MockStartAreasSync mockStartSync;
  late StreamController<ApiResult<List<DeliveryArea>>> controller;
  late AreasBloc bloc;
  late List<AreasState> states;

  final station = _area('المحطة');
  final market = _area('السوق');
  final village = _area('القرية', group: AreaGroup.village);
  final areas = [station, market, village];
  final citySection = AreaSection(
    group: AreaGroup.city,
    areas: [market, station],
  );
  final villageSection = AreaSection(
    group: AreaGroup.village,
    areas: [village],
  );
  final marketSection = AreaSection(group: AreaGroup.city, areas: [market]);
  final shown = AreasState(
    status: ViewStatus.success,
    sections: [citySection, villageSection],
  );
  const loading = AreasState(status: ViewStatus.loading);
  const error = AreasState(status: ViewStatus.error);
  const offline = AreasState(status: ViewStatus.offlineEmpty);

  setUp(() {
    mockWatch = _MockWatchDeliveryAreas();
    mockStartSync = _MockStartAreasSync();
    controller = StreamController.broadcast();
    when(() => mockWatch()).thenAnswer((_) => controller.stream);
    when(() => mockStartSync()).thenReturn(null);
    bloc = AreasBloc(mockWatch, mockStartSync);
    states = [];
    bloc.stream.listen(states.add);
  });

  tearDown(() async {
    await bloc.close();
    await controller.close();
  });

  Future<void> send(AreasEvent event) {
    bloc.add(event);
    return pumpEventQueue();
  }

  Future<void> receive(ApiResult<List<DeliveryArea>> result) {
    controller.add(result);
    return pumpEventQueue();
  }

  /// Started, with [result] as the first answer. The states so far are dropped.
  Future<void> start(ApiResult<List<DeliveryArea>> result) async {
    await send(const AreasStarted());
    await receive(result);
    states.clear();
  }

  group('AreasBloc', () {
    test('should have no areas and no query when created', () {
      expect(bloc.state, const AreasState());
    });

    group('AreasStarted', () {
      test(
        'should emit loading then the sections when the areas arrive',
        () async {
          await send(const AreasStarted());
          await receive(ApiSuccess(areas));

          expect(states, [loading, shown]);
        },
      );

      test('should emit the new sections when the areas change', () async {
        await start(ApiSuccess(areas));

        await receive(ApiSuccess([market]));

        expect(states, [
          AreasState(status: ViewStatus.success, sections: [marketSection]),
        ]);
      });

      test('should keep the query when the areas change', () async {
        await start(ApiSuccess(areas));
        await send(const AreasQueryChanged('السوق'));
        states.clear();
        final closedMarket = _area('السوق', isOpen: false);

        await receive(ApiSuccess([station, closedMarket]));

        expect(states, [
          AreasState(
            status: ViewStatus.success,
            sections: [
              AreaSection(group: AreaGroup.city, areas: [closedMarket]),
            ],
            query: 'السوق',
          ),
        ]);
      });

      test('should emit error when there are no areas at all', () async {
        await send(const AreasStarted());
        await receive(const ApiSuccess([]));

        expect(states, [loading, error]);
      });

      test('should emit error when every shown area is removed', () async {
        await start(ApiSuccess(areas));

        await receive(const ApiSuccess([]));

        expect(states, [error]);
      });

      test('should emit offlineEmpty when offline with no areas', () async {
        await send(const AreasStarted());
        await receive(const ApiFailure(NetworkFailure()));

        expect(states, [loading, offline]);
      });

      test(
        'should emit error when the areas fail for another reason',
        () async {
          await send(const AreasStarted());
          await receive(const ApiFailure(ServerFailure()));

          expect(states, [loading, error]);
        },
      );

      test('should keep the areas when a failure comes after them', () async {
        await start(ApiSuccess(areas));

        await receive(const ApiFailure(NetworkFailure()));
        await receive(const ApiFailure(ServerFailure()));

        expect(states, isEmpty);
        expect(bloc.state, shown);
      });

      test('should change nothing when started again', () async {
        await start(ApiSuccess(areas));

        await send(const AreasStarted());

        expect(states, isEmpty);
        verify(() => mockWatch()).called(1);
      });
    });

    group('AreasQueryChanged', () {
      test(
        'should emit only the matching areas when there is a query',
        () async {
          await start(ApiSuccess(areas));

          await send(const AreasQueryChanged(' السوق '));

          expect(states, [
            AreasState(
              status: ViewStatus.success,
              sections: [marketSection],
              query: ' السوق ',
            ),
          ]);
        },
      );

      test('should emit all the areas when the query is cleared', () async {
        await start(ApiSuccess(areas));
        await send(const AreasQueryChanged('السوق'));
        states.clear();

        await send(const AreasQueryChanged(''));

        expect(states, [shown]);
      });

      test(
        'should emit success with no sections when nothing matches',
        () async {
          await start(ApiSuccess(areas));

          await send(const AreasQueryChanged('المطار'));

          expect(states, [
            const AreasState(status: ViewStatus.success, query: 'المطار'),
          ]);
        },
      );

      test(
        'should keep the areas and the query when a failure comes after',
        () async {
          await start(ApiSuccess(areas));
          await send(const AreasQueryChanged('المطار'));
          await receive(const ApiFailure(NetworkFailure()));
          states.clear();

          await send(const AreasQueryChanged(''));

          expect(states, [shown]);
        },
      );

      test(
        'should filter the areas when they arrive after the query',
        () async {
          await send(const AreasStarted());
          await send(const AreasQueryChanged('السوق'));
          await receive(ApiSuccess(areas));

          expect(states, [
            loading,
            const AreasState(status: ViewStatus.loading, query: 'السوق'),
            AreasState(
              status: ViewStatus.success,
              sections: [marketSection],
              query: 'السوق',
            ),
          ]);
        },
      );

      test('should keep the error when there are no areas to search', () async {
        await start(const ApiSuccess([]));

        await send(const AreasQueryChanged('السوق'));

        expect(states, [
          const AreasState(status: ViewStatus.error, query: 'السوق'),
        ]);
      });
    });

    group('AreasRetried', () {
      test(
        'should emit loading then the sections when the retry works',
        () async {
          await start(const ApiFailure(ServerFailure()));

          await send(const AreasRetried());
          verify(() => mockStartSync()).called(1);
          expect(states, [loading]);
          await receive(ApiSuccess(areas));

          expect(states, [loading, shown]);
        },
      );

      test(
        'should emit the failure again when the retry fails the same way',
        () async {
          await start(const ApiFailure(NetworkFailure()));

          await send(const AreasRetried());
          await receive(const ApiFailure(NetworkFailure()));

          expect(states, [loading, offline]);
        },
      );

      test(
        'should emit the failure again when the sync answers at once',
        () async {
          await start(const ApiFailure(NetworkFailure()));
          when(() => mockStartSync()).thenAnswer(
            (_) => controller.add(const ApiFailure(NetworkFailure())),
          );

          await send(const AreasRetried());

          expect(states, [loading, offline]);
        },
      );

      // The live listener has nothing new to say, so it stays silent.
      test('should emit error again when there are still no areas', () async {
        await start(const ApiSuccess([]));

        await send(const AreasRetried());

        expect(states, [loading, error]);
      });

      test(
        'should show the areas again when they arrived before the retry',
        () async {
          await start(ApiSuccess(areas));

          await send(const AreasRetried());

          expect(states, [loading, shown]);
        },
      );

      test(
        'should wait for the answer when a failure came after no areas',
        () async {
          await start(const ApiSuccess([]));
          await receive(const ApiFailure(NetworkFailure()));
          states.clear();

          await send(const AreasRetried());

          expect(states, [loading]);
        },
      );

      test('should keep the query when the retry works', () async {
        await start(const ApiFailure(ServerFailure()));
        await send(const AreasQueryChanged('السوق'));

        await send(const AreasRetried());
        await receive(ApiSuccess(areas));

        expect(bloc.state.query, 'السوق');
        expect(bloc.state.sections, [marketSection]);
      });
    });

    group('showSearch', () {
      List<DeliveryArea> named(int count) => [
        for (var i = 1; i <= count; i++) _area('منطقة $i', isOpen: i.isEven),
      ];

      test('should be false when there are fewer than 8 areas', () async {
        await start(ApiSuccess(named(7)));

        expect(bloc.state.showSearch, isFalse);
      });

      test('should be true when there are 8 areas with closed ones', () async {
        await start(ApiSuccess(named(8)));

        expect(bloc.state.showSearch, isTrue);
      });

      test('should stay true when the query leaves fewer areas', () async {
        await start(ApiSuccess(named(8)));

        await send(const AreasQueryChanged('1'));

        expect(bloc.state.sections.single.areas, hasLength(1));
        expect(bloc.state.showSearch, isTrue);
      });

      test('should stay true when the areas change under a query', () async {
        await start(ApiSuccess(named(8)));
        await send(const AreasQueryChanged('1'));

        await receive(ApiSuccess(named(9)));

        expect(bloc.state.showSearch, isTrue);
      });
    });
  });
}
