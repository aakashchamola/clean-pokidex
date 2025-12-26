import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../repositories/pokemon_repository.dart';

/// Use case to remove a Pokémon from favorites
/// Params: pokemonId (int)
class RemoveFavorite
    extends UseCase<Either<Failure, void>, RemoveFavoriteParams> {
  final PokemonRepository repository;

  RemoveFavorite(this.repository);

  @override
  Future<Either<Failure, void>> call(RemoveFavoriteParams params) async {
    return await repository.removeFavorite(params.pokemonId);
  }
}

/// Parameters for RemoveFavorite use case
class RemoveFavoriteParams extends Equatable {
  final int pokemonId;

  const RemoveFavoriteParams({required this.pokemonId});

  @override
  List<Object?> get props => [pokemonId];
}
