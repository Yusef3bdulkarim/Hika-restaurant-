import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/core/usecase/usecase.dart';
import 'package:hika_app/features/auth/domain/usecases/complete_profile.dart';
import 'package:hika_app/features/auth/domain/usecases/sign_out.dart';
import 'package:hika_app/features/auth/presentation/bloc/phone_bloc.dart';
import 'package:mocktail/mocktail.dart';

class _MockCompleteProfile extends Mock implements CompleteProfile {}

class _MockSignOut extends Mock implements SignOut {}

void main() {
  late _MockCompleteProfile mockCompleteProfile;
  late _MockSignOut mockSignOut;

  const phone = '01012345678';

  setUpAll(() {
    registerFallbackValue(const NoParams());
  });

  setUp(() {
    mockCompleteProfile = _MockCompleteProfile();
    mockSignOut = _MockSignOut();
  });

  PhoneBloc buildBloc() => PhoneBloc(mockCompleteProfile, mockSignOut);

  void stubSave(ApiResult<void> result) {
    when(() => mockCompleteProfile(any())).thenAnswer((_) async => result);
  }

  void stubSignOut(ApiResult<void> result) {
    when(() => mockSignOut(any())).thenAnswer((_) async => result);
  }

  group('PhoneBloc', () {
    test('should start in PhoneIdle when created', () {
      final bloc = buildBloc();

      expect(bloc.state, const PhoneIdle());

      bloc.close();
    });

    group('PhoneSubmitted', () {
      blocTest<PhoneBloc, PhoneState>(
        'should emit saving then saved when the save succeeds',
        build: () {
          stubSave(const ApiSuccess<void>(null));
          return buildBloc();
        },
        act: (bloc) => bloc.add(const PhoneSubmitted(phone)),
        expect: () => const [PhoneSaving(), PhoneSaved()],
        verify: (_) {
          verify(() => mockCompleteProfile(phone)).called(1);
          verifyNever(() => mockSignOut(any()));
        },
      );

      blocTest<PhoneBloc, PhoneState>(
        'should emit failed invalid when the phone is invalid',
        build: () {
          stubSave(
            const ApiFailure<void>(ValidationFailure({'phone': 'invalid'})),
          );
          return buildBloc();
        },
        act: (bloc) => bloc.add(const PhoneSubmitted('123')),
        expect: () => const [PhoneSaving(), PhoneFailed(PhoneError.invalid)],
      );

      blocTest<PhoneBloc, PhoneState>(
        'should emit failed taken when the phone is taken',
        build: () {
          stubSave(
            const ApiFailure<void>(ValidationFailure({'phone': 'taken'})),
          );
          return buildBloc();
        },
        act: (bloc) => bloc.add(const PhoneSubmitted(phone)),
        expect: () => const [PhoneSaving(), PhoneFailed(PhoneError.taken)],
      );

      blocTest<PhoneBloc, PhoneState>(
        'should emit failed error when the validation error is on another field',
        build: () {
          stubSave(
            const ApiFailure<void>(ValidationFailure({'email': 'invalid'})),
          );
          return buildBloc();
        },
        act: (bloc) => bloc.add(const PhoneSubmitted(phone)),
        expect: () => const [PhoneSaving(), PhoneFailed(PhoneError.error)],
      );

      blocTest<PhoneBloc, PhoneState>(
        'should emit failed offline when the network fails',
        build: () {
          stubSave(const ApiFailure<void>(NetworkFailure()));
          return buildBloc();
        },
        act: (bloc) => bloc.add(const PhoneSubmitted(phone)),
        expect: () => const [PhoneSaving(), PhoneFailed(PhoneError.offline)],
      );

      blocTest<PhoneBloc, PhoneState>(
        'should emit failed error when the server fails',
        build: () {
          stubSave(const ApiFailure<void>(ServerFailure()));
          return buildBloc();
        },
        act: (bloc) => bloc.add(const PhoneSubmitted(phone)),
        expect: () => const [PhoneSaving(), PhoneFailed(PhoneError.error)],
      );

      blocTest<PhoneBloc, PhoneState>(
        'should drop a second submit when a save is still running',
        build: () {
          final completer = Completer<ApiResult<void>>();
          when(() => mockCompleteProfile(any()))
              .thenAnswer((_) => completer.future);
          addTearDown(() => completer.complete(const ApiSuccess<void>(null)));
          return buildBloc();
        },
        act: (bloc) async {
          bloc.add(const PhoneSubmitted(phone));
          await Future<void>.delayed(Duration.zero);
          bloc.add(const PhoneSubmitted('01198765432'));
        },
        expect: () => const [PhoneSaving()],
        verify: (_) {
          verify(() => mockCompleteProfile(phone)).called(1);
          verifyNever(() => mockCompleteProfile('01198765432'));
        },
      );

      blocTest<PhoneBloc, PhoneState>(
        'should drop back when a save is still running',
        build: () {
          final completer = Completer<ApiResult<void>>();
          when(() => mockCompleteProfile(any()))
              .thenAnswer((_) => completer.future);
          addTearDown(() => completer.complete(const ApiSuccess<void>(null)));
          stubSignOut(const ApiSuccess<void>(null));
          return buildBloc();
        },
        act: (bloc) async {
          bloc.add(const PhoneSubmitted(phone));
          await Future<void>.delayed(Duration.zero);
          bloc.add(const PhoneBackPressed());
        },
        expect: () => const [PhoneSaving()],
        verify: (_) {
          verifyNever(() => mockSignOut(any()));
        },
      );
    });

    group('PhoneEdited', () {
      blocTest<PhoneBloc, PhoneState>(
        'should emit idle when the user edits after a failure',
        build: buildBloc,
        seed: () => const PhoneFailed(PhoneError.taken),
        act: (bloc) => bloc.add(const PhoneEdited()),
        expect: () => const [PhoneIdle()],
      );

      blocTest<PhoneBloc, PhoneState>(
        'should emit nothing when the user edits while saving',
        build: buildBloc,
        seed: () => const PhoneSaving(),
        act: (bloc) => bloc.add(const PhoneEdited()),
        expect: () => const <PhoneState>[],
      );

      blocTest<PhoneBloc, PhoneState>(
        'should emit nothing when the user edits after the save succeeded',
        build: buildBloc,
        seed: () => const PhoneSaved(),
        act: (bloc) => bloc.add(const PhoneEdited()),
        expect: () => const <PhoneState>[],
      );
    });

    group('PhoneBackPressed', () {
      blocTest<PhoneBloc, PhoneState>(
        'should emit signing out then signed out when sign-out succeeds',
        build: () {
          stubSignOut(const ApiSuccess<void>(null));
          return buildBloc();
        },
        act: (bloc) => bloc.add(const PhoneBackPressed()),
        expect: () => const [PhoneSigningOut(), PhoneSignedOut()],
        verify: (_) {
          verify(() => mockSignOut(const NoParams())).called(1);
          verifyNever(() => mockCompleteProfile(any()));
        },
      );

      blocTest<PhoneBloc, PhoneState>(
        'should emit failed error when sign-out fails',
        build: () {
          stubSignOut(const ApiFailure<void>(NetworkFailure()));
          return buildBloc();
        },
        act: (bloc) => bloc.add(const PhoneBackPressed()),
        expect: () => const [PhoneSigningOut(), PhoneFailed(PhoneError.error)],
      );

      blocTest<PhoneBloc, PhoneState>(
        'should drop a submit when sign-out is still running',
        build: () {
          final completer = Completer<ApiResult<void>>();
          when(() => mockSignOut(any())).thenAnswer((_) => completer.future);
          addTearDown(() => completer.complete(const ApiSuccess<void>(null)));
          stubSave(const ApiSuccess<void>(null));
          return buildBloc();
        },
        act: (bloc) async {
          bloc.add(const PhoneBackPressed());
          await Future<void>.delayed(Duration.zero);
          bloc.add(const PhoneSubmitted(phone));
        },
        expect: () => const [PhoneSigningOut()],
        verify: (_) {
          verifyNever(() => mockCompleteProfile(any()));
        },
      );
    });
  });
}
