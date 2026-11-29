# design_system-07-06 — `cached_network_image` + `HikaNetworkImage` loading and loaded

## Problem
- Menu photos come from the network and have a white bg (design `M1-Images`): they must sit on a `surface` box with a `border`, show a skeleton in the same shape while loading, then fade in over 200 ms
- They must be cached on disk (menu photos repeat on every screen)

## Assumptions
- Default shape = rounded `md` (the card, the most common place)
- No photo (`url == null`) shows only the `surfaceMuted` shape for now, and a failed load shows only the empty frame: the icon, name, text and retry are task 07-07. Not silent, just not finished
- No `semantic` / exclude param yet (the plan listed one): nothing uses it until `CategoryCircle` (07-08), which shows the name under the circle and will need to hide the photo
- The skeleton fades out over the same 200 ms the photo fades in (crossfade; the package default is 1000 ms)
- The gallery uses one public Wikimedia Commons photo (checked: 200, jpeg). Offline = failed frame

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `cached_network_image` 4.0.7 (latest, approved in `00-architecture.md`) | `Image.network` | disk cache, placeholder + error builders, fade built in | brings `sqflite` + `path_provider` (plugins), so the macOS registrant changes |
| `flutter_cache_manager` as a **regular** dependency (plan said dev) | dev only | `lib` names `BaseCacheManager` in the test seam; `cached_network_image` does not export it, and the lint forbids importing an undeclared package | one more line in `dependencies` (it was already in the app as a transitive) |
| `file` as a dev dependency | real temp files | `FileInfo` needs a `package:file` `File`; `MemoryFileSystem` = no disk, deterministic | one dev package |
| `@visibleForTesting cacheManager` param | cache manager registered in `get_it` | smallest seam; the default stays the package cache | the param is public (marked for tests) |
| Frame built in `imageBuilder` | frame around the whole `CachedNetworkImage` | the white box must appear only when loaded (the skeleton has no border), and the builder output sits inside the package fade | a second `Image` resolves the same provider (from the image cache, sync) |
| `sealed class HikaImageShape` (`HikaImageRounded`, `HikaImageCircle`) | `bool circle` + `radius` | radius only makes sense for rounded; `switch` must handle every shape | 2 tiny classes |
| One `ShapeBorder` for paint and clip (`ShapeDecoration` + `ShapeBorderClipper`) | `BoxDecoration` + `ClipRRect` / `ClipOval` | one `switch` gives the outline for both, no drift | none real |
| Photos precached in tests (`precacheImage` in `runAsync`) | let the widget load and wait with delays | decode is real async work; precache makes the first frame show the photo, no sleeps | loaded tests skip the fade (fade is tested by config) |

## Thinking steps
1. Read `M1-Images`: sizes, white bg rule, skeleton shape, 200 fade
2. Read the package source: `ImageLoader` calls `cacheManager.getFileStream`, then `file.readAsBytes()` and decodes → that is the test seam
3. Read `OctoImage`: `imageBuilder` output is inside the fade; placeholder fade-in defaults to zero
4. Build: `SizedBox.expand` (parent sets size) → skeleton (`HikaShimmer` + `SkeletonBox` / `.circle`) → framed photo
5. Reduced motion → `Duration.zero` fades
6. Add the `imageOff` icon now (07-07 needs it): `gallery` + the slash from `offline`; fill = gallery fill with a gap cut for the slash
7. Gallery `Images` section + overflow test entry
8. Tests, then 10 mutations, each caught

## Files
- `pubspec.yaml` / `pubspec.lock` — `cached_network_image`, `flutter_cache_manager`, dev `file`
- `lib/core/widgets/hika_network_image.dart` — shapes + widget
- `lib/core/widgets/hika_icon.dart`, `assets/icons/ic_image_off(_fill).svg` — new icon
- `lib/core/dev/design_gallery/media_sections.dart` — `ImagesSection` (card, circle, 4:3)
- `lib/core/dev/design_gallery/design_gallery_page.dart` — section added
- `macos/Flutter/GeneratedPluginRegistrant.swift` — `sqflite` plugin (generated)
- `test/helpers/fake_cache_manager.dart` — `FakeCacheManager.loading()` / `.loaded(bytes)`, `pngBytes()`
- `test/core/widgets/hika_network_image_test.dart` — 8 tests
- `test/core/widgets/hika_icon_test.dart` — parse test for the hand-written icon
- `test/core/dev/design_gallery/design_gallery_page_test.dart` — `Images` in the section list

## Principles & patterns
- **Test seam (injection by param)** — `cacheManager`; overkill for a widget with no IO
- **Fake over mock** — `Fake implements BaseCacheManager` overrides only `getFileStream`; any other call throws, so the test shows what the widget really uses
- **Sealed class + exhaustive `switch`** — shapes; overkill with one shape
- **Parent owns size** — the widget fills its box, so cards decide sizes (E3 / E4)

## Tests
- `should show a skeleton in the same shape while loading` — rounded skeleton 156 × 156, radius `md`, no photo yet
- `should show a circle skeleton while loading when shape is circle` — extra (not in plan): the circle path of the skeleton
- `should show the image on a surface box with a border when loaded` — white bg rule
- `should keep the inset around the image` — photo rect = box deflated by 10
- `should clip to a circle when shape is circle` — clip + frame are circles
- `should fade the image in over base` / `should show the image at once when animations are disabled` — fade duration config (the fade itself is the package's)
- `should read the name when the image is loaded` — image node with the item name
- `should load the image off icon` — hand-written SVG parses at 24 × 24
- Not tested here: no photo / failed / retry (07-07); real network (needs a device)

## Quiz
1. Why is `flutter_cache_manager` a regular dependency even though only tests pass a cache manager?
2. Why does the frame live in `imageBuilder` and not around the whole widget?
3. What would break if the tests waited for the decode with `Future.delayed` instead of precaching?
4. Why does `FakeCacheManager` extend `Fake` and not `Mock`?
5. When would you register a cache manager in `get_it` instead of passing it as a param?

## Diff
````diff
diff --git a/lib/core/dev/design_gallery/design_gallery_page.dart b/lib/core/dev/design_gallery/design_gallery_page.dart
index 2bdeb7b..832b5f2 100644
--- a/lib/core/dev/design_gallery/design_gallery_page.dart
+++ b/lib/core/dev/design_gallery/design_gallery_page.dart
@@ -5,6 +5,7 @@ import 'asset_sections.dart';
 import 'control_sections.dart';
 import 'feedback_sections.dart';
 import 'input_sections.dart';
+import 'media_sections.dart';
 import 'navigation_sections.dart';
 import 'selection_sections.dart';
 import 'token_sections.dart';
@@ -46,6 +47,7 @@ class DesignGalleryPage extends StatelessWidget {
           StatesSection(),
           StatusViewSection(),
           NavigationSection(),
+          ImagesSection(),
         ],
       ),
     );
diff --git a/lib/core/dev/design_gallery/media_sections.dart b/lib/core/dev/design_gallery/media_sections.dart
new file mode 100644
index 0000000..810559a
--- /dev/null
+++ b/lib/core/dev/design_gallery/media_sections.dart
@@ -0,0 +1,63 @@
+import 'package:flutter/material.dart';
+
+import '../../theme/hika_radii.dart';
+import '../../theme/hika_spacing.dart';
+import '../../widgets/hika_network_image.dart';
+import 'gallery_section.dart';
+
+/// Network images in the 3 shapes the app uses (`M1-Images`): card 1:1,
+/// category circle, item details 4:3. Needs the network: offline it shows
+/// the failed frame.
+class ImagesSection extends StatelessWidget {
+  const ImagesSection({super.key});
+
+  /// Public sample photo, gallery only (Wikimedia Commons).
+  static const _sampleUrl =
+      'https://upload.wikimedia.org/wikipedia/commons/a/a3/Eq_it-na_pizza-margherita_sep2005_sml.jpg';
+  static const _name = 'بيتزا مارجريتا';
+
+  @override
+  Widget build(BuildContext context) {
+    return const GallerySection(
+      title: 'Images',
+      child: Column(
+        crossAxisAlignment: CrossAxisAlignment.stretch,
+        spacing: HikaSpacing.md,
+        children: [
+          Wrap(
+            spacing: HikaSpacing.md,
+            runSpacing: HikaSpacing.md,
+            crossAxisAlignment: WrapCrossAlignment.center,
+            children: [
+              SizedBox.square(
+                dimension: 156,
+                child: HikaNetworkImage(
+                  url: _sampleUrl,
+                  name: _name,
+                  inset: 10,
+                ),
+              ),
+              SizedBox.square(
+                dimension: 64,
+                child: HikaNetworkImage(
+                  url: _sampleUrl,
+                  name: _name,
+                  shape: HikaImageCircle(),
+                  inset: 3,
+                ),
+              ),
+            ],
+          ),
+          AspectRatio(
+            aspectRatio: 4 / 3,
+            child: HikaNetworkImage(
+              url: _sampleUrl,
+              name: _name,
+              shape: HikaImageRounded(HikaRadii.lg),
+            ),
+          ),
+        ],
+      ),
+    );
+  }
+}
diff --git a/lib/core/widgets/hika_icon.dart b/lib/core/widgets/hika_icon.dart
index f27ab3d..9d42bec 100644
--- a/lib/core/widgets/hika_icon.dart
+++ b/lib/core/widgets/hika_icon.dart
@@ -30,6 +30,7 @@ enum HikaIcons {
   heart('heart'),
   help('help'),
   home('home'),
+  imageOff('image_off'),
   info('info'),
   lock('lock'),
   logout('logout', directional: true),
diff --git a/lib/core/widgets/hika_network_image.dart b/lib/core/widgets/hika_network_image.dart
new file mode 100644
index 0000000..3ef92a8
--- /dev/null
+++ b/lib/core/widgets/hika_network_image.dart
@@ -0,0 +1,132 @@
+import 'package:cached_network_image/cached_network_image.dart';
+import 'package:flutter/material.dart';
+import 'package:flutter_cache_manager/flutter_cache_manager.dart';
+
+import '../theme/hika_motion.dart';
+import '../theme/hika_radii.dart';
+import '../theme/theme_context.dart';
+import 'skeleton.dart';
+
+/// The outline of a [HikaNetworkImage].
+sealed class HikaImageShape {
+  const HikaImageShape();
+}
+
+/// A rounded box: card 1:1 (`md`), item details 4:3 (`lg`), cart.
+final class HikaImageRounded extends HikaImageShape {
+  const HikaImageRounded([this.radius = HikaRadii.md]);
+
+  final double radius;
+}
+
+/// A circle: category (64).
+final class HikaImageCircle extends HikaImageShape {
+  const HikaImageCircle();
+}
+
+/// A menu photo from the network (design `M1-Images`), cached on disk.
+///
+/// Fills the box its parent gives (the card sets the size). Photos have a
+/// white bg, so a loaded photo always sits on a `surface` box with a
+/// `border`, [inset] from its edge, `contain`, clipped to [shape].
+/// While loading: a shining skeleton in the same shape, then the photo fades
+/// in over `base` (at once with reduced motion). Screen readers hear [name].
+class HikaNetworkImage extends StatelessWidget {
+  const HikaNetworkImage({
+    required this.url,
+    required this.name,
+    this.shape = const HikaImageRounded(),
+    this.inset = 0,
+    @visibleForTesting this.cacheManager,
+    super.key,
+  });
+
+  /// Null when the item has no photo.
+  final String? url;
+
+  /// The item name: the photo's spoken label.
+  final String name;
+  final HikaImageShape shape;
+
+  /// Space between the box edge and the photo (card 10, category 3).
+  final double inset;
+
+  /// Null = the package's default disk cache.
+  final BaseCacheManager? cacheManager;
+
+  @override
+  Widget build(BuildContext context) {
+    final c = context.colors;
+    final url = this.url;
+    final fade = MediaQuery.disableAnimationsOf(context)
+        ? Duration.zero
+        : HikaMotion.base;
+
+    return SizedBox.expand(
+      child: url == null
+          // No photo: the muted shape (icon and name come with the empty
+          // state, task 07-07).
+          ? DecoratedBox(
+              decoration: ShapeDecoration(
+                color: c.surfaceMuted,
+                shape: _outline(),
+              ),
+            )
+          : CachedNetworkImage(
+              imageUrl: url,
+              cacheManager: cacheManager,
+              fadeInDuration: fade,
+              fadeOutDuration: fade,
+              placeholder: (context, _) => _skeleton(),
+              imageBuilder: (context, image) => _framed(
+                context,
+                Image(image: image, fit: BoxFit.contain, semanticLabel: name),
+              ),
+              // A failed photo keeps the frame (icon, text and retry come
+              // with the failed state, task 07-07).
+              errorWidget: (context, _, _) => _framed(context, null),
+            ),
+    );
+  }
+
+  ShapeBorder _outline({BorderSide side = BorderSide.none}) => switch (shape) {
+    HikaImageRounded(:final radius) => RoundedRectangleBorder(
+      borderRadius: BorderRadius.circular(radius),
+      side: side,
+    ),
+    HikaImageCircle() => CircleBorder(side: side),
+  };
+
+  Widget _skeleton() => HikaShimmer(
+    child: LayoutBuilder(
+      builder: (context, box) => switch (shape) {
+        HikaImageRounded(:final radius) => SkeletonBox(
+          width: box.maxWidth,
+          height: box.maxHeight,
+          radius: radius,
+        ),
+        HikaImageCircle() => Center(
+          child: SkeletonBox.circle(size: box.biggest.shortestSide),
+        ),
+      },
+    ),
+  );
+
+  /// The white box with its border, and [photo] clipped to the shape inside.
+  Widget _framed(BuildContext context, Widget? photo) {
+    final c = context.colors;
+    final outline = _outline(side: BorderSide(color: c.border));
+    return DecoratedBox(
+      decoration: ShapeDecoration(color: c.surface, shape: outline),
+      child: photo == null
+          ? null
+          : ClipPath(
+              clipper: ShapeBorderClipper(shape: _outline()),
+              child: Padding(
+                padding: EdgeInsets.all(inset),
+                child: SizedBox.expand(child: photo),
+              ),
+            ),
+    );
+  }
+}
diff --git a/test/core/dev/design_gallery/design_gallery_page_test.dart b/test/core/dev/design_gallery/design_gallery_page_test.dart
index 3df6364..5066062 100644
--- a/test/core/dev/design_gallery/design_gallery_page_test.dart
+++ b/test/core/dev/design_gallery/design_gallery_page_test.dart
@@ -31,6 +31,7 @@ void main() {
       'States',
       'Status view',
       'Navigation',
+      'Images',
     ];
 
     // Smallest and largest supported widths, at the largest supported font scale.
diff --git a/test/core/widgets/hika_icon_test.dart b/test/core/widgets/hika_icon_test.dart
index b3891ef..1b8315c 100644
--- a/test/core/widgets/hika_icon_test.dart
+++ b/test/core/widgets/hika_icon_test.dart
@@ -67,6 +67,23 @@ void main() {
         info.picture.dispose();
       }
     });
+
+    testWidgets('should load the image off icon', (tester) async {
+      // Hand-written from `M1-Images` (not from the icon export).
+      for (final asset in [
+        HikaIcons.imageOff.regularAsset,
+        HikaIcons.imageOff.fillAsset,
+      ]) {
+        // Act
+        final info = await tester.runAsync(
+          () => vg.loadPicture(SvgAssetLoader(asset), null),
+        );
+
+        // Assert
+        expect(info!.size, const Size(24, 24), reason: asset);
+        info.picture.dispose();
+      }
+    });
   });
 
   group('HikaIcon', () {
diff --git a/test/core/widgets/hika_network_image_test.dart b/test/core/widgets/hika_network_image_test.dart
new file mode 100644
index 0000000..2254692
--- /dev/null
+++ b/test/core/widgets/hika_network_image_test.dart
@@ -0,0 +1,256 @@
+import 'package:cached_network_image/cached_network_image.dart';
+import 'package:flutter/material.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/l10n/generated/app_localizations.dart';
+import 'package:hika_app/core/theme/hika_colors.dart';
+import 'package:hika_app/core/theme/hika_motion.dart';
+import 'package:hika_app/core/theme/hika_radii.dart';
+import 'package:hika_app/core/theme/hika_theme.dart';
+import 'package:hika_app/core/widgets/hika_network_image.dart';
+import 'package:hika_app/core/widgets/skeleton.dart';
+
+import '../../helpers/fake_cache_manager.dart';
+
+void main() {
+  const colors = HikaColors.light;
+  const url = 'https://example.com/pizza.png';
+  const name = 'بيتزا تونة';
+  const size = 156.0;
+
+  // Loaded photos stay in the image cache; each test starts empty.
+  tearDown(() {
+    PaintingBinding.instance.imageCache
+      ..clear()
+      ..clearLiveImages();
+  });
+
+  /// Pumps [image] in a [size] box.
+  Future<void> pump(
+    WidgetTester tester,
+    HikaNetworkImage image, {
+    bool disableAnimations = false,
+  }) => tester.pumpWidget(
+    MaterialApp(
+      theme: HikaTheme.light(),
+      locale: const Locale('ar'),
+      localizationsDelegates: AppLocalizations.localizationsDelegates,
+      supportedLocales: AppLocalizations.supportedLocales,
+      home: MediaQuery(
+        data: MediaQueryData(disableAnimations: disableAnimations),
+        child: Center(
+          child: SizedBox.square(dimension: size, child: image),
+        ),
+      ),
+    ),
+  );
+
+  /// A cache that holds the photo, already decoded into the image cache, so
+  /// the widget shows it on its first frame.
+  Future<FakeCacheManager> loadedCache(WidgetTester tester) async {
+    await tester.pumpWidget(const SizedBox());
+    final context = tester.element(find.byType(SizedBox));
+    final cache = await tester.runAsync(() async {
+      final cache = FakeCacheManager.loaded(await pngBytes());
+      await precacheImage(
+        CachedNetworkImageProvider(url, cacheManager: cache),
+        context,
+      );
+      return cache;
+    });
+    return cache!;
+  }
+
+  Finder photo() =>
+      find.byWidgetPredicate((w) => w is Image && w.semanticLabel == name);
+
+  ShapeDecoration frame(WidgetTester tester) =>
+      tester
+              .widget<DecoratedBox>(
+                find.ancestor(of: photo(), matching: find.byType(DecoratedBox)),
+              )
+              .decoration
+          as ShapeDecoration;
+
+  group('HikaNetworkImage', () {
+    testWidgets('should show a skeleton in the same shape while loading', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        HikaNetworkImage(
+          url: url,
+          name: name,
+          cacheManager: FakeCacheManager.loading(),
+        ),
+      );
+
+      // Assert
+      final skeleton = tester.widget<SkeletonBox>(find.byType(SkeletonBox));
+      expect(
+        (skeleton.width, skeleton.height, skeleton.radius),
+        (size, size, HikaRadii.md),
+      );
+      expect(photo(), findsNothing);
+    });
+
+    testWidgets(
+      'should show a circle skeleton while loading when shape is circle',
+      (tester) async {
+        // Arrange + Act
+        await pump(
+          tester,
+          HikaNetworkImage(
+            url: url,
+            name: name,
+            shape: const HikaImageCircle(),
+            cacheManager: FakeCacheManager.loading(),
+          ),
+        );
+
+        // Assert
+        expect(
+          tester.getSize(find.byType(SkeletonBox)),
+          const Size(size, size),
+        );
+        expect(
+          find.descendant(
+            of: find.byType(SkeletonBox),
+            matching: find.byWidgetPredicate(
+              (w) =>
+                  w is DecoratedBox &&
+                  (w.decoration as BoxDecoration).shape == BoxShape.circle,
+            ),
+          ),
+          findsOneWidget,
+        );
+      },
+    );
+
+    testWidgets(
+      'should show the image on a surface box with a border when loaded',
+      (tester) async {
+        // Arrange
+        final cache = await loadedCache(tester);
+
+        // Act
+        await pump(
+          tester,
+          HikaNetworkImage(url: url, name: name, cacheManager: cache),
+        );
+
+        // Assert
+        expect(photo(), findsOneWidget);
+        expect(frame(tester).color, colors.surface);
+        expect(
+          frame(tester).shape,
+          RoundedRectangleBorder(
+            borderRadius: BorderRadius.circular(HikaRadii.md),
+            side: BorderSide(color: colors.border),
+          ),
+        );
+      },
+    );
+
+    testWidgets('should keep the inset around the image', (tester) async {
+      // Arrange
+      final cache = await loadedCache(tester);
+
+      // Act
+      await pump(
+        tester,
+        HikaNetworkImage(url: url, name: name, inset: 10, cacheManager: cache),
+      );
+
+      // Assert
+      final box = tester.getRect(find.byType(HikaNetworkImage));
+      expect(tester.getRect(photo()), box.deflate(10));
+    });
+
+    testWidgets('should clip to a circle when shape is circle', (tester) async {
+      // Arrange
+      final cache = await loadedCache(tester);
+
+      // Act
+      await pump(
+        tester,
+        HikaNetworkImage(
+          url: url,
+          name: name,
+          shape: const HikaImageCircle(),
+          cacheManager: cache,
+        ),
+      );
+
+      // Assert
+      final clip = tester.widget<ClipPath>(
+        find.ancestor(of: photo(), matching: find.byType(ClipPath)),
+      );
+      expect((clip.clipper! as ShapeBorderClipper).shape, const CircleBorder());
+      expect(
+        frame(tester).shape,
+        CircleBorder(side: BorderSide(color: colors.border)),
+      );
+    });
+
+    testWidgets('should fade the image in over base', (tester) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        HikaNetworkImage(
+          url: url,
+          name: name,
+          cacheManager: FakeCacheManager.loading(),
+        ),
+      );
+
+      // Assert
+      final image = tester.widget<CachedNetworkImage>(
+        find.byType(CachedNetworkImage),
+      );
+      expect(image.fadeInDuration, HikaMotion.base);
+    });
+
+    testWidgets('should show the image at once when animations are disabled', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        HikaNetworkImage(
+          url: url,
+          name: name,
+          cacheManager: FakeCacheManager.loading(),
+        ),
+        disableAnimations: true,
+      );
+
+      // Assert
+      final image = tester.widget<CachedNetworkImage>(
+        find.byType(CachedNetworkImage),
+      );
+      expect(image.fadeInDuration, Duration.zero);
+    });
+
+    testWidgets('should read the name when the image is loaded', (
+      tester,
+    ) async {
+      // Arrange
+      final semantics = tester.ensureSemantics();
+      final cache = await loadedCache(tester);
+
+      // Act
+      await pump(
+        tester,
+        HikaNetworkImage(url: url, name: name, cacheManager: cache),
+      );
+
+      // Assert
+      expect(
+        tester.getSemantics(photo()),
+        isSemantics(label: name, isImage: true),
+      );
+      semantics.dispose();
+    });
+  });
+}
diff --git a/test/helpers/fake_cache_manager.dart b/test/helpers/fake_cache_manager.dart
new file mode 100644
index 0000000..7ede973
--- /dev/null
+++ b/test/helpers/fake_cache_manager.dart
@@ -0,0 +1,42 @@
+import 'dart:async';
+import 'dart:typed_data';
+import 'dart:ui' as ui;
+
+import 'package:file/memory.dart';
+import 'package:flutter_cache_manager/flutter_cache_manager.dart';
+import 'package:flutter_test/flutter_test.dart';
+
+/// A disk cache with no network and no platform channels, for
+/// `HikaNetworkImage` tests.
+class FakeCacheManager extends Fake implements BaseCacheManager {
+  /// Never answers: the image stays loading.
+  FakeCacheManager.loading() : _bytes = null;
+
+  /// Answers every url at once with [bytes] (see [pngBytes]).
+  FakeCacheManager.loaded(Uint8List bytes) : _bytes = bytes;
+
+  final Uint8List? _bytes;
+
+  @override
+  Stream<FileResponse> getFileStream(
+    String url, {
+    String? key,
+    Map<String, String>? headers,
+    bool withProgress = false,
+  }) {
+    final bytes = _bytes;
+    if (bytes == null) return StreamController<FileResponse>().stream;
+    final file = MemoryFileSystem().file('image.png')..writeAsBytesSync(bytes);
+    return Stream.value(FileInfo(file, FileSource.Cache, DateTime(2100), url));
+  }
+}
+
+/// A 4 × 4 PNG. Real image work: call it inside `tester.runAsync`.
+Future<Uint8List> pngBytes() async {
+  final recorder = ui.PictureRecorder();
+  ui.Canvas(recorder).drawColor(const ui.Color(0xFFFF0000), ui.BlendMode.src);
+  final image = await recorder.endRecording().toImage(4, 4);
+  final data = await image.toByteData(format: ui.ImageByteFormat.png);
+  image.dispose();
+  return data!.buffer.asUint8List();
+}
````
