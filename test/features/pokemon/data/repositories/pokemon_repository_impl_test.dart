import 'package:clean_pokidex/core/network/network_info.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:clean_pokidex/core/error/exceptions.dart';
import 'package:clean_pokidex/core/error/failures.dart';
import 'package:clean_pokidex/features/pokemon/data/datasources/pokemon_local_datasource.dart';
import 'package:clean_pokidex/features/pokemon/data/datasources/pokemon_remote_datasource.dart';
import 'package:clean_pokidex/features/pokemon/data/models/pokemon_model.dart';
import 'package:clean_pokidex/features/pokemon/data/repositories/pokemon_repository_impl.dart';

class MockRemoteDataSource extends Mock implements PokemonRemoteDataSource {}

class MockLocalDataSource extends Mock implements PokemonLocalDataSource {}

class MockNetworkInfo extends Mock implements NetworkInfo {}

void main() {
  late PokemonRepositoryImpl repository;
  late MockRemoteDataSource mockRemoteDataSource;
  late MockLocalDataSource mockLocalDataSource;
  late NetworkInfo mockNetworkInfo;

  setUpAll(() {
    registerFallbackValue(
      const PokemonModel(
        id: 0,
        name: 'fallback',
        abilities: [],
        baseExperience: 0,
      ),
    );
  });

  setUp(() {
    mockRemoteDataSource = MockRemoteDataSource();
    mockLocalDataSource = MockLocalDataSource();
    mockNetworkInfo = MockNetworkInfo();
    repository = PokemonRepositoryImpl(
      remoteDataSource: mockRemoteDataSource,
      localDataSource: mockLocalDataSource,
      networkInfo: mockNetworkInfo,
    );
  });

  const tPokemonModel = PokemonModel(
    id: 25,
    name: 'pikachu',
    abilities: ['static'],
    baseExperience: 112,
  );

  const tPokemonList = [tPokemonModel];

  group('getPokemonList', () {
    test(
      'should return remote data when call to remote is successful',
      () async {
        // Arrange
        when(
          () => mockRemoteDataSource.fetchPokemonList(20, 0),
        ).thenAnswer((_) async => tPokemonList);
        when(
          () => mockLocalDataSource.cachePokemonList(any()),
        ).thenAnswer((_) async => Future.value());

        // Act
        final result = await repository.getPokemonList(limit: 20, offset: 0);

        // Assert
        verify(() => mockRemoteDataSource.fetchPokemonList(20, 0));
        result.fold(
          (failure) => fail('Should return Right'),
          (pokemonList) => expect(pokemonList, equals(tPokemonList)),
        );
      },
    );

    test('should cache data when call to remote is successful', () async {
      // Arrange
      when(
        () => mockRemoteDataSource.fetchPokemonList(20, 0),
      ).thenAnswer((_) async => tPokemonList);
      when(
        () => mockLocalDataSource.cachePokemonList(any()),
      ).thenAnswer((_) async => Future.value());

      // Act
      await repository.getPokemonList(limit: 20, offset: 0);

      // Assert
      verify(() => mockRemoteDataSource.fetchPokemonList(20, 0));
      verify(() => mockLocalDataSource.cachePokemonList(tPokemonList));
    });

    test('should return cached data when remote call fails', () async {
      // Arrange
      when(
        () => mockRemoteDataSource.fetchPokemonList(20, 0),
      ).thenThrow(ServerException());
      when(
        () => mockLocalDataSource.getCachedPokemonList(),
      ).thenAnswer((_) async => tPokemonList);

      // Act
      final result = await repository.getPokemonList(limit: 20, offset: 0);

      // Assert
      verify(() => mockLocalDataSource.getCachedPokemonList());
      result.fold(
        (failure) => fail('Should return Right'),
        (pokemonList) => expect(pokemonList, equals(tPokemonList)),
      );
    });

    test(
      'should throw ServerException when both remote and cache fail',
      () async {
        // Arrange
        when(
          () => mockRemoteDataSource.fetchPokemonList(20, 0),
        ).thenThrow(ServerException());
        when(
          () => mockLocalDataSource.getCachedPokemonList(),
        ).thenThrow(CacheException());

        // Act
        final result = await repository.getPokemonList(limit: 20, offset: 0);

        // Assert
        result.fold(
          (failure) => expect(failure, isA<ServerFailure>()),
          (_) => fail('Should return Left'),
        );
      },
    );
  });

  group('getPokemonDetail', () {
    const tName = 'pikachu';

    test('should return remote data and cache it when successful', () async {
      // Arrange
      when(
        () => mockRemoteDataSource.fetchPokemonDetail(tName),
      ).thenAnswer((_) async => tPokemonModel);
      when(
        () => mockLocalDataSource.cachePokemonDetail(any()),
      ).thenAnswer((_) async => Future.value());

      // Act
      final result = await repository.getPokemonDetail(tName);

      // Assert
      verify(() => mockRemoteDataSource.fetchPokemonDetail(tName));
      verify(() => mockLocalDataSource.cachePokemonDetail(tPokemonModel));
      result.fold(
        (failure) => fail('Should return Right'),
        (pokemon) => expect(pokemon, equals(tPokemonModel)),
      );
    });

    test('should return cached data when remote call fails', () async {
      // Arrange
      when(
        () => mockRemoteDataSource.fetchPokemonDetail(tName),
      ).thenThrow(ServerException());
      when(
        () => mockLocalDataSource.getCachedPokemonDetail(tName),
      ).thenAnswer((_) async => tPokemonModel);

      // Act
      final result = await repository.getPokemonDetail(tName);

      // Assert
      verify(() => mockLocalDataSource.getCachedPokemonDetail(tName));
      result.fold(
        (failure) => fail('Should return Right'),
        (pokemon) => expect(pokemon, equals(tPokemonModel)),
      );
    });
  });
}
