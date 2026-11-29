import 'package:flutter/material.dart';

import '../presentation/view_status.dart';
import '../theme/hika_spacing.dart';
import 'offline_bar.dart';
import 'state_views.dart';

/// Shows the right widget for a [ViewStatus]: [skeleton] while loading,
/// [builder] when there is content (under an [OfflineBar] when offline),
/// [empty], or the offline / error full screens with [onRetry].
///
/// It never reads the data: [builder] does. Needs a bounded height, like the
/// full screens it shows.
class HikaStatusView extends StatelessWidget {
  const HikaStatusView({
    required this.status,
    required this.builder,
    required this.skeleton,
    required this.empty,
    required this.onRetry,
    required this.offlineMessage,
    required this.offlineCachedMessage,
    super.key,
  });

  final ViewStatus status;
  final WidgetBuilder builder;
  final Widget skeleton;
  final Widget empty;
  final VoidCallback onRetry;

  /// Says what needs the connection (no internet, nothing saved).
  final String offlineMessage;

  /// Says the content is the saved copy (no internet).
  final String offlineCachedMessage;

  @override
  Widget build(BuildContext context) {
    return switch (status) {
      ViewStatus.initial || ViewStatus.loading => skeleton,
      // One Column for the 3 content states: the content keeps its State
      // (scroll position) when the connection drops or comes back.
      ViewStatus.success ||
      ViewStatus.refreshing ||
      ViewStatus.offlineCached => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (status == ViewStatus.offlineCached)
            // Design margin: 4 above, 8 under, screen margin on the sides.
            Padding(
              padding: const EdgeInsets.fromLTRB(
                HikaSpacing.screenMargin,
                HikaSpacing.xs,
                HikaSpacing.screenMargin,
                HikaSpacing.sm,
              ),
              child: OfflineBar(message: offlineCachedMessage),
            ),
          Expanded(child: builder(context)),
        ],
      ),
      ViewStatus.empty => empty,
      ViewStatus.offlineEmpty => OfflineFullScreen(
        message: offlineMessage,
        onRetry: onRetry,
      ),
      ViewStatus.error => ErrorFullScreen(onRetry: onRetry),
    };
  }
}
