import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/result/api_result.dart';
import '../../domain/entities/sent_order.dart';
import '../../domain/repositories/sent_order_repository.dart';
import '../data_sources/sent_order_local_data_source.dart';
import '../models/sent_order_model.dart';

class SentOrderRepositoryImpl implements SentOrderRepository {
  const SentOrderRepositoryImpl(this._dataSource);

  final SentOrderLocalDataSource _dataSource;

  @override
  Future<ApiResult<SentOrder?>> load(String uid) async {
    final Object? json;
    try {
      json = await _dataSource.read(uid);
    } on CacheException {
      return const ApiFailure(CacheFailure());
    }
    if (json == null) return const ApiSuccess(null);

    final sent = _parse(json);
    if (sent != null) return ApiSuccess(sent);

    // A stored value that cannot be parsed is dropped, as if there was none.
    // A failed remove changes nothing for the caller.
    try {
      await _dataSource.remove(uid);
    } on CacheException {
      // The next save replaces the bad value anyway.
    }
    return const ApiSuccess(null);
  }

  @override
  Future<ApiResult<void>> save(String uid, SentOrder sent) async {
    try {
      await _dataSource.write(uid, sentOrderToJson(sent));
      return const ApiSuccess(null);
    } on CacheException {
      return const ApiFailure(CacheFailure());
    }
  }

  @override
  Future<ApiResult<void>> remove(String uid) async {
    try {
      await _dataSource.remove(uid);
      return const ApiSuccess(null);
    } on CacheException {
      return const ApiFailure(CacheFailure());
    }
  }

  /// The sent order in [json], or `null` when it does not parse.
  static SentOrder? _parse(Object json) {
    try {
      return sentOrderFromJson(json);
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    } on ArgumentError {
      return null;
    }
  }
}
