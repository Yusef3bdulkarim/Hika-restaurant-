import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/presentation/view_status.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_bottom_sheet.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/hika_search_field.dart';
import 'package:hika_app/features/address/domain/entities/delivery_area.dart';
import 'package:hika_app/features/address/domain/entities/geo_location.dart';
import 'package:hika_app/features/address/domain/utils/area_sections.dart';
import 'package:hika_app/features/address/presentation/bloc/areas_bloc.dart';
import 'package:hika_app/features/address/presentation/widgets/area_row.dart';
import 'package:hika_app/features/address/presentation/widgets/areas_list.dart';
import 'package:hika_app/features/address/presentation/widgets/areas_skeleton.dart';
import 'package:mocktail/mocktail.dart';

class _MockAreasBloc extends MockBloc<AreasEvent, AreasState>
    implements AreasBloc {}

DeliveryArea _area(
  String name, {
  AreaGroup group = AreaGroup.city,
  bool isOpen = true,
}) => DeliveryArea(
  id: 'id $name',
  name: name,
  group: group,
  fee: const FixedFee(amount: 25, minutes: 45),
  isOpen: isOpen,
  center: const GeoLocation(lat: 30, lng: 31),
  limitKm: 1,
);

const _openText = 'فتح';

void main() {
  final l10n = lookupAppLocalizations(const Locale('ar'));

  final market = _area('السوق');
  final station = _area('المحطة');
  final village = _area('البنائين', group: AreaGroup.village, isOpen: false);
  final city = AreaSection(group: AreaGroup.city, areas: [market, station]);
  final villages = AreaSection(group: AreaGroup.village, areas: [village]);
  final shown = AreasState(
    status: ViewStatus.success,
    sections: [city, villages],
    showSearch: true,
  );
  const loading = AreasState(status: ViewStatus.loading);
  const noResults = AreasState(
    status: ViewStatus.success,
    query: 'الزهراء',
    showSearch: true,
  );
  const offline = AreasState(status: ViewStatus.offlineEmpty);
  const error = AreasState(status: ViewStatus.error);

  late _MockAreasBloc bloc;
  late List<String> picked;
  late int notListedTaps;

  setUp(() {
    bloc = _MockAreasBloc();
    picked = [];
    notListedTaps = 0;
  });

  /// Opens the two parts in the core sheet, as the area picker does. Pumps
  /// past the opening: the skeleton never settles.
  Future<void> open(
    WidgetTester tester,
    AreasState state, {
    Stream<AreasState> changes = const Stream.empty(),
    String? currentAreaId,
    double textScale = 1,
  }) async {
    tester.view
      ..physicalSize = const Size(360, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    whenListen(bloc, changes, initialState: state);
    await tester.pumpWidget(
      MaterialApp(
        theme: HikaTheme.light(),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showHikaBottomSheet<void>(
                context,
                title: 'المناطق في الاختبار',
                fillHeight: true,
                header: BlocProvider<AreasBloc>.value(
                  value: bloc,
                  child: const AreasHeader(),
                ),
                child: BlocProvider<AreasBloc>.value(
                  value: bloc,
                  child: AreasList(
                    currentAreaId: currentAreaId,
                    onPicked: picked.add,
                    onNotListed: () => notListedTaps++,
                  ),
                ),
              ),
              child: const Text(_openText),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text(_openText));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  Finder icon(HikaIcons icon) => find.descendant(
    of: find.byType(AreasList),
    matching: find.byWidgetPredicate(
      (widget) => widget is HikaIcon && widget.icon == icon,
    ),
  );

  group('AreasHeader', () {
    testWidgets('should say why the area is asked for', (tester) async {
      // Act
      await open(tester, shown);

      // Assert
      expect(find.text('لحساب رسوم التوصيل'), findsOneWidget);
    });

    testWidgets('should show the search field when the list is long enough', (
      tester,
    ) async {
      // Act
      await open(tester, shown);

      // Assert
      expect(find.byType(HikaSearchField), findsOneWidget);
      expect(find.text('البحث باسم المنطقة'), findsOneWidget);
    });

    testWidgets('should show no search field when there are fewer than 8 '
        'areas', (tester) async {
      // Act
      await open(
        tester,
        AreasState(status: ViewStatus.success, sections: [city]),
      );

      // Assert
      expect(find.byType(HikaSearchField), findsNothing);
    });

    testWidgets('should send the query when the customer types', (
      tester,
    ) async {
      // Arrange
      await open(tester, shown);

      // Act
      await tester.enterText(find.byType(TextField), 'سوق');

      // Assert
      verify(() => bloc.add(const AreasQueryChanged('سوق'))).called(1);
    });

    testWidgets('should keep the search field when there is text in it and '
        'the list gets short', (tester) async {
      // Arrange
      final changes = StreamController<AreasState>();
      addTearDown(changes.close);
      await open(tester, shown, changes: changes.stream);

      // Act
      changes.add(
        AreasState(
          status: ViewStatus.success,
          sections: [city],
          query: 'السوق',
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(HikaSearchField), findsOneWidget);
    });

    testWidgets('should keep the typed text when the field goes and comes '
        'back', (tester) async {
      // Arrange
      final changes = StreamController<AreasState>();
      addTearDown(changes.close);
      await open(tester, shown, changes: changes.stream);
      await tester.enterText(find.byType(TextField), 'سوق');

      // Act
      changes.add(error);
      await tester.pumpAndSettle();
      final isGone = find.byType(HikaSearchField).evaluate().isEmpty;
      changes.add(shown);
      await tester.pumpAndSettle();

      // Assert
      expect(isGone, isTrue);
      expect(find.text('سوق'), findsOneWidget);
    });
  });

  group('AreasList', () {
    testWidgets('should show each part under its title in order when there are '
        'areas', (tester) async {
      // Act
      await open(tester, shown);

      // Assert
      final tops = [
        for (final text in [
          'داخل المدينة',
          market.name,
          station.name,
          'القرى',
          village.name,
          'منطقتي غير موجودة',
        ])
          tester.getTopLeft(find.text(text)).dy,
      ];
      expect(tops, orderedEquals([...tops]..sort()));
      expect(find.byType(AreaRow), findsNWidgets(3));
    });

    testWidgets('should show no title for a part with no areas', (
      tester,
    ) async {
      // Act
      await open(
        tester,
        AreasState(status: ViewStatus.success, sections: [city]),
      );

      // Assert
      expect(find.text(l10n.areasCity), findsOneWidget);
      expect(find.text(l10n.areasVillages), findsNothing);
    });

    testWidgets('should mark only the current area', (tester) async {
      // Act
      await open(tester, shown, currentAreaId: station.id);

      // Assert
      final current = tester
          .widgetList<AreaRow>(find.byType(AreaRow))
          .where((row) => row.isCurrent);
      expect(current.map((row) => row.area), [station]);
    });

    testWidgets('should give the id of the area once when it is tapped', (
      tester,
    ) async {
      // Arrange
      await open(tester, shown);

      // Act
      await tester.tap(find.text(station.name));

      // Assert
      expect(picked, [station.id]);
    });

    testWidgets('should give the id when the current area is tapped', (
      tester,
    ) async {
      // Arrange
      await open(tester, shown, currentAreaId: station.id);

      // Act
      await tester.tap(find.text(station.name));

      // Assert
      expect(picked, [station.id]);
    });

    testWidgets('should give nothing when a closed area is tapped', (
      tester,
    ) async {
      // Arrange
      await open(tester, shown);

      // Act
      await tester.tap(find.text(village.name));

      // Assert
      expect(picked, isEmpty);
    });

    testWidgets('should follow a live change while it is open', (tester) async {
      // Arrange
      final changes = StreamController<AreasState>();
      addTearDown(changes.close);
      await open(tester, shown, changes: changes.stream);

      // Act
      changes.add(
        AreasState(
          status: ViewStatus.success,
          sections: [
            AreaSection(group: AreaGroup.city, areas: [market]),
          ],
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(market.name), findsOneWidget);
      expect(find.text(station.name), findsNothing);
    });

    for (final status in [ViewStatus.initial, ViewStatus.loading]) {
      testWidgets('should show only the skeleton when the status is '
          '${status.name}', (tester) async {
        // Act
        await open(tester, AreasState(status: status));

        // Assert
        expect(find.byType(AreasSkeleton), findsOneWidget);
        expect(find.text(l10n.areasNotListed), findsNothing);
        expect(find.text(l10n.retry), findsNothing);
      });
    }

    testWidgets('should show the no results block and no retry when nothing '
        'matches', (tester) async {
      // Act
      await open(tester, noResults);

      // Assert
      expect(icon(HikaIcons.search), findsOneWidget);
      expect(find.text('لا توجد منطقة بهذا الاسم'), findsOneWidget);
      expect(
        find.text('قد يكون الاسم مكتوبا بطريقة أخرى أو المنطقة غير مضافة بعد'),
        findsOneWidget,
      );
      expect(find.text(l10n.retry), findsNothing);
    });

    for (final (kind, state) in [
      ('in the list', shown),
      ('under no results', noResults),
    ]) {
      testWidgets('should report «منطقتي غير موجودة» when it is tapped $kind', (
        tester,
      ) async {
        // Arrange
        await open(tester, state);

        // Act
        await tester.tap(find.text('منطقتي غير موجودة'));

        // Assert
        expect(notListedTaps, 1);
      });
    }

    for (final (kind, state, blockIcon, title, message) in const [
      (
        'offline block when there is no internet',
        offline,
        HikaIcons.offline,
        'لا يوجد اتصال بالإنترنت',
        'ستظهر المناطق عند عودة الاتصال',
      ),
      (
        'error block when the areas could not be loaded',
        error,
        HikaIcons.error,
        'تعذر تحميل المناطق',
        'يمكن المحاولة مرة أخرى بعد لحظات',
      ),
    ]) {
      testWidgets('should show the $kind', (tester) async {
        // Act
        await open(tester, state);

        // Assert
        expect(icon(blockIcon), findsOneWidget);
        expect(find.text(title), findsOneWidget);
        expect(find.text(message), findsOneWidget);
        expect(find.text(l10n.areasNotListed), findsNothing);
      });
    }

    for (final state in [offline, error]) {
      testWidgets('should retry when «إعادة المحاولة» is tapped and the status '
          'is ${state.status.name}', (tester) async {
        // Arrange
        await open(tester, state);

        // Act
        await tester.tap(find.text('إعادة المحاولة'));

        // Assert
        verify(() => bloc.add(const AreasRetried())).called(1);
      });
    }

    testWidgets('should read the title of each part as a header', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await open(tester, shown);

      // Assert
      for (final title in [l10n.areasCity, l10n.areasVillages]) {
        expect(
          tester.getSemantics(find.text(title)),
          isSemantics(label: title, isHeader: true),
        );
      }
      semantics.dispose();
    });

    testWidgets('should read each row as its own node in the «المناطق» group', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await open(tester, shown, currentAreaId: station.id);

      // Assert
      final group = tester.getSemantics(find.bySemanticsLabel('المناطق'));
      final row = tester.getSemantics(find.text(station.name));
      expect(row.parent, group);
      expect(row, isSemantics(isChecked: true, isEnabled: true));
      expect(
        tester.getSemantics(find.text(village.name)),
        isSemantics(isChecked: false, hasEnabledState: true, isEnabled: false),
      );
      semantics.dispose();
    });

    for (final (kind, state) in [
      ('the areas', shown),
      ('loading', loading),
      ('no results', noResults),
      ('offline', offline),
      ('the error', error),
    ]) {
      testWidgets('should not overflow at font 1.3 on a 360 wide screen when '
          'it shows $kind', (tester) async {
        // Act
        await open(tester, state, textScale: 1.3);

        // Assert
        expect(tester.takeException(), isNull);
      });
    }
  });
}
