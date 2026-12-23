import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/utils/formatters.dart';

/// Builds with the time left on a transfer hold that ends at [end] (plan 08
/// X2). With more than 10 minutes left it builds with `null`, and one timer
/// waits for the last 10 minutes: no screen shows the minutes before them.
/// In the last 10 minutes it builds with the time left, rounded up to the
/// second, again on every second. At zero it stays at zero: the server ends
/// the hold, never the clock of the phone (X1). Reads the clock again at once
/// on a return to the app and when [end] changes.
class HoldTimer extends StatefulWidget {
  const HoldTimer({
    required this.end,
    required this.builder,
    this.clock = DateTime.now,
    super.key,
  });

  /// When the hold ends.
  final DateTime end;

  /// `left` is null while more than 10 minutes are left.
  final Widget Function(BuildContext context, Duration? left) builder;

  /// The current time; tests pass a fake one.
  final DateTime Function() clock;

  /// The countdown shows from this much time left.
  static const countdownFrom = Duration(minutes: 10);

  @override
  State<HoldTimer> createState() => _HoldTimerState();
}

class _HoldTimerState extends State<HoldTimer> {
  Duration? _left;
  Timer? _timer;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _readClock();
    _lifecycle = AppLifecycleListener(onShow: _restart);
  }

  @override
  void didUpdateWidget(HoldTimer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.end != widget.end) {
      _timer?.cancel();
      _readClock();
    }
  }

  /// The timer may not run while the phone sleeps, so it can be late by then.
  void _restart() {
    _timer?.cancel();
    setState(_readClock);
  }

  /// One timer at a time, to the next change of what is shown.
  void _readClock() {
    _timer = null;
    final left = widget.end.difference(widget.clock());
    if (left > HoldTimer.countdownFrom) {
      _left = null;
      _timer = Timer(left - HoldTimer.countdownFrom, _tick);
    } else if (left > Duration.zero) {
      final shown = Duration(
        seconds:
            (left.inMicroseconds + Duration.microsecondsPerSecond - 1) ~/
            Duration.microsecondsPerSecond,
      );
      _left = shown;
      _timer = Timer(left - shown + const Duration(seconds: 1), _tick);
    } else {
      _left = Duration.zero;
    }
  }

  void _tick() => setState(_readClock);

  @override
  void dispose() {
    _lifecycle.dispose();
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _left);
}

/// The time left of a hold as `04:12`, left to right as in the design, read
/// by screen readers as «باقي 4 دقائق و12 ثانية». Not a live region: a
/// reader is not told every second. A time under zero is shown as zero.
class HoldCountdown extends StatelessWidget {
  const HoldCountdown({required this.left, required this.style, super.key});

  final Duration left;

  /// The color and size come from where it is used.
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final shown = left.isNegative ? Duration.zero : left;
    return Semantics(
      label: AppLocalizations.of(context)
          .transferLeftLabel(shown.inMinutes, shown.inSeconds % 60),
      excludeSemantics: true,
      child: Text(
        countdown(shown),
        textDirection: TextDirection.ltr,
        // Same width for every digit, so the line does not move each second.
        style: style.copyWith(
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
