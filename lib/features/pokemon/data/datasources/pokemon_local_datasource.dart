import 'dart:convert';
import 'package:clean_pokidex/core/error/exceptions.dart';
import 'package:clean_pokidex/features/pokemon/data/models/pokemon_model.dart';
import 'package:hive/hive.dart';

/// Abstract contract for local data source
abstract class PokemonLocalDataSource {
  /// Cache pokemon list
  /// Throws [CacheException] on error
  Future<void> cachePokemonList(List<PokemonModel> pokemons);

  /// Get cached pokemon list
  /// Throws [CacheException] if no cache exists
  Future<List<PokemonModel>> getCachedPokemonList();

  /// Cache pokemon detail
  /// Throws [CacheException] on error
  Future<void> cachePokemonDetail(PokemonModel pokemon);

  /// Get cached pokemon detail by name
  /// Throws [CacheException] if not found
  Future<PokemonModel> getCachedPokemonDetail(String name);
}

/// Implementation using Hive
class PokemonLocalDataSourceImpl implements PokemonLocalDataSource {
  static const String pokemonListBox = 'POKEMON_LIST';
  static const String pokemonDetailBox = 'POKEMON_DETAIL';

  @override
  Future<void> cachePokemonList(List<PokemonModel> pokemons) async {
    try {
      final box = await Hive.openBox(pokemonListBox);
      final jsonList = pokemons.map((p) => json.encode(p.toJson())).toList();
      await box.put('cached_list', jsonList);
    } catch (e) {
      throw CacheException();
    }
  }

  @override
  Future<List<PokemonModel>> getCachedPokemonList() async {
    try {
      final box = await Hive.openBox(pokemonListBox);
      final jsonList = box.get('cached_list') as List?;

      if (jsonList == null) {
        throw CacheException();
      }

      return jsonList
          .map((jsonString) => PokemonModel.fromJson(json.decode(jsonString)))
          .toList();
    } catch (e) {
      throw CacheException();
    }
  }

  @override
  Future<void> cachePokemonDetail(PokemonModel pokemon) async {
    try {
      final box = await Hive.openBox(pokemonDetailBox);
      await box.put(pokemon.name, json.encode(pokemon.toJson()));
    } catch (e) {
      throw CacheException();
    }
  }

  @override
  Future<PokemonModel> getCachedPokemonDetail(String name) async {
    try {
      final box = await Hive.openBox(pokemonDetailBox);
      final jsonString = box.get(name) as String?;

      if (jsonString == null) {
        throw CacheException();
      }

      return PokemonModel.fromJson(json.decode(jsonString));
    } catch (e) {
      throw CacheException();
    }
  }
}
