import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/launcher/url_launcher_service.dart';
import '../../../../core/result/api_result.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_app_bar.dart';
import '../../../../core/widgets/hika_button.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_password_field.dart';
import '../../../../core/widgets/hika_snackbar.dart';
import '../../../../core/widgets/hika_text_field.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../app_config/presentation/bloc/app_config_bloc.dart';
import '../../domain/signup/signup_rules.dart';
import '../bloc/signup_bloc.dart';
import '../widgets/password_strength_meter.dart';

/// Signup form (design `M2-04-Signup`). Needs a [SignupBloc] above it.
///
/// Field errors come from the Bloc and show on submit only; typing in a field
/// clears its error. The button stays disabled until all five fields have text.
/// While loading the form ignores input; offline and error show an alert above
/// the button and keep the typed data. Success goes home with a snackbar.
class SignupPage extends StatefulWidget {
  const SignupPage({super.key, required this.launcher});

  /// Opens the terms and privacy pages.
  final UrlLauncherService launcher;

  @override
  State<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage> {
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();

  late final _controllers = [_firstName, _lastName, _email, _phone, _password];
  late final _fields = Listenable.merge(_controllers);

  /// Design gap between the form rows.
  static const _gap = 14.0;

  bool get _allFilled => _controllers.every((c) => c.text.isNotEmpty);

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  void _edited(SignupField field) =>
      context.read<SignupBloc>().add(SignupFieldEdited(field));

  void _passwordChanged(String password) {
    _edited(SignupField.password);
    context.read<SignupBloc>().add(SignupPasswordChanged(password));
  }

  // Raw values: the use cases validate and normalize them.
  void _submit() {
    // Closes the keyboard: with the form ignoring taps, the fields are
    // read-only until the result.
    FocusScope.of(context).unfocus();
    context.read<SignupBloc>().add(
      SignupSubmitted((
        firstName: _firstName.text,
        lastName: _lastName.text,
        email: _email.text,
        phone: _phone.text,
        password: _password.text,
      )),
    );
  }

  void _onSuccess(BuildContext context, SignupState _) {
    showHikaSnackbar(
      context,
      AppLocalizations.of(context).signupSuccess,
      tone: HikaSnackbarTone.success,
    );
    context.goNamed(AppRoutes.homeName);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textStyles = context.textStyles;
    return BlocListener<SignupBloc, SignupState>(
      listenWhen: (previous, current) =>
          previous.status != current.status &&
          current.status == SignupStatus.success,
      listener: _onSuccess,
      child: Scaffold(
        backgroundColor: colors.background,
        appBar: const HikaAppBar(),
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              HikaSpacing.screenMargin,
              HikaSpacing.xs,
              HikaSpacing.screenMargin,
              HikaSpacing.xl,
            ),
            child: _IgnoreWhileLoading(
              child: AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: _gap,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(l10n.signupTitle, style: textStyles.h1),
                    ),
                    // First name on the start side (right in RTL). Top
                    // aligned: one part's error must not move the other.
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: HikaSpacing.md,
                      children: [
                        Expanded(
                          child: _ErrorSelector(
                            field: SignupField.firstName,
                            builder: (errorText) => HikaTextField(
                              label: l10n.signupFirstNameLabel,
                              controller: _firstName,
                              errorText: errorText,
                              keyboardType: TextInputType.name,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.givenName],
                              onChanged: (_) => _edited(SignupField.firstName),
                            ),
                          ),
                        ),
                        Expanded(
                          child: _ErrorSelector(
                            field: SignupField.lastName,
                            builder: (errorText) => HikaTextField(
                              label: l10n.signupLastNameLabel,
                              controller: _lastName,
                              errorText: errorText,
                              keyboardType: TextInputType.name,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.familyName],
                              onChanged: (_) => _edited(SignupField.lastName),
                            ),
                          ),
                        ),
                      ],
                    ),
                    _ErrorSelector(
                      field: SignupField.email,
                      builder: (errorText) => HikaTextField(
                        label: l10n.signupEmailLabel,
                        controller: _email,
                        errorText: errorText,
                        ltr: true,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.email],
                        onChanged: (_) => _edited(SignupField.email),
                      ),
                    ),
                    _ErrorSelector(
                      field: SignupField.phone,
                      builder: (errorText) => HikaTextField(
                        label: l10n.signupPhoneLabel,
                        controller: _phone,
                        errorText: errorText,
                        ltr: true,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.telephoneNumber],
                        onChanged: (_) => _edited(SignupField.phone),
                      ),
                    ),
                    _PasswordSection(
                      controller: _password,
                      onChanged: _passwordChanged,
                    ),
                    BlocSelector<SignupBloc, SignupState, SignupStatus>(
                      selector: (state) => state.status,
                      builder: (context, status) => Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: _gap,
                        children: [
                          if (status == SignupStatus.offline)
                            InlineAlert(
                              tone: InlineAlertTone.neutral,
                              icon: HikaIcons.offline,
                              title: l10n.signupOffline,
                            ),
                          if (status == SignupStatus.error)
                            InlineAlert(
                              tone: InlineAlertTone.error,
                              title: l10n.signupError,
                            ),
                          Padding(
                            // Design: 2 more above the button than between the
                            // fields.
                            padding: const EdgeInsets.only(top: 2),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              spacing: HikaSpacing.sm,
                              children: [
                                ListenableBuilder(
                                  listenable: _fields,
                                  builder: (context, _) => HikaButton.primary(
                                    label: l10n.signupSubmit,
                                    size: HikaButtonSize.large,
                                    isLoading: status == SignupStatus.loading,
                                    onPressed: _allFilled ? _submit : null,
                                  ),
                                ),
                                _TermsLine(launcher: widget.launcher),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Ignores taps on [child] while the Bloc is loading. [child] is built once
/// by the caller, so only the [IgnorePointer] rebuilds.
class _IgnoreWhileLoading extends StatelessWidget {
  const _IgnoreWhileLoading({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<SignupBloc, SignupState, bool>(
      selector: (state) => state.status == SignupStatus.loading,
      builder: (context, loading) =>
          IgnorePointer(ignoring: loading, child: child),
    );
  }
}

/// Rebuilds [builder] only when this [field]'s error changes.
class _ErrorSelector extends StatelessWidget {
  const _ErrorSelector({required this.field, required this.builder});

  final SignupField field;
  final Widget Function(String? errorText) builder;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<SignupBloc, SignupState, SignupFieldError?>(
      selector: (state) => state.fieldErrors[field],
      builder: (context, error) => builder(
        error == null
            ? null
            : _errorText(AppLocalizations.of(context), field, error),
      ),
    );
  }
}

/// Password field, strength meter, then the hint. While the password has an
/// error the field shows it and the hint is hidden.
class _PasswordSection extends StatelessWidget {
  const _PasswordSection({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocSelector<SignupBloc, SignupState, SignupFieldError?>(
      selector: (state) => state.fieldErrors[SignupField.password],
      builder: (context, error) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: HikaSpacing.inline,
        children: [
          HikaPasswordField(
            label: l10n.signupPasswordLabel,
            controller: controller,
            errorText: error == null
                ? null
                : _errorText(l10n, SignupField.password, error),
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.newPassword],
            onChanged: onChanged,
          ),
          BlocSelector<SignupBloc, SignupState, PasswordStrength>(
            selector: (state) => state.strength,
            builder: (context, strength) =>
                PasswordStrengthMeter(strength: strength),
          ),
          if (error == null)
            Text(
              l10n.signupPasswordHint,
              style: context.textStyles.caption.copyWith(
                color: context.colors.textSecondary,
              ),
            ),
        ],
      ),
    );
  }
}

/// «الشروط» and «سياسة الخصوصية» inside the sentence. Each word is a link only
/// when the config has its URL; without one it stays plain text. A page that
/// cannot open shows a snackbar.
class _TermsLine extends StatefulWidget {
  const _TermsLine({required this.launcher});

  final UrlLauncherService launcher;

  @override
  State<_TermsLine> createState() => _TermsLineState();
}

class _TermsLineState extends State<_TermsLine> {
  final _termsTap = TapGestureRecognizer();
  final _privacyTap = TapGestureRecognizer();

  // Stand-ins for the two words: splitting the translated sentence on them
  // keeps the translator's word order.
  static const _termsSlot = '\u0001';
  static const _privacySlot = '\u0002';
  static final _slots = RegExp('[$_termsSlot$_privacySlot]');

  @override
  void dispose() {
    _termsTap.dispose();
    _privacyTap.dispose();
    super.dispose();
  }

  Future<void> _open(String url) async {
    final result = await widget.launcher.openWebPage(url);
    if (result is ApiFailure && mounted) {
      showHikaSnackbar(
        context,
        AppLocalizations.of(context).signupLinkOpenFailed,
        tone: HikaSnackbarTone.error,
      );
    }
  }

  InlineSpan _word(String text, String? url, TapGestureRecognizer tap) {
    if (url == null) return TextSpan(text: text);
    return TextSpan(
      text: text,
      style: context.textStyles.captionSemibold.copyWith(
        color: context.colors.primaryDeep,
      ),
      recognizer: tap..onTap = () => _open(url),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocSelector<
      AppConfigBloc,
      AppConfigState,
      ({String? terms, String? privacy})
    >(
      selector: (state) => switch (state) {
        AppConfigLoaded(:final config) => (
          terms: config.termsUrl,
          privacy: config.privacyUrl,
        ),
        _ => (terms: null, privacy: null),
      },
      builder: (context, urls) {
        final spans = <InlineSpan>[];
        l10n
            .signupTerms(_termsSlot, _privacySlot)
            .splitMapJoin(
              _slots,
              onMatch: (match) {
                spans.add(
                  match[0] == _termsSlot
                      ? _word(l10n.signupTermsLink, urls.terms, _termsTap)
                      : _word(
                          l10n.signupPrivacyLink,
                          urls.privacy,
                          _privacyTap,
                        ),
                );
                return '';
              },
              onNonMatch: (text) {
                if (text.isNotEmpty) spans.add(TextSpan(text: text));
                return '';
              },
            );
        return Text.rich(
          TextSpan(children: spans),
          textAlign: TextAlign.center,
          style: context.textStyles.caption.copyWith(
            color: context.colors.textSecondary,
          ),
        );
      },
    );
  }
}

/// Name and password never get `exists` from the server today; if they do,
/// they show their own invalid message rather than nothing.
String _errorText(
  AppLocalizations l10n,
  SignupField field,
  SignupFieldError error,
) => switch ((field, error)) {
  (SignupField.firstName, SignupFieldError.tooShort) =>
    l10n.signupFirstNameTooShort,
  (SignupField.firstName, _) => l10n.signupFirstNameInvalid,
  (SignupField.lastName, SignupFieldError.tooShort) =>
    l10n.signupLastNameTooShort,
  (SignupField.lastName, _) => l10n.signupLastNameInvalid,
  (SignupField.email, SignupFieldError.exists) => l10n.signupEmailExists,
  (SignupField.email, _) => l10n.signupEmailInvalid,
  (SignupField.phone, SignupFieldError.exists) => l10n.signupPhoneExists,
  (SignupField.phone, _) => l10n.signupPhoneInvalid,
  (SignupField.password, SignupFieldError.tooShort) =>
    l10n.signupPasswordTooShort,
  (SignupField.password, _) => l10n.signupPasswordTooLong,
};
