import 'package:hive/hive.dart';

import '../../../../core/error/exceptions.dart';
import '../models/pokemon_model.dart';

/// Abstract contract for local data source
/// Handles caching and favorites using Hive
abstract class PokemonLocalDataSource {
  /// Cache operations
  Future<void> cachePokemonList(List<PokemonModel> pokemons);
  Future<List<PokemonModel>> getCachedPokemonList();
  Future<void> cachePokemonDetail(PokemonModel pokemon);
  Future<PokemonModel> getCachedPokemonDetail(String name);

  /// Favorites operations
  Future<void> addFavorite(int pokemonId);
  Future<void> removeFavorite(int pokemonId);
  Future<bool> isFavorite(int pokemonId);
  Future<List<int>> getFavoriteIds();
  Future<List<PokemonModel>> getFavorites();

  bool isCacheFresh(String name, Duration maxAge);
}

/// Implementation using Hive with type-safe boxes
class PokemonLocalDataSourceImpl implements PokemonLocalDataSource {
  final Box<PokemonModel> pokemonBox;
  final Box<int> favoritesBox;
  final Box<DateTime> cacheMetadataBox;

  PokemonLocalDataSourceImpl({
    required this.pokemonBox,
    required this.favoritesBox,
    required this.cacheMetadataBox,
  });

  // ============ Cache Operations ============

  @override
  Future<void> cachePokemonList(List<PokemonModel> pokemons) async {
    try {
      // Store each pokemon by name as key
      for (final pokemon in pokemons) {
        await pokemonBox.put(pokemon.name, pokemon);
      }
    } catch (e) {
      throw CacheException();
    }
  }

  @override
  Future<List<PokemonModel>> getCachedPokemonList() async {
    try {
      final cachedList = pokemonBox.values.toList();
      if (cachedList.isEmpty) {
        throw CacheException();
      }
      return cachedList;
    } catch (e) {
      throw CacheException();
    }
  }

  @override
  Future<void> cachePokemonDetail(PokemonModel pokemon) async {
    try {
      await pokemonBox.put(pokemon.name, pokemon);
      await cacheMetadataBox.put(
        'pokemon_${pokemon.id}_timestamp',
        DateTime.now(),
      );
    } catch (e) {
      throw CacheException();
    }
  }

  @override
  Future<PokemonModel> getCachedPokemonDetail(String name) async {
    try {
      final pokemon = pokemonBox.get(name);
      if (pokemon == null) {
        throw CacheException();
      }
      return pokemon;
    } catch (e) {
      throw CacheException();
    }
  }

  @override
  bool isCacheFresh(String name, Duration maxAge) {
    try {
      // Get timestamp
      final timestamp = cacheMetadataBox.get('pokemon_${name}_timestamp');

      // No timestamp = no cache
      if (timestamp == null) return false;

      // Calculate age
      final age = DateTime.now().difference(timestamp);

      // Check if still fresh
      return age < maxAge;
    } catch (e) {
      return false; // On error, consider cache stale
    }
  }
  // ============ Favorites Operations ============

  @override
  Future<void> addFavorite(int pokemonId) async {
    try {
      // Use pokemon ID as both key and value for easy lookup
      await favoritesBox.put(pokemonId, pokemonId);
    } catch (e) {
      throw CacheException();
    }
  }

  @override
  Future<void> removeFavorite(int pokemonId) async {
    try {
      await favoritesBox.delete(pokemonId);
    } catch (e) {
      throw CacheException();
    }
  }

  @override
  Future<bool> isFavorite(int pokemonId) async {
    try {
      return favoritesBox.containsKey(pokemonId);
    } catch (e) {
      return false;
    }
  }

  @override
  Future<List<int>> getFavoriteIds() async {
    try {
      return favoritesBox.values.toList();
    } catch (e) {
      throw CacheException();
    }
  }

  @override
  Future<List<PokemonModel>> getFavorites() async {
    try {
      final favoriteIds = await getFavoriteIds();
      final List<PokemonModel> favorites = [];

      // Get all pokemon from cache that match favorite IDs
      for (final pokemon in pokemonBox.values) {
        if (favoriteIds.contains(pokemon.id)) {
          favorites.add(pokemon);
        }
      }

      return favorites;
    } catch (e) {
      throw CacheException();
    }
  }
}
