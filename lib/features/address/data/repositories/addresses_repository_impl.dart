import 'dart:async';

import 'package:firebase_core/firebase_core.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/firebase/firebase_failure_mapper.dart';
import '../../../../core/result/api_result.dart';
import '../../domain/entities/address.dart';
import '../data_sources/addresses_remote_data_source.dart';
import '../models/address_model.dart';

class AddressesRepositoryImpl {
  AddressesRepositoryImpl(this._dataSource);

  final AddressesRemoteDataSource _dataSource;

  /// A listener error becomes an [ApiFailure] item, so the stream never
  /// carries a raw error.
  Stream<ApiResult<AddressList>> watchAddresses(String uid) {
    return _dataSource
        .watchAddresses(uid)
        .transform(
          StreamTransformer<AddressesRaw, ApiResult<AddressList>>.fromHandlers(
            handleData: (raw, sink) => sink.add(_toResult(raw)),
            handleError: (error, _, sink) =>
                sink.add(ApiFailure(_toFailure(error))),
          ),
        );
  }

  String newId(String uid) => _dataSource.newId(uid);

  ApiResult<AddressList> _toResult(AddressesRaw raw) {
    final addresses = _parseAll(raw.addresses);
    if (addresses.isEmpty && raw.fromCache) {
      return const ApiFailure(NetworkFailure());
    }
    return ApiSuccess(
      AddressList(addresses: addresses, isFromServer: !raw.fromCache),
    );
  }

  /// Parses every doc, leaving out the ones that fail.
  List<Address> _parseAll(List<AddressDoc> docs) {
    final addresses = <Address>[];
    for (final doc in docs) {
      try {
        addresses.add(addressFromJson(doc.id, doc.data));
      } on FormatException {
        continue;
      } on TypeError {
        continue;
      }
    }
    return addresses;
  }

  Failure _toFailure(Object error) => switch (error) {
    FirebaseException() => mapFirebaseException(error),
    _ => const ServerFailure(),
  };
}
