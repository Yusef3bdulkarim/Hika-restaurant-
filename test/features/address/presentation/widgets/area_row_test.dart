import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/utils/formatters.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/hika_pressable.dart';
import 'package:hika_app/features/address/domain/entities/delivery_area.dart';
import 'package:hika_app/features/address/domain/entities/geo_location.dart';
import 'package:hika_app/features/address/presentation/widgets/area_row.dart';

const _name = 'المحطة';
const _byPhone = FeeByPhone(minutes: 50);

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
  final l10n = lookupAppLocalizations(const Locale('ar'));
  const colors = HikaColors.light;

  /// Pumps the row 328 wide, as in the sheet on a 360 screen. The returned
  /// function counts the taps.
  Future<int Function()> pump(
    WidgetTester tester,
    DeliveryArea area, {
    bool isCurrent = false,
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
                child: AreaRow(
                  area: area,
                  isCurrent: isCurrent,
                  onTap: () => taps++,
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

  group('AreaRow', () {
    testWidgets('should show the name, the fee and the time under it when the '
        'fee is fixed', (tester) async {
      // Act
      await pump(tester, _area());

      // Assert
      final name = tester.getRect(find.text(_name));
      final fee = tester.getRect(find.text(l10n.money(25)));
      final time = tester.getRect(find.text('45 دقيقة'));
      expect(fee.right, lessThan(name.left));
      expect(time.top, fee.bottom);
      expect(time.left, fee.left);
    });

    for (final (minutes, text) in const [
      (1, 'دقيقة واحدة'),
      (2, 'دقيقتان'),
      (5, '5 دقائق'),
      (45, '45 دقيقة'),
    ]) {
      testWidgets('should show «$text» when the time is $minutes', (
        tester,
      ) async {
        // Act
        await pump(tester, _area(fee: FixedFee(amount: 25, minutes: minutes)));

        // Assert
        expect(find.text(text), findsOneWidget);
      });
    }

    testWidgets('should show «يحددها المطعم» and no time when the fee is by '
        'phone', (tester) async {
      // Act
      await pump(tester, _area(fee: _byPhone));

      // Assert
      expect(find.text('يحددها المطعم'), findsOneWidget);
      expect(find.text(l10n.areaMinutes(50)), findsNothing);
    });

    testWidgets('should say it is closed with no fee and no time when the '
        'area is closed', (tester) async {
      // Act
      await pump(tester, _area(isOpen: false));

      // Assert
      expect(find.text('التوصيل غير متاح الآن'), findsOneWidget);
      expect(find.text(l10n.money(25)), findsNothing);
      expect(find.text(l10n.areaMinutes(45)), findsNothing);
    });

    testWidgets('should be faded when the area is closed', (tester) async {
      // Act
      await pump(tester, _area(isOpen: false));

      // Assert
      for (final text in [_name, l10n.areaClosed]) {
        final opacity = tester.widget<Opacity>(
          find.ancestor(of: find.text(text), matching: find.byType(Opacity)),
        );
        expect(opacity.opacity, 0.45);
      }
    });

    testWidgets('should do nothing when a closed area is tapped', (
      tester,
    ) async {
      // Arrange
      final taps = await pump(tester, _area(isOpen: false));

      // Act
      await tester.tap(find.byType(AreaRow));

      // Assert
      expect(taps(), 0);
    });

    testWidgets('should report one tap when an open area is tapped', (
      tester,
    ) async {
      // Arrange
      final taps = await pump(tester, _area());

      // Act
      await tester.tap(find.byType(AreaRow));

      // Assert
      expect(taps(), 1);
    });

    testWidgets('should show a red name with the check next to it when it is '
        'the current area', (tester) async {
      // Act
      await pump(tester, _area(), isCurrent: true);

      // Assert
      final check = find.byType(HikaIcon);
      expect(colorOf(tester, _name), colors.primary);
      expect(tester.widget<HikaIcon>(check).icon, HikaIcons.check);
      expect(tester.widget<HikaIcon>(check).color, colors.primary);
      expect(
        tester.getRect(find.text(_name)).left - tester.getRect(check).right,
        6,
      );
    });

    testWidgets('should keep the fee color when it is the current area', (
      tester,
    ) async {
      // Act
      await pump(tester, _area(), isCurrent: true);

      // Assert
      expect(colorOf(tester, l10n.money(25)), colors.textPrimary);
    });

    testWidgets('should show a dark name and no check when it is not the '
        'current area', (tester) async {
      // Act
      await pump(tester, _area());

      // Assert
      expect(colorOf(tester, _name), colors.textPrimary);
      expect(find.byType(HikaIcon), findsNothing);
    });

    testWidgets('should read as one enabled radio that is not checked when it '
        'is not the current area', (tester) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(tester, _area());

      // Assert
      expect(
        tester.getSemantics(find.byType(HikaPressable)),
        isSemantics(
          label: '$_name\n${l10n.money(25)}\n${l10n.areaMinutes(45)}',
          isButton: true,
          hasCheckedState: true,
          isChecked: false,
          isInMutuallyExclusiveGroup: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      semantics.dispose();
    });

    testWidgets('should read as checked when it is the current area', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(tester, _area(), isCurrent: true);

      // Assert
      expect(
        tester.getSemantics(find.byType(HikaPressable)),
        isSemantics(hasCheckedState: true, isChecked: true),
      );
      semantics.dispose();
    });

    testWidgets('should read as one disabled node when the area is closed', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(tester, _area(isOpen: false));

      // Assert
      expect(
        tester.getSemantics(find.byType(HikaPressable)),
        isSemantics(
          label: '$_name\n${l10n.areaClosed}',
          hasEnabledState: true,
          isEnabled: false,
          hasTapAction: false,
        ),
      );
      semantics.dispose();
    });

    for (final (kind, fee, isOpen) in const [
      ('has a fixed fee', FixedFee(amount: 1250, minutes: 120), true),
      ('is by phone', _byPhone, true),
      ('is closed', _byPhone, false),
    ]) {
      testWidgets('should not overflow at font 1.3 when a current area with a '
          'long name $kind', (tester) async {
        // Act
        await pump(
          tester,
          _area(
            name: 'عزبة الحاج عبد الرحمن البحرية الجديدة بجوار الطريق',
            fee: fee,
            isOpen: isOpen,
          ),
          isCurrent: true,
          textScale: 1.3,
        );

        // Assert
        expect(tester.takeException(), isNull);
      });
    }
  });
}
