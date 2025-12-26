import 'package:clean_pokidex/features/pokemon/domain/entities/pokemon_entity.dart';
import 'package:hive/hive.dart';

part 'pokemon_model.g.dart';

/// PokemonModel - Extends Pokemon entity and adds JSON parsing + Hive support
@HiveType(typeId: 0)
class PokemonModel extends PokemonEntity {
  @HiveField(0)
  @override
  final int id;

  @HiveField(1)
  @override
  final String name;

  @HiveField(2)
  @override
  final List<String> abilities;

  @HiveField(3)
  @override
  final int baseExperience;

  @HiveField(4)
  @override
  final String? frontDefaultSprite;

  const PokemonModel({
    required this.id,
    required this.name,
    required this.abilities,
    required this.baseExperience,
    this.frontDefaultSprite,
  }) : super(
         id: id,
         name: name,
         abilities: abilities,
         baseExperience: baseExperience,
         frontDefaultSprite: frontDefaultSprite,
       );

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
