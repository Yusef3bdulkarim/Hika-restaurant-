import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/inline_alert.dart';
import 'package:hika_app/features/app_config/domain/entities/app_config.dart';
import 'package:hika_app/features/app_config/domain/entities/opening_hours.dart';
import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
import 'package:hika_app/features/menu/presentation/widgets/closed_banner.dart';

import '../../../../helpers/mock_app_config_bloc.dart';

/// 11:00 → 03:00, crossing midnight.
const _hours = OpeningHours(opens: 11 * 60, closes: 3 * 60);

/// Same hours, no orders from 02:30.
const _hoursWithLastOrder = OpeningHours(
  opens: 11 * 60,
  closes: 3 * 60,
  lastOrder: 2 * 60 + 30,
);

AppConfigState _loaded({
  OpeningHours? hours,
  bool closedNow = false,
  bool kitchenBusy = false,
}) => AppConfigLoaded(
  AppConfig(
    minSupportedVersion: '1.0.0',
    latestVersion: '1.0.0',
    isUnderMaintenance: false,
    openingHours: hours,
    closedNow: closedNow,
    kitchenBusy: kitchenBusy,
  ),
);

void main() {
  final l10n = lookupAppLocalizations(const Locale('ar'));

  /// The time the banner reads; tests move it before a timer tick.
  late DateTime now;

  setUp(() => now = DateTime(2026, 12, 12, 10));

  Future<void> pump(
    WidgetTester tester,
    AppConfigState config, {
    InlineAlertTone? tone,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: HikaTheme.light(),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: BlocProvider<AppConfigBloc>.value(
            value: mockAppConfigBloc(initial: config),
            child: tone == null
                ? ClosedBanner(clock: () => now)
                : ClosedBanner(tone: tone, clock: () => now),
          ),
        ),
      ),
    );
  }

  String opensAt(String clock) =>
      '${l10n.menuClosedOpensAt(clock)}\n${l10n.menuClosedOrderLater}';

  group('ClosedBanner', () {
    testWidgets('should show nothing when the restaurant is open', (
      tester,
    ) async {
      // Arrange
      now = DateTime(2026, 12, 12, 12);

      // Act
      await pump(tester, _loaded(hours: _hours));

      // Assert
      expect(find.byType(InlineAlert), findsNothing);
    });

    testWidgets('should show the title and the opens at line when closed '
        'by the hours', (tester) async {
      // Arrange + Act
      await pump(tester, _loaded(hours: _hours));

      // Assert
      expect(find.text(l10n.menuClosedTitle), findsOneWidget);
      expect(find.text(opensAt(l10n.timeAm('11:00'))), findsOneWidget);
    });

    testWidgets('should show the pm time when it opens after noon', (
      tester,
    ) async {
      // Arrange
      const hours = OpeningHours(opens: 13 * 60, closes: 23 * 60);

      // Act
      await pump(tester, _loaded(hours: hours));

      // Assert
      expect(find.text(opensAt(l10n.timePm('1:00'))), findsOneWidget);
    });

    testWidgets('should show the banner without the opens at line when '
        'closed by hand in the hours', (tester) async {
      // Arrange
      now = DateTime(2026, 12, 12, 12);

      // Act
      await pump(tester, _loaded(hours: _hours, closedNow: true));

      // Assert
      expect(find.text(l10n.menuClosedTitle), findsOneWidget);
      expect(find.text(l10n.menuClosedOrderLater), findsOneWidget);
    });

    testWidgets('should show the banner when closed by hand with no hours', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, _loaded(closedNow: true));

      // Assert
      expect(find.text(l10n.menuClosedTitle), findsOneWidget);
      expect(find.text(l10n.menuClosedOrderLater), findsOneWidget);
    });

    testWidgets('should draw the info moon alert when no tone is given', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, _loaded(hours: _hours));

      // Assert
      final alert = tester.widget<InlineAlert>(find.byType(InlineAlert));
      expect((alert.tone, alert.icon), (InlineAlertTone.info, HikaIcons.moon));
    });

    testWidgets('should draw the neutral moon alert when the tone is neutral', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, _loaded(hours: _hours), tone: InlineAlertTone.neutral);

      // Assert
      final alert = tester.widget<InlineAlert>(find.byType(InlineAlert));
      expect(
        (alert.tone, alert.icon),
        (InlineAlertTone.neutral, HikaIcons.moon),
      );
    });

    testWidgets('should show nothing when there are no hours and it is not '
        'closed by hand', (tester) async {
      // Arrange + Act
      await pump(tester, _loaded());

      // Assert
      expect(find.byType(InlineAlert), findsNothing);
    });

    for (final config in const <AppConfigState>[
      AppConfigInitial(),
      AppConfigLoading(),
    ]) {
      testWidgets('should show nothing when the config is '
          '${config.runtimeType}', (tester) async {
        // Arrange + Act
        await pump(tester, config);

        // Assert
        expect(find.byType(InlineAlert), findsNothing);
      });
    }

    testWidgets('should hide the banner on the minute tick when it opens', (
      tester,
    ) async {
      // Arrange
      now = DateTime(2026, 12, 12, 10, 59);
      await pump(tester, _loaded(hours: _hours));
      expect(find.byType(InlineAlert), findsOneWidget);

      // Act
      now = DateTime(2026, 12, 12, 11);
      await tester.pump(const Duration(minutes: 1));

      // Assert
      expect(find.byType(InlineAlert), findsNothing);
    });

    testWidgets('should show the banner on the minute tick when it closes', (
      tester,
    ) async {
      // Arrange
      now = DateTime(2026, 12, 13, 2, 59);
      await pump(tester, _loaded(hours: _hours));
      expect(find.byType(InlineAlert), findsNothing);

      // Act
      now = DateTime(2026, 12, 13, 3);
      await tester.pump(const Duration(minutes: 1));

      // Assert
      expect(find.text(opensAt(l10n.timeAm('11:00'))), findsOneWidget);
    });

    testWidgets('should show the banner on the minute tick when the last '
        'order passes', (tester) async {
      // Arrange
      now = DateTime(2026, 12, 13, 2, 29);
      await pump(tester, _loaded(hours: _hoursWithLastOrder));
      expect(find.byType(InlineAlert), findsNothing);

      // Act
      now = DateTime(2026, 12, 13, 2, 30);
      await tester.pump(const Duration(minutes: 1));

      // Assert
      expect(find.text(opensAt(l10n.timeAm('11:00'))), findsOneWidget);
    });

    testWidgets('should show nothing when it is the last call', (tester) async {
      // Arrange
      now = DateTime(2026, 12, 13, 1, 45);

      // Act
      await pump(tester, _loaded(hours: _hoursWithLastOrder));

      // Assert
      expect(find.byType(InlineAlert), findsNothing);
    });

    testWidgets('should show nothing when the kitchen is busy', (tester) async {
      // Arrange
      now = DateTime(2026, 12, 12, 12);

      // Act
      await pump(tester, _loaded(hours: _hours, kitchenBusy: true));

      // Assert
      expect(find.byType(InlineAlert), findsNothing);
    });
  });
}
