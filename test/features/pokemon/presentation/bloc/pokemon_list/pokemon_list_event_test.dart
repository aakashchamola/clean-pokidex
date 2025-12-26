import 'package:flutter_test/flutter_test.dart';
import 'package:clean_pokidex/features/pokemon/presentation/bloc/pokemon_list/pokemon_list_event.dart';

void main() {
  group('PokemonListEvent', () {
    group('GetPokemonListEvent', () {
      test('should support value equality', () {
        // Arrange & Act
        const event1 = GetPokemonListEvent(limit: 20, offset: 0);
        const event2 = GetPokemonListEvent(limit: 20, offset: 0);
        const event3 = GetPokemonListEvent(limit: 10, offset: 0);

        // Assert
        expect(event1, equals(event2));
        expect(event1, isNot(equals(event3)));
      });

      test('should have correct props', () {
        // Arrange
        const event = GetPokemonListEvent(limit: 20, offset: 10);

        // Act & Assert
        expect(event.props, equals([20, 10]));
      });

      test('should have default values', () {
        // Arrange & Act
        const event = GetPokemonListEvent();

        // Assert
        expect(event.limit, equals(20));
        expect(event.offset, equals(0));
      });
    });

    group('LoadMorePokemonEvent', () {
      test('should support value equality', () {
        // Arrange & Act
        const event1 = LoadMorePokemonEvent();
        const event2 = LoadMorePokemonEvent();

        // Assert
        expect(event1, equals(event2));
      });

      test('should have empty props', () {
        // Arrange
        const event = LoadMorePokemonEvent();

        // Act & Assert
        expect(event.props, equals([]));
      });
    });

    group('RefreshPokemonListEvent', () {
      test('should support value equality', () {
        // Arrange & Act
        const event1 = RefreshPokemonListEvent();
        const event2 = RefreshPokemonListEvent();

        // Assert
        expect(event1, equals(event2));
      });

      test('should have empty props', () {
        // Arrange
        const event = RefreshPokemonListEvent();

        // Act & Assert
        expect(event.props, equals([]));
      });
    });
  });
}
