import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/firebase/functions_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setupFirebaseCoreMocks();

  setUpAll(() async {
    await Firebase.initializeApp();
  });

  group('FunctionsProvider', () {
    test('should use europe-west1 region when created', () {
      final provider = FunctionsProvider();

      expect(provider.instance.delegate.region, 'europe-west1');
    });
  });
}
