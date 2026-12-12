import 'package:bloc_test/bloc_test.dart';
import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';

class MockAppConfigBloc extends MockBloc<AppConfigEvent, AppConfigState>
    implements AppConfigBloc {}

/// A mock [AppConfigBloc] that starts in [initial] (no config yet by
/// default), then emits [changes].
MockAppConfigBloc mockAppConfigBloc({
  AppConfigState initial = const AppConfigInitial(),
  Stream<AppConfigState> changes = const Stream.empty(),
}) {
  final bloc = MockAppConfigBloc();
  whenListen(bloc, changes, initialState: initial);
  return bloc;
}
