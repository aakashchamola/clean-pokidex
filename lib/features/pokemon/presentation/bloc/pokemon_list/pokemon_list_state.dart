import 'package:equatable/equatable.dart';
import '../../../domain/entities/pokemon_entity.dart';

/// Base class for all Pokemon List states
abstract class PokemonListState extends Equatable {
  const PokemonListState();

  @override
  List<Object?> get props => [];
}

/// Initial state before any action
class PokemonListInitial extends PokemonListState {}

/// Loading state when fetching first page
class PokemonListLoading extends PokemonListState {}

/// Successfully loaded state with Pokemon list
class PokemonListLoaded extends PokemonListState {
  final List<PokemonEntity> pokemonList;
  final bool hasReachedMax;

  const PokemonListLoaded({
    required this.pokemonList,
    this.hasReachedMax = false,
  });

  @override
  List<Object?> get props => [pokemonList, hasReachedMax];

  /// Create a copy with updated fields
  PokemonListLoaded copyWith({
    List<PokemonEntity>? pokemonList,
    bool? hasReachedMax,
  }) {
    return PokemonListLoaded(
      pokemonList: pokemonList ?? this.pokemonList,
      hasReachedMax: hasReachedMax ?? this.hasReachedMax,
    );
  }
}

/// Loading more state when fetching additional pages
class PokemonListLoadingMore extends PokemonListState {
  final List<PokemonEntity> currentList;

  const PokemonListLoadingMore(this.currentList);

  @override
  List<Object?> get props => [currentList];
}

/// Error state when something goes wrong
class PokemonListError extends PokemonListState {
  final String message;

  const PokemonListError(this.message);

  @override
  List<Object?> get props => [message];
}
