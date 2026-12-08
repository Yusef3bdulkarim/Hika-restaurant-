import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/app_config/data/data_sources/app_config_remote_data_source.dart';
import '../../features/app_config/data/data_sources/first_launch_local_data_source.dart';
import '../../features/app_config/data/repositories/app_config_repository_impl.dart';
import '../../features/app_config/data/repositories/first_launch_repository_impl.dart';
import '../../features/app_config/domain/repositories/app_config_repository.dart';
import '../../features/app_config/domain/repositories/first_launch_repository.dart';
import '../../features/app_config/domain/usecases/check_first_launch.dart';
import '../../features/app_config/domain/usecases/get_app_config.dart';
import '../../features/app_config/domain/usecases/mark_first_launch_done.dart';
import '../../features/app_config/presentation/bloc/app_config_bloc.dart';
import '../../features/app_config/presentation/bloc/splash_bloc.dart';
import '../../features/app_config/presentation/bloc/welcome_bloc.dart';
import '../../features/auth/data/data_sources/auth_remote_data_source.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/domain/usecases/create_account.dart';
import '../../features/auth/domain/usecases/sign_in_with_email.dart';
import '../../features/auth/domain/usecases/watch_session.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/auth/presentation/bloc/signup_bloc.dart';
import '../../features/connectivity/data/data_sources/connectivity_data_source.dart';
import '../../features/connectivity/data/repositories/connectivity_repository_impl.dart';
import '../../features/connectivity/domain/repositories/connectivity_repository.dart';
import '../../features/connectivity/domain/usecases/observe_connectivity.dart';
import '../../features/connectivity/presentation/bloc/connectivity_bloc.dart';
import '../firebase/firebase_auth_provider.dart';
import '../firebase/firestore_provider.dart';
import '../firebase/functions_provider.dart';
import '../launcher/url_launcher_service.dart';
import '../storage/local_storage.dart';

final sl = GetIt.instance;

void configureDependencies() {
  sl
    ..registerSingletonAsync<PackageInfo>(() => PackageInfo.fromPlatform())
    ..registerLazySingleton<FirestoreProvider>(FirestoreProvider.new)
    ..registerLazySingleton<FirebaseAuthProvider>(FirebaseAuthProvider.new)
    ..registerLazySingleton<FunctionsProvider>(FunctionsProvider.new)
    ..registerLazySingleton<UrlLauncherService>(
      () => UrlLauncherService(platform: defaultTargetPlatform),
    )
    ..registerLazySingleton<SharedPreferencesAsync>(SharedPreferencesAsync.new)
    ..registerLazySingleton<LocalStorage>(() => LocalStorage(sl()))
    ..registerLazySingleton<FirstLaunchLocalDataSource>(
      () => FirstLaunchLocalDataSource(sl()),
    )
    ..registerLazySingleton<AppConfigRemoteDataSource>(
      () => AppConfigRemoteDataSource(sl()),
    )
    ..registerLazySingleton<AppConfigRepository>(
      () => AppConfigRepositoryImpl(sl()),
    )
    ..registerLazySingleton<FirstLaunchRepository>(
      () => FirstLaunchRepositoryImpl(sl()),
    )
    ..registerLazySingleton<GetAppConfig>(() => GetAppConfig(sl()))
    ..registerLazySingleton<CheckFirstLaunch>(() => CheckFirstLaunch(sl()))
    ..registerLazySingleton<MarkFirstLaunchDone>(
      () => MarkFirstLaunchDone(sl()),
    )
    ..registerLazySingleton<AppConfigBloc>(() => AppConfigBloc(sl()))
    ..registerLazySingleton<ConnectivityDataSource>(
      () => ConnectivityDataSource(Connectivity()),
    )
    ..registerLazySingleton<ConnectivityRepository>(
      () => ConnectivityRepositoryImpl(sl()),
    )
    ..registerLazySingleton<ObserveConnectivity>(
      () => ObserveConnectivity(sl()),
    )
    ..registerLazySingleton<ConnectivityBloc>(
      () => ConnectivityBloc(sl()),
    )
    ..registerLazySingleton<AuthRemoteDataSource>(
      () => AuthRemoteDataSource(sl(), sl()),
    )
    ..registerLazySingleton<AuthRepository>(() => AuthRepositoryImpl(sl()))
    ..registerLazySingleton<WatchSession>(() => WatchSession(sl()))
    ..registerLazySingleton<CreateAccount>(() => CreateAccount(sl()))
    ..registerLazySingleton<SignInWithEmail>(() => SignInWithEmail(sl()))
    ..registerLazySingleton<AuthBloc>(() => AuthBloc(sl()))
    ..registerFactory<SplashBloc>(
      () => SplashBloc(
        sl<AppConfigBloc>(),
        sl<AuthBloc>(),
        sl<CheckFirstLaunch>(),
        sl(),
      ),
    )
    ..registerFactory<WelcomeBloc>(
      () => WelcomeBloc(sl<MarkFirstLaunchDone>()),
    )
    ..registerFactory<SignupBloc>(
      () => SignupBloc(sl<CreateAccount>(), sl<SignInWithEmail>()),
    );
}
