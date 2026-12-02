import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/usecases/check_first_launch.dart';
import '../../domain/utils/version_compare.dart';
import 'app_config_bloc.dart';

part 'splash_event.dart';
part 'splash_state.dart';

class SplashBloc extends Bloc<SplashEvent, SplashState> {
  SplashBloc(
    this._appConfigBloc,
    this._checkFirstLaunch,
    this._packageInfo,
  ) : super(const SplashLoading()) {
    on<StartSplash>(_onStartSplash, transformer: droppable());
    on<DismissOptionalUpdate>(_onDismissOptionalUpdate, transformer: droppable());
  }

  final AppConfigBloc _appConfigBloc;
  final CheckFirstLaunch _checkFirstLaunch;
  final PackageInfo _packageInfo;

  Future<void> _onDismissOptionalUpdate(
    DismissOptionalUpdate event,
    Emitter<SplashState> emit,
  ) async {
    final configState = _appConfigBloc.state;
    if (configState is! AppConfigLoaded) {
      emit(const SplashNavigate(SplashRoute.home));
      return;
    }
    final config = configState.config;
    if (config.isUnderMaintenance) {
      emit(const SplashNavigate(SplashRoute.maintenance));
      return;
    }
    emit(SplashNavigate(await _isFirstLaunch()
        ? SplashRoute.welcome
        : SplashRoute.home));
  }

  Future<void> _onStartSplash(
    StartSplash event,
    Emitter<SplashState> emit,
  ) async {
    if (_appConfigBloc.state is! AppConfigLoaded) {
      _appConfigBloc.add(const LoadAppConfig());
      await emit.forEach<AppConfigState>(
        _appConfigBloc.stream
            .where((s) => s is AppConfigLoaded || s is AppConfigError)
            .take(1),
        onData: (_) => const SplashLoading(),
      );
    }

    final configState = _appConfigBloc.state;
    if (configState is! AppConfigLoaded) {
      emit(const SplashNavigate(SplashRoute.home));
      return;
    }

    final config = configState.config;
    final appVersion = _packageInfo.version;

    if (compareVersions(appVersion, config.minSupportedVersion) < 0) {
      emit(const SplashNavigate(SplashRoute.forceUpdate));
      return;
    }
    if (compareVersions(appVersion, config.latestVersion) < 0) {
      emit(const SplashNavigate(SplashRoute.optionalUpdate));
      return;
    }
    if (config.isUnderMaintenance) {
      emit(const SplashNavigate(SplashRoute.maintenance));
      return;
    }

    emit(SplashNavigate(await _isFirstLaunch()
        ? SplashRoute.welcome
        : SplashRoute.home));
  }

  Future<bool> _isFirstLaunch() async {
    final result = await _checkFirstLaunch(const NoParams());
    return switch (result) {
      ApiSuccess(:final data) => data,
      ApiFailure() => false,
    };
  }
}
