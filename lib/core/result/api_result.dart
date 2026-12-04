import 'package:equatable/equatable.dart';

import '../error/failure.dart';

sealed class ApiResult<T> extends Equatable {
  const ApiResult();
}

final class ApiSuccess<T> extends ApiResult<T> {
  const ApiSuccess(this.data);

  final T data;

  @override
  List<Object?> get props => [data];
}

final class ApiFailure<T> extends ApiResult<T> {
  const ApiFailure(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}
