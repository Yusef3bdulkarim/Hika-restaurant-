import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_dropdown_field.dart';
import 'package:hika_app/core/widgets/inline_alert.dart';
import 'package:hika_app/features/address/domain/entities/delivery_area.dart';
import 'package:hika_app/features/address/domain/entities/geo_location.dart';
import 'package:hika_app/features/address/domain/utils/address_rules.dart';
import 'package:hika_app/features/address/presentation/widgets/address_area_field.dart';
import 'package:hika_app/features/address/presentation/widgets/field_note_line.dart';

const _label = 'المنطقة';
const _name = 'المحطة';
const _fee = 'رسوم التوصيل 25\u00A0ج.م';
const _time = 'حوالي 45 دقيقة';
const _nearest = 'اخترنا أقرب منطقة لموقعك ويمكن تغييرها';
const _byPhone =
    'رسوم التوصيل إلى $_name يحددها المطعم عند التواصل والدفع نقدا فقط';
const _closed = 'التوصيل إلى هذه المنطقة غير متاح الآن';
const _far = 'الموقع بعيد عن $_name';
const _farMessage = 'تأكد من المنطقة أو الموقع';
const _missing = 'اختر المنطقة';

/// Every text that can be under the field, the errors aside.
const _lines = [_fee, _time, _nearest, _byPhone, _far, _farMessage];

DeliveryArea _area({
  String name = _name,
  AreaFee fee = const FixedFee(amount: 25, minutes: 45),
  bool isOpen = true,
}) => DeliveryArea(
  id: 'station',
  name: name,
  group: AreaGroup.city,
  fee: fee,
  isOpen: isOpen,
  center: const GeoLocation(lat: 30, lng: 31),
  limitKm: 1,
);

void main() {
  const colors = HikaColors.light;

  /// Pumps the field 328 wide in a scroll, as in the page on a 360 screen. The
  /// returned function counts the taps.
  Future<int Function()> pump(
    WidgetTester tester, {
    DeliveryArea? area,
    bool isFilled = false,
    bool isFar = false,
    AreaError? error,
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
          child: Material(
            child: Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: 328,
                child: SingleChildScrollView(
                  child: AddressAreaField(
                    area: area,
                    isFilled: isFilled,
                    isFar: isFar,
                    error: error,
                    onTap: () => taps++,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return () => taps;
  }

  Color? colorOf(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style?.color;

  Rect fieldRect(WidgetTester tester) =>
      tester.getRect(find.byType(InputDecorator));

  Color borderColor(WidgetTester tester) => tester
      .widget<InputDecorator>(find.byType(InputDecorator))
      .decoration
      .enabledBorder!
      .borderSide
      .color;

  group('AddressAreaField', () {
    testWidgets('should show only the label in the field when there is no '
        'area', (tester) async {
      // Act
      await pump(tester);

      // Assert
      final field = tester.widget<HikaDropdownField>(
        find.byType(HikaDropdownField),
      );
      expect(field.label, _label);
      expect(field.value, isNull);
      expect(tester.getSize(find.byType(AddressAreaField)).height, 52);
    });

    testWidgets('should show the name, and the fee and the time under the '
        'field when the fee is fixed', (tester) async {
      // Act: the test font is too wide for one line at its full size.
      await pump(tester, area: _area(), textScale: 0.5);

      // Assert
      final fee = tester.getRect(find.text(_fee));
      final time = tester.getRect(find.text(_time));
      final field = fieldRect(tester);
      expect(find.text(_name), findsOneWidget);
      expect(fee.top, field.bottom + 6);
      expect(fee.right, field.right);
      expect(time.right, fee.left - 12);
      expect(colorOf(tester, _fee), colors.textSecondary);
      expect(colorOf(tester, _time), colors.textSecondary);
    });

    for (final (minutes, text) in const [
      (1, 'حوالي دقيقة'),
      (2, 'حوالي دقيقتين'),
      (5, 'حوالي 5 دقائق'),
      (45, 'حوالي 45 دقيقة'),
    ]) {
      testWidgets('should show «$text» when the time is $minutes', (
        tester,
      ) async {
        // Act
        await pump(
          tester,
          area: _area(fee: FixedFee(amount: 25, minutes: minutes)),
        );

        // Assert
        expect(find.text(text), findsOneWidget);
      });
    }

    testWidgets('should say under the fee that the app chose the nearest area '
        'when it did', (tester) async {
      // Act
      await pump(tester, area: _area(), isFilled: true);

      // Assert
      final line = find.widgetWithText(FieldNoteLine, _nearest);
      expect(
        tester.getRect(line).top,
        tester.getRect(find.text(_time)).bottom + 6,
      );
      expect(colorOf(tester, _nearest), colors.textSecondary);
    });

    testWidgets('should show no note when the customer chose the area', (
      tester,
    ) async {
      // Act
      await pump(tester, area: _area());

      // Assert
      expect(find.byType(FieldNoteLine), findsNothing);
    });

    testWidgets('should show the note of the restaurant with no fee and no '
        'time when the fee is by phone', (tester) async {
      // Act
      await pump(tester, area: _area(fee: const FeeByPhone(minutes: 45)));

      // Assert
      final alert = find.widgetWithText(InlineAlert, _byPhone);
      expect(tester.widget<InlineAlert>(alert).tone, InlineAlertTone.neutral);
      expect(tester.getRect(alert).top, fieldRect(tester).bottom + 6);
      expect(find.text(_fee), findsNothing);
      expect(find.text(_time), findsNothing);
    });

    testWidgets('should warn under the fee in place of the nearest line when '
        'the location is far', (tester) async {
      // Act
      await pump(tester, area: _area(), isFilled: true, isFar: true);

      // Assert
      final line = find.widgetWithText(FieldNoteLine, _far);
      expect(
        tester.getRect(line).top,
        tester.getRect(find.text(_time)).bottom + 6,
      );
      expect(colorOf(tester, _far), colors.warningFg);
      expect(find.text(_farMessage), findsOneWidget);
      expect(find.text(_nearest), findsNothing);
    });

    testWidgets('should warn under the note of the restaurant when the fee is '
        'by phone and the location is far', (tester) async {
      // Act
      await pump(
        tester,
        area: _area(fee: const FeeByPhone(minutes: null)),
        isFar: true,
      );

      // Assert
      expect(
        tester.getRect(find.widgetWithText(FieldNoteLine, _far)).top,
        tester.getRect(find.widgetWithText(InlineAlert, _byPhone)).bottom + 6,
      );
    });

    testWidgets('should announce the warning when the location becomes far', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();
      await pump(tester, area: _area(), isFilled: true);

      // Act
      await pump(tester, area: _area(), isFilled: true, isFar: true);

      // Assert
      expect(
        tester.getSemantics(find.byType(FieldNoteLine)),
        isSemantics(label: '$_far\n$_farMessage', isLiveRegion: true),
      );
      semantics.dispose();
    });

    for (final (name, fee) in const [
      ('fixed', FixedFee(amount: 25, minutes: 45)),
      ('by phone', FeeByPhone(minutes: 45)),
    ]) {
      testWidgets('should keep the name and say it is closed in place of the '
          'fee when a closed area has a fee that is $name', (tester) async {
        // Act
        await pump(tester, area: _area(fee: fee, isOpen: false));

        // Assert
        expect(find.text(_name), findsOneWidget);
        expect(
          tester.getRect(find.text(_closed)).top,
          fieldRect(tester).bottom + 6,
        );
        expect(colorOf(tester, _closed), colors.warningFg);
        for (final line in _lines) {
          expect(find.text(line), findsNothing);
        }
      });
    }

    testWidgets('should not look like an error when the area is closed and '
        'there is none', (tester) async {
      // Act
      await pump(tester, area: _area(isOpen: false));

      // Assert
      expect(borderColor(tester), colors.borderInput);
    });

    testWidgets('should warn under the closed text when the location is far', (
      tester,
    ) async {
      // Act
      await pump(tester, area: _area(isOpen: false), isFar: true);

      // Assert
      expect(
        tester.getRect(find.widgetWithText(FieldNoteLine, _far)).top,
        tester.getRect(find.text(_closed)).bottom + 6,
      );
    });

    testWidgets('should ask for an area in red when none is chosen on a save', (
      tester,
    ) async {
      // Act
      await pump(tester, error: AreaError.notChosen);

      // Assert
      expect(borderColor(tester), colors.errorFg);
      expect(colorOf(tester, _missing), colors.errorFg);
    });

    for (final (error, text) in const [
      (AreaError.missing, _missing),
      (AreaError.closed, _closed),
    ]) {
      testWidgets('should show «$text» in red in place of the lines when the '
          'error is ${error.name}', (tester) async {
        // Act: an area with every line, as the server can refuse it first.
        await pump(
          tester,
          area: _area(),
          isFilled: true,
          isFar: true,
          error: error,
        );

        // Assert
        expect(borderColor(tester), colors.errorFg);
        expect(colorOf(tester, text), colors.errorFg);
        for (final line in _lines) {
          expect(find.text(line), findsNothing);
        }
      });
    }

    testWidgets('should say once that it is closed when the error of a closed '
        'area shows', (tester) async {
      // Act
      await pump(tester, area: _area(isOpen: false), error: AreaError.closed);

      // Assert
      expect(find.text(_closed), findsOneWidget);
    });

    testWidgets('should report one tap when the field is tapped', (
      tester,
    ) async {
      // Arrange
      final taps = await pump(tester, area: _area());

      // Act
      await tester.tap(find.text(_name));

      // Assert
      expect(taps(), 1);
    });

    testWidgets('should read as one button without the lines under it when '
        'there is an area', (tester) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(tester, area: _area(), isFilled: true);

      // Assert
      expect(
        tester.getSemantics(find.text(_name)),
        isSemantics(
          label: '$_label\n$_name',
          isButton: true,
          hasTapAction: true,
        ),
      );
      semantics.dispose();
    });

    for (final (kind, fee, isOpen, error) in const [
      ('a fixed fee', FixedFee(amount: 1250, minutes: 120), true, null),
      ('a fee by phone', FeeByPhone(minutes: null), true, null),
      ('no delivery now', FeeByPhone(minutes: null), false, null),
      (
        'an error',
        FixedFee(amount: 1250, minutes: 120),
        false,
        AreaError.closed,
      ),
    ]) {
      testWidgets('should not overflow at font 1.3 when a far area with a long '
          'name has $kind', (tester) async {
        // Act
        await pump(
          tester,
          area: _area(
            name: 'عزبة الحاج عبد الرحمن البحرية الجديدة بجوار الطريق',
            fee: fee,
            isOpen: isOpen,
          ),
          isFar: true,
          error: error,
          textScale: 1.3,
        );

        // Assert
        expect(tester.takeException(), isNull);
      });
    }
  });
}
