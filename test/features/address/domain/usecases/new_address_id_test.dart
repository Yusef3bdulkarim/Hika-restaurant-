import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/address/domain/repositories/addresses_repository.dart';
import 'package:hika_app/features/address/domain/usecases/new_address_id.dart';
import 'package:mocktail/mocktail.dart';

class _MockAddressesRepository extends Mock implements AddressesRepository {}

void main() {
  late _MockAddressesRepository mockRepository;
  late NewAddressId useCase;

  setUp(() {
    mockRepository = _MockAddressesRepository();
    useCase = NewAddressId(mockRepository);
  });

  group('NewAddressId', () {
    test('should return the id the repository makes when called', () {
      // Arrange
      when(() => mockRepository.newId('uid-1')).thenReturn('new-1');

      // Act
      final id = useCase('uid-1');

      // Assert
      expect(id, 'new-1');
      verify(() => mockRepository.newId('uid-1')).called(1);
    });
  });
}
