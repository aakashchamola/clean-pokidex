import 'package:equatable/equatable.dart';

/// Base class for all Favorites events
abstract class FavoritesEvent extends Equatable {
  const FavoritesEvent();

  @override
  List<Object?> get props => [];
}

/// Event to load all favorites
class LoadFavoritesEvent extends FavoritesEvent {
  const LoadFavoritesEvent();
}

/// Event to toggle favorite status (add if not favorite, remove if favorite)
class ToggleFavoriteEvent extends FavoritesEvent {
  final int pokemonId;

  const ToggleFavoriteEvent(this.pokemonId);

  @override
  List<Object?> get props => [pokemonId];
}

/// Event to check if a pokemon is favorite
class CheckFavoriteEvent extends FavoritesEvent {
  final int pokemonId;

  const CheckFavoriteEvent(this.pokemonId);

  @override
  List<Object?> get props => [pokemonId];
}
