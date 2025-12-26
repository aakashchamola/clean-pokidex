import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:dartz/dartz.dart';
import 'package:clean_pokidex/features/pokemon/domain/entities/pokemon_entity.dart';
import 'package:clean_pokidex/features/pokemon/domain/repositories/pokemon_repository.dart';
import 'package:clean_pokidex/features/pokemon/domain/usecases/get_pokemon_detail.dart';

// Mock repository
class MockPokemonRepository extends Mock implements PokemonRepository {}

void main() {
  late GetPokemonDetail usecase;
  late MockPokemonRepository mockRepository;

  setUp(() {
    mockRepository = MockPokemonRepository();
    usecase = GetPokemonDetail(mockRepository);
  });

  const tPokemon = PokemonEntity(
    id: 25,
    name: 'pikachu',
    abilities: ['static', 'lightning-rod'],
    baseExperience: 112,
    frontDefaultSprite:
        'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/25.png',
  );

  test('should get pokemon detail from repository', () async {
    // Arrange
    when(
      () => mockRepository.getPokemonDetail('pikachu'),
    ).thenAnswer((_) async => const Right(tPokemon));

    // Act
    final result = await usecase('pikachu');

    // Assert
    expect(result, const Right(tPokemon));
    verify(() => mockRepository.getPokemonDetail('pikachu')).called(1);
  });
}
