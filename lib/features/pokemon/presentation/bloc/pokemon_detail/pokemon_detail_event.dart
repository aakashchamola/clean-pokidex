import 'package:equatable/equatable.dart';

/// Base class for all Pokemon Detail events
abstract class PokemonDetailEvent extends Equatable {
  const PokemonDetailEvent();

  @override
  List<Object?> get props => [];
}

/// Event to get details for a specific Pokemon
class GetPokemonDetailEvent extends PokemonDetailEvent {
  final String name;

  const GetPokemonDetailEvent(this.name);

  @override
  List<Object?> get props => [name];
}

class RefreshPokemonDetailEvent extends PokemonDetailEvent {
  final String name;

  const RefreshPokemonDetailEvent(this.name);

  @override
  List<Object?> get props => [name];
}
