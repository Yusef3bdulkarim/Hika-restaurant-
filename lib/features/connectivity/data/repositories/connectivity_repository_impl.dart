import '../../domain/repositories/connectivity_repository.dart';
import '../data_sources/connectivity_data_source.dart';

class ConnectivityRepositoryImpl implements ConnectivityRepository {
  ConnectivityRepositoryImpl(this._dataSource);

  final ConnectivityDataSource _dataSource;

  @override
  Stream<bool> get onlineStream => _dataSource.onlineStream;
}
