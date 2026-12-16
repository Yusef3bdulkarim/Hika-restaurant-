import 'package:flutter/material.dart';

import '../widgets/hika_app_bar.dart';

/// Temporary page used by each shell tab until the real feature is built (E3+).
/// The body shows [message], or [title] when no message is given, with an
/// optional [action] under it.
class PlaceholderTabPage extends StatelessWidget {
  const PlaceholderTabPage({
    required this.title,
    this.message,
    this.action,
    super.key,
  });

  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: HikaAppBar(title: title),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [Text(message ?? title), ?action],
        ),
      ),
    );
  }
}
