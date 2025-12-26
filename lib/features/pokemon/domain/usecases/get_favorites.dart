import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/pokemon_entity.dart';
import '../repositories/pokemon_repository.dart';

/// Use case to get all favorite Pokémon
/// Returns list of Pokemon entities that have been favorited
class GetFavorites
    extends UseCase<Either<Failure, List<PokemonEntity>>, NoParams> {
  final PokemonRepository repository;

  GetFavorites(this.repository);

  @override
  Future<Either<Failure, List<PokemonEntity>>> call(NoParams params) async {
    return await repository.getFavorites();
  }
}
