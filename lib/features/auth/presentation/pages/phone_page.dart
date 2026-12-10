import 'dart:ui' show SemanticsValidationResult;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_button.dart';
import '../../../../core/widgets/hika_field_parts.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_snackbar.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/phone_bloc.dart';
import '../widgets/auth_dark_frame.dart';

/// Phone screen (`M2-08-Phone`): a signed-in user without a profile adds a
/// phone once. Save leaves with `true` and a snackbar on the screen below;
/// back (top button or system back) signs out and leaves with `false`.
/// Leaving pops when a route is below (Auth), else goes home (opened from the
/// splash). Needs a [PhoneBloc] and the app [AuthBloc] above it.
class PhonePage extends StatefulWidget {
  const PhonePage({super.key});

  @override
  State<PhonePage> createState() => _PhonePageState();
}

class _PhonePageState extends State<PhonePage> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _leave(BuildContext context, {required bool saved}) {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop(saved);
    } else {
      context.go(AppRoutes.home);
    }
  }

  void _onFinished(BuildContext context, PhoneState state) {
    switch (state) {
      case PhoneSaved():
        context.read<AuthBloc>().add(const AuthProfileCompleted());
        // Shown before leaving: the app messenger keeps it on the screen below.
        showHikaSnackbar(
          context,
          AppLocalizations.of(context).phoneDone,
          tone: HikaSnackbarTone.success,
        );
        _leave(context, saved: true);
      case PhoneSignedOut():
        _leave(context, saved: false);
      case PhoneIdle() || PhoneSaving() || PhoneSigningOut() || PhoneFailed():
        return;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<PhoneBloc, PhoneState>(
      listenWhen: (_, state) => state is PhoneSaved || state is PhoneSignedOut,
      listener: _onFinished,
      child: _BackGuard(
        child: AuthDarkFrame(
          topButton: const _BackButton(),
          card: _Card(controller: _controller),
        ),
      ),
    );
  }
}

/// Save or sign-out running: the number and back are locked.
bool _isBusy(PhoneState state) =>
    state is PhoneSaving || state is PhoneSigningOut;

void _submit(BuildContext context, String raw) =>
    context.read<PhoneBloc>().add(PhoneSubmitted(raw));

/// System back signs out like the top button; blocked while busy.
class _BackGuard extends StatelessWidget {
  const _BackGuard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<PhoneBloc, PhoneState, bool>(
      selector: _isBusy,
      builder: (context, busy) => PopScope<bool>(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop || busy) return;
          context.read<PhoneBloc>().add(const PhoneBackPressed());
        },
        child: child,
      ),
    );
  }
}

/// Back arrow: signs out. Off while saving, a spinner while signing out.
class _BackButton extends StatelessWidget {
  const _BackButton();

  @override
  Widget build(BuildContext context) {
    final state = context.select((PhoneBloc bloc) => bloc.state);
    return AuthDarkIconButton(
      icon: HikaIcons.back,
      semanticLabel: AppLocalizations.of(context).appBarBack,
      busy: state is PhoneSigningOut,
      onTap: state is PhoneSaving
          ? null
          : () => context.read<PhoneBloc>().add(const PhoneBackPressed()),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.controller});

  final TextEditingController controller;

  /// Design values, kept local (no matching tokens).
  static const _logoGap = 18.0;
  static const _subtitleGap = 6.0;
  static const _formGap = 28.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AuthDarkCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AuthDarkLogo(),
          const SizedBox(height: _logoGap),
          AuthDarkTitle(l10n.phoneTitle),
          const SizedBox(height: _subtitleGap),
          Text(
            l10n.phoneSubtitle,
            textAlign: TextAlign.center,
            style: context.textStyles.body.copyWith(
              color: context.colors.onPrimaryMuted,
            ),
          ),
          const SizedBox(height: _formGap),
          _PhoneField(controller: controller),
          const _PhoneAlert(),
          const SizedBox(height: HikaSpacing.md),
          _SaveButton(controller: controller),
        ],
      ),
    );
  }
}

/// The number field on the dark card: LTR, digits only (ASCII, Arabic-Indic,
/// Persian), up to 11. Read-only while busy. Invalid and taken turn it to
/// the error look and mark it invalid for screen readers.
class _PhoneField extends StatelessWidget {
  const _PhoneField({required this.controller});

  final TextEditingController controller;

  /// `01` + 9 digits (`phone_rules.dart`).
  static const _maxLength = 11;
  static final _digits = RegExp('[0-9٠-٩۰-۹]');

  /// Design values, kept local (no matching tokens).
  static const _fontSize = 17.0;
  static const _lineHeight = 24.0;
  static const _letterSpacing = 0.04 * _fontSize;
  static const _activeBorderWidth = 1.5;
  static const _busyBorderAlpha = 0.4;

  @override
  Widget build(BuildContext context) {
    final state = context.select((PhoneBloc bloc) => bloc.state);
    final busy = _isBusy(state);
    final hasError = switch (state) {
      PhoneFailed(error: PhoneError.invalid || PhoneError.taken) => true,
      _ => false,
    };
    final colors = context.colors;
    final body = context.textStyles.body;

    final labelStyle = WidgetStateTextStyle.resolveWith(
      (states) => body.copyWith(
        color: switch ((hasError, busy, states.contains(WidgetState.focused))) {
          (true, _, _) => colors.errorBg,
          (false, false, true) => colors.onPrimary,
          (false, _, _) => colors.borderStrong,
        },
      ),
    );

    OutlineInputBorder border(Color color, {double width = 1}) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(HikaRadii.md),
          borderSide: BorderSide(color: color, width: width),
        );
    // The design's busy border is dashed; Flutter has no dashed outline.
    final busyBorder = border(
      colors.background.withValues(alpha: _busyBorderAlpha),
    );
    final errorBorder = border(colors.errorBg, width: _activeBorderWidth);

    return Semantics(
      validationResult: hasError
          ? SemanticsValidationResult.invalid
          : SemanticsValidationResult.none,
      child: TextField(
        controller: controller,
        readOnly: busy,
        keyboardType: TextInputType.phone,
        textInputAction: TextInputAction.done,
        autofillHints: const [AutofillHints.telephoneNumber],
        inputFormatters: [
          FilteringTextInputFormatter.allow(_digits),
          LengthLimitingTextInputFormatter(_maxLength),
        ],
        onChanged: (_) => context.read<PhoneBloc>().add(const PhoneEdited()),
        // Busy needs no check: a read-only field has no keyboard connection.
        onSubmitted: (raw) {
          if (raw.isEmpty) return;
          _submit(context, raw);
        },
        textDirection: TextDirection.ltr,
        style: context.textStyles.bodyStrong.copyWith(
          fontSize: _fontSize,
          height: _lineHeight / _fontSize,
          letterSpacing: _letterSpacing,
          fontFeatures: const [FontFeature.tabularFigures()],
          color: busy ? colors.onPrimaryMuted : colors.onPrimary,
        ),
        cursorColor: colors.onPrimary,
        decoration: InputDecoration(
          labelText: AppLocalizations.of(context).phoneLabel,
          labelStyle: labelStyle,
          floatingLabelStyle: labelStyle,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: HikaSpacing.lg,
            vertical: hikaFieldVerticalPadding,
          ),
          enabledBorder: busy
              ? busyBorder
              : hasError
              ? errorBorder
              : border(colors.borderStrong),
          focusedBorder: busy
              ? busyBorder
              : hasError
              ? errorBorder
              : border(colors.onPrimary, width: _activeBorderWidth),
        ),
      ),
    );
  }
}

/// The failure under the field: invalid / taken / error (also a failed
/// sign-out) as an error, offline as a warning. Nothing otherwise.
class _PhoneAlert extends StatelessWidget {
  const _PhoneAlert();

  @override
  Widget build(BuildContext context) {
    final error = context.select(
      (PhoneBloc bloc) => switch (bloc.state) {
        PhoneFailed(:final error) => error,
        _ => null,
      },
    );
    if (error == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: HikaSpacing.md),
      child: switch (error) {
        PhoneError.invalid => InlineAlert(
          tone: InlineAlertTone.error,
          title: l10n.phoneInvalid,
        ),
        PhoneError.taken => InlineAlert(
          tone: InlineAlertTone.error,
          title: l10n.phoneTaken,
        ),
        PhoneError.offline => InlineAlert(
          tone: InlineAlertTone.warning,
          icon: HikaIcons.offline,
          title: l10n.authOffline,
        ),
        PhoneError.error => InlineAlert(
          tone: InlineAlertTone.error,
          title: l10n.authError,
        ),
      },
    );
  }
}

/// Off while the field is empty; any text enables it and the rules run on
/// tap. A spinner while saving, off while signing out.
class _SaveButton extends StatelessWidget {
  const _SaveButton({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final state = context.select((PhoneBloc bloc) => bloc.state);
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) => HikaButton.inverse(
        label: AppLocalizations.of(context).phoneSave,
        size: HikaButtonSize.large,
        isLoading: state is PhoneSaving,
        onPressed: value.text.isEmpty || state is PhoneSigningOut
            ? null
            : () => _submit(context, value.text),
      ),
    );
  }
}
