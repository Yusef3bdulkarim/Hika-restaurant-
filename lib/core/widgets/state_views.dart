import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../theme/hika_spacing.dart';
import '../theme/theme_context.dart';
import 'hika_button.dart';
import 'hika_illustration.dart';

/// "Nothing here yet" inside a screen (design `M1-Feedback`): a 120
/// illustration, an `h2` title, one line, and a button for the first step.
class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.illustration,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    super.key,
  }) : assert(
         (actionLabel == null) == (onAction == null),
         'actionLabel and onAction go together',
       );

  final HikaIllustrations illustration;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Off the spacing scale, from the design.
  static const _verticalPadding = 20.0;

  @override
  Widget build(BuildContext context) {
    final styles = context.textStyles;
    return _StateLayout(
      illustration: HikaIllustration(
        illustration,
        size: HikaIllustrationSize.inline,
      ),
      title: title,
      titleStyle: styles.h2,
      message: message,
      messageStyle: styles.bodySmall,
      padding: const EdgeInsets.symmetric(
        horizontal: HikaSpacing.xl,
        vertical: _verticalPadding,
      ),
      gap: HikaSpacing.sm,
      buttonGap: HikaSpacing.sm,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }
}

/// Full-screen "something broke on our side" with a retry button. [title] and
/// [message] default to the generic texts.
class ErrorFullScreen extends StatelessWidget {
  const ErrorFullScreen({
    required this.onRetry,
    this.title,
    this.message,
    super.key,
  });

  final VoidCallback onRetry;
  final String? title;
  final String? message;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _FullScreenLayout(
      illustration: HikaIllustrations.serverError,
      title: title ?? l10n.errorScreenTitle,
      message: message ?? l10n.errorScreenMessage,
      onRetry: onRetry,
    );
  }
}

/// Full-screen "no internet and nothing saved" with a retry button. The
/// [message] says what needs the connection.
class OfflineFullScreen extends StatelessWidget {
  const OfflineFullScreen({
    required this.message,
    required this.onRetry,
    super.key,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return _FullScreenLayout(
      illustration: HikaIllustrations.offline,
      title: AppLocalizations.of(context).offlineTitle,
      message: message,
      onRetry: onRetry,
    );
  }
}

/// The 140 / `h1` / `body` size shared by the two full screens.
class _FullScreenLayout extends StatelessWidget {
  const _FullScreenLayout({
    required this.illustration,
    required this.title,
    required this.message,
    required this.onRetry,
  });

  final HikaIllustrations illustration;
  final String title;
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final styles = context.textStyles;
    return _StateLayout(
      illustration: HikaIllustration(illustration),
      title: title,
      titleStyle: styles.h1,
      message: message,
      messageStyle: styles.body,
      padding: const EdgeInsets.symmetric(
        horizontal: HikaSpacing.xl,
        vertical: HikaSpacing.xxl,
      ),
      gap: HikaSpacing.lg,
      // The design adds 8 above the button.
      buttonGap: HikaSpacing.xl,
      actionLabel: AppLocalizations.of(context).retry,
      onAction: onRetry,
    );
  }
}

/// Centered column that scrolls when big text does not fit. Needs a bounded
/// height (a screen body, a tab view or a sized box), like any scroll view.
class _StateLayout extends StatelessWidget {
  const _StateLayout({
    required this.illustration,
    required this.title,
    required this.titleStyle,
    required this.message,
    required this.messageStyle,
    required this.padding,
    required this.gap,
    required this.buttonGap,
    required this.actionLabel,
    required this.onAction,
  });

  final Widget illustration;
  final String title;
  final TextStyle titleStyle;
  final String message;
  final TextStyle messageStyle;
  final EdgeInsets padding;
  final double gap;
  final double buttonGap;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final actionLabel = this.actionLabel;
    return Center(
      child: SingleChildScrollView(
        padding: padding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            illustration,
            SizedBox(height: gap),
            Semantics(
              header: true,
              child: Text(
                title,
                style: titleStyle,
                textAlign: TextAlign.center,
              ),
            ),
            SizedBox(height: gap),
            Text(
              message,
              style: messageStyle.copyWith(color: context.colors.textSecondary),
              textAlign: TextAlign.center,
            ),
            if (actionLabel != null) ...[
              SizedBox(height: buttonGap),
              // Hugs its label (the primary button fills the width otherwise).
              IntrinsicWidth(
                child: HikaButton.primary(
                  label: actionLabel,
                  onPressed: onAction,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
