import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:dartz/dartz.dart';
import 'package:clean_pokidex/core/error/failures.dart';
import 'package:clean_pokidex/features/pokemon/domain/entities/pokemon_entity.dart';
import 'package:clean_pokidex/features/pokemon/domain/usecases/get_pokemon_detail.dart';
import 'package:clean_pokidex/features/pokemon/presentation/bloc/pokemon_detail/pokemon_detail_bloc.dart';
import 'package:clean_pokidex/features/pokemon/presentation/bloc/pokemon_detail/pokemon_detail_event.dart';
import 'package:clean_pokidex/features/pokemon/presentation/bloc/pokemon_detail/pokemon_detail_state.dart';

class MockGetPokemonDetail extends Mock implements GetPokemonDetail {}

void main() {
  late PokemonDetailBloc bloc;
  late MockGetPokemonDetail mockGetPokemonDetail;

  const tPokemonName = 'pikachu';
  const tPokemon = PokemonEntity(
    id: 25,
    name: 'pikachu',
    abilities: ['static', 'lightning-rod'],
    baseExperience: 112,
  );

  setUp(() {
    mockGetPokemonDetail = MockGetPokemonDetail();
    bloc = PokemonDetailBloc(getPokemonDetail: mockGetPokemonDetail);
  });

  tearDown(() {
    bloc.close();
  });

  test('initial state should be PokemonDetailInitial', () {
    // Assert
    expect(bloc.state, equals(PokemonDetailInitial()));
  });

  group('GetPokemonDetailEvent', () {
    blocTest<PokemonDetailBloc, PokemonDetailState>(
      'should emit [Loading, Loaded] when data is retrieved successfully',
      build: () {
        when(
          () => mockGetPokemonDetail(any()),
        ).thenAnswer((_) async => const Right(tPokemon));
        return bloc;
      },
      act: (bloc) => bloc.add(const GetPokemonDetailEvent(tPokemonName)),
      expect: () => [
        PokemonDetailLoading(),
        const PokemonDetailLoaded(tPokemon),
      ],
      verify: (_) {
        verify(() => mockGetPokemonDetail(tPokemonName)).called(1);
      },
    );

    blocTest<PokemonDetailBloc, PokemonDetailState>(
      'should emit [Loading, Error] when getting data fails with ServerFailure',
      build: () {
        when(
          () => mockGetPokemonDetail(any()),
        ).thenAnswer((_) async => Left(ServerFailure()));
        return bloc;
      },
      act: (bloc) => bloc.add(const GetPokemonDetailEvent(tPokemonName)),
      expect: () => [
        PokemonDetailLoading(),
        const PokemonDetailError('Server error occurred. Please try again.'),
      ],
    );

    blocTest<PokemonDetailBloc, PokemonDetailState>(
      'should emit [Loading, Error] when getting data fails with NetworkFailure',
      build: () {
        when(
          () => mockGetPokemonDetail(any()),
        ).thenAnswer((_) async => Left(NetworkFailure()));
        return bloc;
      },
      act: (bloc) => bloc.add(const GetPokemonDetailEvent(tPokemonName)),
      expect: () => [
        PokemonDetailLoading(),
        const PokemonDetailError(
          'No internet connection. Please check your network.',
        ),
      ],
    );

    blocTest<PokemonDetailBloc, PokemonDetailState>(
      'should emit [Loading, Error] when getting data fails with CacheFailure',
      build: () {
        when(
          () => mockGetPokemonDetail(any()),
        ).thenAnswer((_) async => Left(CacheFailure()));
        return bloc;
      },
      act: (bloc) => bloc.add(const GetPokemonDetailEvent(tPokemonName)),
      expect: () => [
        PokemonDetailLoading(),
        const PokemonDetailError('Failed to load cached data.'),
      ],
    );

    blocTest<PokemonDetailBloc, PokemonDetailState>(
      'should handle different Pokemon names correctly',
      build: () {
        const bulbasaur = PokemonEntity(
          id: 1,
          name: 'bulbasaur',
          abilities: ['overgrow'],
          baseExperience: 64,
        );
        when(
          () => mockGetPokemonDetail(any()),
        ).thenAnswer((_) async => const Right(bulbasaur));
        return bloc;
      },
      act: (bloc) => bloc.add(const GetPokemonDetailEvent('bulbasaur')),
      expect: () => [
        PokemonDetailLoading(),
        const PokemonDetailLoaded(
          PokemonEntity(
            id: 1,
            name: 'bulbasaur',
            abilities: ['overgrow'],
            baseExperience: 64,
          ),
        ),
      ],
      verify: (_) {
        verify(() => mockGetPokemonDetail('bulbasaur')).called(1);
      },
    );
  });
}
