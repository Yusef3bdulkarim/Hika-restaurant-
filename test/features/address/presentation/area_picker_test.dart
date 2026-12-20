import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/features/address/domain/entities/delivery_area.dart';
import 'package:hika_app/features/address/domain/entities/geo_location.dart';
import 'package:hika_app/features/address/domain/usecases/start_areas_sync.dart';
import 'package:hika_app/features/address/domain/usecases/watch_delivery_areas.dart';
import 'package:hika_app/features/address/presentation/area_picker.dart';
import 'package:hika_app/features/address/presentation/bloc/areas_bloc.dart';
import 'package:hika_app/features/address/presentation/widgets/area_not_found_sheet.dart';
import 'package:hika_app/features/address/presentation/widgets/area_row.dart';
import 'package:hika_app/features/address/presentation/widgets/areas_list.dart';
import 'package:mocktail/mocktail.dart';

class _MockWatchDeliveryAreas extends Mock implements WatchDeliveryAreas {}

class _MockStartAreasSync extends Mock implements StartAreasSync {}

/// 8 areas, enough for the search field.
final _areas = [
  for (final name in [
    'السوق',
    'المحطة',
    'البنائين',
    'الزهراء',
    'الكوبري',
    'المدارس',
    'الجامع',
    'المستشفى',
  ])
    DeliveryArea(
      id: 'id $name',
      name: name,
      group: AreaGroup.city,
      fee: const FixedFee(amount: 25, minutes: 45),
      isOpen: true,
      center: const GeoLocation(lat: 30, lng: 31),
      limitKm: 1,
    ),
];

const _phone = '+201000000000';
const _openText = 'فتح';
const _areasTitle = 'إلى أين التوصيل';
const _notListed = 'منطقتي غير موجودة';
const _call = 'الاتصال بالمطعم';
const _pickup = 'استلام من الفرع';
const _back = 'الرجوع إلى المناطق';

void main() {
  final l10n = lookupAppLocalizations(const Locale('ar'));

  late _MockWatchDeliveryAreas mockWatch;
  late ValueNotifier<bool> hasPage;

  /// What each call of the picker returned.
  late List<AreaPickResult?> results;

  setUp(() {
    mockWatch = _MockWatchDeliveryAreas();
    when(() => mockWatch()).thenAnswer((_) => Stream.value(ApiSuccess(_areas)));
    hasPage = ValueNotifier(true);
    results = [];
  });

  tearDown(() => hasPage.dispose());

  /// Taps the button of the page, which opens the picker.
  Future<void> tapOpen(WidgetTester tester) async {
    await tester.tap(find.text(_openText));
    await tester.pumpAndSettle();
  }

  /// Opens the picker from a page in a navigator of its own, like a tab.
  Future<void> open(
    WidgetTester tester, {
    String? currentAreaId,
    String? restaurantPhone = _phone,
    bool offersPickup = true,
    double textScale = 1,
  }) async {
    tester.view
      ..physicalSize = const Size(360, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // Here and not in setUp, so `pump` runs its events.
    final bloc = AreasBloc(mockWatch, _MockStartAreasSync())
      ..add(const AreasStarted());
    addTearDown(() => unawaited(bloc.close()));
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
          body: Navigator(
            onGenerateRoute: (_) => MaterialPageRoute<void>(
              builder: (_) => ValueListenableBuilder(
                valueListenable: hasPage,
                builder: (_, hasPage, _) => hasPage
                    ? Builder(
                        builder: (context) => TextButton(
                          onPressed: () async => results.add(
                            await showAreaPicker(
                              context,
                              bloc: bloc,
                              currentAreaId: currentAreaId,
                              restaurantPhone: restaurantPhone,
                              offersPickup: offersPickup,
                            ),
                          ),
                          child: const Text(_openText),
                        ),
                      )
                    : const SizedBox(),
              ),
            ),
          ),
        ),
      ),
    );
    await tapOpen(tester);
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  Future<void> openNotFound(
    WidgetTester tester, {
    String? restaurantPhone = _phone,
    bool offersPickup = true,
    double textScale = 1,
  }) async {
    await open(
      tester,
      restaurantPhone: restaurantPhone,
      offersPickup: offersPickup,
      textScale: textScale,
    );
    await tapText(tester, _notListed);
  }

  Matcher picked(DeliveryArea area) =>
      isA<AreaPicked>().having((result) => result.areaId, 'areaId', area.id);

  /// Both sheets are closed, and the page under them is still there.
  void expectOnPage() {
    expect(find.byType(AreasList), findsNothing);
    expect(find.byType(AreaNotFoundSheet), findsNothing);
    expect(find.text(_openText), findsOneWidget);
  }

  final waysToClose = <String, Future<void> Function(WidgetTester, String)>{
    'a drag down': (tester, title) =>
        tester.fling(find.text(title), const Offset(0, 400), 2000),
    'a tap outside': (tester, _) => tester.tapAt(const Offset(180, 10)),
    'back': (tester, _) => tester.binding.handlePopRoute(),
  };

  group('showAreaPicker', () {
    testWidgets('should show the areas under «إلى أين التوصيل» with the '
        'current one marked when it opens', (tester) async {
      // Act
      await open(tester, currentAreaId: _areas[1].id);

      // Assert
      expect(find.text(_areasTitle), findsOneWidget);
      final current = tester
          .widgetList<AreaRow>(find.byType(AreaRow))
          .where((row) => row.isCurrent);
      expect(current.map((row) => row.area), [_areas[1]]);
    });

    testWidgets('should open in the root navigator', (tester) async {
      // Act
      await open(tester);

      // Assert
      final sheet = tester.element(find.byType(AreasList));
      expect(
        Navigator.of(sheet),
        same(Navigator.of(sheet, rootNavigator: true)),
      );
    });

    testWidgets('should close and give the area when it is tapped', (
      tester,
    ) async {
      // Arrange
      await open(tester);

      // Act
      await tapText(tester, _areas.first.name);

      // Assert
      expect(results, [picked(_areas.first)]);
      expectOnPage();
    });

    testWidgets('should close and give the area when the current one is '
        'tapped', (tester) async {
      // Arrange
      await open(tester, currentAreaId: _areas.first.id);

      // Act
      await tapText(tester, _areas.first.name);

      // Assert
      expect(results, [picked(_areas.first)]);
      expectOnPage();
    });

    // Called directly: the navigator swallows a second touch in the same
    // frame, but not the tap of a screen reader.
    testWidgets('should give only the first area when two are tapped at '
        'once', (tester) async {
      // Arrange
      await open(tester);
      final list = tester.widget<AreasList>(find.byType(AreasList));

      // Act
      list
        ..onPicked(_areas[0].id)
        ..onPicked(_areas[1].id);
      await tester.pumpAndSettle();

      // Assert
      expect(results, [picked(_areas[0])]);
      expectOnPage();
    });

    testWidgets('should give only the area when «منطقتي غير موجودة» is tapped '
        'at once after it', (tester) async {
      // Arrange
      await open(tester);
      final list = tester.widget<AreasList>(find.byType(AreasList));

      // Act
      list
        ..onPicked(_areas[0].id)
        ..onNotListed();
      await tester.pumpAndSettle();

      // Assert
      expect(results, [picked(_areas[0])]);
      expectOnPage();
    });

    testWidgets('should give null when the areas are closed by the button', (
      tester,
    ) async {
      // Arrange
      await open(tester);

      // Act
      await tester.tap(find.bySemanticsLabel(l10n.sheetClose));
      await tester.pumpAndSettle();

      // Assert
      expect(results, [null]);
      expectOnPage();
    });

    for (final MapEntry(key: way, value: close) in waysToClose.entries) {
      testWidgets('should give null when the areas are closed by $way', (
        tester,
      ) async {
        // Arrange
        await open(tester);

        // Act
        await close(tester, _areasTitle);
        await tester.pumpAndSettle();

        // Assert
        expect(results, [null]);
        expectOnPage();
      });

      testWidgets('should give null and not go back to the areas when the not '
          'found sheet is closed by $way', (tester) async {
        // Arrange
        await openNotFound(tester);

        // Act
        await close(tester, l10n.areaNotFoundTitle);
        await tester.pumpAndSettle();

        // Assert
        expect(results, [null]);
        expectOnPage();
      });
    }

    testWidgets('should show only the not found sheet when «منطقتي غير '
        'موجودة» is tapped', (tester) async {
      // Act
      await openNotFound(tester);

      // Assert
      expect(find.byType(AreaNotFoundSheet), findsOneWidget);
      expect(find.byType(AreasList), findsNothing);
      expect(results, isEmpty);
    });

    testWidgets('should show all the areas and an empty field from the first '
        'frame when «الرجوع إلى المناطق» is tapped after a search', (
      tester,
    ) async {
      // Arrange
      await open(tester);
      await tester.enterText(find.byType(TextField), 'سوق');
      await tester.pumpAndSettle();
      final found = find.byType(AreaRow).evaluate().length;
      await tapText(tester, _notListed);

      // Act
      await tester.tap(find.text(_back));
      await tester.pump();

      // Assert
      expect(found, 1);
      expect(find.byType(AreaRow), findsNWidgets(_areas.length));
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller?.text,
        isEmpty,
      );
      await tester.pumpAndSettle();
      expect(find.byType(AreaNotFoundSheet), findsNothing);
      expect(results, isEmpty);
    });

    testWidgets('should show all the areas and an empty field from the first '
        'frame when it is opened again after a search', (tester) async {
      // Arrange
      await open(tester);
      await tester.enterText(find.byType(TextField), 'سوق');
      await tester.pumpAndSettle();
      final found = find.byType(AreaRow).evaluate().length;
      await tapText(tester, _areas.first.name);

      // Act
      await tester.tap(find.text(_openText));
      await tester.pump();

      // Assert
      expect(found, 1);
      expect(find.byType(AreaRow), findsNWidgets(_areas.length));
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller?.text,
        isEmpty,
      );
    });

    testWidgets('should give the area when it is tapped after «الرجوع إلى '
        'المناطق»', (tester) async {
      // Arrange
      await openNotFound(tester);
      await tapText(tester, _back);

      // Act
      await tapText(tester, _areas.first.name);

      // Assert
      expect(results, [picked(_areas.first)]);
      expectOnPage();
    });

    testWidgets('should close and give the call when «الاتصال بالمطعم» is '
        'tapped', (tester) async {
      // Arrange
      await openNotFound(tester);

      // Act
      await tapText(tester, _call);

      // Assert
      expect(results, [isA<AreaCallChosen>()]);
      expectOnPage();
    });

    testWidgets('should close and give the pickup when «استلام من الفرع» is '
        'tapped', (tester) async {
      // Arrange
      await openNotFound(tester);

      // Act
      await tapText(tester, _pickup);

      // Assert
      expect(results, [isA<AreaPickupChosen>()]);
      expectOnPage();
    });

    testWidgets('should give only the first choice when two buttons of the not '
        'found sheet are tapped at once', (tester) async {
      // Arrange
      await openNotFound(tester);
      final sheet = tester.widget<AreaNotFoundSheet>(
        find.byType(AreaNotFoundSheet),
      );

      // Act
      sheet
        ..onChosen(AreaNotFoundChoice.call)
        ..onChosen(AreaNotFoundChoice.back);
      await tester.pumpAndSettle();

      // Assert
      expect(results, [isA<AreaCallChosen>()]);
      expectOnPage();
    });

    testWidgets('should show no call button when there is no restaurant '
        'phone', (tester) async {
      // Act
      await openNotFound(tester, restaurantPhone: null);

      // Assert
      expect(find.text(_call), findsNothing);
      expect(find.text(l10n.areaNotFoundMessageNoPhone), findsOneWidget);
    });

    testWidgets('should show no pickup button when pickup is not offered', (
      tester,
    ) async {
      // Act
      await openNotFound(tester, offersPickup: false);

      // Assert
      expect(find.text(_pickup), findsNothing);
      expect(find.text(_call), findsOneWidget);
    });

    group('when the page is gone', () {
      testWidgets('should still give the tapped area', (tester) async {
        // Arrange
        await open(tester);
        hasPage.value = false;
        await tester.pumpAndSettle();

        // Act
        await tapText(tester, _areas.first.name);

        // Assert
        expect(results, [picked(_areas.first)]);
      });

      testWidgets('should give null and open no second sheet when «منطقتي غير '
          'موجودة» is tapped', (tester) async {
        // Arrange
        await open(tester);
        hasPage.value = false;
        await tester.pumpAndSettle();

        // Act
        await tapText(tester, _notListed);

        // Assert
        expect(results, [null]);
        expect(find.byType(AreaNotFoundSheet), findsNothing);
      });

      testWidgets('should give null and not open the areas again when «الرجوع '
          'إلى المناطق» is tapped', (tester) async {
        // Arrange
        await openNotFound(tester);
        hasPage.value = false;
        await tester.pumpAndSettle();

        // Act
        await tapText(tester, _back);

        // Assert
        expect(results, [null]);
        expect(find.byType(AreasList), findsNothing);
      });
    });

    testWidgets('should not overflow at font 1.3 on a 360 wide screen when it '
        'shows the areas', (tester) async {
      // Act
      await open(tester, textScale: 1.3);

      // Assert
      expect(tester.takeException(), isNull);
    });

    testWidgets('should not overflow at font 1.3 on a 360 wide screen when it '
        'shows the not found sheet', (tester) async {
      // Act
      await openNotFound(tester, textScale: 1.3);

      // Assert
      expect(tester.takeException(), isNull);
    });
  });
}
