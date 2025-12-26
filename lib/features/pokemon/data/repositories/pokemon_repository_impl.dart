import 'package:clean_pokidex/core/constants.dart';
import 'package:clean_pokidex/core/network/network_info.dart';
import 'package:dartz/dartz.dart';
import 'package:clean_pokidex/core/error/exceptions.dart';
import 'package:clean_pokidex/core/error/failures.dart';
import 'package:clean_pokidex/features/pokemon/data/datasources/pokemon_local_datasource.dart';
import 'package:clean_pokidex/features/pokemon/data/datasources/pokemon_remote_datasource.dart';
import 'package:clean_pokidex/features/pokemon/domain/entities/pokemon_entity.dart';
import 'package:clean_pokidex/features/pokemon/domain/repositories/pokemon_repository.dart';

/// Implementation of PokemonRepository
/// Combines remote and local data sources with cache-first strategy
class PokemonRepositoryImpl implements PokemonRepository {
  final PokemonRemoteDataSource remoteDataSource;
  final PokemonLocalDataSource localDataSource;
  final NetworkInfo networkInfo;

  PokemonRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
    required this.networkInfo,
  });

  Duration cacheValidityDuration() => AppConstants.cacheValidity;

  @override
  Future<Either<Failure, List<PokemonEntity>>> getPokemonList({
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      // Try to fetch from remote API
      final remotePokemons = await remoteDataSource.fetchPokemonList(
        limit,
        offset,
      );

      // Cache the result for offline access
      await localDataSource.cachePokemonList(remotePokemons);

      // Return as entities (PokemonModel extends Pokemon)
      return Right(remotePokemons);
    } on ServerException {
      // If remote fails, try cache
      try {
        final cachedPokemons = await localDataSource.getCachedPokemonList();
        return Right(cachedPokemons);
      } on CacheException {
        // Both failed, return ServerFailure
        return Left(ServerFailure());
      }
    } on NetworkException {
      return Left(NetworkFailure());
    } catch (e) {
      return Left(ServerFailure());
    }
  }

  @override
  Future<Either<Failure, PokemonEntity>> getPokemonDetail(
    String name, {
    bool forceRefresh = false,
  }) async {
    try {
      if (forceRefresh) {
        return await _getFromRemoteAndCache(name);
      }
      if (localDataSource.isCacheFresh(name, cacheValidityDuration())) {
        final cachedPokemon = await localDataSource.getCachedPokemonDetail(
          name,
        );
        return Right(cachedPokemon);
      } else {
        return await _getFromRemoteAndCache(name);
      }
    } on ServerException {
      // If remote fails, try cache
      try {
        final cachedPokemon = await localDataSource.getCachedPokemonDetail(
          name,
        );
        return Right(cachedPokemon);
      } on CacheException {
        return Left(ServerFailure());
      }
    } on NetworkException {
      return Left(NetworkFailure());
    } catch (e) {
      return Left(ServerFailure());
    }
  }

  // Helper method to fetch from API and cache
  Future<Either<Failure, PokemonEntity>> _getFromRemoteAndCache(
    String name,
  ) async {
    if (await networkInfo.isConnected) {
      try {
        final pokemon = await remoteDataSource.fetchPokemonDetail(name);

        // Cache the result
        await localDataSource.cachePokemonDetail(pokemon);

        return Right(pokemon);
      } on ServerException {
        // API failed, try cache as fallback (even if stale)
        return _tryStaleCache(name);
      }
    } else {
      // Offline, use whatever cache we have
      return _tryStaleCache(name);
    }
  }

  // Helper method to use stale cache as last resort
  Future<Either<Failure, PokemonEntity>> _tryStaleCache(String name) async {
    try {
      final cachedPokemon = await localDataSource.getCachedPokemonDetail(name);
      return Right(cachedPokemon);
    } on CacheException {
      return Left(CacheFailure());
    }
  }

  @override
  Future<Either<Failure, List<PokemonEntity>>> searchPokemon(
    String query,
  ) async {
    // For search, we'll just try to get detail for the exact name
    // In a real app, you might want more sophisticated search
    final result = await getPokemonDetail(query.toLowerCase());
    return result.fold(
      (failure) => Left(failure),
      (pokemon) => Right([pokemon]),
    );
  }

  // ============ Favorites Operations ============

  @override
  Future<Either<Failure, void>> addFavorite(int pokemonId) async {
    try {
      await localDataSource.addFavorite(pokemonId);
      return const Right(null);
    } on CacheException {
      return Left(CacheFailure());
    } catch (e) {
      return Left(CacheFailure());
    }
  }

  @override
  Future<Either<Failure, void>> removeFavorite(int pokemonId) async {
    try {
      await localDataSource.removeFavorite(pokemonId);
      return const Right(null);
    } on CacheException {
      return Left(CacheFailure());
    } catch (e) {
      return Left(CacheFailure());
    }
  }

  @override
  Future<Either<Failure, bool>> isFavorite(int pokemonId) async {
    try {
      final isFav = await localDataSource.isFavorite(pokemonId);
      return Right(isFav);
    } on CacheException {
      return Left(CacheFailure());
    } catch (e) {
      return Left(CacheFailure());
    }
  }

  @override
  Future<Either<Failure, List<PokemonEntity>>> getFavorites() async {
    try {
      final favorites = await localDataSource.getFavorites();
      return Right(favorites);
    } on CacheException {
      return Left(CacheFailure());
    } catch (e) {
      return Left(CacheFailure());
    }
  }
}
