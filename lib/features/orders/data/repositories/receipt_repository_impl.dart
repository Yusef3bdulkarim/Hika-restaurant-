import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/result/api_result.dart';
import '../../domain/entities/receipt.dart';
import '../../domain/repositories/receipt_repository.dart';
import '../data_sources/receipt_picker_data_source.dart';
import '../data_sources/receipt_remote_data_source.dart';

/// Chooses the receipt picture, checks that the server will take it, and
/// uploads it.
class ReceiptRepositoryImpl implements ReceiptRepository {
  const ReceiptRepositoryImpl(this._picker, this._remote);

  final ReceiptPickerDataSource _picker;
  final ReceiptRemoteDataSource _remote;

  /// The greatest picture the Storage rule takes:
  /// `request.resource.size <= 5 * 1024 * 1024` in `storage.rules`.
  static const maxBytes = 5 * 1024 * 1024;

  static const _badPicture = ValidationFailure({'picture': 'bad'});

  @override
  Future<ApiResult<ReceiptPicture?>> pick(ReceiptSource source) =>
      _checked(() => _picker.pick(source));

  @override
  Future<ApiResult<ReceiptPicture?>> recoverLost() =>
      _checked(_picker.recoverLost);

  @override
  Future<bool> isStillThere(ReceiptPicture picture) =>
      File(picture.path).exists();

  /// A controller, not `async*`: a generator waiting in `await for` hears a
  /// cancel only at its next event, and a stalled upload sends none.
  @override
  Stream<ApiResult<double>> upload({
    required String uid,
    required String orderId,
    required String file,
    required ReceiptPicture picture,
  }) {
    final controller = StreamController<ApiResult<double>>();
    UploadTask? task;
    StreamSubscription<TaskSnapshot>? events;
    var isCancelled = false;
    var isOver = false;
    var sent = 0.0;

    void end([Failure? failure]) {
      if (isOver) return;
      isOver = true;
      if (failure != null) controller.add(ApiFailure(failure));
      unawaited(controller.close());
    }

    void onSnapshot(TaskSnapshot snapshot) {
      if (isOver) return;
      // A fraction never goes back: a retried chunk may count again from less.
      sent = max(sent, _fractionOf(snapshot));
      controller.add(ApiSuccess(sent));
      if (snapshot.state == TaskState.success) end();
    }

    Future<void> start() async {
      // The picture may be cleared by the phone (X15): putFile would fail on
      // a missing file with no clear code.
      final isThere = await isStillThere(picture);
      if (isCancelled) return;
      if (!isThere) return end(_badPicture);

      try {
        task = _remote.putReceipt(
          uid: uid,
          orderId: orderId,
          file: file,
          picture: picture,
        );
      } on FirebaseException catch (e) {
        return end(_uploadFailure(e));
      } on Exception {
        return end(const ServerFailure());
      }
      events = task!.snapshotEvents.listen(
        onSnapshot,
        onError: (Object error) => end(
          error is FirebaseException
              ? _uploadFailure(error)
              : const ServerFailure(),
        ),
        // Storage closed the events with no success: the picture is not there.
        onDone: () => end(const ServerFailure()),
      );
    }

    controller
      ..onListen = () {
        unawaited(start());
      }
      ..onCancel = () async {
        isCancelled = true;
        await events?.cancel();
        // Leaving the events alone does not stop the upload on the phone.
        final running = task;
        if (running == null || isOver) return;
        try {
          await running.cancel();
        } on Exception {
          // Nobody listens any more: there is no one to tell.
        }
      };
    return controller.stream;
  }

  /// The sent part of the picture, from 0 to 1. With no size yet (iOS gives
  /// 0 before the first bytes) it is 0.
  static double _fractionOf(TaskSnapshot snapshot) {
    final total = snapshot.totalBytes;
    if (total <= 0) return 0;
    return (snapshot.bytesTransferred / total).clamp(0.0, 1.0);
  }

  /// No connection until the retry time of `StorageProvider` is over:
  /// - Android: `retry-limit-exceeded` (the SDK turns a failed request,
  ///   HTTP code -2, into `ERROR_RETRY_LIMIT_EXCEEDED`).
  /// - iOS: `unknown` (the SDK turns an `NSURLErrorDomain` error into
  ///   `StorageError.unknown`), as for a callable in
  ///   `mapCallableException`.
  ///
  /// Anything else, the rule's `unauthorized` included, is a server failure.
  static Failure _uploadFailure(FirebaseException e) => switch (e.code) {
    'retry-limit-exceeded' => const NetworkFailure(),
    'unknown' when defaultTargetPlatform == TargetPlatform.iOS =>
      const NetworkFailure(),
    _ => const ServerFailure(),
  };

  /// The picture at the path that [choose] gives, once it was checked.
  Future<ApiResult<ReceiptPicture?>> _checked(
    Future<String?> Function() choose,
  ) async {
    final String? path;
    try {
      path = await choose();
    } on PlatformException catch (e) {
      return switch (e.code) {
        // A second tap while the picker is open: the first one goes on.
        'already_active' => const ApiSuccess(null),
        'camera_access_denied' => const ApiFailure(
          ValidationFailure({'camera': 'denied'}),
        ),
        _ => const ApiFailure(LaunchFailure()),
      };
    } on Exception {
      return const ApiFailure(LaunchFailure());
    }
    if (path == null) return const ApiSuccess(null);

    final type = await _wholeType(path);
    if (type == null) return const ApiFailure(_badPicture);
    return ApiSuccess(ReceiptPicture(path: path, type: type));
  }

  /// The type of the picture at [path], or null when the server would refuse
  /// it: another type, cut, or too big.
  ///
  /// The type comes from the first bytes, never from the name: for a picture
  /// it cannot open, `image_picker` on Android gives the original file back.
  static Future<ReceiptType?> _wholeType(String path) async {
    final Uint8List bytes;
    try {
      final file = File(path);
      if (await file.length() > maxBytes) return null;
      bytes = await file.readAsBytes();
    } on FileSystemException {
      return null;
    }
    final type = _typeOf(bytes);
    final isWhole = switch (type) {
      ReceiptType.jpeg => _isWholeJpeg(bytes),
      ReceiptType.png => _isWholePng(bytes),
      null => false,
    };
    return isWhole ? type : null;
  }

  static const _jpegStart = [0xFF, 0xD8, 0xFF];
  static const _pngSignature = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];

  static ReceiptType? _typeOf(Uint8List bytes) {
    if (_startsWith(bytes, _jpegStart)) return ReceiptType.jpeg;
    if (_startsWith(bytes, _pngSignature)) return ReceiptType.png;
    return null;
  }

  static bool _startsWith(Uint8List bytes, List<int> prefix) {
    if (bytes.length < prefix.length) return false;
    for (var i = 0; i < prefix.length; i++) {
      if (bytes[i] != prefix[i]) return false;
    }
    return true;
  }

  /// Walks the segments of the JPEG from its start to its end marker. A cut
  /// file has no end marker, or a segment that goes past the end.
  static bool _isWholeJpeg(Uint8List bytes) {
    var i = 2;
    var hasFrame = false;
    var hasScan = false;
    while (true) {
      if (i >= bytes.length || bytes[i] != 0xFF) return false;
      // A marker may be preceded by fill bytes (0xFF).
      while (i < bytes.length && bytes[i] == 0xFF) {
        i++;
      }
      if (i >= bytes.length) return false;
      final marker = bytes[i++];
      if (marker == _jpegEnd) return hasFrame && hasScan;
      if (_isStandaloneMarker(marker)) continue;
      if (marker == 0x00 || marker == 0xD8) return false;

      if (i + 2 > bytes.length) return false;
      final length = (bytes[i] << 8) | bytes[i + 1];
      if (length < 2 || i + length > bytes.length) return false;
      i += length;
      if (_isFrameMarker(marker)) hasFrame = true;
      if (marker != _jpegScan) continue;

      if (!hasFrame) return false;
      hasScan = true;
      i = _endOfScanData(bytes, i);
      if (i < 0) return false;
    }
  }

  static const _jpegEnd = 0xD9;
  static const _jpegScan = 0xDA;

  /// Restart markers and TEM stand alone, with no length after them.
  static bool _isStandaloneMarker(int marker) =>
      marker == 0x01 || (marker >= 0xD0 && marker <= 0xD7);

  /// SOF0 to SOF15, but not DHT (C4), JPG (C8) and DAC (CC).
  static bool _isFrameMarker(int marker) =>
      marker >= 0xC0 &&
      marker <= 0xCF &&
      marker != 0xC4 &&
      marker != 0xC8 &&
      marker != 0xCC;

  /// Where the marker after the scan data that starts at [start] is, or -1
  /// when the file ends first. In the data, 0xFF is followed by 0x00, a
  /// restart marker or more fill bytes.
  static int _endOfScanData(Uint8List bytes, int start) {
    var i = start;
    while (i + 1 < bytes.length) {
      if (bytes[i] != 0xFF) {
        i++;
        continue;
      }
      final next = bytes[i + 1];
      if (next == 0x00 || (next >= 0xD0 && next <= 0xD7)) {
        i += 2;
      } else if (next == 0xFF) {
        i++;
      } else {
        return i;
      }
    }
    return -1;
  }

  /// Walks the chunks of the PNG from the header to the end chunk, and checks
  /// the CRC of each one: a cut or broken file fails one of them.
  static bool _isWholePng(Uint8List bytes) {
    final view = ByteData.sublistView(bytes);
    var i = _pngSignature.length;
    var hasData = false;
    // A chunk is its length, type, data and CRC: 12 bytes with no data.
    while (i + 12 <= bytes.length) {
      final length = view.getUint32(i);
      if (length > bytes.length - i - 12) return false;
      final dataEnd = i + 8 + length;
      final type = String.fromCharCodes(bytes, i + 4, i + 8);
      if (i == _pngSignature.length && type != 'IHDR') return false;
      if (view.getUint32(dataEnd) != _crc32(bytes, i + 4, dataEnd)) {
        return false;
      }
      if (type == 'IEND') return hasData;
      if (type == 'IDAT') hasData = true;
      i = dataEnd + 4;
    }
    return false;
  }

  static final _crcTable = List<int>.generate(256, (n) {
    var c = n;
    for (var k = 0; k < 8; k++) {
      c = (c & 1) != 0 ? 0xEDB88320 ^ (c >>> 1) : c >>> 1;
    }
    return c;
  });

  /// The CRC-32 of the PNG standard, over [start] to [end] of [bytes].
  static int _crc32(Uint8List bytes, int start, int end) {
    var c = 0xFFFFFFFF;
    for (var i = start; i < end; i++) {
      c = _crcTable[(c ^ bytes[i]) & 0xFF] ^ (c >>> 8);
    }
    return c ^ 0xFFFFFFFF;
  }
}
