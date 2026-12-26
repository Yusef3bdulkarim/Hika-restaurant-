import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/firebase/firebase_failure_mapper.dart';
import '../../../../core/result/api_result.dart';
import '../../domain/entities/bill_rules.dart';
import '../../domain/entities/cart.dart';
import '../../domain/entities/cart_bill.dart';
import '../../domain/entities/cart_preview.dart';
import '../../domain/repositories/cart_pricing_repository.dart';
import '../data_sources/cart_pricing_local_data_source.dart';
import '../data_sources/cart_pricing_remote_data_source.dart';
import '../models/cart_preview_model.dart';

class CartPricingRepositoryImpl implements CartPricingRepository {
  const CartPricingRepositoryImpl(this._remote, this._local);

  final CartPricingRemoteDataSource _remote;
  final CartPricingLocalDataSource _local;

  @override
  Future<ApiResult<CartPreview>> preview({
    required String uid,
    required Cart cart,
    required bool useBalance,
    required String? areaId,
  }) async {
    // Built outside the try: a bug here must not look like a server failure.
    final request = previewRequestToJson(
      cart,
      useBalance: useBalance,
      areaId: areaId,
    );
    final Object? response;
    final CartPreview preview;
    try {
      response = await _remote.preview(request);
      preview = cartPreviewFromJson(response);
    } on FirebaseException catch (e) {
      return ApiFailure(mapCallableException(e));
    } on Exception {
      return const ApiFailure(ServerFailure());
    } on TypeError {
      return const ApiFailure(ServerFailure());
    }
    if (!_pricesEveryLine(preview, cart) ||
        preview.delivery?.areaId != areaId) {
      return const ApiFailure(ServerFailure());
    }

    try {
      await _local.write(
        uid,
        pricedCartToJson(cart, useBalance, areaId, response),
      );
    } on CacheException {
      // The stored preview is only for the next time the server cannot price
      // the cart: this one is right without it.
    }
    return ApiSuccess(preview);
  }

  @override
  Future<ApiResult<PricedCart?>> lastPreview(String uid) async {
    final PricedCart? priced;
    try {
      final json = await _local.read(uid);
      if (json == null) return const ApiSuccess(null);
      priced = _parse(json);
    } on CacheException catch (e) {
      // A stored value that is not JSON is a bad value, not a failed read.
      if (e.cause is! FormatException) return const ApiFailure(CacheFailure());
      return _dropBadValue(uid);
    }
    return priced == null ? _dropBadValue(uid) : ApiSuccess(priced);
  }

  @override
  Future<ApiResult<BillRules?>> lastRules(String uid) async =>
      switch (await lastPreview(uid)) {
        ApiFailure(:final failure) => ApiFailure(failure),
        ApiSuccess(data: null) => const ApiSuccess(null),
        ApiSuccess(data: PricedCart(:final preview)) => ApiSuccess(
          BillRules.fromAnswer(preview),
        ),
      };

  /// Removes a stored preview that cannot be parsed, as if there was none. A
  /// failed remove changes nothing for the caller.
  Future<ApiResult<PricedCart?>> _dropBadValue(String uid) async {
    try {
      await _local.remove(uid);
    } on CacheException {
      // The next preview replaces the bad value anyway.
    }
    return const ApiSuccess(null);
  }

  /// Whether the lines of [preview] are the lines of [cart], in order.
  static bool _pricesEveryLine(CartPreview preview, Cart cart) => listEquals(
    preview.lines.keys.toList(),
    [for (final line in cart.lines) line.key],
  );

  /// The preview in [json], or `null` when it does not parse.
  static PricedCart? _parse(Object json) {
    try {
      return pricedCartFromJson(json);
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    } on ArgumentError {
      return null;
    }
  }
}
