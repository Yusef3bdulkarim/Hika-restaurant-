import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hika_app/core/router/app_routes.dart';
import 'package:hika_app/features/menu/domain/entities/menu_tile.dart';
import 'package:hika_app/features/menu/presentation/open_menu_tile.dart';

void main() {
  /// A page with one button that runs [open]; the menu shows its own address.
  Future<void> pumpAndTap(
    WidgetTester tester,
    void Function(BuildContext context) open,
  ) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: AppRoutes.home,
          builder: (context, _) => TextButton(
            onPressed: () => open(context),
            child: const Text('go'),
          ),
        ),
        GoRoute(
          path: AppRoutes.menu,
          name: AppRoutes.menuName,
          builder: (_, state) => Text('at ${state.uri}'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
  }

  group('openMenuTile', () {
    for (final (name, tile, address) in const [
      ('the menu top', MealsTile(soldOut: false), '/menu?category=__top__'),
      (
        'its section',
        CategoryTile(categoryId: 'pizza', name: 'بيتزا', soldOut: false),
        '/menu?category=pizza',
      ),
      ('the menu tab as it was', AllMenuTile(), '/menu'),
    ]) {
      testWidgets('should open $name when the tile is a ${tile.runtimeType}', (
        tester,
      ) async {
        await pumpAndTap(tester, (context) => openMenuTile(context, tile));

        expect(find.text('at $address'), findsOneWidget);
      });
    }
  });

  group('openMenuAt', () {
    testWidgets('should open the menu at the category when given its id', (
      tester,
    ) async {
      await pumpAndTap(tester, (context) => openMenuAt(context, 'crepe'));

      expect(find.text('at /menu?category=crepe'), findsOneWidget);
    });
  });
}
