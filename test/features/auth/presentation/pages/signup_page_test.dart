import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_button.dart';
import 'package:hika_app/features/auth/domain/signup/signup_rules.dart';
import 'package:hika_app/features/auth/presentation/bloc/signup_bloc.dart';
import 'package:hika_app/features/auth/presentation/pages/signup_page.dart';
import 'package:mocktail/mocktail.dart';

class _MockSignupBloc extends MockBloc<SignupEvent, SignupState>
    implements SignupBloc {}

const _hint = '8 أحرف على الأقل وإضافة رقم تجعلها أقوى';

Future<void> _pump(WidgetTester tester, SignupBloc bloc) {
  return tester.pumpWidget(
    MaterialApp(
      theme: HikaTheme.light(),
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: BlocProvider<SignupBloc>.value(
        value: bloc,
        child: const SignupPage(),
      ),
    ),
  );
}

/// The four inputs in form order: name, email, phone, password.
Finder _input(SignupField field) => find.byType(TextField).at(field.index);

VoidCallback? _onSubmit(WidgetTester tester) =>
    tester.widget<HikaButton>(find.byType(HikaButton)).onPressed;

Future<void> _fillAll(WidgetTester tester) async {
  await tester.enterText(_input(SignupField.name), ' أحمد ');
  await tester.enterText(_input(SignupField.email), 'A@B.com ');
  await tester.enterText(_input(SignupField.phone), '٠١٠ 12345678');
  await tester.enterText(_input(SignupField.password), 'secret12');
  await tester.pump();
}

void main() {
  late _MockSignupBloc bloc;

  setUpAll(() {
    registerFallbackValue(const SignupFieldEdited(SignupField.name));
  });

  setUp(() {
    bloc = _MockSignupBloc();
    when(() => bloc.state).thenReturn(const SignupState());
  });

  group('SignupPage', () {
    testWidgets('should disable the button when a field is empty', (
      tester,
    ) async {
      // Arrange
      await _pump(tester, bloc);

      // Act: three of four filled
      await tester.enterText(_input(SignupField.name), 'أحمد');
      await tester.enterText(_input(SignupField.email), 'a@b.com');
      await tester.enterText(_input(SignupField.phone), '01012345678');
      await tester.pump();

      // Assert
      expect(_onSubmit(tester), isNull);
    });

    testWidgets('should enable the button when all four fields have text', (
      tester,
    ) async {
      // Arrange
      await _pump(tester, bloc);

      // Act
      await _fillAll(tester);

      // Assert
      expect(_onSubmit(tester), isNotNull);
    });

    testWidgets('should send the raw input when the button is tapped', (
      tester,
    ) async {
      // Arrange
      await _pump(tester, bloc);
      await _fillAll(tester);

      // Act
      await tester.tap(find.byType(HikaButton));
      await tester.pump();

      // Assert
      verify(
        () => bloc.add(
          const SignupSubmitted((
            name: ' أحمد ',
            email: 'A@B.com ',
            phone: '٠١٠ 12345678',
            password: 'secret12',
          )),
        ),
      ).called(1);
    });

    for (final field in [
      SignupField.name,
      SignupField.email,
      SignupField.phone,
    ]) {
      testWidgets('should send field edited when typing in ${field.name}', (
        tester,
      ) async {
        // Arrange
        await _pump(tester, bloc);

        // Act
        await tester.enterText(_input(field), 'x');

        // Assert
        verify(() => bloc.add(SignupFieldEdited(field))).called(1);
      });
    }

    testWidgets(
      'should send field edited and password changed when typing the password',
      (tester) async {
        // Arrange
        await _pump(tester, bloc);

        // Act
        await tester.enterText(_input(SignupField.password), 'abc');

        // Assert
        verifyInOrder([
          () => bloc.add(const SignupFieldEdited(SignupField.password)),
          () => bloc.add(const SignupPasswordChanged('abc')),
        ]);
      },
    );

    const errorTexts = [
      (SignupField.name, SignupFieldError.tooShort, 'الاسم قصير جدا'),
      (SignupField.name, SignupFieldError.invalid, 'الاسم غير صالح'),
      (SignupField.name, SignupFieldError.exists, 'الاسم غير صالح'),
      (
        SignupField.email,
        SignupFieldError.invalid,
        'صيغة البريد الإلكتروني غير صحيحة',
      ),
      (
        SignupField.email,
        SignupFieldError.exists,
        'يوجد حساب بهذا البريد الإلكتروني',
      ),
      (
        SignupField.phone,
        SignupFieldError.invalid,
        'يجب أن يتكون رقم الهاتف من 11 رقما ويبدأ بـ 01',
      ),
      (SignupField.phone, SignupFieldError.exists, 'يوجد حساب بهذا الرقم'),
      (
        SignupField.password,
        SignupFieldError.tooShort,
        'يجب ألا تقل كلمة المرور عن 8 أحرف',
      ),
      (SignupField.password, SignupFieldError.invalid, 'كلمة المرور طويلة جدا'),
    ];
    for (final (field, error, text) in errorTexts) {
      testWidgets('should show "$text" when ${field.name} has ${error.name}', (
        tester,
      ) async {
        // Arrange
        when(() => bloc.state)
            .thenReturn(SignupState(fieldErrors: {field: error}));

        // Act
        await _pump(tester, bloc);

        // Assert
        expect(find.text(text), findsOneWidget);
      });
    }

    testWidgets('should show an error when the state emits it later', (
      tester,
    ) async {
      // Arrange
      whenListen(
        bloc,
        Stream.value(
          const SignupState(
            fieldErrors: {SignupField.email: SignupFieldError.exists},
          ),
        ),
        initialState: const SignupState(),
      );
      await _pump(tester, bloc);

      // Act
      await tester.pump();

      // Assert
      expect(find.text('يوجد حساب بهذا البريد الإلكتروني'), findsOneWidget);
    });

    testWidgets('should show the hint when the password has no error', (
      tester,
    ) async {
      // Arrange + Act
      await _pump(tester, bloc);

      // Assert
      expect(find.text(_hint), findsOneWidget);
    });

    testWidgets('should hide the hint when the password has an error', (
      tester,
    ) async {
      // Arrange
      when(() => bloc.state).thenReturn(
        const SignupState(
          fieldErrors: {SignupField.password: SignupFieldError.tooShort},
        ),
      );

      // Act
      await _pump(tester, bloc);

      // Assert
      expect(find.text(_hint), findsNothing);
    });

    testWidgets('should show the strength from the state in the meter', (
      tester,
    ) async {
      // Arrange
      when(() => bloc.state)
          .thenReturn(const SignupState(strength: PasswordStrength.medium));

      // Act
      await _pump(tester, bloc);

      // Assert
      expect(find.text('متوسط'), findsOneWidget);
    });

    testWidgets(
      'should not overflow when 360 wide with 130 % font and all errors',
      (tester) async {
        // Arrange
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        when(() => bloc.state).thenReturn(
          const SignupState(
            fieldErrors: {
              SignupField.name: SignupFieldError.tooShort,
              SignupField.email: SignupFieldError.exists,
              SignupField.phone: SignupFieldError.invalid,
              SignupField.password: SignupFieldError.tooShort,
            },
            strength: PasswordStrength.weak,
          ),
        );

        // Act
        await _pump(tester, bloc);

        // Assert
        expect(tester.takeException(), isNull);
      },
    );
  });
}
