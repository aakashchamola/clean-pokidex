import 'package:flutter_test/flutter_test.dart';
import 'package:clean_pokidex/features/pokemon/presentation/bloc/pokemon_detail/pokemon_detail_state.dart';
import 'package:clean_pokidex/features/pokemon/domain/entities/pokemon_entity.dart';

void main() {
  group('PokemonDetailState', () {
    const tPokemon = PokemonEntity(
      id: 25,
      name: 'pikachu',
      abilities: ['static', 'lightning-rod'],
      baseExperience: 112,
    );

    group('PokemonDetailInitial', () {
      test('should support value equality', () {
        // Arrange & Act
        final state1 = PokemonDetailInitial();
        final state2 = PokemonDetailInitial();

        // Assert
        expect(state1, equals(state2));
      });

      test('should have empty props', () {
        // Arrange
        final state = PokemonDetailInitial();

        // Act & Assert
        expect(state.props, equals([]));
      });
    });

    group('PokemonDetailLoading', () {
      test('should support value equality', () {
        // Arrange & Act
        final state1 = PokemonDetailLoading();
        final state2 = PokemonDetailLoading();

        // Assert
        expect(state1, equals(state2));
      });

      test('should have empty props', () {
        // Arrange
        final state = PokemonDetailLoading();

        // Act & Assert
        expect(state.props, equals([]));
      });
    });

    group('PokemonDetailLoaded', () {
      test('should support value equality', () {
        // Arrange & Act
        const state1 = PokemonDetailLoaded(tPokemon);
        const state2 = PokemonDetailLoaded(tPokemon);
        const state3 = PokemonDetailLoaded(
          PokemonEntity(
            id: 1,
            name: 'bulbasaur',
            abilities: ['overgrow'],
            baseExperience: 64,
          ),
        );

        // Assert
        expect(state1, equals(state2));
        expect(state1, isNot(equals(state3)));
      });

      test('should have correct props', () {
        // Arrange
        const state = PokemonDetailLoaded(tPokemon);

        // Act & Assert
        expect(state.props, equals([tPokemon]));
      });
    });

    group('PokemonDetailError', () {
      test('should support value equality', () {
        // Arrange & Act
        const state1 = PokemonDetailError('Error message');
        const state2 = PokemonDetailError('Error message');
        const state3 = PokemonDetailError('Different error');

        // Assert
        expect(state1, equals(state2));
        expect(state1, isNot(equals(state3)));
      });

      test('should have correct props', () {
        // Arrange
        const state = PokemonDetailError('Network error');

        // Act & Assert
        expect(state.props, equals(['Network error']));
      });
    });
  });
}
