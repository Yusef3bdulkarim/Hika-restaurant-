import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/firebase/firebase_failure_mapper.dart';
import '../../../../core/result/api_result.dart';
import '../../domain/entities/address.dart';
import '../../domain/repositories/addresses_repository.dart';
import '../data_sources/addresses_remote_data_source.dart';
import '../models/address_model.dart';

class AddressesRepositoryImpl implements AddressesRepository {
  AddressesRepositoryImpl(this._dataSource);

  final AddressesRemoteDataSource _dataSource;

  /// The fields whose text the server checks.
  static const _typedFields = {'description', 'name'};

  /// A listener error becomes an [ApiFailure] item, so the stream never
  /// carries a raw error.
  @override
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

  @override
  String newId(String uid) => _dataSource.newId(uid);

  @override
  Future<ApiResult<void>> save(
    AddressDraft draft, {
    DateTime? restoreCreatedAt,
  }) async {
    // Built outside the try: a bug here must not look like a server failure.
    final request = addressDraftToJson(
      draft,
      restoreCreatedAt: restoreCreatedAt,
    );
    try {
      await _dataSource.save(request);
      return const ApiSuccess(null);
    } on FirebaseException catch (e) {
      return ApiFailure(_saveFailure(e));
    } on Exception {
      return const ApiFailure(ServerFailure());
    }
  }

  @override
  Future<ApiResult<void>> delete(String id) async {
    try {
      await _dataSource.delete(id);
      return const ApiSuccess(null);
    } on FirebaseException catch (e) {
      return ApiFailure(mapCallableException(e));
    } on Exception {
      return const ApiFailure(ServerFailure());
    }
  }

  /// A [ValidationFailure] for a refusal the customer can act on. One that the
  /// app does not know goes to the shared mapper.
  Failure _saveFailure(FirebaseException e) {
    final fieldErrors = switch (e) {
      FirebaseFunctionsException(
        code: 'invalid-argument',
        details: {'fields': final List<Object?> fields},
      ) =>
        _invalidFields(fields),
      FirebaseFunctionsException(
        code: 'failed-precondition',
        details: {'reason': final Object? reason},
      ) =>
        _refusal(reason),
      _ => null,
    };
    return fieldErrors == null
        ? mapCallableException(e)
        : ValidationFailure(fieldErrors);
  }

  /// Null when [fields] is empty or names a field the app does not know.
  Map<String, String>? _invalidFields(List<Object?> fields) {
    final errors = <String, String>{};
    for (final field in fields) {
      if (field is! String || !_typedFields.contains(field)) return null;
      errors[field] = 'invalid';
    }
    return errors.isEmpty ? null : errors;
  }

  /// Null when the app does not know [reason].
  Map<String, String>? _refusal(Object? reason) => switch (reason) {
    'nameTaken' => const {'name': 'taken'},
    'areaMissing' => const {'area': 'missing'},
    'areaClosed' => const {'area': 'closed'},
    'limit' => const {'addresses': 'limit'},
    'profile' => const {'profile': 'missing'},
    _ => null,
  };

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
