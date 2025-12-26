import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:clean_pokidex/features/pokemon/data/models/pokemon_model.dart';
import 'package:clean_pokidex/features/pokemon/domain/entities/pokemon_entity.dart';
import 'dart:io';

void main() {
  const tPokemonModel = PokemonModel(
    id: 25,
    name: 'pikachu',
    abilities: ['static', 'lightning-rod'],
    baseExperience: 112,
    frontDefaultSprite:
        'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/25.png',
  );

  test('should be a subclass of Pokemon entity', () {
    expect(tPokemonModel, isA<PokemonEntity>());
  });

  group('fromJson', () {
    test('should return a valid model from JSON', () async {
      // Arrange
      final file = File('test/fixtures/pokemon_detail.json');
      final jsonString = await file.readAsString();
      final jsonMap = json.decode(jsonString);

      // Act
      final result = PokemonModel.fromJson(jsonMap);

      // Assert
      expect(result, tPokemonModel);
    });
  });

  group('toJson', () {
    test('should return a JSON map containing proper data', () {
      // Act
      final result = tPokemonModel.toJson();

      // Assert
      final expectedMap = {
        'id': 25,
        'name': 'pikachu',
        'abilities': [
          {
            'ability': {'name': 'static'},
          },
          {
            'ability': {'name': 'lightning-rod'},
          },
        ],
        'base_experience': 112,
        'sprites': {
          'front_default':
              'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/25.png',
        },
      };
      expect(result, expectedMap);
    });
  });
}
