import 'package:flutter/material.dart';

import '../../theme/hika_spacing.dart';
import '../../widgets/hika_text_field.dart';
import 'gallery_section.dart';

/// Every field state from `M1-Inputs`: empty, filled, error, disabled, LTR with helper.
/// Texts are the design's Arabic examples.
class InputsSection extends StatefulWidget {
  const InputsSection({super.key});

  @override
  State<InputsSection> createState() => _InputsSectionState();
}

class _InputsSectionState extends State<InputsSection> {
  final _empty = TextEditingController();
  final _filled = TextEditingController(text: 'أحمد محمد');
  final _error = TextEditingController(text: '0101234');
  final _disabled = TextEditingController(text: 'ahmed@gmail.com');
  final _phone = TextEditingController();

  @override
  void dispose() {
    for (final c in [_empty, _filled, _error, _disabled, _phone]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: HikaSpacing.lg);
    return GallerySection(
      title: 'Inputs',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HikaTextField(
            label: 'الاسم',
            controller: _empty,
            placeholder: 'أحمد محمد',
          ),
          gap,
          HikaTextField(label: 'الاسم', controller: _filled),
          gap,
          HikaTextField(
            label: 'رقم الهاتف',
            controller: _error,
            ltr: true,
            keyboardType: TextInputType.phone,
            errorText: 'الرقم ناقص. رقم الهاتف 11 رقماً ويبدأ بـ 01',
          ),
          gap,
          HikaTextField(
            label: 'البريد الإلكتروني',
            controller: _disabled,
            ltr: true,
            enabled: false,
            helperText: 'يمكن تغيير البريد الإلكتروني من الإعدادات',
          ),
          gap,
          HikaTextField(
            label: 'رقم الهاتف',
            controller: _phone,
            placeholder: '01012345678',
            ltr: true,
            keyboardType: TextInputType.phone,
            helperText: 'يتصل المندوب بهذا الرقم إذا لم يجد المكان',
          ),
        ],
      ),
    );
  }
}
