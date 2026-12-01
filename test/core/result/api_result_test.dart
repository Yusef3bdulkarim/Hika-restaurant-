import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';

String describe(ApiResult<int> result) => switch (result) {
  ApiSuccess(:final data) => 'data:$data',
  ApiFailure(:final failure) => 'failure:${failure.runtimeType}',
};

void main() {
  group('ApiResult', () {
    test('should expose data when result is ApiSuccess', () {
      expect(describe(const ApiSuccess(220)), 'data:220');
    });

    test('should expose failure when result is ApiFailure', () {
      expect(
        describe(const ApiFailure(CacheFailure())),
        'failure:CacheFailure',
      );
    });
  });

  group('ApiSuccess equality', () {
    test('should be equal when two ApiSuccess have the same data', () {
      const a = ApiSuccess(42);
      const b = ApiSuccess(42);

      expect(a, b);
    });

    test('should not be equal when ApiSuccess data differs', () {
      const a = ApiSuccess(1);
      const b = ApiSuccess(2);

      expect(a, isNot(b));
    });
  });

  group('ApiFailure equality', () {
    test('should be equal when two ApiFailure have the same failure', () {
      const a = ApiFailure<int>(NetworkFailure());
      const b = ApiFailure<int>(NetworkFailure());

      expect(a, b);
    });

    test('should not be equal when ApiSuccess and ApiFailure compared', () {
      const success = ApiSuccess(1);
      const failure = ApiFailure<int>(ServerFailure());

      expect(success, isNot(failure));
    });
  });
}
