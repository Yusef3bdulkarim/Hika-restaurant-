import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/inline_alert.dart';
import 'package:hika_app/features/address/domain/entities/delivery_area.dart';
import 'package:hika_app/features/address/domain/entities/geo_location.dart';
import 'package:hika_app/features/address/presentation/bloc/delivery_place_bloc.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_area_closed_alert.dart';

AreaFound _area({String name = 'المحطة', bool isOpen = false}) => AreaFound(
  DeliveryArea(
    id: 'station',
    name: name,
    group: AreaGroup.city,
    fee: const FixedFee(amount: 25, minutes: 45),
    isOpen: isOpen,
    center: const GeoLocation(lat: 30, lng: 31),
    limitKm: 1,
  ),
);

void main() {
  /// Pumps the alert 328 wide, as in the cart on a 360 screen. The returned
  /// function counts the taps on its action.
  Future<int Function()> pump(
    WidgetTester tester,
    PlaceArea area, {
    double textScale = 1,
  }) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: HikaTheme.light(),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: 328,
              child: CartAreaClosedAlert(area: area, onChange: () => taps++),
            ),
          ),
        ),
      ),
    );
    return () => taps;
  }

  group('CartAreaClosedAlert', () {
    testWidgets('should warn with the name of the area when it is closed', (
      tester,
    ) async {
      // Act
      await pump(tester, _area());

      // Assert
      final alert = tester.widget<InlineAlert>(find.byType(InlineAlert));
      expect(alert.tone, InlineAlertTone.warning);
      expect(alert.title, 'توقف التوصيل إلى المحطة الآن');
      expect(alert.message, 'يمكن اختيار منطقة أخرى أو الاستلام من الفرع');
    });

    testWidgets('should ask for another area once when «تغيير المنطقة» is '
        'tapped', (tester) async {
      // Arrange
      final taps = await pump(tester, _area());

      // Act
      await tester.tap(find.text('تغيير المنطقة'));

      // Assert
      expect(taps(), 1);
    });

    for (final (kind, area) in [
      ('open', _area(isOpen: true)),
      ('not chosen', const NoArea()),
      ('not here yet', const AreaPending()),
      ('gone', const AreaMissing()),
    ]) {
      testWidgets('should take no space when the area is $kind', (
        tester,
      ) async {
        // Act
        await pump(tester, area);

        // Assert
        expect(find.byType(InlineAlert), findsNothing);
        expect(tester.getSize(find.byType(CartAreaClosedAlert)).height, 0);
      });
    }

    testWidgets('should not overflow at font 1.3 when the name is long', (
      tester,
    ) async {
      // Act
      await pump(
        tester,
        _area(name: 'عزبة الحاج عبد الرحمن البحرية الجديدة بجوار الطريق'),
        textScale: 1.3,
      );

      // Assert
      expect(tester.takeException(), isNull);
    });
  });
}
