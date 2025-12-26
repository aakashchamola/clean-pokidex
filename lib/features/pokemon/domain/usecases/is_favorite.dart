import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../repositories/pokemon_repository.dart';

/// Use case to check if a Pokémon is favorited
/// Params: pokemonId (int)
/// Returns: bool (true if favorited, false otherwise)
class IsFavorite extends UseCase<Either<Failure, bool>, IsFavoriteParams> {
  final PokemonRepository repository;

  IsFavorite(this.repository);

  @override
  Future<Either<Failure, bool>> call(IsFavoriteParams params) async {
    return await repository.isFavorite(params.pokemonId);
  }
}

/// Parameters for IsFavorite use case
class IsFavoriteParams extends Equatable {
  final int pokemonId;

  const IsFavoriteParams({required this.pokemonId});

  @override
  List<Object?> get props => [pokemonId];
}
