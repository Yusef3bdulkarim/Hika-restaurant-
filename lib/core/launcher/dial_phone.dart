import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../result/api_result.dart';
import '../widgets/hika_snackbar.dart';
import 'url_launcher_service.dart';

/// Opens the dialer with [phone], or says «تعذر فتح الاتصال» in a snackbar over
/// the page of [context].
Future<void> dialPhone(
  BuildContext context,
  UrlLauncherService launcher,
  String phone,
) async {
  final result = await launcher.dial(phone);
  if (result is ApiFailure && context.mounted) {
    showHikaSnackbar(
      context,
      AppLocalizations.of(context).callOpenFailed,
      tone: HikaSnackbarTone.error,
    );
  }
}
