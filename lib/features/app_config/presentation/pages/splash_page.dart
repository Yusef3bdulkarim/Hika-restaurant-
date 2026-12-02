import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_logo.dart';
import '../bloc/splash_bloc.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    context.read<SplashBloc>().add(const StartSplash());
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<SplashBloc, SplashState>(
      listener: (context, state) {
        if (state is SplashNavigate) {
          _navigate(context, state.route);
        }
      },
      child: Scaffold(
        backgroundColor: context.colors.background,
        body: const Center(
          child: HikaLogo(width: 160),
        ),
      ),
    );
  }

  void _navigate(BuildContext context, SplashRoute route) {
    switch (route) {
      case SplashRoute.home:
        context.go(AppRoutes.home);
      case SplashRoute.welcome:
        context.go(AppRoutes.welcome);
      case SplashRoute.forceUpdate:
        context.go(AppRoutes.forceUpdate);
      case SplashRoute.maintenance:
        context.go(AppRoutes.maintenance);
      case SplashRoute.optionalUpdate:
        // Task 07: show optional update dialog.
        break;
    }
  }
}
