import 'package:equatable/equatable.dart';

/// Base class for all Pokemon List events
abstract class PokemonListEvent extends Equatable {
  const PokemonListEvent();

  @override
  List<Object?> get props => [];
}

/// Event to get the initial list of Pokemon
class GetPokemonListEvent extends PokemonListEvent {
  final int limit;
  final int offset;

  const GetPokemonListEvent({this.limit = 20, this.offset = 0});

  @override
  List<Object?> get props => [limit, offset];
}

/// Event to load more Pokemon (pagination)
class LoadMorePokemonEvent extends PokemonListEvent {
  const LoadMorePokemonEvent();
}

/// Event to refresh the Pokemon list
class RefreshPokemonListEvent extends PokemonListEvent {
  const RefreshPokemonListEvent();
}
