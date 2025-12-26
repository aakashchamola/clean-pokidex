import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../repositories/pokemon_repository.dart';

/// Use case to add a Pokémon to favorites
/// Params: pokemonId (int)
class AddFavorite extends UseCase<Either<Failure, void>, AddFavoriteParams> {
  final PokemonRepository repository;

  AddFavorite(this.repository);

  @override
  Future<Either<Failure, void>> call(AddFavoriteParams params) async {
    return await repository.addFavorite(params.pokemonId);
  }
}

/// Parameters for AddFavorite use case
class AddFavoriteParams extends Equatable {
  final int pokemonId;

  const AddFavoriteParams({required this.pokemonId});

  @override
  List<Object?> get props => [pokemonId];
}
