import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/app_config.dart';
import '../../domain/usecases/check_first_launch.dart';
import '../../domain/utils/version_compare.dart';
import 'app_config_bloc.dart';

part 'splash_event.dart';
part 'splash_state.dart';

/// Depends on [AppConfigBloc] and [PackageInfo], not only on use cases, on
/// purpose: the config is app-lifetime state shared with other screens, so
/// the splash loads it through that one bloc and every screen sees the same
/// result, and the app version is a platform fact with no business rule to
/// wrap.
class SplashBloc extends Bloc<SplashEvent, SplashState> {
  SplashBloc(this._appConfigBloc, this._checkFirstLaunch, this._packageInfo)
    : super(const SplashLoading()) {
    on<StartSplash>(_onStartSplash, transformer: droppable());
    on<RetrySplash>(_onRetrySplash, transformer: droppable());
    on<DismissOptionalUpdate>(
      _onDismissOptionalUpdate,
      transformer: droppable(),
    );
  }

  /// Loading longer than this shows the slow hint on the splash.
  static const slowAfter = Duration(seconds: 3);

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
    emit(
      SplashNavigate(
        await _isFirstLaunch() ? SplashRoute.welcome : SplashRoute.home,
      ),
    );
  }

  Future<void> _onStartSplash(StartSplash event, Emitter<SplashState> emit) =>
      _runFlow(emit);

  Future<void> _onRetrySplash(
    RetrySplash event,
    Emitter<SplashState> emit,
  ) async {
    emit(const SplashLoading());
    await _runFlow(emit);
  }

  Future<void> _runFlow(Emitter<SplashState> emit) async {
    final slowTimer = Timer(slowAfter, () {
      if (!emit.isDone && state is SplashLoading) {
        emit(const SplashLoading(isSlow: true));
      }
    });
    try {
      await _loadAndRoute(emit);
    } finally {
      slowTimer.cancel();
    }
  }

  Future<void> _loadAndRoute(Emitter<SplashState> emit) async {
    // Always load: a retry (e.g. from maintenance) must see the latest config.
    _appConfigBloc.add(const LoadAppConfig());
    AppConfigState? result;
    await emit.onEach<AppConfigState>(
      _appConfigBloc.stream
          .where((s) => s is AppConfigLoaded || s is AppConfigError)
          .take(1),
      onData: (s) => result = s,
    );

    switch (result) {
      case AppConfigLoaded(:final config):
        await _routeForConfig(config, emit);
      case AppConfigError(:final failure):
        // A returning user goes home instead of the error. This includes an
        // unreadable first launch flag (see [_isFirstLaunch]).
        emit(
          await _isFirstLaunch()
              ? SplashProblem(_problemFor(failure))
              : const SplashNavigate(SplashRoute.home),
        );
      case AppConfigInitial() || AppConfigLoading() || null:
        // The stream closed before a result (bloc closed): nothing to emit.
        return;
    }
  }

  Future<void> _routeForConfig(
    AppConfig config,
    Emitter<SplashState> emit,
  ) async {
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

    emit(
      SplashNavigate(
        await _isFirstLaunch() ? SplashRoute.welcome : SplashRoute.home,
      ),
    );
  }

  SplashProblemKind _problemFor(Failure failure) => switch (failure) {
    NetworkFailure() => SplashProblemKind.offline,
    _ => SplashProblemKind.error,
  };

  /// A failed read counts as "not first launch": skipping the optional
  /// welcome for a new user is less harmful than showing it again to a
  /// returning user, or showing a config error to them.
  Future<bool> _isFirstLaunch() async {
    final result = await _checkFirstLaunch(const NoParams());
    return switch (result) {
      ApiSuccess(:final data) => data,
      ApiFailure() => false,
    };
  }
}
