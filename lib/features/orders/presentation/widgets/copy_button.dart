import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_pressable.dart';

/// «نسخ» next to a value of the transfer page (designs `M1-Payment`,
/// `M5-18-Transfer`): a tap puts [text] on the clipboard, and the button says
/// «تم النسخ» for [copiedFor], read out by screen readers when it appears
/// (plan 08 X7). Another tap copies again and the 2 seconds start again.
class CopyButton extends StatefulWidget {
  const CopyButton({
    required this.text,
    required this.semanticLabel,
    super.key,
  });

  /// What goes to the clipboard, as the bank app needs it.
  final String text;

  /// Read in place of «نسخ», e.g. «نسخ المبلغ».
  final String semanticLabel;

  /// How long «تم النسخ» shows after the last copy.
  static const copiedFor = Duration(seconds: 2);

  @override
  State<CopyButton> createState() => _CopyButtonState();
}

class _CopyButtonState extends State<CopyButton> {
  bool _copied = false;
  Timer? _timer;

  // Design values, off the 4 scale.
  static const _iconSize = 18.0;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.text));
    if (!mounted) return;
    _timer?.cancel();
    _timer = Timer(CopyButton.copiedFor, () => setState(() => _copied = false));
    setState(() => _copied = true);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = AppLocalizations.of(context);
    final (icon, label, color) = _copied
        ? (HikaIcons.check, l10n.copied, c.textPrimary)
        : (HikaIcons.copy, l10n.copy, c.primaryDeep);
    return HikaPressable(
      onTap: _copy,
      builder: (context, _) => Semantics(
        label: _copied ? label : widget.semanticLabel,
        liveRegion: _copied,
        excludeSemantics: true,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: HikaSpacing.minTouchTarget,
            minHeight: HikaSpacing.minTouchTarget,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: HikaSpacing.md),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: HikaSpacing.inline,
              children: [
                HikaIcon(icon, size: _iconSize, color: color),
                Text(
                  label,
                  style: context.textStyles.labelStrong.copyWith(color: color),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
