import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:dartz/dartz.dart';
import 'package:clean_pokidex/features/pokemon/domain/entities/pokemon_entity.dart';
import 'package:clean_pokidex/features/pokemon/domain/repositories/pokemon_repository.dart';
import 'package:clean_pokidex/features/pokemon/domain/usecases/get_pokemon_list.dart';

// Mock repository
class MockPokemonRepository extends Mock implements PokemonRepository {}

void main() {
  late GetPokemonList usecase;
  late MockPokemonRepository mockRepository;

  setUp(() {
    mockRepository = MockPokemonRepository();
    usecase = GetPokemonList(mockRepository);
  });

  // Test data
  final tPokemonList = [
    const PokemonEntity(
      id: 1,
      name: 'bulbasaur',
      abilities: ['overgrow', 'chlorophyll'],
      baseExperience: 64,
    ),
    const PokemonEntity(
      id: 2,
      name: 'ivysaur',
      abilities: ['overgrow', 'chlorophyll'],
      baseExperience: 142,
    ),
  ];

  test('should get pokemon list from repository', () async {
    // Arrange: Mock returns test data
    when(
      () => mockRepository.getPokemonList(limit: 20, offset: 0),
    ).thenAnswer((_) async => Right(tPokemonList));

    // Act: Call use case
    final result = await usecase(const PokemonListParams(limit: 20, offset: 0));

    // Assert: Check result and verify repository was called
    expect(result, Right(tPokemonList));
    verify(() => mockRepository.getPokemonList(limit: 20, offset: 0)).called(1);
  });

  test('should use default pagination params', () async {
    // Arrange
    when(
      () => mockRepository.getPokemonList(limit: 20, offset: 0),
    ).thenAnswer((_) async => Right(tPokemonList));

    // Act
    final result = await usecase(const PokemonListParams());

    // Assert
    expect(result, Right(tPokemonList));
    verify(() => mockRepository.getPokemonList(limit: 20, offset: 0)).called(1);
  });
}
