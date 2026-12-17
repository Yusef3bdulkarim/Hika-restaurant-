import 'dart:async';

import 'package:flutter/widgets.dart';

/// Builds with the current time, and again at the start of every clock minute
/// while on screen and on a return to the app. For widgets that depend on the
/// hour, such as the closed banner.
class MinuteTicker extends StatefulWidget {
  const MinuteTicker({
    required this.builder,
    this.clock = DateTime.now,
    super.key,
  });

  final Widget Function(BuildContext context, DateTime now) builder;

  /// The current time; tests pass a fake one.
  final DateTime Function() clock;

  @override
  State<MinuteTicker> createState() => _MinuteTickerState();
}

class _MinuteTickerState extends State<MinuteTicker> {
  late DateTime _now;
  late Timer _timer;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _readClock();
    _lifecycle = AppLifecycleListener(onShow: _onReturn);
  }

  /// The timer may not run while the phone sleeps, so it can be late by then.
  void _onReturn() {
    _timer.cancel();
    setState(_readClock);
  }

  /// One timer per minute, not a periodic one: that would stay late by the
  /// seconds already gone when the widget appeared.
  void _readClock() {
    _now = widget.clock();
    final gone = Duration(
      seconds: _now.second,
      milliseconds: _now.millisecond,
      microseconds: _now.microsecond,
    );
    _timer = Timer(
      const Duration(minutes: 1) - gone,
      () => setState(_readClock),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _now);
}
