import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../domain/entities/app_config.dart';
import '../../domain/usecases/check_first_launch.dart';
import '../../domain/utils/version_compare.dart';
import 'app_config_bloc.dart';

part 'splash_event.dart';
part 'splash_state.dart';

/// Depends on [AppConfigBloc], [AuthBloc] and [PackageInfo], not only on use
/// cases, on purpose: the config and the session are app-lifetime state
/// shared with other screens, so the splash reads them through those global
/// blocs and every screen sees the same result, and the app version is a
/// platform fact with no business rule to wrap.
class SplashBloc extends Bloc<SplashEvent, SplashState> {
  SplashBloc(
    this._appConfigBloc,
    this._authBloc,
    this._checkFirstLaunch,
    this._packageInfo,
  ) : super(const SplashLoading()) {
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
  final AuthBloc _authBloc;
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
    await _emitEntryRoute(emit);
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
        // Only a guest on first launch (the welcome route) sees the error. A
        // user without a profile still goes to the phone step, a signed-in
        // user or a returning guest goes home, including on an unreadable
        // first launch flag (see [_isFirstLaunch]).
        final route = await _entryRoute(emit);
        if (route == null) return;
        emit(
          route == SplashRoute.welcome
              ? SplashProblem(_problemFor(failure))
              : SplashNavigate(route),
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
    await _emitEntryRoute(emit);
  }

  Future<void> _emitEntryRoute(Emitter<SplashState> emit) async {
    final route = await _entryRoute(emit);
    if (route != null) emit(SplashNavigate(route));
  }

  /// Where the app starts after the gates: a signed-in user goes home even
  /// on first launch (iOS keeps the Firebase user after a reinstall), a
  /// guest sees the welcome on first launch. A user without a profile never
  /// sees the welcome; they go to the phone step.
  /// `null` when the bloc closed before the session was known.
  Future<SplashRoute?> _entryRoute(Emitter<SplashState> emit) async {
    return switch (await _knownSession(emit)) {
      AuthSignedIn() => SplashRoute.home,
      AuthNeedsPhone() => SplashRoute.phone,
      AuthGuest() =>
        await _isFirstLaunch() ? SplashRoute.welcome : SplashRoute.home,
      AuthUnknown() || null => null,
    };
  }

  /// The current session, or the first one after [AuthUnknown]. No timeout:
  /// Firebase reports the session right after start, and the slow hint
  /// covers a slow start.
  Future<AuthState?> _knownSession(Emitter<SplashState> emit) async {
    final current = _authBloc.state;
    if (current is! AuthUnknown) return current;
    AuthState? result;
    await emit.onEach<AuthState>(
      _authBloc.stream.where((s) => s is! AuthUnknown).take(1),
      onData: (s) => result = s,
    );
    return result;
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
