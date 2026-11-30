# design_system-02-02 — `HikaIcons` + `HikaIcon`

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- 118 icon files with string paths = typos and no autocomplete. We need typed access, the right color by default, and correct mirroring.

## Assumptions
- Default size 24 (design grid). Callers pass other sizes (e.g. 20 in icon buttons).
- Icons are decorative by default: the text or button next to them carries the meaning. A standalone icon passes `semanticLabel`.

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `enum HikaIcons` with fields (file, `directional`) | Class of `static const String` paths | Enum = closed set, `values` for the gallery and the "all files exist" test; data (mirroring) lives with the icon | Adding an icon = one enum line + 2 files |
| Mirror when **LTR** (`Transform.flip`) | Mirror in RTL (as first planned) | Assets are drawn for RTL (found in 02-01) | If a future icon is drawn LTR-first, it needs its own flag |
| Default color from `IconTheme` | Fixed `textPrimary` | Buttons and nav set `IconTheme` → icons follow with zero code (like Material `Icon`) | Outside any theme it falls back to Flutter's default |
| `ColorFilter.mode(color, srcIn)` | Rewrite SVG colors | One-color icons: `srcIn` paints every drawn pixel the tint; masks keep the holes | Multi-color icons wouldn't work (none exist) |
| `excludeFromSemantics` unless labelled | Always announce | Screen readers would read "image" next to every button label | Must remember the label on icon-only buttons (04 `HikaIconButton` will require it) |

## Thinking steps
1. Turn file names into camelCase enum values; flag the 3 «بيتعكس» icons.
2. Widget = SVG + tint + size + semantics + mirroring.
3. Test behavior through the real `SvgPicture` props (filter, asset name, semantics), not internals.
4. Mutation check: swap LTR ↔ RTL → 2 tests fail ✔.
5. Gallery: every icon Regular + Fill, colors as in `M1-Icons`; overflow test extended with `Icons`.

## Files
- `lib/core/widgets/hika_icon.dart` — enum + widget.
- `lib/core/dev/design_gallery/asset_sections.dart` — `IconsSection`.
- `lib/core/dev/design_gallery/design_gallery_page.dart` — adds the section.
- `test/core/widgets/hika_icon_test.dart` — 8 tests.
- `test/core/dev/design_gallery/design_gallery_page_test.dart` — `Icons` added.

## Principles & patterns
- **Enhanced enums** — values carrying data + getters — overkill when the set is open (e.g. icons from a server).
- **Inherit context defaults (`IconTheme`)** — parent decides, child follows — overkill if the widget is only ever used one way.
- **Accessibility by default** — decorative unless told otherwise.

## Tests
- `should have an asset file for every icon and variant` — catches an enum entry with a missing / misspelled file.
- `should mirror icon when icon is directional and direction is ltr` / `should not mirror … rtl` / `… not directional` — the 3 mirroring cases.
- `should use IconTheme color when no color is given` / `should use given color when color is given`.
- `should load fill asset when filled is true`.
- `should be excluded from semantics when no label is given`.
- Not tested: pixel output → gallery + device.

## Quiz
1. Why does `back` mirror in LTR and not in RTL in this project?
2. What does `BlendMode.srcIn` do with the icon's own color?
3. Why default to `IconTheme.of(context).color` instead of `textPrimary`?
4. What would a screen reader say for a decorative icon without `excludeFromSemantics`?
5. What does the "every asset exists" test protect against that the compiler can't?

## Diff
<!-- Code + tests only (no docs, no generated l10n). Backfilled from commit(s): 17f65b6 6b1ed6d. -->

### 17f65b6 — feat(design-system): add HikaIcon widget and icons gallery section

````diff
diff --git a/lib/core/dev/design_gallery/asset_sections.dart b/lib/core/dev/design_gallery/asset_sections.dart
new file mode 100644
index 0000000..7ac5044
--- /dev/null
+++ b/lib/core/dev/design_gallery/asset_sections.dart
@@ -0,0 +1,57 @@
+import 'package:flutter/material.dart';
+
+import '../../theme/hika_spacing.dart';
+import '../../theme/theme_context.dart';
+import '../../widgets/hika_icon.dart';
+import 'gallery_section.dart';
+
+/// Every icon: Regular in textPrimary, Fill in primary (as in M1-Icons).
+class IconsSection extends StatelessWidget {
+  const IconsSection({super.key});
+
+  @override
+  Widget build(BuildContext context) {
+    return GallerySection(
+      title: 'Icons',
+      child: Wrap(
+        spacing: HikaSpacing.sm,
+        runSpacing: HikaSpacing.md,
+        children: [for (final icon in HikaIcons.values) _IconTile(icon)],
+      ),
+    );
+  }
+}
+
+class _IconTile extends StatelessWidget {
+  const _IconTile(this.icon);
+
+  final HikaIcons icon;
+
+  @override
+  Widget build(BuildContext context) {
+    return SizedBox(
+      width: 2 * HikaSpacing.xxxl,
+      child: Column(
+        children: [
+          Row(
+            mainAxisAlignment: MainAxisAlignment.center,
+            children: [
+              HikaIcon(icon, color: context.colors.textPrimary),
+              const SizedBox(width: HikaSpacing.xs),
+              HikaIcon(icon, filled: true, color: context.colors.primary),
+            ],
+          ),
+          const SizedBox(height: HikaSpacing.xs),
+          Text(
+            icon.name,
+            maxLines: 1,
+            overflow: TextOverflow.ellipsis,
+            style: context.textStyles.micro.copyWith(
+              color: context.colors.textSecondary,
+            ),
+          ),
+        ],
+      ),
+    );
+  }
+}
diff --git a/lib/core/dev/design_gallery/design_gallery_page.dart b/lib/core/dev/design_gallery/design_gallery_page.dart
index b3f10f0..98d994f 100644
--- a/lib/core/dev/design_gallery/design_gallery_page.dart
+++ b/lib/core/dev/design_gallery/design_gallery_page.dart
@@ -1,6 +1,7 @@
 import 'package:flutter/material.dart';
 
 import '../../theme/hika_spacing.dart';
+import 'asset_sections.dart';
 import 'token_sections.dart';
 
 /// Dev-only page that shows every token and component with all its states.
@@ -21,6 +22,7 @@ class DesignGalleryPage extends StatelessWidget {
           SpacingSection(),
           RadiiSection(),
           ShadowsSection(),
+          IconsSection(),
         ],
       ),
     );
diff --git a/lib/core/widgets/hika_icon.dart b/lib/core/widgets/hika_icon.dart
new file mode 100644
index 0000000..8602127
--- /dev/null
+++ b/lib/core/widgets/hika_icon.dart
@@ -0,0 +1,110 @@
+import 'package:flutter/material.dart';
+import 'package:flutter_svg/flutter_svg.dart';
+
+/// Every Hika icon (source: design `M1-Icons`). Each has a Regular and a Fill file.
+enum HikaIcons {
+  addressHome('address_home'),
+  back('back', directional: true),
+  bell('bell'),
+  branch('branch'),
+  calendar('calendar'),
+  camera('camera'),
+  cart('cart'),
+  cash('cash'),
+  chat('chat'),
+  chevronDown('chevron_down'),
+  clear('clear'),
+  clock('clock'),
+  close('close'),
+  copy('copy'),
+  delivery('delivery'),
+  discountTag('discount_tag'),
+  edit('edit'),
+  envelope('envelope'),
+  error('error'),
+  eye('eye'),
+  eyeOff('eye_off'),
+  gallery('gallery'),
+  gift('gift'),
+  heart('heart'),
+  help('help'),
+  home('home'),
+  info('info'),
+  lock('lock'),
+  logout('logout', directional: true),
+  menu('menu'),
+  minus('minus'),
+  mobileWallet('mobile_wallet'),
+  moon('moon'),
+  more('more'),
+  myLocation('my_location'),
+  offers('offers'),
+  offline('offline'),
+  orderBag('order_bag'),
+  orders('orders'),
+  oven('oven'),
+  phone('phone'),
+  pin('pin'),
+  plus('plus'),
+  points('points'),
+  profile('profile'),
+  receipt('receipt'),
+  refresh('refresh'),
+  search('search'),
+  seeAll('see_all', directional: true),
+  settings('settings'),
+  star('star'),
+  success('success'),
+  tier('tier'),
+  transfer('transfer'),
+  trash('trash'),
+  upload('upload'),
+  wallet('wallet'),
+  warning('warning'),
+  work('work');
+
+  const HikaIcons(this._file, {this.directional = false});
+
+  final String _file;
+
+  /// Points a way (back, see all, logout). Drawn for RTL, mirrored in LTR.
+  final bool directional;
+
+  String get regularAsset => 'assets/icons/ic_$_file.svg';
+  String get fillAsset => 'assets/icons/ic_${_file}_fill.svg';
+}
+
+/// Draws a [HikaIcons] tinted with [color], or the `IconTheme` color.
+/// Decorative unless [semanticLabel] is given.
+class HikaIcon extends StatelessWidget {
+  const HikaIcon(
+    this.icon, {
+    this.filled = false,
+    this.size = 24,
+    this.color,
+    this.semanticLabel,
+    super.key,
+  });
+
+  final HikaIcons icon;
+  final bool filled;
+  final double size;
+  final Color? color;
+  final String? semanticLabel;
+
+  @override
+  Widget build(BuildContext context) {
+    final tint = color ?? IconTheme.of(context).color!;
+    final picture = SvgPicture.asset(
+      filled ? icon.fillAsset : icon.regularAsset,
+      width: size,
+      height: size,
+      colorFilter: ColorFilter.mode(tint, BlendMode.srcIn),
+      semanticsLabel: semanticLabel,
+      excludeFromSemantics: semanticLabel == null,
+    );
+    final mirror =
+        icon.directional && Directionality.of(context) == TextDirection.ltr;
+    return mirror ? Transform.flip(flipX: true, child: picture) : picture;
+  }
+}
diff --git a/test/core/dev/design_gallery/design_gallery_page_test.dart b/test/core/dev/design_gallery/design_gallery_page_test.dart
index fe1df03..9fd548d 100644
--- a/test/core/dev/design_gallery/design_gallery_page_test.dart
+++ b/test/core/dev/design_gallery/design_gallery_page_test.dart
@@ -5,7 +5,7 @@ import 'package:hika_app/core/theme/hika_theme.dart';
 
 void main() {
   group('DesignGalleryPage', () {
-    const sections = ['Colors', 'Type', 'Spacing', 'Radii', 'Shadows'];
+    const sections = ['Colors', 'Type', 'Spacing', 'Radii', 'Shadows', 'Icons'];
 
     // Smallest and largest supported widths, at the largest supported font scale.
     for (final width in [360.0, 430.0]) {
diff --git a/test/core/widgets/hika_icon_test.dart b/test/core/widgets/hika_icon_test.dart
new file mode 100644
index 0000000..e8b8ad8
--- /dev/null
+++ b/test/core/widgets/hika_icon_test.dart
@@ -0,0 +1,119 @@
+import 'dart:io';
+
+import 'package:flutter/material.dart';
+import 'package:flutter_svg/flutter_svg.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/widgets/hika_icon.dart';
+
+void main() {
+  Future<void> pumpIcon(
+    WidgetTester tester,
+    HikaIcon icon, {
+    TextDirection direction = TextDirection.rtl,
+    Color iconThemeColor = const Color(0xFF000001),
+  }) => tester.pumpWidget(
+    Directionality(
+      textDirection: direction,
+      child: IconTheme(
+        data: IconThemeData(color: iconThemeColor),
+        child: icon,
+      ),
+    ),
+  );
+
+  SvgPicture picture(WidgetTester tester) =>
+      tester.widget<SvgPicture>(find.byType(SvgPicture));
+
+  Finder flip() => find.descendant(
+    of: find.byType(HikaIcon),
+    matching: find.byType(Transform),
+  );
+
+  group('HikaIcons', () {
+    test('should have an asset file for every icon and variant', () {
+      for (final icon in HikaIcons.values) {
+        expect(File(icon.regularAsset).existsSync(), isTrue, reason: icon.name);
+        expect(File(icon.fillAsset).existsSync(), isTrue, reason: icon.name);
+      }
+    });
+  });
+
+  group('HikaIcon', () {
+    testWidgets(
+      'should mirror icon when icon is directional and direction is ltr',
+      (tester) async {
+        await pumpIcon(
+          tester,
+          const HikaIcon(HikaIcons.back),
+          direction: TextDirection.ltr,
+        );
+
+        expect(flip(), findsOneWidget);
+      },
+    );
+
+    testWidgets(
+      'should not mirror icon when icon is directional and direction is rtl',
+      (tester) async {
+        await pumpIcon(tester, const HikaIcon(HikaIcons.back));
+
+        expect(flip(), findsNothing);
+      },
+    );
+
+    testWidgets('should not mirror icon when icon is not directional', (
+      tester,
+    ) async {
+      await pumpIcon(
+        tester,
+        const HikaIcon(HikaIcons.search),
+        direction: TextDirection.ltr,
+      );
+
+      expect(flip(), findsNothing);
+    });
+
+    testWidgets('should use IconTheme color when no color is given', (
+      tester,
+    ) async {
+      const themeColor = Color(0xFF123456);
+
+      await pumpIcon(
+        tester,
+        const HikaIcon(HikaIcons.home),
+        iconThemeColor: themeColor,
+      );
+
+      expect(
+        picture(tester).colorFilter,
+        const ColorFilter.mode(themeColor, BlendMode.srcIn),
+      );
+    });
+
+    testWidgets('should use given color when color is given', (tester) async {
+      const given = Color(0xFF654321);
+
+      await pumpIcon(tester, const HikaIcon(HikaIcons.home, color: given));
+
+      expect(
+        picture(tester).colorFilter,
+        const ColorFilter.mode(given, BlendMode.srcIn),
+      );
+    });
+
+    testWidgets('should load fill asset when filled is true', (tester) async {
+      await pumpIcon(tester, const HikaIcon(HikaIcons.home, filled: true));
+
+      final loader = picture(tester).bytesLoader as SvgAssetLoader;
+      expect(loader.assetName, HikaIcons.home.fillAsset);
+    });
+
+    testWidgets('should be excluded from semantics when no label is given', (
+      tester,
+    ) async {
+      await pumpIcon(tester, const HikaIcon(HikaIcons.home));
+
+      expect(picture(tester).excludeFromSemantics, isTrue);
+    });
+  });
+}
````

### 6b1ed6d — test(design-system): address assets review nits (only this task's files)

````diff
diff --git a/test/core/widgets/hika_icon_test.dart b/test/core/widgets/hika_icon_test.dart
index e8b8ad8..7ba8909 100644
--- a/test/core/widgets/hika_icon_test.dart
+++ b/test/core/widgets/hika_icon_test.dart
@@ -36,6 +36,21 @@ void main() {
         expect(File(icon.fillAsset).existsSync(), isTrue, reason: icon.name);
       }
     });
+
+    test('should have an enum value for every icon file', () {
+      final files = Directory('assets/icons')
+          .listSync()
+          .map((f) => 'assets/icons/${f.uri.pathSegments.last}')
+          .toSet();
+      final fromEnum = {
+        for (final icon in HikaIcons.values) ...[
+          icon.regularAsset,
+          icon.fillAsset,
+        ],
+      };
+
+      expect(files, fromEnum);
+    });
   });
 
   group('HikaIcon', () {
@@ -90,6 +105,21 @@ void main() {
       );
     });
 
+    testWidgets(
+      'should render with fallback color when no IconTheme is above',
+      (tester) async {
+        await tester.pumpWidget(
+          const Directionality(
+            textDirection: TextDirection.rtl,
+            child: HikaIcon(HikaIcons.home),
+          ),
+        );
+
+        expect(tester.takeException(), isNull);
+        expect(picture(tester).colorFilter, isNotNull);
+      },
+    );
+
     testWidgets('should use given color when color is given', (tester) async {
       const given = Color(0xFF654321);
 
````
