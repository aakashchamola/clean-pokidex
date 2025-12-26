import 'package:flutter_test/flutter_test.dart';
import 'package:clean_pokidex/features/pokemon/presentation/bloc/pokemon_detail/pokemon_detail_event.dart';

void main() {
  group('PokemonDetailEvent', () {
    group('GetPokemonDetailEvent', () {
      test('should support value equality', () {
        // Arrange & Act
        const event1 = GetPokemonDetailEvent('pikachu');
        const event2 = GetPokemonDetailEvent('pikachu');
        const event3 = GetPokemonDetailEvent('bulbasaur');

        // Assert
        expect(event1, equals(event2));
        expect(event1, isNot(equals(event3)));
      });

      test('should have correct props', () {
        // Arrange
        const event = GetPokemonDetailEvent('charizard');

        // Act & Assert
        expect(event.props, equals(['charizard']));
      });
    });
  });
}
