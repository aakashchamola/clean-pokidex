import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:clean_pokidex/core/error/failures.dart';
import 'package:clean_pokidex/features/pokemon/domain/usecases/get_pokemon_list.dart';
import 'pokemon_list_event.dart';
import 'pokemon_list_state.dart';

/// BLoC for managing Pokemon list state
class PokemonListBloc extends Bloc<PokemonListEvent, PokemonListState> {
  final GetPokemonList getPokemonList;

  static const int _defaultLimit = 20;
  int _currentOffset = 0;

  PokemonListBloc({required this.getPokemonList})
    : super(PokemonListInitial()) {
    on<GetPokemonListEvent>(_onGetPokemonList);
    on<LoadMorePokemonEvent>(_onLoadMorePokemon);
    on<RefreshPokemonListEvent>(_onRefreshPokemonList);
  }

  /// Handle getting the initial Pokemon list
  Future<void> _onGetPokemonList(
    GetPokemonListEvent event,
    Emitter<PokemonListState> emit,
  ) async {
    emit(PokemonListLoading());

    final result = await getPokemonList(
      PokemonListParams(limit: event.limit, offset: event.offset),
    );

    result.fold(
      (failure) => emit(PokemonListError(_mapFailureToMessage(failure))),
      (pokemonList) {
        _currentOffset = event.offset + pokemonList.length;
        emit(
          PokemonListLoaded(
            pokemonList: pokemonList,
            hasReachedMax: pokemonList.length < event.limit,
          ),
        );
      },
    );
  }

  /// Handle loading more Pokemon (pagination)
  Future<void> _onLoadMorePokemon(
    LoadMorePokemonEvent event,
    Emitter<PokemonListState> emit,
  ) async {
    final currentState = state;

    // Only load more if currently in loaded state and haven't reached max
    if (currentState is PokemonListLoaded && !currentState.hasReachedMax) {
      emit(PokemonListLoadingMore(currentState.pokemonList));

      final result = await getPokemonList(
        PokemonListParams(limit: _defaultLimit, offset: _currentOffset),
      );

      result.fold(
        (failure) => emit(PokemonListError(_mapFailureToMessage(failure))),
        (newPokemonList) {
          _currentOffset += newPokemonList.length;
          emit(
            PokemonListLoaded(
              pokemonList: [...currentState.pokemonList, ...newPokemonList],
              hasReachedMax: newPokemonList.length < _defaultLimit,
            ),
          );
        },
      );
    }
  }

  /// Handle refreshing the Pokemon list
  Future<void> _onRefreshPokemonList(
    RefreshPokemonListEvent event,
    Emitter<PokemonListState> emit,
  ) async {
    _currentOffset = 0;
    emit(PokemonListLoading());

    final result = await getPokemonList(
      const PokemonListParams(limit: _defaultLimit, offset: 0),
    );

    result.fold(
      (failure) => emit(PokemonListError(_mapFailureToMessage(failure))),
      (pokemonList) {
        _currentOffset = pokemonList.length;
        emit(
          PokemonListLoaded(
            pokemonList: pokemonList,
            hasReachedMax: pokemonList.length < _defaultLimit,
          ),
        );
      },
    );
  }

  /// Map failure types to user-friendly error messages
  String _mapFailureToMessage(Failure failure) {
    if (failure is ServerFailure) {
      return 'Server error occurred. Please try again.';
    } else if (failure is NetworkFailure) {
      return 'No internet connection. Please check your network.';
    } else if (failure is CacheFailure) {
      return 'Failed to load cached data.';
    }
    return 'Unexpected error occurred.';
  }
}
