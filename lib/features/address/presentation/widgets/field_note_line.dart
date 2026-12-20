import 'package:flutter/material.dart';

import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_icon.dart';

/// A small note under a field of the address form (design `M2-07C-Address`:
/// filled, far). It never stops the save. Read by screen readers when it
/// appears.
class FieldNoteLine extends StatelessWidget {
  const FieldNoteLine.info(this.text, {super.key})
    : message = null,
      _isWarning = false;

  const FieldNoteLine.warning(
    this.text, {
    required String this.message,
    super.key,
  }) : _isWarning = true;

  final String text;

  /// What to do about it, on its own line.
  final String? message;

  final bool _isWarning;

  static const _iconSize = 16.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final caption = context.textStyles.caption;
    final message = this.message;
    return Semantics(
      container: true,
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: HikaSpacing.inline,
        children: [
          Padding(
            // Centers the 16 icon on the first 20-high caption line.
            padding: const EdgeInsets.only(top: 2),
            child: HikaIcon(
              _isWarning ? HikaIcons.warning : HikaIcons.info,
              size: _iconSize,
              color: _isWarning ? c.warningIcon : c.textSecondary,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  text,
                  style: caption.copyWith(
                    color: _isWarning ? c.warningFg : c.textSecondary,
                  ),
                ),
                if (message != null)
                  Text(
                    message,
                    style: caption.copyWith(color: c.textSecondary),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
