import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/firebase/firestore_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setupFirebaseCoreMocks();

  setUpAll(() async {
    await Firebase.initializeApp();
  });

  group('FirestoreProvider', () {
    test('should return FirebaseFirestore instance when accessed', () {
      final provider = FirestoreProvider();

      expect(provider.instance, isA<FirebaseFirestore>());
    });
  });
}
