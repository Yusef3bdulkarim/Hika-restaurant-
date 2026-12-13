import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_multiline_field.dart';
import '../../../../core/widgets/hika_pressable.dart';
import '../../domain/entities/item_selection.dart';

/// «ملاحظات للمطبخ» on a warm surface (design `M4-12`). A tap opens the note
/// field under it with the keyboard up, another tap closes it. Closed, the
/// row shows the note, or «اختياري» while there is none.
///
/// [note] is read once, when the row is built for the first time: after that
/// the field holds the text and reports each change through [onChanged].
class ItemNotesRow extends StatefulWidget {
  const ItemNotesRow({required this.note, required this.onChanged, super.key});

  final String note;
  final ValueChanged<String> onChanged;

  @override
  State<ItemNotesRow> createState() => _ItemNotesRowState();
}

class _ItemNotesRowState extends State<ItemNotesRow> {
  late final _controller = TextEditingController(text: widget.note);
  final _focus = FocusNode();
  bool _open = false;

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _toggle() {
    setState(() => _open = !_open);
    // The field is attached on the next frame; the node takes the focus then.
    _open ? _focus.requestFocus() : _focus.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: HikaSpacing.md,
      children: [
        ListenableBuilder(
          listenable: _controller,
          builder: (context, _) =>
              _NotesHeader(note: _controller.text, open: _open, onTap: _toggle),
        ),
        if (_open)
          HikaMultilineField(
            label: l10n.itemNotesFieldLabel,
            controller: _controller,
            focusNode: _focus,
            maxLength: maxNoteLength,
            onChanged: widget.onChanged,
          ),
      ],
    );
  }
}

/// The tappable row: note icon, title with the note or «اختياري», chevron.
class _NotesHeader extends StatelessWidget {
  const _NotesHeader({
    required this.note,
    required this.open,
    required this.onTap,
  });

  final String note;
  final bool open;
  final VoidCallback onTap;

  static const _minHeight = 64.0;
  static const _iconCircle = 40.0;
  static const _icon = 20.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final styles = context.textStyles;
    return HikaPressable(
      onTap: onTap,
      // Merged into the pressable's node, so the button reads open or closed.
      builder: (context, _) => Semantics(
        expanded: open,
        child: Container(
          constraints: const BoxConstraints(minHeight: _minHeight),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: c.surfaceMuted,
            borderRadius: BorderRadius.circular(HikaRadii.lg),
          ),
          child: Row(
            spacing: HikaSpacing.md,
            children: [
              Container(
                width: _iconCircle,
                height: _iconCircle,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: c.background,
                  shape: BoxShape.circle,
                ),
                child: HikaIcon(
                  HikaIcons.edit,
                  size: _icon,
                  color: c.primaryDeep,
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.itemNotesTitle,
                      style: styles.bodySemibold.copyWith(color: c.textPrimary),
                    ),
                    Text(
                      note.isEmpty ? l10n.itemOptional : note,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: styles.caption.copyWith(color: c.textSecondary),
                    ),
                  ],
                ),
              ),
              RotatedBox(
                quarterTurns: open ? 2 : 0,
                child: HikaIcon(
                  HikaIcons.chevronDown,
                  size: _icon,
                  color: c.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
