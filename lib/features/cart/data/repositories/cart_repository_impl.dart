import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/result/api_result.dart';
import '../../domain/entities/cart.dart';
import '../../domain/repositories/cart_repository.dart';
import '../data_sources/cart_local_data_source.dart';
import '../models/cart_model.dart';

class CartRepositoryImpl implements CartRepository {
  const CartRepositoryImpl(this._dataSource);

  final CartLocalDataSource _dataSource;

  @override
  Future<ApiResult<Cart>> load(String uid) async {
    final Object? json;
    try {
      json = await _dataSource.read(uid);
    } on CacheException {
      return const ApiFailure(CacheFailure());
    }
    if (json == null) return const ApiSuccess(Cart.empty);

    final cart = _parse(json);
    if (cart != null) return ApiSuccess(cart);

    // A stored cart that cannot be parsed is dropped and the cart starts
    // empty, with no message. A failed remove changes nothing for the caller.
    try {
      await _dataSource.remove(uid);
    } on CacheException {
      // The next save replaces the bad value anyway.
    }
    return const ApiSuccess(Cart.empty);
  }

  @override
  Future<ApiResult<void>> save(String uid, Cart cart) async {
    try {
      await _dataSource.write(uid, cartToJson(cart));
      return const ApiSuccess(null);
    } on CacheException {
      return const ApiFailure(CacheFailure());
    }
  }

  /// The cart in [json], or `null` when it does not parse.
  static Cart? _parse(Object json) {
    try {
      return cartFromJson(json);
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    } on ArgumentError {
      return null;
    }
  }
}
