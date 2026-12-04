import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/di/injection.dart';
import 'package:hika_app/core/storage/local_storage.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    PackageInfo.setMockInitialValues(
      appName: 'hika',
      packageName: 'com.hika.app.dev',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );
  });

  tearDown(() => sl.reset());

  group('configureDependencies', () {
    test(
      'should return the same LocalStorage instance when resolved twice',
      () async {
        configureDependencies();
        await sl.allReady();

        expect(sl<LocalStorage>(), same(sl<LocalStorage>()));
      },
    );
  });
}
