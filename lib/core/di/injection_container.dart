import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';

import '../network/network_client.dart';
import '../../features/pokemon/data/datasources/pokemon_local_datasource.dart';
import '../../features/pokemon/data/datasources/pokemon_remote_datasource.dart';
import '../../features/pokemon/data/repositories/pokemon_repository_impl.dart';
import '../../features/pokemon/domain/repositories/pokemon_repository.dart';
import '../../features/pokemon/domain/usecases/get_pokemon_detail.dart';
import '../../features/pokemon/domain/usecases/get_pokemon_list.dart';
import '../../features/pokemon/presentation/bloc/pokemon_detail/pokemon_detail_bloc.dart';
import '../../features/pokemon/presentation/bloc/pokemon_list/pokemon_list_bloc.dart';

/// Service Locator instance
/// Using GetIt for dependency injection throughout the app
final sl = GetIt.instance;

/// Initialize all dependencies
/// Call this in main() before runApp()
Future<void> init() async {
  //! Features - Pokemon
  // BLoC
  sl.registerFactory(() => PokemonListBloc(getPokemonList: sl()));

  sl.registerFactory(() => PokemonDetailBloc(getPokemonDetail: sl()));

  // Use Cases
  sl.registerLazySingleton(() => GetPokemonList(sl()));
  sl.registerLazySingleton(() => GetPokemonDetail(sl()));

  // Repository
  sl.registerLazySingleton<PokemonRepository>(
    () => PokemonRepositoryImpl(remoteDataSource: sl(), localDataSource: sl()),
  );

  // Data Sources
  sl.registerLazySingleton<PokemonRemoteDataSource>(
    () => PokemonRemoteDataSourceImpl(client: sl()),
  );

  sl.registerLazySingleton<PokemonLocalDataSource>(
    () => PokemonLocalDataSourceImpl(),
  );

  //! Core
  // Network client for HTTP requests
  sl.registerLazySingleton<NetworkClient>(
    () => DioNetworkClient(
      dio: sl(),
      baseUrl: 'https://pokeapi.co/api/v2',
      connectTimeout: 5000,
      receiveTimeout: 3000,
    ),
  );

  // Dio instance
  sl.registerLazySingleton(() => Dio());

  // Note: Hive is initialized in main.dart before calling init()
}
