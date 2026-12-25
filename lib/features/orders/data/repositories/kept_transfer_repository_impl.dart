import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/result/api_result.dart';
import '../../domain/entities/kept_transfer.dart';
import '../../domain/repositories/kept_transfer_repository.dart';
import '../data_sources/kept_transfer_local_data_source.dart';
import '../models/kept_transfer_model.dart';

class KeptTransferRepositoryImpl implements KeptTransferRepository {
  const KeptTransferRepositoryImpl(this._dataSource);

  final KeptTransferLocalDataSource _dataSource;

  @override
  Future<ApiResult<KeptTransfer?>> load(String uid) async {
    final Object? json;
    try {
      json = await _dataSource.read(uid);
    } on CacheException {
      return const ApiFailure(CacheFailure());
    }
    if (json == null) return const ApiSuccess(null);

    final kept = _parse(json);
    if (kept != null) return ApiSuccess(kept);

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
  Future<ApiResult<void>> save(String uid, KeptTransfer kept) async {
    try {
      await _dataSource.write(uid, keptTransferToJson(kept));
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

  /// The kept transfer in [json], or `null` when it does not parse.
  static KeptTransfer? _parse(Object json) {
    try {
      return keptTransferFromJson(json);
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }
}
