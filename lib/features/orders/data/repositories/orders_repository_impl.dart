import 'dart:async';

import 'package:firebase_core/firebase_core.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/firebase/firebase_failure_mapper.dart';
import '../../../../core/result/api_result.dart';
import '../../domain/entities/order.dart';
import '../../domain/repositories/orders_repository.dart';
import '../data_sources/orders_remote_data_source.dart';
import '../models/order_model.dart';

class OrdersRepositoryImpl implements OrdersRepository {
  OrdersRepositoryImpl(this._dataSource);

  final OrdersRemoteDataSource _dataSource;

  /// A listener error becomes an [ApiFailure] item, so the stream never
  /// carries a raw error. A doc the app cannot read is a [ServerFailure] item
  /// and the stream goes on: the next good snapshot gives the order.
  @override
  Stream<ApiResult<Order>> watchOrder(String id) {
    return _dataSource
        .watchOrder(id)
        .transform(
          StreamTransformer<OrderDoc, ApiResult<Order>>.fromHandlers(
            handleData: (doc, sink) => sink.add(_toResult(id, doc)),
            handleError: (error, _, sink) =>
                sink.add(ApiFailure(_toFailure(error))),
          ),
        );
  }

  @override
  Future<ApiResult<bool>> exists(String id) async {
    try {
      return ApiSuccess(await _dataSource.exists(id));
    } on FirebaseException catch (e) {
      return ApiFailure(mapFirebaseException(e));
    } on Exception {
      return const ApiFailure(ServerFailure());
    }
  }

  ApiResult<Order> _toResult(String id, OrderDoc doc) {
    final data = doc.data;
    if (!doc.exists || data == null) {
      // The phone's copy cannot say «not there»: only the server can.
      return doc.fromCache
          ? const ApiFailure(NetworkFailure())
          : const ApiFailure(NotFoundFailure());
    }
    try {
      return ApiSuccess(orderFromJson(id, data));
    } on FormatException {
      return const ApiFailure(ServerFailure());
    } on TypeError {
      return const ApiFailure(ServerFailure());
    } on ArgumentError {
      return const ApiFailure(ServerFailure());
    }
  }

  Failure _toFailure(Object error) => switch (error) {
    FirebaseException() => mapFirebaseException(error),
    _ => const ServerFailure(),
  };
}
