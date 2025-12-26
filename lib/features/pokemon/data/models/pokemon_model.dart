import 'package:clean_pokidex/features/pokemon/domain/entities/pokemon.dart';

/// PokemonModel - Extends Pokemon entity and adds JSON parsing
class PokemonModel extends Pokemon {
  const PokemonModel({
    required super.id,
    required super.name,
    required super.abilities,
    required super.baseExperience,
    super.frontDefaultSprite,
  });

  /// Create PokemonModel from JSON (API response)
  factory PokemonModel.fromJson(Map<String, dynamic> json) {
    return PokemonModel(
      id: json['id'] as int,
      name: json['name'] as String,
      abilities: (json['abilities'] as List)
          .map((ability) => ability['ability']['name'] as String)
          .toList(),
      baseExperience: json['base_experience'] as int,
      frontDefaultSprite: json['sprites']?['front_default'] as String?,
    );
  }

  /// Convert PokemonModel to JSON (for caching)
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'abilities': abilities
          .map(
            (ability) => {
              'ability': {'name': ability},
            },
          )
          .toList(),
      'base_experience': baseExperience,
      'sprites': {'front_default': frontDefaultSprite},
    };
  }

  /// Create PokemonModel from simple list response
  factory PokemonModel.fromListJson(Map<String, dynamic> json) {
    return PokemonModel(
      id: 0, // Will be fetched from detail
      name: json['name'] as String,
      abilities: [],
      baseExperience: 0,
    );
  }
}
