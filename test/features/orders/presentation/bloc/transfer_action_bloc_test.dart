import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/orders/domain/entities/order_payment.dart';
import 'package:hika_app/features/orders/domain/usecases/cancel_waiting_order.dart';
import 'package:hika_app/features/orders/domain/usecases/change_payment.dart';
import 'package:hika_app/features/orders/domain/usecases/submit_receipt.dart';
import 'package:hika_app/features/orders/presentation/bloc/transfer_action_bloc.dart';
import 'package:mocktail/mocktail.dart';

class _MockSubmitReceipt extends Mock implements SubmitReceipt {}

class _MockChangePayment extends Mock implements ChangePayment {}

class _MockCancelWaitingOrder extends Mock implements CancelWaitingOrder {}

const _orderId = 'o1';
const _file = 'f1';
const _number = '01012345678';
const _name = 'احمد علي';

const _submit = TransferActionKind.submit;
const _change = TransferActionKind.change;
const _cancel = TransferActionKind.cancel;

const _vodafone = TransferSubmitted(
  orderId: _orderId,
  method: PaymentMethod.vodafoneCash,
  file: _file,
  sender: _number,
);
const _toCash = TransferMethodChanged(
  orderId: _orderId,
  method: PaymentMethod.cash,
);
const _cancelled = TransferCancelled(_orderId);

const _ok = ApiSuccess<void>(null);
const _notWaiting = ApiFailure<void>(
  ValidationFailure({'order': 'notWaiting'}),
);
const _holdOver = ApiFailure<void>(ValidationFailure({'order': 'holdOver'}));
const _methodOff = ApiFailure<void>(ValidationFailure({'method': 'off'}));
const _pictureMissing = ApiFailure<void>(
  ValidationFailure({'picture': 'missing'}),
);
const _network = ApiFailure<void>(NetworkFailure());
const _server = ApiFailure<void>(ServerFailure());

void main() {
  late _MockSubmitReceipt submitReceipt;
  late _MockChangePayment changePayment;
  late _MockCancelWaitingOrder cancelWaitingOrder;

  setUpAll(() {
    registerFallbackValue((orderId: '', file: '', sender: null));
    registerFallbackValue((orderId: '', method: PaymentMethod.cash));
  });

  setUp(() {
    submitReceipt = _MockSubmitReceipt();
    changePayment = _MockChangePayment();
    cancelWaitingOrder = _MockCancelWaitingOrder();
    when(() => submitReceipt(any())).thenAnswer((_) async => _ok);
    when(() => changePayment(any())).thenAnswer((_) async => _ok);
    when(() => cancelWaitingOrder(any())).thenAnswer((_) async => _ok);
  });

  TransferActionBloc build() =>
      TransferActionBloc(submitReceipt, changePayment, cancelWaitingOrder);

  void submitAnswers(ApiResult<void> result) =>
      when(() => submitReceipt(any())).thenAnswer((_) async => result);

  void changeAnswers(ApiResult<void> result) =>
      when(() => changePayment(any())).thenAnswer((_) async => result);

  void cancelAnswers(ApiResult<void> result) =>
      when(() => cancelWaitingOrder(any())).thenAnswer((_) async => result);

  group('TransferActionBloc', () {
    test('should start idle when created', () {
      final bloc = build();
      addTearDown(bloc.close);

      expect(bloc.state, const TransferActionIdle());
    });

    test('should end with no error when closed while a call runs', () async {
      final answer = Completer<ApiResult<void>>();
      when(() => submitReceipt(any())).thenAnswer((_) => answer.future);
      final bloc = build()..add(_vodafone);
      await pumpEventQueue();

      await bloc.close();
      answer.complete(_ok);
      await pumpEventQueue();

      expect(bloc.state, const TransferActionWorking(_submit));
    });
  });

  group('TransferSubmitted', () {
    blocTest<TransferActionBloc, TransferActionState>(
      'should send the number when Vodafone Cash has a mobile number',
      build: build,
      act: (bloc) => bloc.add(_vodafone),
      expect: () => const [
        TransferActionWorking(_submit),
        TransferActionDone(_submit, 1),
      ],
      verify: (_) => verify(
        () => submitReceipt((orderId: _orderId, file: _file, sender: _number)),
      ).called(1),
    );

    blocTest<TransferActionBloc, TransferActionState>(
      'should send the cleaned number when it has Arabic digits and spaces',
      build: build,
      act: (bloc) => bloc.add(
        const TransferSubmitted(
          orderId: _orderId,
          method: PaymentMethod.vodafoneCash,
          file: _file,
          sender: '٠١٠ ١٢٣٤ ٥٦٧٨',
        ),
      ),
      verify: (_) => verify(
        () => submitReceipt((orderId: _orderId, file: _file, sender: _number)),
      ).called(1),
    );

    blocTest<TransferActionBloc, TransferActionState>(
      'should send no sender when InstaPay has no name',
      build: build,
      act: (bloc) => bloc.add(
        const TransferSubmitted(
          orderId: _orderId,
          method: PaymentMethod.instapay,
          file: _file,
          sender: '   ',
        ),
      ),
      expect: () => const [
        TransferActionWorking(_submit),
        TransferActionDone(_submit, 1),
      ],
      verify: (_) => verify(
        () => submitReceipt((orderId: _orderId, file: _file, sender: null)),
      ).called(1),
    );

    blocTest<TransferActionBloc, TransferActionState>(
      'should send the name when InstaPay has one',
      build: build,
      act: (bloc) => bloc.add(
        const TransferSubmitted(
          orderId: _orderId,
          method: PaymentMethod.instapay,
          file: _file,
          sender: _name,
        ),
      ),
      verify: (_) => verify(
        () => submitReceipt((orderId: _orderId, file: _file, sender: _name)),
      ).called(1),
    );

    blocTest<TransferActionBloc, TransferActionState>(
      'should refuse with senderMissing and make no call when Vodafone Cash '
      'has no number',
      build: build,
      act: (bloc) => bloc.add(
        const TransferSubmitted(
          orderId: _orderId,
          method: PaymentMethod.vodafoneCash,
          file: _file,
          sender: '',
        ),
      ),
      expect: () => const [
        TransferActionRefused(_submit, TransferActionRefusal.senderMissing, 1),
      ],
      verify: (_) => verifyNever(() => submitReceipt(any())),
    );

    blocTest<TransferActionBloc, TransferActionState>(
      'should refuse with senderInvalid and make no call when the number is '
      'not a mobile number',
      build: build,
      act: (bloc) => bloc.add(
        const TransferSubmitted(
          orderId: _orderId,
          method: PaymentMethod.vodafoneCash,
          file: _file,
          sender: '0221234567',
        ),
      ),
      expect: () => const [
        TransferActionRefused(_submit, TransferActionRefusal.senderInvalid, 1),
      ],
      verify: (_) => verifyNever(() => submitReceipt(any())),
    );

    blocTest<TransferActionBloc, TransferActionState>(
      'should refuse with senderTooLong and make no call when the InstaPay '
      'name is over 60 characters',
      build: build,
      act: (bloc) => bloc.add(
        TransferSubmitted(
          orderId: _orderId,
          method: PaymentMethod.instapay,
          file: _file,
          sender: 'ا' * 61,
        ),
      ),
      expect: () => const [
        TransferActionRefused(_submit, TransferActionRefusal.senderTooLong, 1),
      ],
      verify: (_) => verifyNever(() => submitReceipt(any())),
    );

    blocTest<TransferActionBloc, TransferActionState>(
      'should refuse with the sender error when offline with no number',
      build: build,
      act: (bloc) => bloc
        ..add(const TransferActionOnlineChanged(false))
        ..add(
          const TransferSubmitted(
            orderId: _orderId,
            method: PaymentMethod.vodafoneCash,
            file: _file,
            sender: '',
          ),
        ),
      expect: () => const [
        TransferActionRefused(_submit, TransferActionRefusal.senderMissing, 1),
      ],
    );

    blocTest<TransferActionBloc, TransferActionState>(
      'should refuse with offline and make no call when known offline',
      build: build,
      act: (bloc) => bloc
        ..add(const TransferActionOnlineChanged(false))
        ..add(_vodafone),
      expect: () => const [
        TransferActionRefused(_submit, TransferActionRefusal.offline, 1),
      ],
      verify: (_) => verifyNever(() => submitReceipt(any())),
    );

    blocTest<TransferActionBloc, TransferActionState>(
      'should make the call when the connection is back',
      build: build,
      act: (bloc) => bloc
        ..add(const TransferActionOnlineChanged(false))
        ..add(const TransferActionOnlineChanged(true))
        ..add(_vodafone),
      expect: () => const [
        TransferActionWorking(_submit),
        TransferActionDone(_submit, 1),
      ],
    );

    blocTest<TransferActionBloc, TransferActionState>(
      'should end as done when the order does not wait any more',
      build: build,
      setUp: () => submitAnswers(_notWaiting),
      act: (bloc) => bloc.add(_vodafone),
      expect: () => const [
        TransferActionWorking(_submit),
        TransferActionDone(_submit, 1),
      ],
    );

    blocTest<TransferActionBloc, TransferActionState>(
      'should refuse with pictureMissing when the server has no picture',
      build: build,
      setUp: () => submitAnswers(_pictureMissing),
      act: (bloc) => bloc.add(_vodafone),
      expect: () => const [
        TransferActionWorking(_submit),
        TransferActionRefused(_submit, TransferActionRefusal.pictureMissing, 1),
      ],
    );

    blocTest<TransferActionBloc, TransferActionState>(
      'should refuse with offline when the call could not reach the server',
      build: build,
      setUp: () => submitAnswers(_network),
      act: (bloc) => bloc.add(_vodafone),
      expect: () => const [
        TransferActionWorking(_submit),
        TransferActionRefused(_submit, TransferActionRefusal.offline, 1),
      ],
    );

    blocTest<TransferActionBloc, TransferActionState>(
      'should refuse with failed when the server fails',
      build: build,
      setUp: () => submitAnswers(_server),
      act: (bloc) => bloc.add(_vodafone),
      expect: () => const [
        TransferActionWorking(_submit),
        TransferActionRefused(_submit, TransferActionRefusal.failed, 1),
      ],
    );

    blocTest<TransferActionBloc, TransferActionState>(
      'should refuse with failed when the hold is over',
      build: build,
      setUp: () => submitAnswers(_holdOver),
      act: (bloc) => bloc.add(_vodafone),
      expect: () => const [
        TransferActionWorking(_submit),
        TransferActionRefused(_submit, TransferActionRefusal.failed, 1),
      ],
    );

    blocTest<TransferActionBloc, TransferActionState>(
      'should give two states when the same refusal comes twice',
      build: build,
      setUp: () => submitAnswers(_server),
      act: (bloc) async {
        bloc.add(_vodafone);
        await pumpEventQueue();
        bloc.add(_vodafone);
      },
      expect: () => const [
        TransferActionWorking(_submit),
        TransferActionRefused(_submit, TransferActionRefusal.failed, 1),
        TransferActionWorking(_submit),
        TransferActionRefused(_submit, TransferActionRefusal.failed, 2),
      ],
    );
  });

  group('TransferMethodChanged', () {
    blocTest<TransferActionBloc, TransferActionState>(
      'should change the payment of the order to the chosen method',
      build: build,
      act: (bloc) => bloc.add(_toCash),
      expect: () => const [
        TransferActionWorking(_change),
        TransferActionDone(_change, 1),
      ],
      verify: (_) => verify(
        () => changePayment((orderId: _orderId, method: PaymentMethod.cash)),
      ).called(1),
    );

    blocTest<TransferActionBloc, TransferActionState>(
      'should refuse with methodOff when the restaurant switched it off',
      build: build,
      setUp: () => changeAnswers(_methodOff),
      act: (bloc) => bloc.add(
        const TransferMethodChanged(
          orderId: _orderId,
          method: PaymentMethod.instapay,
        ),
      ),
      expect: () => const [
        TransferActionWorking(_change),
        TransferActionRefused(_change, TransferActionRefusal.methodOff, 1),
      ],
    );

    blocTest<TransferActionBloc, TransferActionState>(
      'should end as done when the order does not wait any more',
      build: build,
      setUp: () => changeAnswers(_notWaiting),
      act: (bloc) => bloc.add(_toCash),
      expect: () => const [
        TransferActionWorking(_change),
        TransferActionDone(_change, 1),
      ],
    );

    blocTest<TransferActionBloc, TransferActionState>(
      'should refuse with offline and make no call when known offline',
      build: build,
      act: (bloc) => bloc
        ..add(const TransferActionOnlineChanged(false))
        ..add(_toCash),
      expect: () => const [
        TransferActionRefused(_change, TransferActionRefusal.offline, 1),
      ],
      verify: (_) => verifyNever(() => changePayment(any())),
    );

    blocTest<TransferActionBloc, TransferActionState>(
      'should refuse with failed when the server fails',
      build: build,
      setUp: () => changeAnswers(_server),
      act: (bloc) => bloc.add(_toCash),
      expect: () => const [
        TransferActionWorking(_change),
        TransferActionRefused(_change, TransferActionRefusal.failed, 1),
      ],
    );
  });

  group('TransferCancelled', () {
    blocTest<TransferActionBloc, TransferActionState>(
      'should cancel the order when asked',
      build: build,
      act: (bloc) => bloc.add(_cancelled),
      expect: () => const [
        TransferActionWorking(_cancel),
        TransferActionDone(_cancel, 1),
      ],
      verify: (_) => verify(() => cancelWaitingOrder(_orderId)).called(1),
    );

    blocTest<TransferActionBloc, TransferActionState>(
      'should end as done when the order does not wait any more',
      build: build,
      setUp: () => cancelAnswers(_notWaiting),
      act: (bloc) => bloc.add(_cancelled),
      expect: () => const [
        TransferActionWorking(_cancel),
        TransferActionDone(_cancel, 1),
      ],
    );

    blocTest<TransferActionBloc, TransferActionState>(
      'should refuse with offline and make no call when known offline',
      build: build,
      act: (bloc) => bloc
        ..add(const TransferActionOnlineChanged(false))
        ..add(_cancelled),
      expect: () => const [
        TransferActionRefused(_cancel, TransferActionRefusal.offline, 1),
      ],
      verify: (_) => verifyNever(() => cancelWaitingOrder(any())),
    );

    blocTest<TransferActionBloc, TransferActionState>(
      'should refuse with offline when the call could not reach the server',
      build: build,
      setUp: () => cancelAnswers(_network),
      act: (bloc) => bloc.add(_cancelled),
      expect: () => const [
        TransferActionWorking(_cancel),
        TransferActionRefused(_cancel, TransferActionRefusal.offline, 1),
      ],
    );

    blocTest<TransferActionBloc, TransferActionState>(
      'should refuse with failed when the server fails',
      build: build,
      setUp: () => cancelAnswers(_server),
      act: (bloc) => bloc.add(_cancelled),
      expect: () => const [
        TransferActionWorking(_cancel),
        TransferActionRefused(_cancel, TransferActionRefusal.failed, 1),
      ],
    );
  });

  group('one call at a time', () {
    late Completer<ApiResult<void>> answer;

    setUp(() {
      answer = Completer<ApiResult<void>>();
      when(() => submitReceipt(any())).thenAnswer((_) => answer.future);
    });

    blocTest<TransferActionBloc, TransferActionState>(
      'should make one call when the same tap comes twice',
      build: build,
      act: (bloc) async {
        bloc
          ..add(_vodafone)
          ..add(_vodafone);
        await pumpEventQueue();
        answer.complete(_ok);
      },
      expect: () => const [
        TransferActionWorking(_submit),
        TransferActionDone(_submit, 1),
      ],
      verify: (_) => verify(() => submitReceipt(any())).called(1),
    );

    blocTest<TransferActionBloc, TransferActionState>(
      'should drop a tap of another kind when a call runs',
      build: build,
      act: (bloc) async {
        bloc.add(_vodafone);
        await pumpEventQueue();
        bloc
          ..add(_toCash)
          ..add(_cancelled);
        await pumpEventQueue();
        answer.complete(_ok);
      },
      expect: () => const [
        TransferActionWorking(_submit),
        TransferActionDone(_submit, 1),
      ],
      verify: (_) {
        verifyNever(() => changePayment(any()));
        verifyNever(() => cancelWaitingOrder(any()));
      },
    );

    blocTest<TransferActionBloc, TransferActionState>(
      'should take the connection news when a call runs',
      build: build,
      act: (bloc) async {
        bloc.add(_vodafone);
        await pumpEventQueue();
        bloc.add(const TransferActionOnlineChanged(false));
        answer.complete(_ok);
        await pumpEventQueue();
        bloc.add(_toCash);
      },
      expect: () => const [
        TransferActionWorking(_submit),
        TransferActionDone(_submit, 1),
        TransferActionRefused(_change, TransferActionRefusal.offline, 2),
      ],
    );
  });

  group('toString', () {
    test('should hide the order id and the sender when printed', () {
      final printed = [_vodafone, _toCash, _cancelled].join();

      expect(printed, isNot(contains(_orderId)));
      expect(printed, isNot(contains(_number)));
      expect(printed, isNot(contains(_file)));
    });
  });
}
