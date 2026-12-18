import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:file/memory.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_test/flutter_test.dart';

/// A disk cache with no network and no platform channels, for
/// `HikaNetworkImage` tests.
class FakeCacheManager extends Fake implements BaseCacheManager {
  /// Never answers: the image stays loading.
  FakeCacheManager.loading() : _bytes = null, _fails = false;

  /// Answers every url at once with [bytes] (see [pngBytes]).
  FakeCacheManager.loaded(Uint8List bytes) : _bytes = bytes, _fails = false;

  /// Answers every url at once with an error: the image fails.
  FakeCacheManager.failing() : _bytes = null, _fails = true;

  final Uint8List? _bytes;
  final bool _fails;

  /// How many times a file was asked for.
  int requests = 0;

  /// The keys dropped from the cache, in order.
  final removedKeys = <String>[];

  @override
  Stream<FileResponse> getFileStream(
    String url, {
    String? key,
    Map<String, String>? headers,
    bool withProgress = false,
  }) {
    requests++;
    if (_fails) {
      return Stream.error(const HttpExceptionWithStatus(404, 'Not found'));
    }
    final bytes = _bytes;
    if (bytes == null) return StreamController<FileResponse>().stream;
    final file = MemoryFileSystem().file('image.png')..writeAsBytesSync(bytes);
    return Stream.value(FileInfo(file, FileSource.Cache, DateTime(2100), url));
  }

  @override
  Future<void> removeFile(String key) async => removedKeys.add(key);
}

/// A cache that holds the photo at [url], already decoded into the image cache,
/// so a widget shows it on its first frame. Clear the image cache after the
/// test.
Future<FakeCacheManager> loadedPhotoCache(
  WidgetTester tester,
  String url,
) async {
  await tester.pumpWidget(const SizedBox());
  final context = tester.element(find.byType(SizedBox));
  final cache = await tester.runAsync(() async {
    final cache = FakeCacheManager.loaded(await pngBytes());
    await precacheImage(
      CachedNetworkImageProvider(url, cacheManager: cache),
      context,
    );
    return cache;
  });
  return cache!;
}

/// A 4 × 4 PNG. Real image work: call it inside `tester.runAsync`.
Future<Uint8List> pngBytes() async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawColor(const ui.Color(0xFFFF0000), ui.BlendMode.src);
  final image = await recorder.endRecording().toImage(4, 4);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return data!.buffer.asUint8List();
}
