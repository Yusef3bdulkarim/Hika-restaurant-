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

/// The «مغلق الآن» banner of the Menu (design `M4-11`, closed) and the cart
/// (`M5-15`, closed).
///
/// Shown only on [ServiceClosed]: by hand (no «نفتح» line, the reopen time is
/// unknown), outside the hours, or after the last order. The last call and the
/// busy kitchen are Home alerts, not shown here. No config → nothing. Worked
/// out again every minute. Adding to the cart stays open (later order).
class ClosedBanner extends StatelessWidget {
  const ClosedBanner({
    this.tone = InlineAlertTone.info,
    this.clock = DateTime.now,
    super.key,
  });

  /// The banner colors: the cart draws it in [InlineAlertTone.neutral].
  final InlineAlertTone tone;

  /// The current time; tests pass a fake one.
  final DateTime Function() clock;

  @override
  Widget build(BuildContext context) {
    return MinuteTicker(
      clock: clock,
      builder: (context, now) =>
          BlocSelector<AppConfigBloc, AppConfigState, ServiceStatus?>(
            selector: (state) => switch (state) {
              AppConfigLoaded(:final config) => serviceStatusAt(config, now),
              _ => null,
            },
            builder: (context, status) => switch (status) {
              ServiceClosed(:final opensAt) => _Banner(
                tone: tone,
                opensAt: opensAt,
              ),
              ServiceLastCall() ||
              ServiceBusy() ||
              ServiceOpen() ||
              null => const SizedBox.shrink(),
            },
          ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.tone, required this.opensAt});

  final InlineAlertTone tone;

  /// Minute of the day it opens next; null when closed by hand.
  final int? opensAt;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final opensAt = this.opensAt;
    final orderLater = l10n.menuClosedOrderLater;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        HikaSpacing.screenMargin,
        0,
        HikaSpacing.screenMargin,
        HikaSpacing.sm,
      ),
      child: InlineAlert(
        tone: tone,
        icon: HikaIcons.moon,
        title: l10n.menuClosedTitle,
        message: opensAt == null
            ? orderLater
            : '${l10n.menuClosedOpensAt(l10n.minuteOfDay(opensAt))}\n'
                  '$orderLater',
      ),
    );
  }
}
