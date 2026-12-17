import '../../../../core/error/failure.dart';
import '../../../../core/result/api_result.dart';
import '../../../../core/result/shared_live_result.dart';
import '../../domain/entities/promo_code.dart';
import '../../domain/repositories/promo_codes_repository.dart';
import '../data_sources/promo_codes_remote_data_source.dart';
import '../models/promo_code_model.dart';

/// Keeps one live public codes listener for the app life and shares its
/// latest value with every subscriber.
class PromoCodesRepositoryImpl implements PromoCodesRepository {
  PromoCodesRepositoryImpl(PromoCodesRemoteDataSource dataSource)
    : _codes = SharedLiveResult(
        source: dataSource.watchCodes,
        toResult: _toResult,
      );

  final SharedLiveResult<PromoCodesRaw, List<PromoCode>> _codes;

  @override
  void startSync() => _codes.start();

  @override
  Stream<ApiResult<List<PromoCode>>> watchCodes() => _codes.watch();

  static ApiResult<List<PromoCode>> _toResult(PromoCodesRaw raw) {
    final codes = _parseAll(raw.codes);
    if (codes.isEmpty && raw.fromCache) {
      return const ApiFailure(NetworkFailure());
    }
    return ApiSuccess(codes);
  }

  /// Parses every doc, leaving out the ones that fail.
  static List<PromoCode> _parseAll(List<PromoCodeDoc> docs) {
    final codes = <PromoCode>[];
    for (final doc in docs) {
      try {
        codes.add(promoCodeFromJson(doc.id, doc.data));
      } on FormatException {
        continue;
      } on TypeError {
        continue;
      }
    }
    return codes;
  }
}
