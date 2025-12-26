import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../entities/pokemon_entity.dart';

/// Abstract repository contract
/// Data layer will implement this
abstract class PokemonRepository {
  /// Get list of pokemon with pagination
  Future<Either<Failure, List<PokemonEntity>>> getPokemonList({
    int limit = 20,
    int offset = 0,
  });

  /// Get detailed info for a specific pokemon by name
  Future<Either<Failure, PokemonEntity>> getPokemonDetail(
    String name, {
    bool forceRefresh = false,
  });

  /// Search pokemon by name
  Future<Either<Failure, List<PokemonEntity>>> searchPokemon(String query);

  /// Favorites operations
  Future<Either<Failure, void>> addFavorite(int pokemonId);
  Future<Either<Failure, void>> removeFavorite(int pokemonId);
  Future<Either<Failure, bool>> isFavorite(int pokemonId);
  Future<Either<Failure, List<PokemonEntity>>> getFavorites();
}
