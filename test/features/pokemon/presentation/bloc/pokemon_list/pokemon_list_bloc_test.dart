import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:dartz/dartz.dart';
import 'package:clean_pokidex/core/error/failures.dart';
import 'package:clean_pokidex/features/pokemon/domain/entities/pokemon_entity.dart';
import 'package:clean_pokidex/features/pokemon/domain/usecases/get_pokemon_list.dart';
import 'package:clean_pokidex/features/pokemon/presentation/bloc/pokemon_list/pokemon_list_bloc.dart';
import 'package:clean_pokidex/features/pokemon/presentation/bloc/pokemon_list/pokemon_list_event.dart';
import 'package:clean_pokidex/features/pokemon/presentation/bloc/pokemon_list/pokemon_list_state.dart';

class MockGetPokemonList extends Mock implements GetPokemonList {}

void main() {
  late PokemonListBloc bloc;
  late MockGetPokemonList mockGetPokemonList;

  const tPokemon1 = PokemonEntity(
    id: 1,
    name: 'bulbasaur',
    abilities: ['overgrow'],
    baseExperience: 64,
  );

  const tPokemon2 = PokemonEntity(
    id: 2,
    name: 'ivysaur',
    abilities: ['overgrow'],
    baseExperience: 142,
  );

  const tPokemonList = [tPokemon1, tPokemon2];

  setUpAll(() {
    registerFallbackValue(const PokemonListParams(limit: 20, offset: 0));
  });

  setUp(() {
    mockGetPokemonList = MockGetPokemonList();
    bloc = PokemonListBloc(getPokemonList: mockGetPokemonList);
  });

  tearDown(() {
    bloc.close();
  });

  test('initial state should be PokemonListInitial', () {
    // Assert
    expect(bloc.state, equals(PokemonListInitial()));
  });

  group('GetPokemonListEvent', () {
    blocTest<PokemonListBloc, PokemonListState>(
      'should emit [Loading, Loaded] when data is retrieved successfully',
      build: () {
        when(
          () => mockGetPokemonList(any()),
        ).thenAnswer((_) async => const Right(tPokemonList));
        return bloc;
      },
      act: (bloc) => bloc.add(const GetPokemonListEvent()),
      expect: () => [
        PokemonListLoading(),
        const PokemonListLoaded(
          pokemonList: tPokemonList,
          hasReachedMax: true, // 2 items < 20 limit
        ),
      ],
      verify: (_) {
        final captured = verify(
          () => mockGetPokemonList(captureAny()),
        ).captured;

        expect(captured.length, 1);
        final params = captured.first as PokemonListParams;
        expect(params.limit, 20);
        expect(params.offset, 0);
      },
    );

    blocTest<PokemonListBloc, PokemonListState>(
      'should emit [Loading, Loaded] with hasReachedMax=true when fewer items than limit',
      build: () {
        when(
          () => mockGetPokemonList(any()),
        ).thenAnswer((_) async => const Right(tPokemonList));
        return bloc;
      },
      act: (bloc) => bloc.add(const GetPokemonListEvent(limit: 10)),
      expect: () => [
        PokemonListLoading(),
        const PokemonListLoaded(
          pokemonList: tPokemonList,
          hasReachedMax: true, // 2 items < 10 limit
        ),
      ],
    );

    blocTest<PokemonListBloc, PokemonListState>(
      'should emit [Loading, Error] when getting data fails with ServerFailure',
      build: () {
        when(
          () => mockGetPokemonList(any()),
        ).thenAnswer((_) async => Left(ServerFailure()));
        return bloc;
      },
      act: (bloc) => bloc.add(const GetPokemonListEvent()),
      expect: () => [
        PokemonListLoading(),
        const PokemonListError('Server error occurred. Please try again.'),
      ],
    );

    blocTest<PokemonListBloc, PokemonListState>(
      'should emit [Loading, Error] when getting data fails with NetworkFailure',
      build: () {
        when(
          () => mockGetPokemonList(any()),
        ).thenAnswer((_) async => Left(NetworkFailure()));
        return bloc;
      },
      act: (bloc) => bloc.add(const GetPokemonListEvent()),
      expect: () => [
        PokemonListLoading(),
        const PokemonListError(
          'No internet connection. Please check your network.',
        ),
      ],
    );

    blocTest<PokemonListBloc, PokemonListState>(
      'should emit [Loading, Error] when getting data fails with CacheFailure',
      build: () {
        when(
          () => mockGetPokemonList(any()),
        ).thenAnswer((_) async => Left(CacheFailure()));
        return bloc;
      },
      act: (bloc) => bloc.add(const GetPokemonListEvent()),
      expect: () => [
        PokemonListLoading(),
        const PokemonListError('Failed to load cached data.'),
      ],
    );

    blocTest<PokemonListBloc, PokemonListState>(
      'should use custom limit and offset when provided',
      build: () {
        when(
          () => mockGetPokemonList(any()),
        ).thenAnswer((_) async => const Right(tPokemonList));
        return bloc;
      },
      act: (bloc) => bloc.add(const GetPokemonListEvent(limit: 10, offset: 5)),
      verify: (_) {
        final captured = verify(
          () => mockGetPokemonList(captureAny()),
        ).captured;

        expect(captured.length, 1);
        final params = captured.first as PokemonListParams;
        expect(params.limit, 10);
        expect(params.offset, 5);
      },
    );
  });

  group('LoadMorePokemonEvent', () {
    const tPokemon3 = PokemonEntity(
      id: 3,
      name: 'venusaur',
      abilities: ['overgrow'],
      baseExperience: 236,
    );

    const tPokemon4 = PokemonEntity(
      id: 4,
      name: 'charmander',
      abilities: ['blaze'],
      baseExperience: 62,
    );

    const tMorePokemonList = [tPokemon3, tPokemon4];

    blocTest<PokemonListBloc, PokemonListState>(
      'should emit [LoadingMore, Loaded] with combined list when loading more successfully',
      build: () {
        when(
          () => mockGetPokemonList(any()),
        ).thenAnswer((_) async => const Right(tMorePokemonList));
        return bloc;
      },
      seed: () => const PokemonListLoaded(
        pokemonList: tPokemonList,
        hasReachedMax: false, // Changed to false so LoadMore can work
      ),
      act: (bloc) => bloc.add(const LoadMorePokemonEvent()),
      expect: () => [
        const PokemonListLoadingMore(tPokemonList),
        const PokemonListLoaded(
          pokemonList: [...tPokemonList, ...tMorePokemonList],
          hasReachedMax: true, // 2 items < 20 limit
        ),
      ],
      verify: (_) {
        verify(() => mockGetPokemonList(any())).called(1);
      },
    );

    blocTest<PokemonListBloc, PokemonListState>(
      'should not emit anything when not in Loaded state',
      build: () => bloc,
      act: (bloc) => bloc.add(const LoadMorePokemonEvent()),
      expect: () => [],
      verify: (_) {
        verifyNever(() => mockGetPokemonList(any()));
      },
    );

    blocTest<PokemonListBloc, PokemonListState>(
      'should emit Error when loading more fails',
      build: () {
        when(
          () => mockGetPokemonList(any()),
        ).thenAnswer((_) async => Left(NetworkFailure()));
        return bloc;
      },
      seed: () => const PokemonListLoaded(
        pokemonList: tPokemonList,
        hasReachedMax: false,
      ),
      act: (bloc) => bloc.add(const LoadMorePokemonEvent()),
      expect: () => [
        const PokemonListLoadingMore(tPokemonList),
        const PokemonListError(
          'No internet connection. Please check your network.',
        ),
      ],
    );
  });

  group('RefreshPokemonListEvent', () {
    blocTest<PokemonListBloc, PokemonListState>(
      'should emit [Loading, Loaded] when refresh is successful',
      build: () {
        when(
          () => mockGetPokemonList(any()),
        ).thenAnswer((_) async => const Right(tPokemonList));
        return bloc;
      },
      seed: () => const PokemonListLoaded(pokemonList: [], hasReachedMax: true),
      act: (bloc) => bloc.add(const RefreshPokemonListEvent()),
      expect: () => [
        PokemonListLoading(),
        const PokemonListLoaded(
          pokemonList: tPokemonList,
          hasReachedMax: true, // 2 items < 20 limit
        ),
      ],
      verify: (_) {
        verify(
          () =>
              mockGetPokemonList(const PokemonListParams(limit: 20, offset: 0)),
        ).called(1);
      },
    );

    blocTest<PokemonListBloc, PokemonListState>(
      'should emit [Loading, Error] when refresh fails',
      build: () {
        when(
          () => mockGetPokemonList(any()),
        ).thenAnswer((_) async => Left(ServerFailure()));
        return bloc;
      },
      act: (bloc) => bloc.add(const RefreshPokemonListEvent()),
      expect: () => [
        PokemonListLoading(),
        const PokemonListError('Server error occurred. Please try again.'),
      ],
    );

    blocTest<PokemonListBloc, PokemonListState>(
      'should reset offset when refreshing',
      build: () {
        when(
          () => mockGetPokemonList(any()),
        ).thenAnswer((_) async => const Right(tPokemonList));
        return bloc;
      },
      seed: () => const PokemonListLoaded(
        pokemonList: tPokemonList,
        hasReachedMax: false,
      ),
      act: (bloc) => bloc.add(const RefreshPokemonListEvent()),
      verify: (_) {
        // Verify offset is reset to 0
        verify(
          () =>
              mockGetPokemonList(const PokemonListParams(limit: 20, offset: 0)),
        ).called(1);
      },
    );
  });
}
