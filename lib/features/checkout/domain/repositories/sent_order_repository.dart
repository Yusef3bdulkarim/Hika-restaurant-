import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/checkout/domain/entities/sent_order.dart';

/// The order sent last, kept on the phone per account (U1, U2).
abstract interface class SentOrderRepository {
  /// The sent order kept for [uid], or null when nothing is kept or the kept
  /// value cannot be read (it is removed). Fails only when the read itself
  /// fails.
  Future<ApiResult<SentOrder?>> load(String uid);

  /// Keeps [sent] for [uid], replacing the kept one.
  Future<ApiResult<void>> save(String uid, SentOrder sent);

  /// Forgets the sent order of [uid]. Nothing kept is not a failure.
  Future<ApiResult<void>> remove(String uid);
}
