import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/minute_ticker.dart';
import '../../../app_config/domain/utils/service_status.dart';
import '../../../app_config/presentation/bloc/app_config_bloc.dart';

/// The one alert under the Home header (design `M3-08`: closed, last call,
/// busy). Nothing when open or with no config. Worked out again every minute.
class HomeAlert extends StatelessWidget {
  const HomeAlert({this.clock = DateTime.now, super.key});

  /// The current time; tests pass a fake one.
  final DateTime Function() clock;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return MinuteTicker(
      clock: clock,
      builder: (context, now) =>
          BlocSelector<AppConfigBloc, AppConfigState, ServiceStatus?>(
            selector: (state) => switch (state) {
              AppConfigLoaded(:final config) => serviceStatusAt(config, now),
              _ => null,
            },
            builder: (context, status) => switch (status) {
              // The header chip already says «مغلق الآن».
              ServiceClosed() => _Alert(
                tone: InlineAlertTone.info,
                icon: HikaIcons.moon,
                title: l10n.menuClosedOrderLater,
              ),
              ServiceLastCall(:final lastOrder) => _Alert(
                tone: InlineAlertTone.warning,
                icon: HikaIcons.clock,
                title: l10n.homeLastCall(l10n.minuteOfDay(lastOrder)),
              ),
              ServiceBusy() => _Alert(
                tone: InlineAlertTone.warning,
                icon: HikaIcons.oven,
                title: l10n.homeKitchenBusy,
              ),
              ServiceOpen() || null => const SizedBox.shrink(),
            },
          ),
    );
  }
}

class _Alert extends StatelessWidget {
  const _Alert({required this.tone, required this.icon, required this.title});

  final InlineAlertTone tone;
  final HikaIcons icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        HikaSpacing.screenMargin,
        HikaSpacing.md,
        HikaSpacing.screenMargin,
        0,
      ),
      child: InlineAlert(tone: tone, icon: icon, title: title),
    );
  }
}
