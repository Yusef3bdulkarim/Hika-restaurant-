import 'dart:async';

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
import 'package:hika_app/features/home/presentation/widgets/home_alert.dart';

import '../../../../helpers/mock_app_config_bloc.dart';

/// 11:00 → 03:00, last order 02:30.
const _hours = OpeningHours(
  opens: 11 * 60,
  closes: 3 * 60,
  lastOrder: 2 * 60 + 30,
);

AppConfigState _loaded({bool closedNow = false, bool kitchenBusy = false}) =>
    AppConfigLoaded(
      AppConfig(
        minSupportedVersion: '1.0.0',
        latestVersion: '1.0.0',
        isUnderMaintenance: false,
        openingHours: _hours,
        closedNow: closedNow,
        kitchenBusy: kitchenBusy,
      ),
    );

void main() {
  final l10n = lookupAppLocalizations(const Locale('ar'));
  final lastCall = l10n.homeLastCall(l10n.timeAm('2:30'));

  /// The time the alert reads; tests move it before a timer tick.
  late DateTime now;

  setUp(() => now = DateTime(2026, 12, 17, 20));

  Future<void> pump(
    WidgetTester tester,
    AppConfigState config, {
    Stream<AppConfigState> changes = const Stream.empty(),
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: HikaTheme.light(),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: BlocProvider<AppConfigBloc>.value(
            value: mockAppConfigBloc(initial: config, changes: changes),
            child: HomeAlert(clock: () => now),
          ),
        ),
      ),
    );
  }

  /// The only alert on screen; fails when there are none or two.
  InlineAlert alert(WidgetTester tester) =>
      tester.widget<InlineAlert>(find.byType(InlineAlert));

  void expectAlert(
    WidgetTester tester, {
    required InlineAlertTone tone,
    required HikaIcons icon,
    required String title,
  }) {
    final shown = alert(tester);
    expect(
      (shown.tone, shown.icon, shown.title, shown.message),
      (tone, icon, title, null),
    );
  }

  group('HomeAlert', () {
    testWidgets('should show nothing when the restaurant is open', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, _loaded());

      // Assert
      expect(find.byType(InlineAlert), findsNothing);
      expect(tester.getSize(find.byType(HomeAlert)).height, 0);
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

    testWidgets('should say orders are for later when closed by the hours', (
      tester,
    ) async {
      // Arrange
      now = DateTime(2026, 12, 17, 10);

      // Act
      await pump(tester, _loaded());

      // Assert
      expectAlert(
        tester,
        tone: InlineAlertTone.info,
        icon: HikaIcons.moon,
        title: l10n.menuClosedOrderLater,
      );
    });

    testWidgets('should show the last order time when it is the last call', (
      tester,
    ) async {
      // Arrange
      now = DateTime(2026, 12, 18, 1, 45);

      // Act
      await pump(tester, _loaded());

      // Assert
      expectAlert(
        tester,
        tone: InlineAlertTone.warning,
        icon: HikaIcons.clock,
        title: lastCall,
      );
    });

    testWidgets('should say delivery takes longer when the kitchen is busy', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, _loaded(kitchenBusy: true));

      // Assert
      expectAlert(
        tester,
        tone: InlineAlertTone.warning,
        icon: HikaIcons.oven,
        title: l10n.homeKitchenBusy,
      );
    });

    testWidgets('should show only the last call when the kitchen is busy too', (
      tester,
    ) async {
      // Arrange
      now = DateTime(2026, 12, 18, 1, 45);

      // Act
      await pump(tester, _loaded(kitchenBusy: true));

      // Assert
      expect(alert(tester).title, lastCall);
    });

    testWidgets('should show only the closed alert when the kitchen is busy '
        'too', (tester) async {
      // Arrange + Act
      await pump(tester, _loaded(closedNow: true, kitchenBusy: true));

      // Assert
      expect(alert(tester).title, l10n.menuClosedOrderLater);
    });

    testWidgets('should show the last call when its first minute comes', (
      tester,
    ) async {
      // Arrange
      now = DateTime(2026, 12, 18, 1, 29);
      await pump(tester, _loaded());
      expect(find.byType(InlineAlert), findsNothing);

      // Act
      now = DateTime(2026, 12, 18, 1, 30);
      await tester.pump(const Duration(minutes: 1));

      // Assert
      expect(alert(tester).title, lastCall);
    });

    testWidgets('should turn from last call to closed when the last order '
        'minute comes', (tester) async {
      // Arrange
      now = DateTime(2026, 12, 18, 2, 29);
      await pump(tester, _loaded());
      expect(alert(tester).title, lastCall);

      // Act
      now = DateTime(2026, 12, 18, 2, 30);
      await tester.pump(const Duration(minutes: 1));

      // Assert
      expect(alert(tester).title, l10n.menuClosedOrderLater);
    });

    testWidgets('should show the busy alert when a new config turns it on', (
      tester,
    ) async {
      // Arrange
      final changes = StreamController<AppConfigState>();
      addTearDown(changes.close);
      await pump(tester, _loaded(), changes: changes.stream);

      // Act
      changes.add(_loaded(kitchenBusy: true));
      await tester.pump();
      await tester.pump();

      // Assert
      expect(alert(tester).title, l10n.homeKitchenBusy);
    });

    testWidgets('should keep the design margins around the alert', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, _loaded(kitchenBusy: true));

      // Assert
      final outer = tester.getRect(find.byType(HomeAlert));
      final inner = tester.getRect(find.byType(InlineAlert));
      expect(inner.left - outer.left, 16);
      expect(outer.right - inner.right, 16);
      expect(inner.top - outer.top, 12);
      expect(outer.bottom, inner.bottom);
    });
  });
}
