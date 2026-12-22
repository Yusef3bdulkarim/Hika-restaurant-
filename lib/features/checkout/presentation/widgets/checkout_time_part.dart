import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_link_button.dart';
import '../../../../core/widgets/hika_pressable.dart';
import '../../../../core/widgets/hika_radio_mark.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/inline_error_block.dart';
import '../../../../core/widgets/section_title.dart';
import '../../domain/entities/checkout_draft.dart';
import '../../domain/entities/checkout_options.dart';
import '../bloc/checkout_bloc.dart';
import 'checkout_time_skeleton.dart';

/// When the order goes out, under its title (design `M5-16-Checkout`: full,
/// pickup, closed, outrange, outrangeclosed, cinstant, cslot; Q3, Q14).
///
/// Two radio rows in one card: «في أقرب وقت» with its minutes, and «وقت محدد»
/// which shows the day and the time of the chosen slot with «تغيير». A closed
/// restaurant turns the first row off and says when it opens. A choice that
/// was lost puts the alert over the card and tints the row that lost it,
/// with nothing chosen. An area whose time is told by phone has no choices:
/// one line while open, the closed block with «استلام من الفرع» otherwise.
/// Gray bars while the times load the first time, an error box when they
/// could not come. The widget decides nothing: it draws what it is given.
class CheckoutTimePart extends StatelessWidget {
  const CheckoutTimePart({
    required this.method,
    required this.options,
    required this.times,
    required this.choice,
    required this.onAsap,
    required this.onSlot,
    required this.onRetry,
    required this.onPickup,
    super.key,
  });

  /// Delivery or pickup: the title and the label of «تغيير».
  final CheckoutMethod method;

  /// What can be chosen, null while the times of this method and area never
  /// came: [times] says why.
  final CheckoutOptions? options;
  final CheckoutLoad times;

  /// The time the customer chose, with the reason when a choice was lost.
  final TimeChoice choice;

  /// A tap on «في أقرب وقت».
  final VoidCallback onAsap;

  /// Opens the time sheet: «وقت محدد», «تغيير» and the alert actions.
  final VoidCallback onSlot;

  /// Asks for the times again, from the error box.
  final VoidCallback onRetry;

  /// Pickup instead, from the closed block of a by-phone area.
  final VoidCallback onPickup;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(switch (method) {
          CheckoutMethod.delivery => l10n.checkoutTimeDelivery,
          CheckoutMethod.pickup => l10n.checkoutTimePickup,
        }),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: HikaSpacing.screenMargin,
          ),
          child: _body(l10n),
        ),
      ],
    );
  }

  Widget _body(AppLocalizations l10n) {
    final options = this.options;
    if (options == null) {
      return switch (times) {
        // The bloc never says ready with nothing: the bars are what is left.
        CheckoutLoad.loading ||
        CheckoutLoad.ready => const CheckoutTimeSkeleton(),
        CheckoutLoad.offline => InlineErrorBlock(
          message: l10n.offlineTitle,
          onRetry: onRetry,
        ),
        CheckoutLoad.failed => InlineErrorBlock(
          message: l10n.checkoutTimesFailed,
          onRetry: onRetry,
        ),
      };
    }
    if (options.place == PlaceState.byPhone) {
      return switch (options.asap) {
        AsapClosed(:final opensAt) => _ByPhoneClosed(
          opensAt: opensAt,
          onPickup: onPickup,
        ),
        AsapOk() || AsapEnded() => const _ByPhoneOpen(),
      };
    }
    return _Choices(
      method: method,
      options: options,
      choice: choice,
      onAsap: onAsap,
      onSlot: onSlot,
    );
  }
}

/// «مغلق الآن ونفتح الساعة 11:00 ص», or «مغلق الآن» when closed by hand.
String _closedLine(AppLocalizations l10n, int? opensAt) => opensAt == null
    ? l10n.menuClosedTitle
    : l10n.checkoutClosedUntil(l10n.minuteOfDay(opensAt));

/// The alert over the card when a choice was lost, then the two rows.
class _Choices extends StatelessWidget {
  const _Choices({
    required this.method,
    required this.options,
    required this.choice,
    required this.onAsap,
    required this.onSlot,
  });

  final CheckoutMethod method;
  final CheckoutOptions options;
  final TimeChoice choice;
  final VoidCallback onAsap;
  final VoidCallback onSlot;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final lost = switch (choice) {
      NoTime(:final lost) => lost,
      AsapChoice() || SlotChoice() => null,
    };
    final alert = switch (lost) {
      null => null,
      TimeLostReason.asapEnded || TimeLostReason.closed => InlineAlert(
        tone: InlineAlertTone.warning,
        title: l10n.checkoutAsapEnded,
        actionLabel: l10n.checkoutPickSlot,
        onAction: onSlot,
      ),
      TimeLostReason.slotGone => InlineAlert(
        tone: InlineAlertTone.warning,
        title: l10n.checkoutSlotGone,
        actionLabel: l10n.checkoutPickOther,
        onAction: onSlot,
      ),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (alert != null) ...[alert, const SizedBox(height: HikaSpacing.md)],
        _ChoiceCard(
          asap: _AsapRow(
            asap: options.asap,
            selected: choice is AsapChoice,
            isLost: lost != null && lost != TimeLostReason.slotGone,
            onTap: onAsap,
          ),
          slot: _SlotRow(
            method: method,
            days: options.days,
            choice: choice,
            isLost: lost == TimeLostReason.slotGone,
            onTap: onSlot,
          ),
        ),
      ],
    );
  }
}

/// The white card with the two rows and the line between them. Read as one
/// group of radios.
class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({required this.asap, required this.slot});

  final Widget asap;
  final Widget slot;

  /// Design: 4 over and under the rows, 16 at their sides. The sides are
  /// split between the card and the rows, so a tinted row (lost choice)
  /// reaches [_ChoiceRow.inset] into the card padding, as drawn.
  static const _padding = EdgeInsets.symmetric(
    horizontal: HikaSpacing.lg - _ChoiceRow.inset,
    vertical: HikaSpacing.xs,
  );

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      container: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(HikaRadii.lg),
          border: Border.all(color: c.border),
        ),
        child: Padding(
          padding: _padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              asap,
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: _ChoiceRow.inset,
                ),
                child: SizedBox(height: 1, child: ColoredBox(color: c.border)),
              ),
              slot,
            ],
          ),
        ),
      ),
    );
  }
}

/// «في أقرب وقت»: on with its minutes, off while closed (with the closed
/// line) or ended (with nothing under it).
class _AsapRow extends StatelessWidget {
  const _AsapRow({
    required this.asap,
    required this.selected,
    required this.isLost,
    required this.onTap,
  });

  final AsapState asap;
  final bool selected;
  final bool isLost;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (enabled, subtitle) = switch (asap) {
      AsapOk(:final minutes) => (
        true,
        minutes == null ? null : l10n.addressMinutes(minutes),
      ),
      AsapClosed(:final opensAt) => (false, _closedLine(l10n, opensAt)),
      AsapEnded() => (false, null),
    };
    return _ChoiceRow(
      title: l10n.checkoutAsap,
      selected: selected,
      isLost: isLost,
      onTap: enabled ? onTap : null,
      detail: subtitle == null
          ? null
          : Text(
              subtitle,
              style: context.textStyles.caption.copyWith(
                color: context.colors.textSecondary,
              ),
            ),
    );
  }
}

/// «وقت محدد»: the chevron, or the day and the time of the chosen slot as two
/// texts with «تغيير» at the end. A tap anywhere opens the sheet (Q15).
class _SlotRow extends StatelessWidget {
  const _SlotRow({
    required this.method,
    required this.days,
    required this.choice,
    required this.isLost,
    required this.onTap,
  });

  final CheckoutMethod method;
  final List<SlotDay> days;
  final TimeChoice choice;
  final bool isLost;
  final VoidCallback onTap;

  // Design values.
  static const _chevronSize = 20.0;
  static const _detailGap = 10.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final l10n = AppLocalizations.of(context);
    final slot = switch (choice) {
      SlotChoice(:final slot) => slot,
      AsapChoice() || NoTime() => null,
    };
    if (slot == null) {
      return _ChoiceRow(
        title: l10n.checkoutSlot,
        selected: false,
        isLost: isLost,
        onTap: onTap,
        trailing: HikaIcon(
          HikaIcons.seeAll,
          size: _chevronSize,
          color: c.textSecondary,
        ),
      );
    }
    final dayName = _dayNameOf(l10n, slot);
    final detailStyle = t.captionSemibold.copyWith(color: c.primaryDeep);
    return _ChoiceRow(
      title: l10n.checkoutSlot,
      selected: true,
      isLost: isLost,
      onTap: onTap,
      detail: Wrap(
        spacing: _detailGap,
        children: [
          if (dayName != null) Text(dayName, style: detailStyle),
          Text(l10n.slotRange(slot.from, slot.to), style: detailStyle),
        ],
      ),
      action: _ChangeLink(
        semanticLabel: switch (method) {
          CheckoutMethod.delivery => l10n.checkoutTimeChangeLabel,
          CheckoutMethod.pickup => l10n.checkoutTimeChangeLabelPickup,
        },
        onTap: onTap,
      ),
    );
  }

  /// The name of the day [slot] is listed under, null when no day of [days]
  /// has it: the time is shown alone then.
  String? _dayNameOf(AppLocalizations l10n, TimeSlot slot) {
    for (final day in days) {
      if (day.slots.any((other) => other.start == slot.start)) {
        return switch (day.day) {
          SlotDayKind.tonight => l10n.slotTonight,
          SlotDayKind.today => l10n.slotToday,
          SlotDayKind.tomorrow => l10n.slotTomorrow,
        };
      }
    }
    return null;
  }
}

/// One radio row: the mark, the title with [detail] under it, and [trailing]
/// inside the tap area or [action] next to it. A null [onTap] turns it off:
/// gray title, pale mark, no tap. [isLost] paints the warning tint over the
/// row (design `cinstant`, `cslot`).
class _ChoiceRow extends StatelessWidget {
  const _ChoiceRow({
    required this.title,
    required this.selected,
    required this.isLost,
    required this.onTap,
    this.detail,
    this.trailing,
    this.action,
  }) : assert(
         trailing == null || action == null,
         'a row has a trailing or an action, not both',
       );

  final String title;
  final bool selected;
  final bool isLost;
  final VoidCallback? onTap;
  final Widget? detail;
  final Widget? trailing;
  final Widget? action;

  /// How far the row reaches into the card padding (design: `margin: 0 -10`).
  static const inset = 10.0;

  // Design values.
  static const _minHeight = 56.0;
  static const _tintRadius = 10.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final enabled = onTap != null;
    final action = this.action;

    final content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: _minHeight),
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(
          inset,
          HikaSpacing.sm,
          action == null ? inset : 0,
          HikaSpacing.sm,
        ),
        child: Row(
          spacing: HikaSpacing.md,
          children: [
            HikaRadioMark(selected: selected, enabled: enabled),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: (selected ? t.bodySemibold : t.body).copyWith(
                      color: enabled ? c.textPrimary : c.textDisabled,
                    ),
                  ),
                  ?detail,
                ],
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
    final radio = HikaPressable(
      onTap: onTap,
      checked: selected,
      inMutuallyExclusiveGroup: true,
      builder: (context, _) => content,
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: isLost ? c.warningBg : null,
        borderRadius: BorderRadius.circular(_tintRadius),
      ),
      child: action == null
          ? radio
          : Row(
              children: [
                Expanded(child: radio),
                action,
              ],
            ),
    );
  }
}

/// «تغيير», read as «تغيير وقت التوصيل» or «تغيير وقت الاستلام». Its text ends
/// where the row does: the touch target reaches into the card padding.
class _ChangeLink extends StatelessWidget {
  const _ChangeLink({required this.semanticLabel, required this.onTap});

  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => HikaPressable(
    onTap: onTap,
    semanticLabel: semanticLabel,
    builder: (context, _) => ConstrainedBox(
      constraints: const BoxConstraints(
        minWidth: HikaSpacing.minTouchTarget,
        minHeight: HikaSpacing.minTouchTarget,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: _ChoiceRow.inset),
        child: Align(
          widthFactor: 1,
          heightFactor: 1,
          child: Text(
            AppLocalizations.of(context).cartPlaceChange,
            style: context.textStyles.labelStrong.copyWith(
              color: context.colors.primaryDeep,
            ),
          ),
        ),
      ),
    ),
  );
}

/// The white card of the by-phone states, with the clock at the start.
class _ByPhoneCard extends StatelessWidget {
  const _ByPhoneCard({
    required this.bottomPadding,
    required this.alignTop,
    required this.child,
  });

  /// Zero when a link ends the card: its touch target fills the padding.
  final double bottomPadding;

  /// The clock on the first line of several, not in the middle.
  final bool alignTop;
  final Widget child;

  // Design values.
  static const _iconSize = 22.0;
  static const _iconTopGap = 2.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(HikaRadii.lg),
        border: Border.all(color: c.border),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          HikaSpacing.lg,
          HikaSpacing.md,
          HikaSpacing.lg,
          bottomPadding,
        ),
        child: Row(
          crossAxisAlignment: alignTop
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.center,
          spacing: HikaSpacing.md,
          children: [
            Padding(
              padding: EdgeInsets.only(top: alignTop ? _iconTopGap : 0),
              child: HikaIcon(
                HikaIcons.clock,
                size: _iconSize,
                color: c.textSecondary,
              ),
            ),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}

/// A by-phone area while open (`outrange`): one line, no choices.
class _ByPhoneOpen extends StatelessWidget {
  const _ByPhoneOpen();

  // Design value.
  static const _minHeight = 48.0;

  @override
  Widget build(BuildContext context) => _ByPhoneCard(
    bottomPadding: HikaSpacing.md,
    alignTop: false,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: _minHeight),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Text(
          AppLocalizations.of(context).checkoutTimeByPhone,
          style: context.textStyles.body.copyWith(
            color: context.colors.textPrimary,
          ),
        ),
      ),
    ),
  );
}

/// A by-phone area while closed (`outrangeclosed`): the closed line, when
/// the order can go, and «استلام من الفرع».
class _ByPhoneClosed extends StatelessWidget {
  const _ByPhoneClosed({required this.opensAt, required this.onPickup});

  final int? opensAt;
  final VoidCallback onPickup;

  // Design value.
  static const _linkTopGap = 2.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final l10n = AppLocalizations.of(context);
    return _ByPhoneCard(
      bottomPadding: 0,
      alignTop: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _closedLine(l10n, opensAt),
            style: t.bodySemibold.copyWith(color: c.textPrimary),
          ),
          Text(
            l10n.checkoutByPhoneClosed,
            style: t.caption.copyWith(color: c.textSecondary),
          ),
          Padding(
            padding: const EdgeInsets.only(top: _linkTopGap),
            child: HikaLinkButton(
              label: l10n.areaPickup,
              onPressed: onPickup,
              padding: 0,
            ),
          ),
        ],
      ),
    );
  }
}
