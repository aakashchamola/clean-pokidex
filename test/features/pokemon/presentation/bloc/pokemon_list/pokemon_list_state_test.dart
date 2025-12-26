import 'package:flutter_test/flutter_test.dart';
import 'package:clean_pokidex/features/pokemon/presentation/bloc/pokemon_list/pokemon_list_state.dart';
import 'package:clean_pokidex/features/pokemon/domain/entities/pokemon_entity.dart';

void main() {
  group('PokemonListState', () {
    const tPokemon1 = PokemonEntity(
      id: 1,
      name: 'bulbasaur',
      abilities: ['overgrow'],
      baseExperience: 64,
    );

    const tPokemon2 = PokemonEntity(
      id: 2,
      name: 'ivysaur',
      abilities: ['overgrow'],
      baseExperience: 142,
    );

    const tPokemonList = [tPokemon1, tPokemon2];

    group('PokemonListInitial', () {
      test('should support value equality', () {
        // Arrange & Act
        final state1 = PokemonListInitial();
        final state2 = PokemonListInitial();

        // Assert
        expect(state1, equals(state2));
      });

      test('should have empty props', () {
        // Arrange
        final state = PokemonListInitial();

        // Act & Assert
        expect(state.props, equals([]));
      });
    });

    group('PokemonListLoading', () {
      test('should support value equality', () {
        // Arrange & Act
        final state1 = PokemonListLoading();
        final state2 = PokemonListLoading();

        // Assert
        expect(state1, equals(state2));
      });

      test('should have empty props', () {
        // Arrange
        final state = PokemonListLoading();

        // Act & Assert
        expect(state.props, equals([]));
      });
    });

    group('PokemonListLoaded', () {
      test('should support value equality', () {
        // Arrange & Act
        const state1 = PokemonListLoaded(
          pokemonList: tPokemonList,
          hasReachedMax: false,
        );
        const state2 = PokemonListLoaded(
          pokemonList: tPokemonList,
          hasReachedMax: false,
        );
        const state3 = PokemonListLoaded(
          pokemonList: tPokemonList,
          hasReachedMax: true,
        );

        // Assert
        expect(state1, equals(state2));
        expect(state1, isNot(equals(state3)));
      });

      test('should have correct props', () {
        // Arrange
        const state = PokemonListLoaded(
          pokemonList: tPokemonList,
          hasReachedMax: true,
        );

        // Act & Assert
        expect(state.props, equals([tPokemonList, true]));
      });

      test('should have default hasReachedMax value', () {
        // Arrange & Act
        const state = PokemonListLoaded(pokemonList: tPokemonList);

        // Assert
        expect(state.hasReachedMax, equals(false));
      });

      test('copyWith should update fields correctly', () {
        // Arrange
        const state = PokemonListLoaded(
          pokemonList: [tPokemon1],
          hasReachedMax: false,
        );

        // Act
        final updatedState = state.copyWith(
          pokemonList: tPokemonList,
          hasReachedMax: true,
        );

        // Assert
        expect(updatedState.pokemonList, equals(tPokemonList));
        expect(updatedState.hasReachedMax, equals(true));
      });

      test('copyWith should keep original values when null', () {
        // Arrange
        const state = PokemonListLoaded(
          pokemonList: tPokemonList,
          hasReachedMax: true,
        );

        // Act
        final updatedState = state.copyWith();

        // Assert
        expect(updatedState.pokemonList, equals(tPokemonList));
        expect(updatedState.hasReachedMax, equals(true));
      });
    });

    group('PokemonListLoadingMore', () {
      test('should support value equality', () {
        // Arrange & Act
        const state1 = PokemonListLoadingMore(tPokemonList);
        const state2 = PokemonListLoadingMore(tPokemonList);
        const state3 = PokemonListLoadingMore([tPokemon1]);

        // Assert
        expect(state1, equals(state2));
        expect(state1, isNot(equals(state3)));
      });

      test('should have correct props', () {
        // Arrange
        const state = PokemonListLoadingMore(tPokemonList);

        // Act & Assert
        expect(state.props, equals([tPokemonList]));
      });
    });

    group('PokemonListError', () {
      test('should support value equality', () {
        // Arrange & Act
        const state1 = PokemonListError('Error message');
        const state2 = PokemonListError('Error message');
        const state3 = PokemonListError('Different error');

        // Assert
        expect(state1, equals(state2));
        expect(state1, isNot(equals(state3)));
      });

      test('should have correct props', () {
        // Arrange
        const state = PokemonListError('Error message');

        // Act & Assert
        expect(state.props, equals(['Error message']));
      });
    });
  });
}
