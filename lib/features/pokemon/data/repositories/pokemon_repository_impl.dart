import 'package:dartz/dartz.dart';
import 'package:clean_pokidex/core/error/exceptions.dart';
import 'package:clean_pokidex/core/error/failures.dart';
import 'package:clean_pokidex/features/pokemon/data/datasources/pokemon_local_datasource.dart';
import 'package:clean_pokidex/features/pokemon/data/datasources/pokemon_remote_datasource.dart';
import 'package:clean_pokidex/features/pokemon/domain/entities/pokemon.dart';
import 'package:clean_pokidex/features/pokemon/domain/repositories/pokemon_repository.dart';

/// Implementation of PokemonRepository
/// Combines remote and local data sources with cache-first strategy
class PokemonRepositoryImpl implements PokemonRepository {
  final PokemonRemoteDataSource remoteDataSource;
  final PokemonLocalDataSource localDataSource;

  PokemonRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
  });

  @override
  Future<Either<Failure, List<Pokemon>>> getPokemonList({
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
  Future<Either<Failure, Pokemon>> getPokemonDetail(String name) async {
    try {
      // Try to fetch from remote API
      final remotePokemon = await remoteDataSource.fetchPokemonDetail(name);

      // Cache the result
      await localDataSource.cachePokemonDetail(remotePokemon);

      return Right(remotePokemon);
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

  @override
  Future<Either<Failure, List<Pokemon>>> searchPokemon(String query) async {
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
  Future<Either<Failure, List<Pokemon>>> getFavorites() async {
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
