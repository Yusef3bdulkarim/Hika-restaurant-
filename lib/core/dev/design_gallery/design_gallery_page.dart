import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../router/app_routes.dart';
import '../../theme/hika_spacing.dart';
import 'asset_sections.dart';
import 'control_sections.dart';
import 'feedback_sections.dart';
import 'gallery_section.dart';
import 'input_sections.dart';
import 'media_sections.dart';
import 'navigation_sections.dart';
import 'selection_sections.dart';
import 'token_sections.dart';

/// Dev-only page that shows every token and component with all its states.
/// Each design-system task adds its section here. Text is plain English:
/// this page never ships in prod.
class DesignGalleryPage extends StatelessWidget {
  const DesignGalleryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Design gallery')),
      body: ListView(
        padding: const EdgeInsets.all(HikaSpacing.screenMargin),
        children: const [
          _ScreensSection(),
          ColorsSection(),
          TypeSection(),
          SpacingSection(),
          RadiiSection(),
          ShadowsSection(),
          IconsSection(),
          IllustrationsSection(),
          LogoSection(),
          ButtonsSection(),
          InputsSection(),
          ChipsSection(),
          ChecksSection(),
          QuantitySection(),
          SegmentedSection(),
          RatingSection(),
          TabsSection(),
          BadgesSection(),
          AlertsSection(),
          SnackbarSection(),
          OverlaysSection(),
          SkeletonSection(),
          StatesSection(),
          StatusViewSection(),
          NavigationSection(),
          ImagesSection(),
          StampSection(),
        ],
      ),
    );
  }
}

/// Screens that nothing in the app opens yet, for device checks.
class _ScreensSection extends StatelessWidget {
  const _ScreensSection();

  @override
  Widget build(BuildContext context) {
    return GallerySection(
      title: 'Screens',
      child: ListTile(
        title: const Text('Auth'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.push(AppRoutes.auth),
      ),
    );
  }
}
