import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:clean_pokidex/core/error/failures.dart';
import 'package:clean_pokidex/features/pokemon/domain/usecases/get_pokemon_detail.dart';
import 'pokemon_detail_event.dart';
import 'pokemon_detail_state.dart';

/// BLoC for managing Pokemon detail state
class PokemonDetailBloc extends Bloc<PokemonDetailEvent, PokemonDetailState> {
  final GetPokemonDetail getPokemonDetail;

  PokemonDetailBloc({required this.getPokemonDetail})
    : super(PokemonDetailInitial()) {
    on<GetPokemonDetailEvent>(_onGetPokemonDetail);
    on<RefreshPokemonDetailEvent>(_onRefreshPokemonDetail);
  }

  /// Handle getting Pokemon details
  Future<void> _onGetPokemonDetail(
    GetPokemonDetailEvent event,
    Emitter<PokemonDetailState> emit,
  ) async {
    emit(PokemonDetailLoading());

    final result = await getPokemonDetail(event.name);

    result.fold(
      (failure) => emit(PokemonDetailError(_mapFailureToMessage(failure))),
      (pokemon) => emit(PokemonDetailLoaded(pokemon)),
    );
  }

  Future<void> _onRefreshPokemonDetail(
    RefreshPokemonDetailEvent event,
    Emitter<PokemonDetailState> emit,
  ) async {
    emit(PokemonDetailLoading());

    final result = await getPokemonDetail(event.name, forceRefresh: true);

    result.fold(
      (failure) => emit(PokemonDetailError(_mapFailureToMessage(failure))),
      (pokemon) => emit(PokemonDetailLoaded(pokemon)),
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
