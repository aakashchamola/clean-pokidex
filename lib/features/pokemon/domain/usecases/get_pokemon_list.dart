import 'package:dartz/dartz.dart';
import 'package:clean_pokidex/core/error/failures.dart';
import 'package:clean_pokidex/core/usecases/usecase.dart';
import 'package:clean_pokidex/features/pokemon/domain/entities/pokemon_entity.dart';
import 'package:clean_pokidex/features/pokemon/domain/repositories/pokemon_repository.dart';

/// Use Case: Get list of pokemon
class GetPokemonList
    extends UseCase<Either<Failure, List<PokemonEntity>>, PokemonListParams> {
  final PokemonRepository repository;

  GetPokemonList(this.repository);

  @override
  Future<Either<Failure, List<PokemonEntity>>> call(
    PokemonListParams params,
  ) async {
    return await repository.getPokemonList(
      limit: params.limit,
      offset: params.offset,
    );
  }
}

/// Parameters for GetPokemonList use case
class PokemonListParams {
  final int limit;
  final int offset;

  const PokemonListParams({this.limit = 20, this.offset = 0});
}
