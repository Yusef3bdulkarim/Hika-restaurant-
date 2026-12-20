import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../features/address/domain/entities/address.dart';
import '../../features/address/domain/usecases/watch_addresses.dart';
import '../../features/auth/domain/entities/auth_reason.dart';
import '../../features/auth/presentation/account_gate.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../di/injection.dart';
import '../l10n/generated/app_localizations.dart';
import '../result/api_result.dart';
import '../router/app_routes.dart';
import '../theme/hika_spacing.dart';
import '../widgets/hika_app_bar.dart';
import '../widgets/hika_button.dart';
import '../widgets/hika_snackbar.dart';

/// The account tab of the dev flavor: opens the address form until its real
/// ways in are built (address/05), which removes this file. Text is plain
/// English: this page never ships in prod.
class AddressFormEntry extends StatelessWidget {
  const AddressFormEntry({super.key});

  Future<void> _openNew(BuildContext context) async {
    if (!await requireAccount(context, AuthReason.general)) return;
    if (context.mounted) unawaited(context.push(AppRoutes.address));
  }

  Future<void> _openLast(BuildContext context) async {
    if (!await requireAccount(context, AuthReason.general)) return;
    if (!context.mounted) return;
    final authState = context.read<AuthBloc>().state;
    if (authState is! AuthSignedIn) return;
    // `first` ends the listening.
    final result = await sl<WatchAddresses>()(authState.user.uid).first;
    if (!context.mounted) return;
    switch (result) {
      case ApiSuccess(data: AddressList(addresses: [..., final last])):
        unawaited(context.push(AppRoutes.address, extra: last));
      case ApiSuccess():
        showHikaSnackbar(context, 'No saved address yet');
      case ApiFailure():
        showHikaSnackbar(context, 'Addresses not loaded, try again');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: HikaAppBar(title: AppLocalizations.of(context).navAccount),
    body: Padding(
      padding: const EdgeInsets.all(HikaSpacing.screenMargin),
      child: Column(
        spacing: HikaSpacing.md,
        children: [
          HikaButton.primary(
            label: 'New address',
            onPressed: () => _openNew(context),
          ),
          HikaButton.secondary(
            label: 'Edit last address',
            onPressed: () => _openLast(context),
          ),
        ],
      ),
    ),
  );
}
