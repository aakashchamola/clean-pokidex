import 'package:dartz/dartz.dart';
import 'package:clean_pokidex/core/error/failures.dart';
import 'package:clean_pokidex/core/usecases/usecase.dart';
import 'package:clean_pokidex/features/pokemon/domain/entities/pokemon_entity.dart';
import 'package:clean_pokidex/features/pokemon/domain/repositories/pokemon_repository.dart';

/// Use Case: Get details for a specific pokemon
class GetPokemonDetail extends UseCase<Either<Failure, PokemonEntity>, String> {
  final PokemonRepository repository;

  GetPokemonDetail(this.repository);

  @override
  Future<Either<Failure, PokemonEntity>> call(
    String name, {
    bool forceRefresh = false,
  }) async {
    return await repository.getPokemonDetail(name, forceRefresh: forceRefresh);
  }
}
