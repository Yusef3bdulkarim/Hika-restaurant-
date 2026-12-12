import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../app_config/domain/entities/opening_hours.dart';
import '../../../app_config/presentation/bloc/app_config_bloc.dart';

/// The «مغلق الآن» banner under the Menu header (design `M4-11`, closed).
///
/// Shown when the owner closed by hand (`closedNow`, no «نفتح» line: the
/// reopen time is unknown) or when [OpeningHours.statusAt] says closed.
/// No config, or no hours and no manual close → nothing. Worked out again
/// every minute while on screen. Adding to the cart stays open (later order).
class ClosedBanner extends StatefulWidget {
  const ClosedBanner({this.clock = DateTime.now, super.key});

  /// The current time; tests pass a fake one.
  final DateTime Function() clock;

  @override
  State<ClosedBanner> createState() => _ClosedBannerState();
}

class _ClosedBannerState extends State<ClosedBanner> {
  late DateTime _now = widget.clock();
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => setState(() => _now = widget.clock()),
    );
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocSelector<
      AppConfigBloc,
      AppConfigState,
      ({OpeningHours? hours, bool closedNow})
    >(
      selector: (state) => switch (state) {
        AppConfigLoaded(:final config) => (
          hours: config.openingHours,
          closedNow: config.closedNow,
        ),
        _ => (hours: null, closedNow: false),
      },
      builder: (context, config) {
        if (config.closedNow) return const _Banner(opensAt: null);
        return switch (config.hours?.statusAt(_now)) {
          ClosedNow(:final opensAt) => _Banner(opensAt: opensAt),
          OpenNow() || null => const SizedBox.shrink(),
        };
      },
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.opensAt});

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
        tone: InlineAlertTone.info,
        icon: HikaIcons.moon,
        title: l10n.menuClosedTitle,
        message: opensAt == null
            ? orderLater
            : '${l10n.menuClosedOpensAt(_time(l10n, opensAt))}\n$orderLater',
      ),
    );
  }

  /// Only the hour and minute of the date are read.
  static String _time(AppLocalizations l10n, int minuteOfDay) =>
      l10n.time(DateTime(2000, 1, 1, minuteOfDay ~/ 60, minuteOfDay % 60));
}
