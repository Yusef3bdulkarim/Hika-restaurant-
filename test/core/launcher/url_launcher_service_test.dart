import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/launcher/url_launcher_service.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:url_launcher/url_launcher.dart';

const _android = 'https://play.google.com/store/apps/details?id=com.hika.app';
const _ios = 'https://apps.apple.com/app/id123';

/// Records each launch and answers with [result] (or throws [error]).
class _FakeLaunch {
  _FakeLaunch({this.result = true, this.error});

  final bool result;
  final Exception? error;
  final calls = <(Uri, LaunchMode)>[];

  Future<bool> call(Uri url, {LaunchMode mode = LaunchMode.platformDefault}) {
    calls.add((url, mode));
    final e = error;
    if (e != null) return Future.error(e);
    return Future.value(result);
  }
}

UrlLauncherService _service(
  _FakeLaunch launch, {
  TargetPlatform platform = TargetPlatform.android,
}) => UrlLauncherService(platform: platform, launch: launch.call);

void main() {
  group('UrlLauncherService.openStore', () {
    test('should open android url when platform is android', () async {
      // Arrange
      final launch = _FakeLaunch();

      // Act
      final result = await _service(launch)
          .openStore(androidUrl: _android, iosUrl: _ios);

      // Assert
      expect(result, const ApiSuccess<void>(null));
      expect(launch.calls, [
        (Uri.parse(_android), LaunchMode.externalApplication),
      ]);
    });

    test('should open ios url when platform is iOS', () async {
      final launch = _FakeLaunch();

      await _service(
        launch,
        platform: TargetPlatform.iOS,
      ).openStore(androidUrl: _android, iosUrl: _ios);

      expect(launch.calls.single.$1, Uri.parse(_ios));
    });

    test('should fail without launching when url is null', () async {
      final launch = _FakeLaunch();

      final result = await _service(launch)
          .openStore(androidUrl: null, iosUrl: _ios);

      expect(result, const ApiFailure<void>(LaunchFailure()));
      expect(launch.calls, isEmpty);
    });

    test('should fail without launching when url is not https', () async {
      final launch = _FakeLaunch();

      final result = await _service(launch)
          .openStore(androidUrl: 'intent://evil', iosUrl: null);

      expect(result, const ApiFailure<void>(LaunchFailure()));
      expect(launch.calls, isEmpty);
    });

    test(
      'should fail without launching when android store host is not allowed',
      () async {
        final launch = _FakeLaunch();

        final result = await _service(launch).openStore(
          androidUrl: 'https://evil.com/store/apps/details?id=com.hika.app',
          iosUrl: _ios,
        );

        expect(result, const ApiFailure<void>(LaunchFailure()));
        expect(launch.calls, isEmpty);
      },
    );

    test(
      'should fail without launching when ios store host is not allowed',
      () async {
        final launch = _FakeLaunch();

        final result = await _service(
          launch,
          platform: TargetPlatform.iOS,
        ).openStore(androidUrl: _android, iosUrl: 'https://evil.com/app/id1');

        expect(result, const ApiFailure<void>(LaunchFailure()));
        expect(launch.calls, isEmpty);
      },
    );

    test('should fail without launching when the host only starts with an allowed host', () async {
      final launch = _FakeLaunch();

      final result = await _service(launch).openStore(
        androidUrl: 'https://play.google.com.evil.com/store/apps',
        iosUrl: null,
      );

      expect(result, const ApiFailure<void>(LaunchFailure()));
      expect(launch.calls, isEmpty);
    });

    test(
      'should fail without launching when android gets an apple store url',
      () async {
        final launch = _FakeLaunch();

        final result = await _service(launch)
            .openStore(androidUrl: _ios, iosUrl: null);

        expect(result, const ApiFailure<void>(LaunchFailure()));
        expect(launch.calls, isEmpty);
      },
    );

    test('should open ios url when host is itunes.apple.com', () async {
      final launch = _FakeLaunch();
      const itunes = 'https://itunes.apple.com/app/id123';

      await _service(
        launch,
        platform: TargetPlatform.iOS,
      ).openStore(androidUrl: null, iosUrl: itunes);

      expect(launch.calls.single.$1, Uri.parse(itunes));
    });

    test('should fail without launching when platform has no store', () async {
      final launch = _FakeLaunch();

      final result = await _service(
        launch,
        platform: TargetPlatform.windows,
      ).openStore(androidUrl: _android, iosUrl: _ios);

      expect(result, const ApiFailure<void>(LaunchFailure()));
      expect(launch.calls, isEmpty);
    });

    test('should fail when launch returns false', () async {
      final result = await _service(_FakeLaunch(result: false))
          .openStore(androidUrl: _android, iosUrl: null);

      expect(result, const ApiFailure<void>(LaunchFailure()));
    });

    test('should fail when launch throws', () async {
      final result = await _service(
        _FakeLaunch(error: PlatformException(code: 'ACTIVITY_NOT_FOUND')),
      ).openStore(androidUrl: _android, iosUrl: null);

      expect(result, const ApiFailure<void>(LaunchFailure()));
    });
  });

  group('UrlLauncherService.dial', () {
    test('should open tel uri without spaces when phone is valid', () async {
      final launch = _FakeLaunch();

      final result = await _service(launch).dial('+20 100 123 4567');

      expect(result, const ApiSuccess<void>(null));
      expect(launch.calls, [
        (Uri.parse('tel:+201001234567'), LaunchMode.externalApplication),
      ]);
    });

    test('should dial when the phone has dashes and brackets', () async {
      final launch = _FakeLaunch();

      final result = await _service(launch).dial('(+20) 100-123-4567');

      expect(result, const ApiSuccess<void>(null));
      expect(launch.calls.single.$1, Uri.parse('tel:+201001234567'));
    });

    test('should fail without launching when phone is null', () async {
      final launch = _FakeLaunch();

      final result = await _service(launch).dial(null);

      expect(result, const ApiFailure<void>(LaunchFailure()));
      expect(launch.calls, isEmpty);
    });

    test('should fail without launching when phone has non digits', () async {
      final launch = _FakeLaunch();

      final result = await _service(launch).dial('123;abc');

      expect(result, const ApiFailure<void>(LaunchFailure()));
      expect(launch.calls, isEmpty);
    });

    test('should fail when launch returns false', () async {
      final result = await _service(_FakeLaunch(result: false)).dial('0100');

      expect(result, const ApiFailure<void>(LaunchFailure()));
    });
  });

  group('UrlLauncherService.openWebPage', () {
    const terms = 'https://hika.app/terms';

    test('should open the trimmed url when it is https', () async {
      final launch = _FakeLaunch();

      final result = await _service(launch).openWebPage(' $terms ');

      expect(result, const ApiSuccess<void>(null));
      expect(launch.calls, [
        (Uri.parse(terms), LaunchMode.externalApplication),
      ]);
    });

    test('should fail without launching when url is null', () async {
      final launch = _FakeLaunch();

      final result = await _service(launch).openWebPage(null);

      expect(result, const ApiFailure<void>(LaunchFailure()));
      expect(launch.calls, isEmpty);
    });

    test('should fail without launching when url is blank', () async {
      final launch = _FakeLaunch();

      final result = await _service(launch).openWebPage('   ');

      expect(result, const ApiFailure<void>(LaunchFailure()));
      expect(launch.calls, isEmpty);
    });

    test('should fail without launching when url is not https', () async {
      for (final url in [
        'http://hika.app/terms',
        'javascript:alert(1)',
        'tel:0100',
      ]) {
        final launch = _FakeLaunch();

        final result = await _service(launch).openWebPage(url);

        expect(result, const ApiFailure<void>(LaunchFailure()), reason: url);
        expect(launch.calls, isEmpty, reason: url);
      }
    });

    test('should fail without launching when https url has no host', () async {
      final launch = _FakeLaunch();

      final result = await _service(launch).openWebPage('https:///terms');

      expect(result, const ApiFailure<void>(LaunchFailure()));
      expect(launch.calls, isEmpty);
    });

    test('should fail when launch returns false', () async {
      final result = await _service(_FakeLaunch(result: false))
          .openWebPage(terms);

      expect(result, const ApiFailure<void>(LaunchFailure()));
    });
  });

  group('UrlLauncherService.openAppSettings', () {
    test('should open the app settings outside the app when iOS', () async {
      // Arrange
      final launch = _FakeLaunch();

      // Act
      final result = await _service(
        launch,
        platform: TargetPlatform.iOS,
      ).openAppSettings();

      // Assert
      expect(result, const ApiSuccess<void>(null));
      expect(launch.calls, [
        (Uri.parse('app-settings:'), LaunchMode.externalApplication),
      ]);
    });

    test('should fail without launching when android', () async {
      final launch = _FakeLaunch();

      final result = await _service(launch).openAppSettings();

      expect(result, const ApiFailure<void>(LaunchFailure()));
      expect(launch.calls, isEmpty);
    });

    test('should fail when launch returns false', () async {
      final result = await _service(
        _FakeLaunch(result: false),
        platform: TargetPlatform.iOS,
      ).openAppSettings();

      expect(result, const ApiFailure<void>(LaunchFailure()));
    });

    test('should fail when launch throws', () async {
      final result = await _service(
        _FakeLaunch(error: PlatformException(code: 'ACTIVITY_NOT_FOUND')),
        platform: TargetPlatform.iOS,
      ).openAppSettings();

      expect(result, const ApiFailure<void>(LaunchFailure()));
    });
  });
}
