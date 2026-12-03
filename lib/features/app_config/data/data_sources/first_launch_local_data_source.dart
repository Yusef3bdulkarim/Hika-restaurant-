import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/error/exceptions.dart';

class FirstLaunchLocalDataSource {
  const FirstLaunchLocalDataSource(this._prefs);

  final SharedPreferencesAsync _prefs;

  static const _key = 'is_first_launch';

  Future<bool> isFirstLaunch() async {
    try {
      return await _prefs.getBool(_key) ?? true;
    } on Exception catch (e) {
      throw CacheException(e);
    }
  }

  Future<void> markFirstLaunchDone() async {
    try {
      await _prefs.setBool(_key, false);
    } on Exception catch (e) {
      throw CacheException(e);
    }
  }
}
