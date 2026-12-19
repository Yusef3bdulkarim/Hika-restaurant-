import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'app.dart';
import 'core/config/flavor.dart';
import 'core/di/injection.dart';
import 'core/firebase/firebase_options.dart';
import 'features/address/domain/usecases/start_areas_sync.dart';
import 'features/home/domain/usecases/start_banners_sync.dart';
import 'features/menu/domain/usecases/start_menu_sync.dart';
import 'features/offers/domain/usecases/start_promo_codes_sync.dart';

Future<void> bootstrap(Flavor flavor) async {
  WidgetsFlutterBinding.ensureInitialized();
  _registerFontLicenses();
  await Firebase.initializeApp(options: firebaseOptionsFor(flavor));
  configureDependencies();
  await sl.allReady();
  sl<StartMenuSync>()();
  sl<StartBannersSync>()();
  sl<StartPromoCodesSync>()();
  sl<StartAreasSync>()();
  runApp(App(flavor: flavor));
}

/// Bundled fonts are OFL: their license must ship with the app.
void _registerFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    for (final (family, path) in const [
      ('Baloo Bhaijaan 2', 'assets/fonts/OFL-BalooBhaijaan2.txt'),
      ('Readex Pro', 'assets/fonts/OFL-ReadexPro.txt'),
    ]) {
      yield LicenseEntryWithLineBreaks([
        family,
      ], await rootBundle.loadString(path));
    }
  });
}
