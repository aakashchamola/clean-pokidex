import 'package:equatable/equatable.dart';

import '../../../domain/entities/pokemon_entity.dart';

/// Base class for all Favorites states
abstract class FavoritesState extends Equatable {
  const FavoritesState();

  @override
  List<Object?> get props => [];
}

/// Initial state before any favorites are loaded
class FavoritesInitial extends FavoritesState {
  const FavoritesInitial();
}

/// Loading favorites from local storage
class FavoritesLoading extends FavoritesState {
  const FavoritesLoading();
}

/// Favorites loaded successfully with list and IDs
class FavoritesLoaded extends FavoritesState {
  final List<PokemonEntity> favorites;
  final Set<int> favoriteIds; // For quick lookup

  const FavoritesLoaded({required this.favorites, required this.favoriteIds});

  @override
  List<Object?> get props => [favorites, favoriteIds];

  /// Helper to check if a pokemon is favorite
  bool isFavorite(int pokemonId) => favoriteIds.contains(pokemonId);

  /// Create a copy with updated favorites
  FavoritesLoaded copyWith({
    List<PokemonEntity>? favorites,
    Set<int>? favoriteIds,
  }) {
    return FavoritesLoaded(
      favorites: favorites ?? this.favorites,
      favoriteIds: favoriteIds ?? this.favoriteIds,
    );
  }
}

/// Error loading or updating favorites
class FavoritesError extends FavoritesState {
  final String message;

  const FavoritesError(this.message);

  @override
  List<Object?> get props => [message];
}
