import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/usecases/usecase.dart';
import '../../../domain/usecases/add_favorite.dart';
import '../../../domain/usecases/get_favorites.dart';
import '../../../domain/usecases/is_favorite.dart';
import '../../../domain/usecases/remove_favorite.dart';
import 'favorites_event.dart';
import 'favorites_state.dart';

/// BLoC for managing favorites functionality
/// Handles loading, adding, removing, and checking favorites
class FavoritesBloc extends Bloc<FavoritesEvent, FavoritesState> {
  final GetFavorites getFavorites;
  final AddFavorite addFavorite;
  final RemoveFavorite removeFavorite;
  final IsFavorite isFavorite;

  FavoritesBloc({
    required this.getFavorites,
    required this.addFavorite,
    required this.removeFavorite,
    required this.isFavorite,
  }) : super(const FavoritesInitial()) {
    on<LoadFavoritesEvent>(_onLoadFavorites);
    on<ToggleFavoriteEvent>(_onToggleFavorite);
    on<CheckFavoriteEvent>(_onCheckFavorite);
  }

  /// Handle loading all favorites
  Future<void> _onLoadFavorites(
    LoadFavoritesEvent event,
    Emitter<FavoritesState> emit,
  ) async {
    emit(const FavoritesLoading());

    final result = await getFavorites(NoParams());

    result.fold(
      (failure) => emit(const FavoritesError('Failed to load favorites')),
      (favoritesList) {
        final favoriteIds = favoritesList.map((p) => p.id).toSet();
        emit(
          FavoritesLoaded(favorites: favoritesList, favoriteIds: favoriteIds),
        );
      },
    );
  }

  /// Handle toggling favorite status
  Future<void> _onToggleFavorite(
    ToggleFavoriteEvent event,
    Emitter<FavoritesState> emit,
  ) async {
    // First check if it's already a favorite
    final checkResult = await isFavorite(
      IsFavoriteParams(pokemonId: event.pokemonId),
    );

    await checkResult.fold(
      (failure) async {
        emit(const FavoritesError('Failed to check favorite status'));
      },
      (isFav) async {
        // Toggle: if favorite, remove it; if not, add it
        final result = isFav
            ? await removeFavorite(
                RemoveFavoriteParams(pokemonId: event.pokemonId),
              )
            : await addFavorite(AddFavoriteParams(pokemonId: event.pokemonId));

        result.fold(
          (failure) => emit(const FavoritesError('Failed to update favorite')),
          (_) {
            // Reload favorites to update the list
            add(const LoadFavoritesEvent());
          },
        );
      },
    );
  }

  /// Handle checking if a pokemon is favorite
  Future<void> _onCheckFavorite(
    CheckFavoriteEvent event,
    Emitter<FavoritesState> emit,
  ) async {
    final result = await isFavorite(
      IsFavoriteParams(pokemonId: event.pokemonId),
    );

    result.fold(
      (failure) => emit(const FavoritesError('Failed to check favorite')),
      (isFav) {
        // If already loaded, just keep the current state
        if (state is FavoritesLoaded) {
          // State already contains the favorite status
          return;
        }
        // Otherwise load all favorites
        add(const LoadFavoritesEvent());
      },
    );
  }
}
