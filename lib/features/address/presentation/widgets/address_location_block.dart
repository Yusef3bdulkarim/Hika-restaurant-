import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_button.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_pressable.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../bloc/address_form_bloc.dart';

/// Part 1 of the address form (design `M2-07C-Address`: empty, locating,
/// filled, denied, approx, gpsoff, failed): sharing where the phone is now.
///
/// The button, or the card when there is a location. A [note] takes the place
/// of the button, and goes under the card (M17). While locating the button
/// shows even when there is a location: the design has no busy card.
class AddressLocationBlock extends StatelessWidget {
  const AddressLocationBlock({
    required this.hasLocation,
    required this.isLocating,
    required this.note,
    required this.onLocate,
    required this.onRemove,
    required this.onSettings,
    super.key,
  });

  final bool hasLocation;
  final bool isLocating;
  final LocationNote? note;

  /// The button, «تحديث», and the retry of a failed reading.
  final VoidCallback onLocate;
  final VoidCallback onRemove;

  /// The action of every other note.
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final note = this.note;
    if (isLocating || (!hasLocation && note == null)) {
      return _LocateButton(isLocating: isLocating, onLocate: onLocate);
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: HikaSpacing.sm,
      children: [
        if (hasLocation) _LocatedCard(onUpdate: onLocate, onRemove: onRemove),
        if (note != null)
          _Note(note, onLocate: onLocate, onSettings: onSettings),
      ],
    );
  }
}

/// The button with why to share the location, and where it is kept.
class _LocateButton extends StatelessWidget {
  const _LocateButton({required this.isLocating, required this.onLocate});

  final bool isLocating;
  final VoidCallback onLocate;

  static const _privacyIconSize = 16.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = AppLocalizations.of(context);
    final lineStyle = context.textStyles.caption.copyWith(
      color: c.textSecondary,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: HikaSpacing.sm,
      children: [
        HikaButton.secondary(
          label: l10n.addressLocate,
          icon: HikaIcons.myLocation,
          size: HikaButtonSize.large,
          isLoading: isLocating,
          loadingLabel: l10n.addressLocating,
          onPressed: onLocate,
        ),
        Text(l10n.addressLocateReason, style: lineStyle),
        Row(
          spacing: HikaSpacing.inline,
          children: [
            HikaIcon(
              HikaIcons.shieldCheck,
              size: _privacyIconSize,
              color: c.textSecondary,
            ),
            Expanded(child: Text(l10n.addressLocatePrivacy, style: lineStyle)),
          ],
        ),
      ],
    );
  }
}

class _LocatedCard extends StatelessWidget {
  const _LocatedCard({required this.onUpdate, required this.onRemove});

  final VoidCallback onUpdate;
  final VoidCallback onRemove;

  // Design values. The buttons keep their own space at the end.
  static const _minHeight = 56.0;
  static const _gap = 10.0;
  static const _padding = EdgeInsetsDirectional.fromSTEB(
    HikaSpacing.md,
    HikaSpacing.xs,
    HikaSpacing.xs,
    HikaSpacing.xs,
  );

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = AppLocalizations.of(context);
    return Container(
      constraints: const BoxConstraints(minHeight: _minHeight),
      padding: _padding,
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.border),
        borderRadius: BorderRadius.circular(HikaRadii.md),
      ),
      child: Row(
        spacing: _gap,
        children: [
          const _Check(),
          Expanded(
            child: Text(
              l10n.addressLocated,
              style: context.textStyles.bodySemibold.copyWith(
                color: c.textPrimary,
              ),
            ),
          ),
          _CardAction(
            label: l10n.addressLocationUpdate,
            semanticLabel: l10n.addressLocationUpdateLabel,
            color: c.primaryDeep,
            onTap: onUpdate,
          ),
          _CardAction(
            label: l10n.addressLocationRemove,
            semanticLabel: l10n.addressLocationRemoveLabel,
            color: c.textPrimary,
            onTap: onRemove,
          ),
        ],
      ),
    );
  }
}

class _Check extends StatelessWidget {
  const _Check();

  // Design values.
  static const _size = 36.0;
  static const _iconSize = 20.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: _size,
      height: _size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: c.successBg, shape: BoxShape.circle),
      child: HikaIcon(HikaIcons.check, size: _iconSize, color: c.successFg),
    );
  }
}

/// A text button of the card. Its short label needs the card to be understood,
/// so screen readers get [semanticLabel].
class _CardAction extends StatelessWidget {
  const _CardAction({
    required this.label,
    required this.semanticLabel,
    required this.color,
    required this.onTap,
  });

  final String label;
  final String semanticLabel;
  final Color color;
  final VoidCallback onTap;

  /// Design value, off the 4 scale.
  static const _horizontalPadding = 10.0;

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
        padding: const EdgeInsets.symmetric(horizontal: _horizontalPadding),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: Text(
            label,
            style: context.textStyles.labelStrong.copyWith(color: color),
          ),
        ),
      ),
    ),
  );
}

/// Why there is no new location, with the way out. Never stops the save.
class _Note extends StatelessWidget {
  const _Note(this.note, {required this.onLocate, required this.onSettings});

  final LocationNote note;
  final VoidCallback onLocate;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return switch (note) {
      LocationNote.denied => InlineAlert(
        tone: InlineAlertTone.neutral,
        icon: HikaIcons.pinOff,
        title: l10n.addressDenied,
        message: l10n.addressDeniedMessage,
        actionLabel: l10n.addressDeniedAction,
        onAction: onSettings,
      ),
      LocationNote.approximate => InlineAlert(
        tone: InlineAlertTone.warning,
        title: l10n.addressApprox,
        actionLabel: l10n.addressApproxAction,
        onAction: onSettings,
      ),
      LocationNote.serviceOff => InlineAlert(
        tone: InlineAlertTone.neutral,
        icon: HikaIcons.pinOff,
        title: l10n.addressGpsOff,
        actionLabel: l10n.addressGpsOffAction,
        onAction: onSettings,
      ),
      LocationNote.failed => InlineAlert(
        tone: InlineAlertTone.neutral,
        title: l10n.addressLocateFailed,
        message: l10n.addressLocateFailedMessage,
        actionLabel: l10n.retry,
        onAction: onLocate,
      ),
    };
  }
}
