import 'package:clean_pokidex/core/constants.dart';
import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:hive/hive.dart';

import '../../features/pokemon/data/models/pokemon_model.dart';
import '../../features/pokemon/domain/usecases/add_favorite.dart';
import '../../features/pokemon/domain/usecases/get_favorites.dart';
import '../../features/pokemon/domain/usecases/is_favorite.dart';
import '../../features/pokemon/domain/usecases/remove_favorite.dart';
import '../../features/pokemon/presentation/bloc/favorites/favorites_bloc.dart';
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
  sl.registerFactory(
    () => FavoritesBloc(
      getFavorites: sl(),
      addFavorite: sl(),
      removeFavorite: sl(),
      isFavorite: sl(),
    ),
  );

  // Use Cases
  sl.registerLazySingleton(() => GetPokemonList(sl()));
  sl.registerLazySingleton(() => GetPokemonDetail(sl()));
  sl.registerLazySingleton(() => GetFavorites(sl()));
  sl.registerLazySingleton(() => AddFavorite(sl()));
  sl.registerLazySingleton(() => RemoveFavorite(sl()));
  sl.registerLazySingleton(() => IsFavorite(sl()));

  // Repository
  sl.registerLazySingleton<PokemonRepository>(
    () => PokemonRepositoryImpl(
      remoteDataSource: sl(),
      localDataSource: sl(),
      networkInfo: sl(),
    ),
  );

  // Data Sources
  final pokemonBox = Hive.box<PokemonModel>(AppConstants.pokemonCacheBox);
  final favoritesBox = Hive.box<int>(AppConstants.favoritesBox);
  final metadataBox = Hive.box<DateTime>(AppConstants.cacheMetadataBox);

  sl.registerLazySingleton<Box<PokemonModel>>(() => pokemonBox);
  sl.registerLazySingleton<Box<int>>(() => favoritesBox);
  sl.registerLazySingleton<Box<DateTime>>(() => metadataBox);

  sl.registerLazySingleton<PokemonRemoteDataSource>(
    () => PokemonRemoteDataSourceImpl(client: sl()),
  );

  sl.registerLazySingleton<PokemonLocalDataSource>(
    () => PokemonLocalDataSourceImpl(
      pokemonBox: pokemonBox,
      favoritesBox: favoritesBox,
      cacheMetadataBox: metadataBox,
    ),
  );

  //! Core
  // Network client for HTTP requests
  sl.registerLazySingleton<NetworkClient>(
    () => DioNetworkClient(
      dio: sl(),
      baseUrl: AppConstants.apiBaseUrl,
      connectTimeout: 5000,
      receiveTimeout: 3000,
    ),
  );

  // Dio instance
  sl.registerLazySingleton(() => Dio());
}
