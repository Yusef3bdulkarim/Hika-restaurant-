import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/app.dart';
import 'package:hika_app/core/config/flavor.dart';
import 'package:hika_app/core/di/injection.dart';
import 'package:hika_app/core/router/placeholder_page.dart';
import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
import 'package:hika_app/features/connectivity/presentation/bloc/connectivity_bloc.dart';
import 'package:mocktail/mocktail.dart';

class _MockAppConfigBloc extends Mock implements AppConfigBloc {
  @override
  AppConfigState get state => const AppConfigInitial();

  @override
  Stream<AppConfigState> get stream => const Stream.empty();

  @override
  Future<void> close() async {}
}

class _MockConnectivityBloc extends Mock implements ConnectivityBloc {
  @override
  ConnectivityState get state => const ConnectivityInitial();

  @override
  Stream<ConnectivityState> get stream => const Stream.empty();

  @override
  Future<void> close() async {}
}

void main() {
  group('App', () {
    setUp(() {
      sl
        ..registerLazySingleton<AppConfigBloc>(_MockAppConfigBloc.new)
        ..registerLazySingleton<ConnectivityBloc>(_MockConnectivityBloc.new);
    });

    tearDown(() => sl.reset());

    testWidgets('should start on placeholder page when app starts', (
      tester,
    ) async {
      await tester.pumpWidget(const App(flavor: Flavor.prod));
      await tester.pumpAndSettle();

      expect(find.byType(PlaceholderPage), findsOneWidget);
    });

    testWidgets('should render Arabic app title when app starts', (
      tester,
    ) async {
      await tester.pumpWidget(const App(flavor: Flavor.prod));
      await tester.pumpAndSettle();

      expect(find.text('هيكا'), findsOneWidget);
    });

    testWidgets('should lay out right-to-left when app starts', (tester) async {
      await tester.pumpWidget(const App(flavor: Flavor.prod));
      await tester.pumpAndSettle();

      final context = tester.element(find.byType(Scaffold));
      expect(Directionality.of(context), TextDirection.rtl);
    });

    testWidgets(
      'should provide AppConfigBloc and ConnectivityBloc when app starts',
      (tester) async {
        await tester.pumpWidget(const App(flavor: Flavor.prod));
        await tester.pumpAndSettle();

        final context = tester.element(find.byType(Scaffold));
        expect(context.read<AppConfigBloc>(), isA<AppConfigBloc>());
        expect(context.read<ConnectivityBloc>(), isA<ConnectivityBloc>());
      },
    );
  });
}
