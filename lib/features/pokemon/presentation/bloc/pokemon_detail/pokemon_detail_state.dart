import 'package:equatable/equatable.dart';
import '../../../domain/entities/pokemon_entity.dart';

/// Base class for all Pokemon Detail states
abstract class PokemonDetailState extends Equatable {
  const PokemonDetailState();

  @override
  List<Object?> get props => [];
}

/// Initial state before any action
class PokemonDetailInitial extends PokemonDetailState {}

/// Loading state when fetching Pokemon details
class PokemonDetailLoading extends PokemonDetailState {}

/// Successfully loaded state with Pokemon details
class PokemonDetailLoaded extends PokemonDetailState {
  final PokemonEntity pokemon;

  const PokemonDetailLoaded(this.pokemon);

  @override
  List<Object?> get props => [pokemon];
}

/// Error state when something goes wrong
class PokemonDetailError extends PokemonDetailState {
  final String message;

  const PokemonDetailError(this.message);

  @override
  List<Object?> get props => [message];
}
