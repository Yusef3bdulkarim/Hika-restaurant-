import 'package:google_sign_in/google_sign_in.dart';

class GoogleSignInProvider {
  /// [clientId] is the iOS OAuth client of the current Firebase app; `null` on
  /// Android, where the plugin reads `default_web_client_id` itself.
  GoogleSignInProvider(this.instance, {required this._clientId});

  final GoogleSignIn instance;
  final String? _clientId;
  Future<void>? _initialization;

  /// The plugin must be initialized exactly once before any other call. A
  /// failed run is not kept, so the next call tries again.
  Future<void> ensureInitialized() => _initialization ??= _initialize();

  Future<void> _initialize() async {
    try {
      await instance.initialize(clientId: _clientId);
    } on Object {
      _initialization = null;
      rethrow;
    }
  }
}
