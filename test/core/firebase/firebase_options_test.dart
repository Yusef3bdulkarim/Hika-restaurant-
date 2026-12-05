import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/config/flavor.dart';
import 'package:hika_app/core/firebase/firebase_options.dart';

void main() {
  group('firebaseOptionsFor', () {
    test('should return dev project options when flavor is dev', () {
      expect(firebaseOptionsFor(Flavor.dev).projectId, 'hika-dev-3fb2e');
    });

    test('should return prod project options when flavor is prod', () {
      expect(firebaseOptionsFor(Flavor.prod).projectId, 'hika-279b8');
    });

    group('on iOS', () {
      setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.iOS);
      tearDown(() => debugDefaultTargetPlatformOverride = null);

      test('should return dev ios options when platform is iOS', () {
        final options = firebaseOptionsFor(Flavor.dev);

        expect(options.projectId, 'hika-dev-3fb2e');
        expect(options.appId, contains(':ios:'));
        expect(options.iosBundleId, 'com.hika.app.dev');
      });

      test('should return prod ios options when platform is iOS', () {
        final options = firebaseOptionsFor(Flavor.prod);

        expect(options.projectId, 'hika-279b8');
        expect(options.appId, contains(':ios:'));
        expect(options.iosBundleId, 'com.hika.app');
      });
    });
  });
}
