import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_bottom_sheet.dart';
import '../../../../core/widgets/hika_button.dart';
import '../../../../core/widgets/hika_choice_chip.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_tabs.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../domain/entities/checkout_draft.dart';
import '../../domain/entities/checkout_options.dart';
import '../bloc/checkout_bloc.dart';

/// Lets the customer pick a set time (design `M5-17`, P3, Q15-Q18): a full
/// height sheet with one tab per working day, the slots of the open day in
/// rows of three under their part («الظهر», «المساء», «بعد منتصف الليل»), and
/// «تأكيد الوقت» fixed at the bottom.
///
/// The pick is local until the button, which returns it; the sheet is closed
/// then. Null when it was closed without a choice. It opens on the day of the
/// chosen time, scrolled to it, else on the first day. The days follow [bloc]
/// while it is open: a pick that went shows «لم تعد هذه الفترة متاحة» and turns
/// the button off, and the sheet closes by itself when no day is left.
Future<TimeSlot?> showTimeSheet(
  BuildContext context, {
  required CheckoutBloc bloc,
}) async {
  final state = bloc.state;
  final chosen = switch (state.draft.time) {
    SlotChoice(:final slot) => slot,
    AsapChoice() || NoTime() => null,
  };
  final days = _daysOf(state);
  final model = _TimeSheetModel(
    chosen,
    chosen == null ? 0 : _dayIndexOf(days, chosen) ?? 0,
  );
  final l10n = AppLocalizations.of(context);
  try {
    return await showHikaBottomSheet<TimeSlot>(
      // Over the bottom nav too, which is outside the navigator of the tab.
      Navigator.of(context, rootNavigator: true).context,
      title: switch (state.draft.method) {
        CheckoutMethod.delivery => l10n.checkoutTimeDelivery,
        CheckoutMethod.pickup => l10n.checkoutTimePickup,
      },
      fillHeight: true,
      header: _DayTabsHeader(bloc: bloc, model: model),
      bottom: _ConfirmButton(bloc: bloc, model: model),
      child: _Body(bloc: bloc, model: model),
    );
  } finally {
    model.dispose();
  }
}

List<SlotDay> _daysOf(CheckoutState state) => state.options?.days ?? const [];

/// The index of the day of [days] that has [slot], null when none has it.
int? _dayIndexOf(List<SlotDay> days, TimeSlot slot) {
  for (final (i, day) in days.indexed) {
    if (_has(day, slot)) return i;
  }
  return null;
}

/// Slots are the same when they start at the same instant.
bool _has(SlotDay day, TimeSlot slot) =>
    day.slots.any((other) => other.start == slot.start);

/// Closes the sheet of [context] with [result]. A second quick tap does
/// nothing: it would pop the page under the sheet.
void _close(BuildContext context, [TimeSlot? result]) {
  if (ModalRoute.isCurrentOf(context) != true) return;
  Navigator.of(context).pop(result);
}

/// What the header, the body and the button of the sheet share: the open day
/// and the local pick. The three are separate slots of the core sheet, so
/// none of them can own it.
class _TimeSheetModel extends ChangeNotifier {
  _TimeSheetModel(this._pick, this._dayIndex) : _pickDayIndex = _dayIndex;

  TimeSlot? _pick;
  int _pickDayIndex;
  int _dayIndex;

  TimeSlot? get pick => _pick;

  /// The tab the pick was made on: where «لم تعد هذه الفترة متاحة» shows.
  int get pickDayIndex => _pickDayIndex;
  int get dayIndex => _dayIndex;

  set dayIndex(int value) {
    if (value == _dayIndex) return;
    _dayIndex = value;
    notifyListeners();
  }

  void choose(TimeSlot slot, int dayIndex) {
    if (slot == _pick) return;
    _pick = slot;
    _pickDayIndex = dayIndex;
    notifyListeners();
  }
}

/// The day tabs, live from the bloc (header slot of the sheet).
class _DayTabsHeader extends StatelessWidget {
  const _DayTabsHeader({required this.bloc, required this.model});

  final CheckoutBloc bloc;
  final _TimeSheetModel model;

  @override
  Widget build(BuildContext context) =>
      BlocSelector<CheckoutBloc, CheckoutState, List<SlotDay>>(
        bloc: bloc,
        selector: _daysOf,
        builder: (context, days) {
          // No day left: the body closes the sheet.
          if (days.isEmpty) return const SizedBox.shrink();
          final l10n = AppLocalizations.of(context);
          return _DayTabs(
            labels: [for (final day in days) _dayName(l10n, day.day)],
            sublabels: _sublabels(l10n, days),
            model: model,
          );
        },
      );

  /// Q17: the date of each day, or after midnight when the night ends and
  /// the day starts; nothing under a day with no times left then.
  static List<String?> _sublabels(AppLocalizations l10n, List<SlotDay> days) {
    final afterMidnight = days.first.day == SlotDayKind.tonight;
    return [
      for (final day in days)
        if (!afterMidnight)
          l10n.weekdayAndDate(day.date)
        else if (day.slots.isEmpty)
          null
        else if (day.day == SlotDayKind.tonight)
          l10n.slotUntil(l10n.minuteOfDay(day.slots.last.to))
        else
          l10n.slotFrom(l10n.minuteOfDay(day.slots.first.from)),
    ];
  }
}

String _dayName(AppLocalizations l10n, SlotDayKind day) => switch (day) {
  SlotDayKind.tonight => l10n.slotTonight,
  SlotDayKind.today => l10n.slotToday,
  SlotDayKind.tomorrow => l10n.slotTomorrow,
};

/// Owns the [TabController] and keeps it and the model's day the same: a tap
/// on a tab moves the model, «عرض فترات الغد» moves the tabs.
class _DayTabs extends StatefulWidget {
  const _DayTabs({
    required this.labels,
    required this.sublabels,
    required this.model,
  });

  final List<String> labels;
  final List<String?> sublabels;
  final _TimeSheetModel model;

  @override
  State<_DayTabs> createState() => _DayTabsState();
}

/// A [TickerProviderStateMixin], not the single one: the controller is made
/// again when the number of days changes.
class _DayTabsState extends State<_DayTabs> with TickerProviderStateMixin {
  late TabController _controller;

  @override
  void initState() {
    super.initState();
    _controller = _newController();
    widget.model.addListener(_onModel);
  }

  @override
  void didUpdateWidget(covariant _DayTabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.labels.length != widget.labels.length) {
      _controller
        ..removeListener(_onTab)
        ..dispose();
      _controller = _newController();
    }
  }

  @override
  void dispose() {
    widget.model.removeListener(_onModel);
    _controller
      ..removeListener(_onTab)
      ..dispose();
    super.dispose();
  }

  TabController _newController() {
    final length = widget.labels.length;
    return TabController(
      length: length,
      initialIndex: widget.model.dayIndex.clamp(0, length - 1),
      vsync: this,
    )..addListener(_onTab);
  }

  void _onTab() {
    widget.model.dayIndex = _controller.index;
  }

  void _onModel() {
    final index = widget.model.dayIndex;
    if (index == _controller.index || index >= _controller.length) return;
    _controller.animateTo(index);
  }

  @override
  Widget build(BuildContext context) => HikaTabs.page(
    labels: widget.labels,
    sublabels: widget.sublabels,
    controller: _controller,
  );
}

/// The slots of the open day, live from the bloc. Closes the sheet when no
/// day is left (the area closed while it was open).
class _Body extends StatefulWidget {
  const _Body({required this.bloc, required this.model});

  final CheckoutBloc bloc;
  final _TimeSheetModel model;

  @override
  State<_Body> createState() => _BodyState();
}

class _BodyState extends State<_Body> {
  /// On the chip of the time that was chosen when the sheet opened, so the
  /// list can scroll to it (Q16).
  final _chosenKey = GlobalKey();
  late final TimeSlot? _chosen = widget.model.pick;

  @override
  void initState() {
    super.initState();
    if (_chosen != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final context = _chosenKey.currentContext;
        if (context == null || !mounted) return;
        Scrollable.ensureVisible(context, alignment: 0.5);
      });
    }
  }

  @override
  Widget build(BuildContext context) =>
      BlocListener<CheckoutBloc, CheckoutState>(
        bloc: widget.bloc,
        listenWhen: (previous, current) => previous.options != current.options,
        listener: (context, state) {
          if (_daysOf(state).isEmpty) _close(context);
        },
        child: BlocSelector<CheckoutBloc, CheckoutState, CheckoutOptions?>(
          bloc: widget.bloc,
          selector: (state) => state.options,
          builder: (context, options) {
            if (options == null || options.days.isEmpty) {
              return const SizedBox.shrink();
            }
            final days = options.days;
            return ListenableBuilder(
              listenable: widget.model,
              builder: (context, _) {
                final index = widget.model.dayIndex.clamp(0, days.length - 1);
                return _DayList(
                  days: days,
                  asap: options.asap,
                  index: index,
                  model: widget.model,
                  chosen: _chosen,
                  chosenKey: _chosenKey,
                );
              },
            );
          },
        ),
      );
}

/// One day: the alert of a pick that went, then its parts, or the empty
/// texts of P4.
class _DayList extends StatelessWidget {
  const _DayList({
    required this.days,
    required this.asap,
    required this.index,
    required this.model,
    required this.chosen,
    required this.chosenKey,
  });

  final List<SlotDay> days;
  final AsapState asap;
  final int index;
  final _TimeSheetModel model;
  final TimeSlot? chosen;
  final GlobalKey chosenKey;

  /// Design value, off the 4 scale.
  static const _partGap = 20.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final day = days[index];
    final pick = model.pick;
    final isPickGone = pick != null && _dayIndexOf(days, pick) == null;
    final parts = [
      for (final part in DayPart.values)
        (
          part: part,
          slots: [
            for (final slot in day.slots)
              if (dayPartOf(slot) == part) slot,
          ],
        ),
    ];

    return Padding(
      padding: const EdgeInsets.all(HikaSpacing.screenMargin),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: _partGap,
        children: [
          if (isPickGone && model.pickDayIndex == index)
            InlineAlert(tone: InlineAlertTone.warning, title: l10n.slotPassed),
          if (day.slots.isEmpty)
            _EmptyDay(
              days: days,
              asap: asap,
              index: index,
              onShowNext: () => model.dayIndex = 1,
            )
          else
            for (final (:part, :slots) in parts)
              if (slots.isNotEmpty)
                _Part(
                  title: switch (part) {
                    DayPart.noon => l10n.slotNoon,
                    DayPart.evening => l10n.slotEvening,
                    DayPart.afterMidnight => l10n.slotAfterMidnight,
                  },
                  slots: slots,
                  pick: pick,
                  chosen: chosen,
                  chosenKey: chosenKey,
                  onPick: (slot) => model.choose(slot, index),
                ),
        ],
      ),
    );
  }
}

/// A title and its slots in rows of three, read as one group of radios.
class _Part extends StatelessWidget {
  const _Part({
    required this.title,
    required this.slots,
    required this.pick,
    required this.chosen,
    required this.chosenKey,
    required this.onPick,
  });

  final String title;
  final List<TimeSlot> slots;
  final TimeSlot? pick;
  final TimeSlot? chosen;
  final GlobalKey chosenKey;
  final ValueChanged<TimeSlot> onPick;

  static const _columns = 3;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final chosen = this.chosen;
    return Semantics(
      role: SemanticsRole.radioGroup,
      label: title,
      container: true,
      explicitChildNodes: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: HikaSpacing.sm,
        children: [
          Text(
            title,
            style: context.textStyles.captionSemibold.copyWith(
              color: context.colors.textSecondary,
            ),
          ),
          for (var row = 0; row < slots.length; row += _columns)
            Row(
              spacing: HikaSpacing.sm,
              children: [
                for (var i = row; i < row + _columns; i++)
                  Expanded(
                    child: i < slots.length
                        ? HikaChoiceChip.slot(
                            key:
                                chosen != null && slots[i].start == chosen.start
                                ? chosenKey
                                : null,
                            label: l10n.slotRange(slots[i].from, slots[i].to),
                            selected: pick?.start == slots[i].start,
                            onTap: () => onPick(slots[i]),
                          )
                        : const SizedBox.shrink(),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

/// A day with no times (P4): why, and the way to the next day when there is
/// one. Design `M5-17-None`.
class _EmptyDay extends StatelessWidget {
  const _EmptyDay({
    required this.days,
    required this.asap,
    required this.index,
    required this.onShowNext,
  });

  final List<SlotDay> days;
  final AsapState asap;
  final int index;
  final VoidCallback onShowNext;

  // Design values.
  static const _topGap = 32.0;
  static const _circleSize = 56.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = AppLocalizations.of(context);
    final hasNext = index == 0 && days.length > 1;
    final afterMidnight = days.first.day == SlotDayKind.tonight;
    final isClosedByHand = switch (asap) {
      AsapClosed(:final opensAt) => opensAt == null,
      AsapOk() || AsapEnded() => false,
    };
    final (text, action) = switch ((hasNext, isClosedByHand, afterMidnight)) {
      (false, _, _) => (l10n.slotsNone, null),
      (true, true, true) => (l10n.slotsClosedToday, l10n.slotsShowToday),
      (true, true, false) => (l10n.slotsClosedTomorrow, l10n.slotsShowTomorrow),
      (true, false, true) => (l10n.slotsTonightOver, l10n.slotsShowToday),
      (true, false, false) => (l10n.slotsTodayOver, l10n.slotsShowTomorrow),
    };

    return Padding(
      padding: const EdgeInsets.only(top: _topGap),
      child: Column(
        spacing: HikaSpacing.md,
        children: [
          ExcludeSemantics(
            child: Container(
              width: _circleSize,
              height: _circleSize,
              decoration: BoxDecoration(
                color: c.surfaceMuted,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: HikaIcon(HikaIcons.calendar, color: c.textSecondary),
              ),
            ),
          ),
          Text(
            text,
            textAlign: TextAlign.center,
            style: context.textStyles.bodySemibold,
          ),
          if (action != null)
            // Hugs its label (the secondary button fills the width otherwise).
            IntrinsicWidth(
              child: HikaButton.secondary(label: action, onPressed: onShowNext),
            ),
        ],
      ),
    );
  }
}

/// «تأكيد الوقت»: off until a pick, and while the pick is gone.
class _ConfirmButton extends StatelessWidget {
  const _ConfirmButton({required this.bloc, required this.model});

  final CheckoutBloc bloc;
  final _TimeSheetModel model;

  @override
  Widget build(BuildContext context) =>
      BlocSelector<CheckoutBloc, CheckoutState, List<SlotDay>>(
        bloc: bloc,
        selector: _daysOf,
        builder: (context, days) => ListenableBuilder(
          listenable: model,
          builder: (context, _) {
            final pick = model.pick;
            final canConfirm = pick != null && _dayIndexOf(days, pick) != null;
            return HikaButton.primary(
              label: AppLocalizations.of(context).slotConfirm,
              size: HikaButtonSize.large,
              onPressed: canConfirm ? () => _close(context, pick) : null,
            );
          },
        ),
      );
}
