import 'package:flutter/material.dart';

import '../widgets/hika_app_bar.dart';

/// Temporary page used by each shell tab until the real feature is built (E3+).
class PlaceholderTabPage extends StatelessWidget {
  const PlaceholderTabPage({required this.title, super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: HikaAppBar(title: title),
      body: Center(child: Text(title)),
    );
  }
}
