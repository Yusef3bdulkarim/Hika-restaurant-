import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/launcher/url_launcher_service.dart';
import '../../../../core/result/api_result.dart';
import '../bloc/app_config_bloc.dart';

/// Opens this platform's store page from the loaded config.
///
/// Returns false when the store cannot open; each caller shows that its own
/// way (a page uses a snackbar, a sheet a line inside it).
Future<bool> openStore(
  BuildContext context,
  UrlLauncherService launcher,
) async {
  final state = context.read<AppConfigBloc>().state;
  final config = state is AppConfigLoaded ? state.config : null;
  final result = await launcher.openStore(
    androidUrl: config?.androidStoreUrl,
    iosUrl: config?.iosStoreUrl,
  );
  return switch (result) {
    ApiSuccess() => true,
    ApiFailure() => false,
  };
}
