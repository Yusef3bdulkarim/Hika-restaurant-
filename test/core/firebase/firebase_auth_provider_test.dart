import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/firebase/firebase_auth_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setupFirebaseCoreMocks();

  setUpAll(() async {
    await Firebase.initializeApp();
  });

  group('FirebaseAuthProvider', () {
    test('should return FirebaseAuth instance when accessed', () {
      final provider = FirebaseAuthProvider();

      expect(provider.instance, isA<FirebaseAuth>());
    });
  });
}
