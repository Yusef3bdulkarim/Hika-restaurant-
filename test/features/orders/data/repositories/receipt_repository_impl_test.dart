import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/orders/data/data_sources/receipt_picker_data_source.dart';
import 'package:hika_app/features/orders/data/data_sources/receipt_remote_data_source.dart';
import 'package:hika_app/features/orders/data/repositories/receipt_repository_impl.dart';
import 'package:hika_app/features/orders/domain/entities/receipt.dart';
import 'package:mocktail/mocktail.dart';

class _MockReceiptPickerDataSource extends Mock
    implements ReceiptPickerDataSource {}

class _MockReceiptRemoteDataSource extends Mock
    implements ReceiptRemoteDataSource {}

class _MockUploadTask extends Mock implements UploadTask {}

class _MockTaskSnapshot extends Mock implements TaskSnapshot {}

/// A 2 × 2 baseline JPEG.
final _jpeg = base64Decode(
  '/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAYEBQYFBAYGBQYHBwYIChAKCgkJChQODwwQFxQYGBcU'
  'FhYaHSUfGhsjHBYWICwgIyYnKSopGR8tMC0oMCUoKSj/2wBDAQcHBwoIChMKChMoGhYaKCgoKCgo'
  'KCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCj/wAARCAACAAIDASIA'
  'AhEBAxEB/8QAHwAAAQUBAQEBAQEAAAAAAAAAAAECAwQFBgcICQoL/8QAtRAAAgEDAwIEAwUFBAQA'
  'AAF9AQIDAAQRBRIhMUEGE1FhByJxFDKBkaEII0KxwRVS0fAkM2JyggkKFhcYGRolJicoKSo0NTY3'
  'ODk6Q0RFRkdISUpTVFVWV1hZWmNkZWZnaGlqc3R1dnd4eXqDhIWGh4iJipKTlJWWl5iZmqKjpKWm'
  'p6ipqrKztLW2t7i5usLDxMXGx8jJytLT1NXW19jZ2uHi4+Tl5ufo6erx8vP09fb3+Pn6/8QAHwEA'
  'AwEBAQEBAQEBAQAAAAAAAAECAwQFBgcICQoL/8QAtREAAgECBAQDBAcFBAQAAQJ3AAECAxEEBSEx'
  'BhJBUQdhcRMiMoEIFEKRobHBCSMzUvAVYnLRChYkNOEl8RcYGRomJygpKjU2Nzg5OkNERUZHSElK'
  'U1RVVldYWVpjZGVmZ2hpanN0dXZ3eHl6goOEhYaHiImKkpOUlZaXmJmaoqOkpaanqKmqsrO0tba3'
  'uLm6wsPExcbHyMnK0tPU1dbX2Nna4uPk5ebn6Onq8vP09fb3+Pn6/9oADAMBAAIRAxEAPwDgKKKK'
  '+eP2E//Z',
);

/// A 16 × 16 progressive JPEG: many scans, with tables between them.
final _progressiveJpeg = base64Decode(
  '/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAYEBQYFBAYGBQYHBwYIChAKCgkJChQODwwQFxQYGBcU'
  'FhYaHSUfGhsjHBYWICwgIyYnKSopGR8tMC0oMCUoKSj/2wBDAQcHBwoIChMKChMoGhYaKCgoKCgo'
  'KCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCj/wgARCAAQABADASIA'
  'AhEBAxEB/8QAFQABAQAAAAAAAAAAAAAAAAAABQb/xAAVAQEBAAAAAAAAAAAAAAAAAAABAv/aAAwD'
  'AQACEAMQAAABlGmGqP/EABYQAAMAAAAAAAAAAAAAAAAAAAADBP/aAAgBAQABBQJU4qcVOKnP/8QA'
  'FhEBAQEAAAAAAAAAAAAAAAAABQAx/9oACAEDAQE/ASkcv//EABYRAAMAAAAAAAAAAAAAAAAAAAAD'
  'BP/aAAgBAgEBPwF9x//EABQQAQAAAAAAAAAAAAAAAAAAACD/2gAIAQEABj8CH//EABcQAAMBAAAA'
  'AAAAAAAAAAAAAAAhMWH/2gAIAQEAAT8hmjMmiaP/2gAMAwEAAgADAAAAEK//xAAVEQEBAAAAAAAA'
  'AAAAAAAAAAAAUf/aAAgBAwEBPxCp/8QAFhEAAwAAAAAAAAAAAAAAAAAAACEx/9oACAECAQE/EKM/'
  '/8QAFxABAQEBAAAAAAAAAAAAAAAAAPExwf/aAAgBAQABPxCCw5QUF//Z',
);

/// A 48 × 16 JPEG with a restart marker after every block row.
final _restartJpeg = base64Decode(
  '/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAYEBQYFBAYGBQYHBwYIChAKCgkJChQODwwQFxQYGBcU'
  'FhYaHSUfGhsjHBYWICwgIyYnKSopGR8tMC0oMCUoKSj/2wBDAQcHBwoIChMKChMoGhYaKCgoKCgo'
  'KCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCj/wAARCAAQADADASIA'
  'AhEBAxEB/8QAHwAAAQUBAQEBAQEAAAAAAAAAAAECAwQFBgcICQoL/8QAtRAAAgEDAwIEAwUFBAQA'
  'AAF9AQIDAAQRBRIhMUEGE1FhByJxFDKBkaEII0KxwRVS0fAkM2JyggkKFhcYGRolJicoKSo0NTY3'
  'ODk6Q0RFRkdISUpTVFVWV1hZWmNkZWZnaGlqc3R1dnd4eXqDhIWGh4iJipKTlJWWl5iZmqKjpKWm'
  'p6ipqrKztLW2t7i5usLDxMXGx8jJytLT1NXW19jZ2uHi4+Tl5ufo6erx8vP09fb3+Pn6/8QAHwEA'
  'AwEBAQEBAQEBAQAAAAAAAAECAwQFBgcICQoL/8QAtREAAgECBAQDBAcFBAQAAQJ3AAECAxEEBSEx'
  'BhJBUQdhcRMiMoEIFEKRobHBCSMzUvAVYnLRChYkNOEl8RcYGRomJygpKjU2Nzg5OkNERUZHSElK'
  'U1RVVldYWVpjZGVmZ2hpanN0dXZ3eHl6goOEhYaHiImKkpOUlZaXmJmaoqOkpaanqKmqsrO0tba3'
  'uLm6wsPExcbHyMnK0tPU1dbX2Nna4uPk5ebn6Onq8vP09fb3+Pn6/90ABAAB/9oADAMBAAIRAxEA'
  'PwDxuDw7/sfpWhB4d/2P0r1SDw70+T9K0IPDvT5P0r1ameeZ8fguI9tT/9DzqDw70+T9K0IPDvT5'
  'P0r1WDw7/sfpWhB4d/2P0rWpnnmTguI9tT//0eag8O/7H6VoQeHf9j9K9Vg8O/7H6Vfg8O/7H6Vy'
  '1M88z6zBcR7an//Z',
);

/// A 2 × 2 PNG.
final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAIAAAACCAIAAAD91JpzAAAAEklEQVR4nGM8ISfHwMDAxAAGAA0E'
  'AQijE05aAAAAAElFTkSuQmCC',
);

/// The start of a HEIC file: its `ftyp` box.
final _heic = Uint8List.fromList([
  ...[0x00, 0x00, 0x00, 0x18],
  ...ascii.encode('ftypheic'),
  ...[0x00, 0x00, 0x00, 0x00],
  ...ascii.encode('mif1heic'),
  ...List.filled(64, 0),
]);

/// [_jpeg] grown to exactly [size] bytes with comment segments after its
/// start marker. A segment holds at most 65535 bytes after its marker.
Uint8List _jpegOfSize(int size) {
  final out = BytesBuilder()..add(_jpeg.sublist(0, 2));
  var left = size - _jpeg.length;
  while (left > 0) {
    var segment = min(left, 65537);
    // The last segment needs its 4 bytes of marker and length.
    if (left - segment > 0 && left - segment < 4) segment -= 4;
    final length = segment - 2;
    out
      ..add([0xFF, 0xFE, length >> 8, length & 0xFF])
      ..add(Uint8List(length - 2));
    left -= segment;
  }
  out.add(_jpeg.sublist(2));
  return out.toBytes();
}

void main() {
  const badPicture = ApiFailure<ReceiptPicture?>(
    ValidationFailure({'picture': 'bad'}),
  );

  late _MockReceiptPickerDataSource dataSource;
  late _MockReceiptRemoteDataSource remote;
  late ReceiptRepositoryImpl repository;
  late Directory folder;

  setUp(() {
    dataSource = _MockReceiptPickerDataSource();
    remote = _MockReceiptRemoteDataSource();
    repository = ReceiptRepositoryImpl(dataSource, remote);
    folder = Directory.systemTemp.createTempSync('receipt_test');
  });

  tearDown(() {
    folder.deleteSync(recursive: true);
  });

  /// Writes [bytes] as [name] and makes the gallery choose it.
  String choose(String name, List<int> bytes) {
    final path = '${folder.path}${Platform.pathSeparator}$name';
    File(path).writeAsBytesSync(bytes);
    when(() => dataSource.pick(ReceiptSource.gallery))
        .thenAnswer((_) async => path);
    return path;
  }

  Future<ApiResult<ReceiptPicture?>> pickGallery() =>
      repository.pick(ReceiptSource.gallery);

  group('ReceiptRepositoryImpl', () {
    group('pick', () {
      test('should return a JPEG when the file is a whole JPEG', () async {
        // Arrange
        final path = choose('receipt.jpg', _jpeg);

        // Act
        final result = await pickGallery();

        // Assert
        expect(
          result,
          ApiSuccess<ReceiptPicture?>(
            ReceiptPicture(path: path, type: ReceiptType.jpeg),
          ),
        );
      });

      test('should return a PNG when the file is a whole PNG', () async {
        // Arrange
        final path = choose('receipt.png', _png);

        // Act
        final result = await pickGallery();

        // Assert
        expect(
          result,
          ApiSuccess<ReceiptPicture?>(
            ReceiptPicture(path: path, type: ReceiptType.png),
          ),
        );
      });

      test('should return a PNG when a PNG is named jpg', () async {
        // Arrange
        final path = choose('receipt.jpg', _png);

        // Act
        final result = await pickGallery();

        // Assert
        expect(
          result,
          ApiSuccess<ReceiptPicture?>(
            ReceiptPicture(path: path, type: ReceiptType.png),
          ),
        );
      });

      test('should return a JPEG when the JPEG is progressive', () async {
        // Arrange
        final path = choose('receipt.jpg', _progressiveJpeg);

        // Act
        final result = await pickGallery();

        // Assert
        expect(
          result,
          ApiSuccess<ReceiptPicture?>(
            ReceiptPicture(path: path, type: ReceiptType.jpeg),
          ),
        );
      });

      test('should return a JPEG when the JPEG has restart markers', () async {
        // Arrange
        final path = choose('receipt.jpg', _restartJpeg);

        // Act
        final result = await pickGallery();

        // Assert
        expect(
          result,
          ApiSuccess<ReceiptPicture?>(
            ReceiptPicture(path: path, type: ReceiptType.jpeg),
          ),
        );
      });

      test('should refuse the picture when it is HEIC', () async {
        // Arrange
        choose('receipt.jpg', _heic);

        // Act
        final result = await pickGallery();

        // Assert
        expect(result, badPicture);
      });

      test('should refuse the picture when it is a text file', () async {
        // Arrange
        choose('receipt.jpg', utf8.encode('not a picture'));

        // Act
        final result = await pickGallery();

        // Assert
        expect(result, badPicture);
      });

      test('should refuse the picture when the file is empty', () async {
        // Arrange
        choose('receipt.jpg', const []);

        // Act
        final result = await pickGallery();

        // Assert
        expect(result, badPicture);
      });

      test(
        'should refuse the picture when a JPEG is cut in the middle',
        () async {
          // Arrange
          choose('receipt.jpg', _jpeg.sublist(0, _jpeg.length ~/ 2));

          // Act
          final result = await pickGallery();

          // Assert
          expect(result, badPicture);
        },
      );

      test(
        'should refuse the picture when a JPEG has lost its end marker',
        () async {
          // Arrange
          choose('receipt.jpg', _jpeg.sublist(0, _jpeg.length - 2));

          // Act
          final result = await pickGallery();

          // Assert
          expect(result, badPicture);
        },
      );

      test(
        'should refuse the picture when a PNG has lost its end chunk',
        () async {
          // Arrange
          choose('receipt.png', _png.sublist(0, _png.length - 12));

          // Act
          final result = await pickGallery();

          // Assert
          expect(result, badPicture);
        },
      );

      test('should refuse the picture when a PNG chunk is broken', () async {
        // Arrange
        final broken = Uint8List.fromList(_png);
        broken[45] ^= 0xFF;
        choose('receipt.png', broken);

        // Act
        final result = await pickGallery();

        // Assert
        expect(result, badPicture);
      });

      test('should return the picture when it is exactly 5 MB', () async {
        // Arrange
        final path = choose(
          'receipt.jpg',
          _jpegOfSize(ReceiptRepositoryImpl.maxBytes),
        );

        // Act
        final result = await pickGallery();

        // Assert
        expect(File(path).lengthSync(), 5 * 1024 * 1024);
        expect(
          result,
          ApiSuccess<ReceiptPicture?>(
            ReceiptPicture(path: path, type: ReceiptType.jpeg),
          ),
        );
      });

      test('should refuse the picture when it is one byte over 5 MB', () async {
        // Arrange
        final path = choose(
          'receipt.jpg',
          _jpegOfSize(ReceiptRepositoryImpl.maxBytes + 1),
        );

        // Act
        final result = await pickGallery();

        // Assert
        expect(File(path).lengthSync(), 5 * 1024 * 1024 + 1);
        expect(result, badPicture);
      });

      test('should refuse the picture when the file is gone', () async {
        // Arrange
        final path = choose('receipt.jpg', _jpeg);
        File(path).deleteSync();

        // Act
        final result = await pickGallery();

        // Assert
        expect(result, badPicture);
      });

      test(
        'should return null when the picker is closed without one',
        () async {
          // Arrange
          when(() => dataSource.pick(ReceiptSource.camera))
              .thenAnswer((_) async => null);

          // Act
          final result = await repository.pick(ReceiptSource.camera);

          // Assert
          expect(result, const ApiSuccess<ReceiptPicture?>(null));
        },
      );

      test('should return null when the picker is already open', () async {
        // Arrange
        when(() => dataSource.pick(ReceiptSource.gallery))
            .thenThrow(PlatformException(code: 'already_active'));

        // Act
        final result = await pickGallery();

        // Assert
        expect(result, const ApiSuccess<ReceiptPicture?>(null));
      });

      test(
        'should say the camera is denied when its access is refused',
        () async {
          // Arrange
          when(() => dataSource.pick(ReceiptSource.camera))
              .thenThrow(PlatformException(code: 'camera_access_denied'));

          // Act
          final result = await repository.pick(ReceiptSource.camera);

          // Assert
          expect(
            result,
            const ApiFailure<ReceiptPicture?>(
              ValidationFailure({'camera': 'denied'}),
            ),
          );
        },
      );

      test('should return a launch failure when the picker fails with another code', () async {
        // Arrange
        when(() => dataSource.pick(ReceiptSource.camera))
            .thenThrow(PlatformException(code: 'no_available_camera'));

        // Act
        final result = await repository.pick(ReceiptSource.camera);

        // Assert
        expect(result, const ApiFailure<ReceiptPicture?>(LaunchFailure()));
      });

      test('should return a launch failure when the picker fails with another exception', () async {
        // Arrange
        when(() => dataSource.pick(ReceiptSource.gallery))
            .thenThrow(const FileSystemException('no cache folder'));

        // Act
        final result = await pickGallery();

        // Assert
        expect(result, const ApiFailure<ReceiptPicture?>(LaunchFailure()));
      });
    });

    group('recoverLost', () {
      test('should return the kept picture when Android kept one', () async {
        // Arrange
        final path = choose('receipt.jpg', _jpeg);
        when(dataSource.recoverLost).thenAnswer((_) async => path);

        // Act
        final result = await repository.recoverLost();

        // Assert
        expect(
          result,
          ApiSuccess<ReceiptPicture?>(
            ReceiptPicture(path: path, type: ReceiptType.jpeg),
          ),
        );
      });

      test('should refuse the kept picture when it is not whole', () async {
        // Arrange
        final path = choose('receipt.jpg', _jpeg.sublist(0, 100));
        when(dataSource.recoverLost).thenAnswer((_) async => path);

        // Act
        final result = await repository.recoverLost();

        // Assert
        expect(result, badPicture);
      });

      test('should return null when nothing was kept', () async {
        // Arrange
        when(dataSource.recoverLost).thenAnswer((_) async => null);

        // Act
        final result = await repository.recoverLost();

        // Assert
        expect(result, const ApiSuccess<ReceiptPicture?>(null));
      });

      test(
        'should say the camera is denied when the lost choice was refused',
        () async {
          // Arrange
          when(dataSource.recoverLost)
              .thenThrow(PlatformException(code: 'camera_access_denied'));

          // Act
          final result = await repository.recoverLost();

          // Assert
          expect(
            result,
            const ApiFailure<ReceiptPicture?>(
              ValidationFailure({'camera': 'denied'}),
            ),
          );
        },
      );

      test(
        'should return a launch failure when the lost data cannot be read',
        () async {
          // Arrange
          when(dataSource.recoverLost)
              .thenThrow(PlatformException(code: 'no_activity'));

          // Act
          final result = await repository.recoverLost();

          // Assert
          expect(result, const ApiFailure<ReceiptPicture?>(LaunchFailure()));
        },
      );
    });

    group('isStillThere', () {
      test('should return true when the file is there', () async {
        // Arrange
        final path = choose('receipt.jpg', _jpeg);

        // Act
        final result = await repository.isStillThere(
          ReceiptPicture(path: path, type: ReceiptType.jpeg),
        );

        // Assert
        expect(result, isTrue);
      });

      test('should return false when the phone cleared the file', () async {
        // Arrange
        final path = choose('receipt.jpg', _jpeg);
        File(path).deleteSync();

        // Act
        final result = await repository.isStillThere(
          ReceiptPicture(path: path, type: ReceiptType.jpeg),
        );

        // Assert
        expect(result, isFalse);
      });
    });

    group('upload', () {
      late _MockUploadTask task;
      late StreamController<TaskSnapshot> events;
      late ReceiptPicture picture;

      setUpAll(() {
        registerFallbackValue(
          const ReceiptPicture(path: '', type: ReceiptType.jpeg),
        );
      });

      setUp(() {
        task = _MockUploadTask();
        events = StreamController<TaskSnapshot>();
        final path = '${folder.path}${Platform.pathSeparator}receipt.jpg';
        File(path).writeAsBytesSync(_jpeg);
        picture = ReceiptPicture(path: path, type: ReceiptType.jpeg);
        // An UploadTask is a Future: mocktail wants it from thenAnswer.
        when(
          () => remote.putReceipt(
            uid: any(named: 'uid'),
            orderId: any(named: 'orderId'),
            file: any(named: 'file'),
            picture: any(named: 'picture'),
          ),
        ).thenAnswer((_) => task);
        when(() => task.snapshotEvents).thenAnswer((_) => events.stream);
        when(() => task.cancel()).thenAnswer((_) async => true);
      });

      tearDown(() {
        debugDefaultTargetPlatformOverride = null;
      });

      TaskSnapshot snapshot(
        int sent,
        int total, [
        TaskState state = TaskState.running,
      ]) {
        final snapshot = _MockTaskSnapshot();
        when(() => snapshot.bytesTransferred).thenReturn(sent);
        when(() => snapshot.totalBytes).thenReturn(total);
        when(() => snapshot.state).thenReturn(state);
        return snapshot;
      }

      Stream<ApiResult<double>> upload() => repository.upload(
        uid: 'u1',
        orderId: 'o1',
        file: 'f1',
        picture: picture,
      );

      /// Storage fails with [code] after a first report.
      void failWith(String code) {
        events
          ..add(snapshot(10, 100))
          ..addError(FirebaseException(plugin: 'firebase_storage', code: code));
        // Done only once the repository listens.
        unawaited(events.close());
      }

      test(
        'should give Storage the order and the picture when it uploads',
        () async {
          // Arrange
          events.add(snapshot(100, 100, TaskState.success));

          // Act
          await upload().drain<void>();

          // Assert
          verify(
            () => remote.putReceipt(
              uid: 'u1',
              orderId: 'o1',
              file: 'f1',
              picture: picture,
            ),
          ).called(1);
        },
      );

      test(
        'should emit the sent fractions and end when Storage says success',
        () async {
          // Arrange
          events
            ..add(snapshot(0, 100))
            ..add(snapshot(50, 100))
            ..add(snapshot(100, 100, TaskState.success));

          // Act
          final stream = upload();

          // Assert
          await expectLater(
            stream,
            emitsInOrder([
              const ApiSuccess(0.0),
              const ApiSuccess(0.5),
              const ApiSuccess(1.0),
              emitsDone,
            ]),
          );
        },
      );

      test(
        'should keep the fraction when Storage reports less than before',
        () async {
          // Arrange
          events
            ..add(snapshot(60, 100))
            ..add(snapshot(40, 100));

          // Act
          final stream = upload();

          // Assert
          await expectLater(
            stream,
            emitsInOrder([const ApiSuccess(0.6), const ApiSuccess(0.6)]),
          );
        },
      );

      test('should emit 0 when the size is not known yet', () async {
        // Arrange
        events.add(snapshot(0, 0));

        // Act
        final stream = upload();

        // Assert
        await expectLater(stream, emits(const ApiSuccess(0.0)));
      });

      test(
        'should emit 1 when Storage counts more bytes than the size',
        () async {
          // Arrange
          events.add(snapshot(120, 100));

          // Act
          final stream = upload();

          // Assert
          await expectLater(stream, emits(const ApiSuccess(1.0)));
        },
      );

      test('should not end when every byte is sent but Storage has not said success', () async {
        // Arrange
        events.add(snapshot(100, 100));
        final firstReport = Completer<void>();
        var isDone = false;

        // Act
        final subscription = upload().listen(
          (_) => firstReport.complete(),
          onDone: () => isDone = true,
        );
        await firstReport.future;
        await pumpEventQueue();

        // Assert
        expect(isDone, isFalse);
        await subscription.cancel();
      });

      test(
        'should fail with a server failure when Storage stops with no success',
        () async {
          // Arrange
          events.add(snapshot(100, 100));
          unawaited(events.close());

          // Act
          final results = await upload().toList();

          // Assert
          expect(results, [
            const ApiSuccess(1.0),
            const ApiFailure<double>(ServerFailure()),
          ]);
        },
      );

      test(
        'should fail with a network failure when the retry time is over',
        () async {
          // Arrange
          failWith('retry-limit-exceeded');

          // Act
          final results = await upload().toList();

          // Assert
          expect(results.last, const ApiFailure<double>(NetworkFailure()));
        },
      );

      test(
        'should fail with a network failure when iOS stops with unknown',
        () async {
          // Arrange
          debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
          failWith('unknown');

          // Act
          final results = await upload().toList();

          // Assert
          expect(results.last, const ApiFailure<double>(NetworkFailure()));
        },
      );

      test(
        'should fail with a server failure when Android stops with unknown',
        () async {
          // Arrange
          debugDefaultTargetPlatformOverride = TargetPlatform.android;
          failWith('unknown');

          // Act
          final results = await upload().toList();

          // Assert
          expect(results.last, const ApiFailure<double>(ServerFailure()));
        },
      );

      test(
        'should fail with a server failure when the rule refuses the picture',
        () async {
          // Arrange
          failWith('unauthorized');

          // Act
          final results = await upload().toList();

          // Assert
          expect(results, [
            const ApiSuccess(0.1),
            const ApiFailure<double>(ServerFailure()),
          ]);
        },
      );

      test(
        'should fail with a server failure when the error is not from Firebase',
        () async {
          // Arrange
          events.addError(const FormatException('bad answer'));

          // Act
          final results = await upload().toList();

          // Assert
          expect(results, [const ApiFailure<double>(ServerFailure())]);
        },
      );

      test(
        'should fail with a server failure when the upload cannot start',
        () async {
          // Arrange
          when(
            () => remote.putReceipt(
              uid: any(named: 'uid'),
              orderId: any(named: 'orderId'),
              file: any(named: 'file'),
              picture: any(named: 'picture'),
            ),
          ).thenThrow(
            FirebaseException(plugin: 'firebase_storage', code: 'unknown'),
          );

          // Act
          final results = await upload().toList();

          // Assert
          expect(results, [const ApiFailure<double>(ServerFailure())]);
        },
      );

      test('should refuse the picture when the file is gone', () async {
        // Arrange
        File(picture.path).deleteSync();

        // Act
        final results = await upload().toList();

        // Assert
        expect(results, [
          const ApiFailure<double>(ValidationFailure({'picture': 'bad'})),
        ]);
        verifyNever(
          () => remote.putReceipt(
            uid: any(named: 'uid'),
            orderId: any(named: 'orderId'),
            file: any(named: 'file'),
            picture: any(named: 'picture'),
          ),
        );
      });

      test(
        'should cancel the task with no error when the stream is cancelled',
        () async {
          // Arrange
          events.add(snapshot(10, 100));
          final results = <ApiResult<double>>[];
          final firstReport = Completer<void>();
          final subscription = upload().listen((result) {
            results.add(result);
            if (!firstReport.isCompleted) firstReport.complete();
          });
          await firstReport.future;

          // Act
          await subscription.cancel();

          // Assert
          verify(() => task.cancel()).called(1);
          expect(events.hasListener, isFalse);
          expect(results, [const ApiSuccess(0.1)]);
        },
      );

      test('should not cancel the task when the upload is over', () async {
        // Arrange
        events.add(snapshot(100, 100, TaskState.success));

        // Act
        await upload().drain<void>();

        // Assert
        verifyNever(() => task.cancel());
      });

      test('should log nothing when the upload fails', () async {
        // Arrange
        final logs = <String>[];
        final debugPrintBefore = debugPrint;
        debugPrint = (message, {wrapWidth}) => logs.add('$message');
        addTearDown(() => debugPrint = debugPrintBefore);
        failWith('unauthorized');

        // Act
        await runZoned(
          () => upload().drain<void>(),
          zoneSpecification: ZoneSpecification(
            print: (_, _, _, line) => logs.add(line),
          ),
        );

        // Assert
        expect(logs, isEmpty);
      });
    });
  });
}
