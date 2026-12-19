import 'package:flutter/material.dart';

import '../../theme/hika_spacing.dart';
import '../../widgets/hika_dropdown_field.dart';
import '../../widgets/hika_multiline_field.dart';
import '../../widgets/hika_password_field.dart';
import '../../widgets/hika_search_field.dart';
import '../../widgets/hika_text_field.dart';
import 'gallery_section.dart';

/// Every field state from `M1-Inputs`: empty, filled, error, disabled, LTR with helper,
/// LTR with a hint on focus, error with a detail line (`M5-15-Parts`),
/// password, multiline with counter (empty and error), dropdown (value, empty,
/// disabled), search (empty, typed, disabled with a reason).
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
  final _code = TextEditingController();
  final _codeError = TextEditingController(text: 'HIKA2O');
  final _password = TextEditingController(text: 'hika2026');
  final _description = TextEditingController();
  final _descriptionError = TextEditingController();
  final _searchEmpty = TextEditingController();
  final _searchTyped = TextEditingController(text: 'فطير');
  final _searchDisabled = TextEditingController();
  String? _area = 'سيدي سالم';

  @override
  void dispose() {
    for (final c in [
      _empty,
      _filled,
      _error,
      _disabled,
      _phone,
      _code,
      _codeError,
      _password,
      _description,
      _descriptionError,
      _searchEmpty,
      _searchTyped,
      _searchDisabled,
    ]) {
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
          HikaTextField(label: 'الاسم', controller: _empty),
          gap,
          HikaTextField(label: 'الاسم', controller: _filled),
          gap,
          HikaTextField(
            label: 'رقم الهاتف',
            controller: _error,
            ltr: true,
            keyboardType: TextInputType.phone,
            errorText: 'الرقم ناقص رقم الهاتف 11 رقما ويبدأ بـ 01',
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
            ltr: true,
            keyboardType: TextInputType.phone,
            helperText: 'يتصل المندوب بهذا الرقم إذا لم يجد المكان',
          ),
          gap,
          HikaTextField(
            label: 'كود الخصم',
            controller: _code,
            ltr: true,
            hintText: 'مثلا HIKA20',
          ),
          gap,
          HikaTextField(
            label: 'كود الخصم',
            controller: _codeError,
            ltr: true,
            errorText: 'هذا الكود غير موجود',
            errorDetail: 'لا فرق بين الحروف الكبيرة والصغيرة',
          ),
          gap,
          HikaPasswordField(
            label: 'كلمة المرور',
            controller: _password,
            helperText: '8 حروف على الأقل',
          ),
          gap,
          HikaMultilineField(
            label: 'وصف المكان وأقرب علامة مميزة',
            controller: _description,
            maxLength: 150,
          ),
          gap,
          HikaMultilineField(
            label: 'وصف المكان',
            controller: _descriptionError,
            maxLength: 150,
            errorText: 'الوصف مطلوب ليصل المندوب إلى البيت',
          ),
          gap,
          // The picker comes in 06 (bottom sheet); here a tap toggles the value.
          HikaDropdownField(
            label: 'المنطقة أو القرية',
            value: _area,
            onTap: () =>
                setState(() => _area = _area == null ? 'سيدي سالم' : null),
          ),
          gap,
          const HikaDropdownField(
            label: 'المنطقة أو القرية',
            value: 'سيدي سالم',
            onTap: null,
          ),
          gap,
          HikaSearchField(
            semanticLabel: 'البحث في القائمة',
            controller: _searchEmpty,
            placeholder: 'بيتزا ميكس لحوم فطير حلو كريب',
          ),
          gap,
          HikaSearchField(
            semanticLabel: 'البحث في القائمة',
            controller: _searchTyped,
          ),
          gap,
          HikaSearchField(
            semanticLabel: 'البحث في القائمة',
            controller: _searchDisabled,
            disabledReason: 'البحث غير متاح دون إنترنت',
          ),
        ],
      ),
    );
  }
}
