import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/router/app_routes.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_system_bars.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/utils/formatters.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/hika_logo.dart';
import 'package:hika_app/core/widgets/hika_pressable.dart';
import 'package:hika_app/features/app_config/domain/entities/app_config.dart';
import 'package:hika_app/features/app_config/domain/entities/opening_hours.dart';
import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
import 'package:hika_app/features/auth/domain/entities/app_user.dart';
import 'package:hika_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:hika_app/features/home/presentation/widgets/home_header.dart';

import '../../../../helpers/mock_app_config_bloc.dart';
import '../../../../helpers/system_bars.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

/// Open 11:00 → 03:00.
AppConfigState _config({bool closedNow = false, int? freeDeliveryMinOrder}) =>
    AppConfigLoaded(
      AppConfig(
        minSupportedVersion: '1.0.0',
        latestVersion: '1.0.0',
        isUnderMaintenance: false,
        openingHours: const OpeningHours(opens: 11 * 60, closes: 3 * 60),
        closedNow: closedNow,
        freeDeliveryMinOrder: freeDeliveryMinOrder,
      ),
    );

AuthState _signedIn([String? name]) =>
    AuthSignedIn(AppUser(uid: 'u1', hasProfile: true, name: name));

void main() {
  const colors = HikaColors.light;
  const statusBar = 40.0;
  final l10n = lookupAppLocalizations(const Locale('ar'));
  final delivery = l10n.offersFreeDelivery(l10n.money(300));
  final pill = find.byType(HikaPressable);
  final logo = find.byType(HikaLogoBadge);

  /// The time the header reads; tests move it before a timer tick.
  late DateTime now;

  setUp(() => now = DateTime(2026, 12, 17, 20));

  /// The header over a long page on a 375 screen with a 40 status bar.
  Future<void> pump(
    WidgetTester tester, {
    AuthState auth = const AuthGuest(),
    AppConfigState config = const AppConfigInitial(),
    double textScale = 1,
    double width = 375,
  }) async {
    tester.view
      ..physicalSize = Size(width, 812)
      ..devicePixelRatio = 1
      ..padding = const FakeViewPadding(top: statusBar)
      ..viewPadding = const FakeViewPadding(top: statusBar);
    addTearDown(tester.view.reset);
    final authBloc = _MockAuthBloc();
    whenListen(authBloc, const Stream<AuthState>.empty(), initialState: auth);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => Scaffold(
            body: CustomScrollView(
              slivers: [
                ...homeHeaderSlivers(clock: () => now),
                const SliverToBoxAdapter(child: SizedBox(height: 3000)),
              ],
            ),
          ),
        ),
        GoRoute(
          path: AppRoutes.search,
          name: AppRoutes.searchName,
          builder: (context, state) => const Text('search page'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: authBloc),
          BlocProvider<AppConfigBloc>.value(
            value: mockAppConfigBloc(initial: config),
          ),
        ],
        child: MaterialApp.router(
          theme: HikaTheme.light(),
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
        ),
      ),
    );
    await tester.pump();
  }

  group('homeHeaderSlivers', () {
    group('greeting', () {
      testWidgets('should welcome a guest with no hour', (tester) async {
        // Arrange + Act
        await pump(tester);

        // Assert
        expect(find.text('أهلا بك'), findsOneWidget);
      });

      testWidgets('should greet with the first name only', (tester) async {
        // Arrange + Act
        await pump(tester, auth: _signedIn('أحمد محمد علي'));

        // Assert
        expect(find.text('مساء الخير أحمد'), findsOneWidget);
      });

      testWidgets('should greet with the name in the morning', (tester) async {
        // Arrange
        now = DateTime(2026, 12, 17, 9);

        // Act
        await pump(tester, auth: _signedIn('أحمد محمد'));

        // Assert
        expect(find.text('صباح الخير أحمد'), findsOneWidget);
      });

      testWidgets('should greet with the name before the phone step', (
        tester,
      ) async {
        // Arrange + Act
        await pump(
          tester,
          auth: const AuthNeedsPhone(
            AppUser(uid: 'u1', hasProfile: false, name: 'أحمد'),
          ),
        );

        // Assert
        expect(find.text('مساء الخير أحمد'), findsOneWidget);
      });

      for (final (hour, text) in [(9, 'صباح الخير'), (20, 'مساء الخير')]) {
        testWidgets('should show «$text» alone when the account has no name', (
          tester,
        ) async {
          // Arrange
          now = DateTime(2026, 12, 17, hour);

          // Act
          await pump(tester, auth: _signedIn());

          // Assert
          expect(find.text(text), findsOneWidget);
        });
      }

      testWidgets('should change at noon while on screen', (tester) async {
        // Arrange
        now = DateTime(2026, 12, 17, 11, 59);
        await pump(tester, auth: _signedIn());

        // Act
        now = DateTime(2026, 12, 17, 12);
        await tester.pump(const Duration(minutes: 1));

        // Assert
        expect(find.text('مساء الخير'), findsOneWidget);
      });

      testWidgets('should be read as a heading', (tester) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(tester);

        // Assert
        expect(
          tester.getSemantics(find.text('أهلا بك')),
          isSemantics(label: 'أهلا بك', isHeader: true),
        );
        semantics.dispose();
      });
    });

    group('line under the greeting', () {
      testWidgets('should show the free delivery when open and the offer is '
          'on', (tester) async {
        // Arrange + Act
        await pump(tester, config: _config(freeDeliveryMinOrder: 300));

        // Assert
        expect(
          tester.widget<Text>(find.text(delivery)).style!.color,
          colors.onPrimary,
        );
        expect(find.textContaining('مغلق'), findsNothing);
      });

      testWidgets('should center the greeting on the logo when the offer is '
          'off', (tester) async {
        // Arrange + Act
        await pump(tester, config: _config());

        // Assert
        expect(find.textContaining('توصيل'), findsNothing);
        expect(
          tester.getCenter(find.text('أهلا بك')).dy,
          closeTo(tester.getCenter(logo).dy, 2),
        );
      });

      testWidgets('should show the closed chip alone with the opening time '
          'when closed by the hours', (tester) async {
        // Arrange
        now = DateTime(2026, 12, 17, 9);

        // Act
        await pump(tester, config: _config(freeDeliveryMinOrder: 300));

        // Assert
        final time = l10n.timeAm('11:00');
        expect(find.text('مغلق الآن نفتح $time'), findsOneWidget);
        expect(find.text(delivery), findsNothing);
        final icons = tester.widgetList<HikaIcon>(find.byType(HikaIcon));
        expect(icons.map((i) => i.icon), contains(HikaIcons.moon));
      });

      testWidgets('should show no hour when closed by hand', (tester) async {
        // Arrange + Act
        await pump(tester, config: _config(closedNow: true));

        // Assert
        expect(find.text('مغلق الآن'), findsOneWidget);
      });

      testWidgets('should show nothing when there is no config', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester);

        // Assert: the greeting and the search text.
        expect(find.byType(Text), findsNWidgets(2));
      });

      testWidgets('should close on its own at the closing time', (
        tester,
      ) async {
        // Arrange
        now = DateTime(2026, 12, 17, 2, 59);
        await pump(tester, config: _config(freeDeliveryMinOrder: 300));

        // Act
        now = DateTime(2026, 12, 17, 3);
        await tester.pump(const Duration(minutes: 1));

        // Assert
        expect(find.textContaining('مغلق الآن'), findsOneWidget);
      });
    });

    group('search pill', () {
      testWidgets('should open the Search page when tapped', (tester) async {
        // Arrange
        await pump(tester);

        // Act
        await tester.tap(pill);
        await tester.pumpAndSettle();

        // Assert
        expect(find.text('search page'), findsOneWidget);
      });

      testWidgets('should be one button of at least 48 and not a field', (
        tester,
      ) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(tester);

        // Assert
        expect(tester.getSize(pill).height, 48);
        expect(find.byType(EditableText), findsNothing);
        expect(
          tester.getSemantics(find.bySemanticsLabel('البحث في القائمة')),
          isSemantics(
            label: 'البحث في القائمة',
            isButton: true,
            hasTapAction: true,
          ),
        );
        semantics.dispose();
      });
    });

    group('scroll', () {
      testWidgets('should start under the status bar with the pill below the '
          'greeting', (tester) async {
        // Arrange + Act
        await pump(tester);

        // Assert
        expect(tester.getRect(logo).top, statusBar + 4 + 2);
        expect(
          tester.getRect(pill).top,
          greaterThan(tester.getRect(logo).bottom),
        );
      });

      testWidgets('should keep only the strip and the pill when scrolled', (
        tester,
      ) async {
        // Arrange
        await pump(tester);

        // Act
        await tester.drag(find.byType(CustomScrollView), const Offset(0, -900));
        await tester.pumpAndSettle();

        // Assert
        expect(tester.getRect(pill).top, statusBar + 4);
        expect(logo.hitTestable(), findsNothing);
        final strip = tester.renderObject<RenderBox>(
          find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
        );
        expect(strip.localToGlobal(Offset.zero), Offset.zero);
        expect(strip.size, const Size(375, statusBar));
      });
    });

    group('status bar', () {
      testWidgets('should ask for light icons, scrolled too', (tester) async {
        // Arrange
        await pump(tester);
        final atTop = SystemChrome.latestStyle;

        // Act
        await tester.drag(find.byType(CustomScrollView), const Offset(0, -900));
        await tester.pumpAndSettle();

        // Assert
        expect(systemBarStyle(tester), HikaSystemBars.onPrimary);
        expect(atTop?.statusBarIconBrightness, Brightness.light);
        expect(
          SystemChrome.latestStyle?.statusBarIconBrightness,
          Brightness.light,
        );
      });

      testWidgets('should be red behind the status bar', (tester) async {
        // Arrange + Act
        await pump(tester);

        // Assert
        final strip = tester.widget<ColoredBox>(
          find.descendant(
            of: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
            matching: find.byType(ColoredBox),
          ),
        );
        expect(strip.color, colors.primary);
      });
    });

    testWidgets('should grow and cut nothing at 130 % on a narrow screen', (
      tester,
    ) async {
      // Arrange
      now = DateTime(2026, 12, 17, 9);

      // Act
      await pump(
        tester,
        auth: _signedIn('عبد الرحمن محمد'),
        config: _config(),
        textScale: 1.3,
        width: 320,
      );

      // Assert
      expect(tester.takeException(), isNull);
      final chip = tester.getRect(find.textContaining('مغلق الآن'));
      expect(chip.bottom, lessThan(tester.getRect(pill).top));
      final chipText = tester.renderObject<RenderParagraph>(
        find.descendant(
          of: find.textContaining('مغلق الآن'),
          matching: find.byType(RichText),
        ),
      );
      expect(chipText.didExceedMaxLines, isFalse);
    });
  });
}
