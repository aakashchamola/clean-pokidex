# Clean Pokédex - Complete Code Documentation

## 📚 Table of Contents
- [Project Overview](#project-overview)
- [Architecture](#architecture)
- [Project Structure](#project-structure)
- [Core Layer](#core-layer)
- [Features Layer](#features-layer)
- [Data Flow](#data-flow)
- [File-by-File Reference](#file-by-file-reference)

---

## 🎯 Project Overview

**Clean Pokédex** is a Flutter application built following **Clean Architecture** principles, featuring:
- Browse Pokémon from PokéAPI
- View detailed Pokémon information
- Add/remove favorites
- Offline-first architecture with Hive caching
- BLoC state management
- Dependency injection with get_it

### Tech Stack
- **Framework**: Flutter 3.24.5
- **State Management**: flutter_bloc 8.1.6
- **Networking**: http 1.2.2
- **Local Storage**: hive 2.2.3, hive_flutter 1.1.0
- **DI**: get_it 8.0.2
- **Testing**: mockito, bloc_test

---

## 🏗️ Architecture

This project follows **Clean Architecture** with three distinct layers:

```
┌─────────────────────────────────────────────────────────────┐
│                     PRESENTATION LAYER                       │
│  ┌──────────┐  ┌──────────┐  ┌──────────┐  ┌──────────┐   │
│  │  Pages   │  │  Widgets │  │   BLoC   │  │  Events  │   │
│  │          │  │          │  │          │  │  States  │   │
│  └──────────┘  └──────────┘  └──────────┘  └──────────┘   │
└────────────────────────┬────────────────────────────────────┘
                         │ Uses
┌────────────────────────▼────────────────────────────────────┐
│                      DOMAIN LAYER                            │
│  ┌──────────┐  ┌──────────┐  ┌──────────┐                  │
│  │ Entities │  │Use Cases │  │Repository│                  │
│  │          │  │          │  │Interface │                  │
│  └──────────┘  └──────────┘  └──────────┘                  │
└────────────────────────┬────────────────────────────────────┘
                         │ Implements
┌────────────────────────▼────────────────────────────────────┐
│                       DATA LAYER                             │
│  ┌──────────┐  ┌──────────┐  ┌──────────┐  ┌──────────┐   │
│  │  Models  │  │Repository│  │  Remote  │  │  Local   │   │
│  │          │  │   Impl   │  │DataSource│  │DataSource│   │
│  └──────────┘  └──────────┘  └──────────┘  └──────────┘   │
└─────────────────────────────────────────────────────────────┘
```

### Layer Responsibilities

#### 📱 Presentation Layer
- **Pages**: UI screens
- **Widgets**: Reusable UI components
- **BLoC**: Business Logic Components for state management
- **Events**: User actions
- **States**: UI states

#### 🎯 Domain Layer (Business Logic)
- **Entities**: Core business objects
- **Use Cases**: Application-specific business rules
- **Repository Interfaces**: Contracts for data access

#### 💾 Data Layer
- **Models**: Data transfer objects with JSON/Hive serialization
- **Repository Implementations**: Concrete data access logic
- **Data Sources**: Remote (API) and Local (Hive) data sources

---

## 📁 Project Structure

```
lib/
├── main.dart                          # App entry point
├── core/                              # Core utilities & infrastructure
│   ├── di/
│   │   └── injection_container.dart   # Dependency injection setup
│   ├── error/
│   │   ├── exceptions.dart            # Custom exceptions
│   │   └── failures.dart              # Error handling with Either
│   ├── network/
│   │   └── network_info.dart          # Network connectivity check
│   └── usecases/
│       └── usecase.dart               # Base use case interface
│
└── features/                          # Feature modules
    └── pokemon/
        ├── data/                      # Data layer
        │   ├── datasources/
        │   │   ├── pokemon_local_datasource.dart
        │   │   └── pokemon_remote_datasource.dart
        │   ├── models/
        │   │   ├── pokemon_model.dart
        │   │   └── pokemon_model.g.dart
        │   └── repositories/
        │       └── pokemon_repository_impl.dart
        │
        ├── domain/                    # Business logic layer
        │   ├── entities/
        │   │   └── pokemon.dart
        │   ├── repositories/
        │   │   └── pokemon_repository.dart
        │   └── usecases/
        │       ├── get_pokemon_list.dart
        │       ├── get_pokemon_detail.dart
        │       ├── get_favorites.dart
        │       ├── add_favorite.dart
        │       ├── remove_favorite.dart
        │       └── is_favorite.dart
        │
        └── presentation/              # UI layer
            ├── bloc/
            │   ├── pokemon_list/
            │   │   ├── pokemon_list_bloc.dart
            │   │   ├── pokemon_list_event.dart
            │   │   └── pokemon_list_state.dart
            │   ├── pokemon_detail/
            │   │   ├── pokemon_detail_bloc.dart
            │   │   ├── pokemon_detail_event.dart
            │   │   └── pokemon_detail_state.dart
            │   └── favorites/
            │       ├── favorites_bloc.dart
            │       ├── favorites_event.dart
            │       └── favorites_state.dart
            ├── pages/
            │   ├── pokemon_list_page.dart
            │   ├── pokemon_detail_page.dart
            │   └── favorites_page.dart
            └── widgets/
                ├── pokemon_card.dart
                ├── loading_widget.dart
                ├── error_widget.dart
                └── empty_state_widget.dart
```

---

## 🔧 Core Layer

### `main.dart`
**Purpose**: Application entry point and initialization

**Responsibilities**:
- Initialize Hive database
- Register Hive type adapters
- Open Hive boxes (pokemon_cache, favorites)
- Setup dependency injection
- Launch MaterialApp with theme configuration

**Key Code**:
```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Hive
  await Hive.initFlutter();
  Hive.registerAdapter(PokemonModelAdapter());
  await Hive.openBox<PokemonModel>('pokemon_cache');
  await Hive.openBox<int>('favorites');
  
  // Setup DI
  await init();
  
  runApp(const MyApp());
}
```

---

### Core: Dependency Injection

#### `core/di/injection_container.dart`
**Purpose**: Centralized dependency injection configuration using get_it

**Services Registered**:

**BLoCs** (Factory - new instance each time):
- `PokemonListBloc`
- `PokemonDetailBloc`
- `FavoritesBloc`

**Use Cases** (Lazy Singleton):
- `GetPokemonList`
- `GetPokemonDetail`
- `GetFavorites`
- `AddFavorite`
- `RemoveFavorite`
- `IsFavorite`

**Repositories** (Lazy Singleton):
- `PokemonRepository` → `PokemonRepositoryImpl`

**Data Sources** (Lazy Singleton):
- `PokemonRemoteDataSource` → `PokemonRemoteDataSourceImpl`
- `PokemonLocalDataSource` → `PokemonLocalDataSourceImpl`

**External Dependencies** (Lazy Singleton):
- `http.Client()`
- `NetworkInfo` → `NetworkInfoImpl`
- Hive boxes

**Pattern Used**:
```dart
final sl = GetIt.instance;

Future<void> init() async {
  // Features - BLoC
  sl.registerFactory(() => PokemonListBloc(getPokemonList: sl()));
  
  // Features - Use Cases
  sl.registerLazySingleton(() => GetPokemonList(sl()));
  
  // Features - Repository
  sl.registerLazySingleton<PokemonRepository>(
    () => PokemonRepositoryImpl(
      remoteDataSource: sl(),
      localDataSource: sl(),
      networkInfo: sl(),
    ),
  );
}
```

---

### Core: Error Handling

#### `core/error/exceptions.dart`
**Purpose**: Define custom exceptions for different error scenarios

**Exceptions**:
```dart
// API/Network errors
class ServerException implements Exception {}

// Cache/Local storage errors
class CacheException implements Exception {}
```

**Usage**: Thrown in data sources, caught in repositories

---

#### `core/error/failures.dart`
**Purpose**: Type-safe error handling with Either<Failure, Success>

**Failures**:
```dart
// Base class
abstract class Failure extends Equatable {
  final String message;
}

// API failures
class ServerFailure extends Failure {
  ServerFailure(String message) : super(message);
}

// Cache failures
class CacheFailure extends Failure {
  CacheFailure(String message) : super(message);
}

// Network failures
class NetworkFailure extends Failure {
  NetworkFailure(String message) : super(message);
}
```

**Pattern**:
- Data layer throws Exceptions
- Repository catches Exceptions → returns `Left(Failure)`
- Success returns `Right(Data)`
- Use cases propagate `Either<Failure, T>`

---

### Core: Network

#### `core/network/network_info.dart`
**Purpose**: Abstract network connectivity checking

```dart
abstract class NetworkInfo {
  Future<bool> get isConnected;
}

class NetworkInfoImpl implements NetworkInfo {
  final InternetConnectionChecker connectionChecker;
  
  @override
  Future<bool> get isConnected => connectionChecker.hasConnection;
}
```

**Usage**: Repository checks connectivity before remote calls

---

### Core: Use Cases

#### `core/usecases/usecase.dart`
**Purpose**: Base class for all use cases ensuring consistent interface

```dart
abstract class UseCase<Type, Params> {
  Future<Type> call(Params params);
}

class NoParams extends Equatable {
  @override
  List<Object?> get props => [];
}
```

**Benefits**:
- Consistent use case interface
- Type-safe parameters
- Easy testing
- Single Responsibility Principle

---

## 🎮 Features Layer

### Pokemon Feature - Domain Layer

#### `domain/entities/pokemon.dart`
**Purpose**: Core business object representing a Pokémon

**Entity Fields**:
```dart
class Pokemon extends Equatable {
  final int id;
  final String name;
  final String? frontDefaultSprite;
  final List<String> abilities;
  final int baseExperience;
  final int height;
  final int weight;
}
```

**Characteristics**:
- Pure Dart class (no dependencies)
- Immutable
- Uses Equatable for value comparison
- Domain-centric, not data-centric

---

#### `domain/repositories/pokemon_repository.dart`
**Purpose**: Repository contract defining data access methods

**Methods**:
```dart
abstract class PokemonRepository {
  // Pokemon browsing
  Future<Either<Failure, List<Pokemon>>> getPokemonList(int offset, int limit);
  Future<Either<Failure, Pokemon>> getPokemonDetail(String name);
  
  // Favorites management
  Future<Either<Failure, List<Pokemon>>> getFavorites();
  Future<Either<Failure, void>> addFavorite(int pokemonId);
  Future<Either<Failure, void>> removeFavorite(int pokemonId);
  Future<Either<Failure, bool>> isFavorite(int pokemonId);
}
```

**Pattern**: Interface Segregation + Dependency Inversion

---

### Pokemon Feature - Use Cases

#### `domain/usecases/get_pokemon_list.dart`
**Purpose**: Fetch paginated list of Pokémon

```dart
class GetPokemonList extends UseCase<Either<Failure, List<Pokemon>>, PokemonListParams> {
  final PokemonRepository repository;
  
  @override
  Future<Either<Failure, List<Pokemon>>> call(PokemonListParams params) async {
    return await repository.getPokemonList(params.offset, params.limit);
  }
}

class PokemonListParams extends Equatable {
  final int offset;
  final int limit;
}
```

**Usage**: PokemonListBloc calls this for infinite scroll

---

#### `domain/usecases/get_pokemon_detail.dart`
**Purpose**: Fetch detailed information for a specific Pokémon

```dart
class GetPokemonDetail extends UseCase<Either<Failure, Pokemon>, PokemonDetailParams> {
  final PokemonRepository repository;
  
  @override
  Future<Either<Failure, Pokemon>> call(PokemonDetailParams params) async {
    return await repository.getPokemonDetail(params.name);
  }
}

class PokemonDetailParams extends Equatable {
  final String name;
}
```

---

#### `domain/usecases/get_favorites.dart`
**Purpose**: Retrieve all favorited Pokémon

```dart
class GetFavorites extends UseCase<Either<Failure, List<Pokemon>>, NoParams> {
  final PokemonRepository repository;
  
  @override
  Future<Either<Failure, List<Pokemon>>> call(NoParams params) async {
    return await repository.getFavorites();
  }
}
```

**Usage**: FavoritesBloc calls on LoadFavoritesEvent

---

#### `domain/usecases/add_favorite.dart`
**Purpose**: Add a Pokémon to favorites

```dart
class AddFavorite extends UseCase<Either<Failure, void>, AddFavoriteParams> {
  final PokemonRepository repository;
  
  @override
  Future<Either<Failure, void>> call(AddFavoriteParams params) async {
    return await repository.addFavorite(params.pokemonId);
  }
}

class AddFavoriteParams extends Equatable {
  final int pokemonId;
}
```

---

#### `domain/usecases/remove_favorite.dart`
**Purpose**: Remove a Pokémon from favorites

```dart
class RemoveFavorite extends UseCase<Either<Failure, void>, RemoveFavoriteParams> {
  final PokemonRepository repository;
  
  @override
  Future<Either<Failure, void>> call(RemoveFavoriteParams params) async {
    return await repository.removeFavorite(params.pokemonId);
  }
}
```

---

#### `domain/usecases/is_favorite.dart`
**Purpose**: Check if a Pokémon is favorited

```dart
class IsFavorite extends UseCase<Either<Failure, bool>, IsFavoriteParams> {
  final PokemonRepository repository;
  
  @override
  Future<Either<Failure, bool>> call(IsFavoriteParams params) async {
    return await repository.isFavorite(params.pokemonId);
  }
}
```

**Usage**: Can be used for real-time favorite status checks

---

### Pokemon Feature - Data Layer

#### `data/models/pokemon_model.dart`
**Purpose**: Data transfer object with JSON and Hive serialization

**Annotations**:
```dart
@HiveType(typeId: 0)
class PokemonModel extends Pokemon {
  @HiveField(0)
  final int id;
  
  @HiveField(1)
  final String name;
  
  @HiveField(2)
  final String? frontDefaultSprite;
  
  @HiveField(3)
  final List<String> abilities;
  
  @HiveField(4)
  final int baseExperience;
  
  @HiveField(5)
  final int height;
  
  @HiveField(6)
  final int weight;
}
```

**Methods**:
- `fromJson(Map<String, dynamic> json)`: Parse API response
- `toJson()`: Convert to JSON for API requests
- Inherits from `Pokemon` entity

**Code Generation**: `pokemon_model.g.dart` generated by `build_runner`

---

#### `data/models/pokemon_model.g.dart`
**Purpose**: Auto-generated Hive type adapter

**Generated by**: `flutter pub run build_runner build`

**Contains**:
```dart
class PokemonModelAdapter extends TypeAdapter<PokemonModel> {
  @override
  final int typeId = 0;
  
  @override
  PokemonModel read(BinaryReader reader) { /* ... */ }
  
  @override
  void write(BinaryWriter writer, PokemonModel obj) { /* ... */ }
}
```

**Note**: Don't edit manually, regenerate with build_runner

---

#### `data/datasources/pokemon_remote_datasource.dart`
**Purpose**: Fetch data from PokéAPI

**Interface**:
```dart
abstract class PokemonRemoteDataSource {
  Future<List<PokemonModel>> getPokemonList(int offset, int limit);
  Future<PokemonModel> getPokemonDetail(String name);
}
```

**Implementation**:
```dart
class PokemonRemoteDataSourceImpl implements PokemonRemoteDataSource {
  final http.Client client;
  static const baseUrl = 'https://pokeapi.co/api/v2';
  
  @override
  Future<List<PokemonModel>> getPokemonList(int offset, int limit) async {
    final response = await client.get(
      Uri.parse('$baseUrl/pokemon?offset=$offset&limit=$limit'),
    );
    
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final List results = data['results'];
      
      // Fetch details for each Pokemon
      return Future.wait(
        results.map((r) => getPokemonDetail(r['name'])),
      );
    } else {
      throw ServerException();
    }
  }
  
  @override
  Future<PokemonModel> getPokemonDetail(String name) async {
    final response = await client.get(
      Uri.parse('$baseUrl/pokemon/$name'),
    );
    
    if (response.statusCode == 200) {
      return PokemonModel.fromJson(json.decode(response.body));
    } else {
      throw ServerException();
    }
  }
}
```

**Error Handling**: Throws `ServerException` on failures

---

#### `data/datasources/pokemon_local_datasource.dart`
**Purpose**: Cache Pokémon data and manage favorites using Hive

**Interface**:
```dart
abstract class PokemonLocalDataSource {
  // Caching
  Future<void> cachePokemonList(List<PokemonModel> pokemonList);
  Future<List<PokemonModel>> getCachedPokemonList();
  Future<void> cachePokemonDetail(PokemonModel pokemon);
  Future<PokemonModel> getCachedPokemonDetail(String name);
  
  // Favorites
  Future<void> addFavorite(int pokemonId);
  Future<void> removeFavorite(int pokemonId);
  Future<bool> isFavorite(int pokemonId);
  Future<Set<int>> getFavoriteIds();
  Future<List<PokemonModel>> getFavorites();
}
```

**Implementation**:
```dart
class PokemonLocalDataSourceImpl implements PokemonLocalDataSource {
  final Box<PokemonModel> pokemonBox;
  final Box<int> favoritesBox;
  
  @override
  Future<void> cachePokemonList(List<PokemonModel> pokemonList) async {
    try {
      for (final pokemon in pokemonList) {
        await pokemonBox.put(pokemon.name, pokemon);
      }
    } catch (e) {
      throw CacheException();
    }
  }
  
  @override
  Future<List<PokemonModel>> getCachedPokemonList() async {
    try {
      return pokemonBox.values.toList();
    } catch (e) {
      throw CacheException();
    }
  }
  
  @override
  Future<void> addFavorite(int pokemonId) async {
    try {
      await favoritesBox.put(pokemonId, pokemonId);
    } catch (e) {
      throw CacheException();
    }
  }
  
  @override
  Future<bool> isFavorite(int pokemonId) async {
    try {
      return favoritesBox.containsKey(pokemonId);
    } catch (e) {
      throw CacheException();
    }
  }
  
  @override
  Future<List<PokemonModel>> getFavorites() async {
    try {
      final favoriteIds = favoritesBox.keys.toSet();
      return pokemonBox.values
          .where((pokemon) => favoriteIds.contains(pokemon.id))
          .toList();
    } catch (e) {
      throw CacheException();
    }
  }
}
```

**Hive Boxes**:
- `pokemon_cache`: `Box<PokemonModel>` - stores Pokemon data
- `favorites`: `Box<int>` - stores favorite Pokemon IDs

---

#### `data/repositories/pokemon_repository_impl.dart`
**Purpose**: Implement repository contract with offline-first strategy

**Dependencies**:
```dart
class PokemonRepositoryImpl implements PokemonRepository {
  final PokemonRemoteDataSource remoteDataSource;
  final PokemonLocalDataSource localDataSource;
  final NetworkInfo networkInfo;
}
```

**Offline-First Pattern** (getPokemonList):
```dart
@override
Future<Either<Failure, List<Pokemon>>> getPokemonList(int offset, int limit) async {
  if (await networkInfo.isConnected) {
    try {
      // Try remote
      final remotePokemon = await remoteDataSource.getPokemonList(offset, limit);
      
      // Cache on success
      await localDataSource.cachePokemonList(remotePokemon);
      
      return Right(remotePokemon);
    } on ServerException {
      return Left(ServerFailure('Failed to fetch from server'));
    }
  } else {
    try {
      // Fallback to cache when offline
      final localPokemon = await localDataSource.getCachedPokemonList();
      return Right(localPokemon);
    } on CacheException {
      return Left(CacheFailure('No cached data available'));
    }
  }
}
```

**Favorites Methods** (Local-only):
```dart
@override
Future<Either<Failure, void>> addFavorite(int pokemonId) async {
  try {
    await localDataSource.addFavorite(pokemonId);
    return const Right(null);
  } on CacheException {
    return Left(CacheFailure('Failed to add favorite'));
  }
}

@override
Future<Either<Failure, List<Pokemon>>> getFavorites() async {
  try {
    final favorites = await localDataSource.getFavorites();
    return Right(favorites);
  } on CacheException {
    return Left(CacheFailure('Failed to load favorites'));
  }
}
```

---

### Pokemon Feature - Presentation Layer

#### Presentation: BLoC Pattern

All BLoCs follow the same pattern:
1. **Events**: User actions
2. **States**: UI states
3. **BLoC**: Event → Business Logic → State

---

#### `presentation/bloc/pokemon_list/`

**pokemon_list_event.dart**:
```dart
abstract class PokemonListEvent extends Equatable {}

class GetPokemonListEvent extends PokemonListEvent {
  final int offset;
  final int limit;
}
```

**pokemon_list_state.dart**:
```dart
abstract class PokemonListState extends Equatable {}

class PokemonListInitial extends PokemonListState {}

class PokemonListLoading extends PokemonListState {}

class PokemonListLoaded extends PokemonListState {
  final List<Pokemon> pokemonList;
  final bool hasReachedMax;
}

class PokemonListError extends PokemonListState {
  final String message;
}
```

**pokemon_list_bloc.dart**:
```dart
class PokemonListBloc extends Bloc<PokemonListEvent, PokemonListState> {
  final GetPokemonList getPokemonList;
  
  PokemonListBloc({required this.getPokemonList}) 
      : super(PokemonListInitial()) {
    on<GetPokemonListEvent>(_onGetPokemonList);
  }
  
  Future<void> _onGetPokemonList(
    GetPokemonListEvent event,
    Emitter<PokemonListState> emit,
  ) async {
    if (state is PokemonListInitial) {
      emit(PokemonListLoading());
    }
    
    final result = await getPokemonList(
      PokemonListParams(offset: event.offset, limit: event.limit),
    );
    
    result.fold(
      (failure) => emit(PokemonListError(failure.message)),
      (pokemonList) {
        final currentState = state;
        final allPokemon = currentState is PokemonListLoaded
            ? [...currentState.pokemonList, ...pokemonList]
            : pokemonList;
            
        emit(PokemonListLoaded(
          pokemonList: allPokemon,
          hasReachedMax: pokemonList.isEmpty,
        ));
      },
    );
  }
}
```

**Features**:
- Infinite scroll support
- Accumulates Pokemon across pages
- hasReachedMax flag for pagination end

---

#### `presentation/bloc/pokemon_detail/`

**pokemon_detail_event.dart**:
```dart
abstract class PokemonDetailEvent extends Equatable {}

class GetPokemonDetailEvent extends PokemonDetailEvent {
  final String name;
}
```

**pokemon_detail_state.dart**:
```dart
abstract class PokemonDetailState extends Equatable {}

class PokemonDetailInitial extends PokemonDetailState {}

class PokemonDetailLoading extends PokemonDetailState {}

class PokemonDetailLoaded extends PokemonDetailState {
  final Pokemon pokemon;
}

class PokemonDetailError extends PokemonDetailState {
  final String message;
}
```

**pokemon_detail_bloc.dart**:
```dart
class PokemonDetailBloc extends Bloc<PokemonDetailEvent, PokemonDetailState> {
  final GetPokemonDetail getPokemonDetail;
  
  PokemonDetailBloc({required this.getPokemonDetail}) 
      : super(PokemonDetailInitial()) {
    on<GetPokemonDetailEvent>(_onGetPokemonDetail);
  }
  
  Future<void> _onGetPokemonDetail(
    GetPokemonDetailEvent event,
    Emitter<PokemonDetailState> emit,
  ) async {
    emit(PokemonDetailLoading());
    
    final result = await getPokemonDetail(
      PokemonDetailParams(name: event.name),
    );
    
    result.fold(
      (failure) => emit(PokemonDetailError(failure.message)),
      (pokemon) => emit(PokemonDetailLoaded(pokemon)),
    );
  }
}
```

---

#### `presentation/bloc/favorites/`

**favorites_event.dart**:
```dart
abstract class FavoritesEvent extends Equatable {}

class LoadFavoritesEvent extends FavoritesEvent {}

class ToggleFavoriteEvent extends FavoritesEvent {
  final int pokemonId;
}

class CheckFavoriteEvent extends FavoritesEvent {
  final int pokemonId;
}
```

**favorites_state.dart**:
```dart
abstract class FavoritesState extends Equatable {}

class FavoritesInitial extends FavoritesState {}

class FavoritesLoading extends FavoritesState {}

class FavoritesLoaded extends FavoritesState {
  final List<Pokemon> favorites;
  final Set<int> favoriteIds;
  
  bool isFavorite(int id) => favoriteIds.contains(id);
  
  FavoritesLoaded copyWith({
    List<Pokemon>? favorites,
    Set<int>? favoriteIds,
  }) { /* ... */ }
}

class FavoritesError extends FavoritesState {
  final String message;
}
```

**favorites_bloc.dart**:
```dart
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
  }) : super(FavoritesInitial()) {
    on<LoadFavoritesEvent>(_onLoadFavorites);
    on<ToggleFavoriteEvent>(_onToggleFavorite);
    on<CheckFavoriteEvent>(_onCheckFavorite);
  }
  
  Future<void> _onToggleFavorite(
    ToggleFavoriteEvent event,
    Emitter<FavoritesState> emit,
  ) async {
    if (state is FavoritesLoaded) {
      final currentState = state as FavoritesLoaded;
      final isFav = currentState.isFavorite(event.pokemonId);
      
      final result = isFav
          ? await removeFavorite(RemoveFavoriteParams(pokemonId: event.pokemonId))
          : await addFavorite(AddFavoriteParams(pokemonId: event.pokemonId));
      
      result.fold(
        (failure) => emit(FavoritesError(failure.message)),
        (_) => add(LoadFavoritesEvent()), // Reload favorites
      );
    }
  }
}
```

**Features**:
- Toggle favorite on/off
- Check favorite status
- Maintains favorite IDs set for O(1) lookup

---

#### Presentation: Pages

#### `presentation/pages/pokemon_list_page.dart`
**Purpose**: Main screen showing grid of Pokémon with infinite scroll

**Features**:
- GridView with 2 columns
- Infinite scroll with ScrollController
- Pull-to-refresh
- Navigation to detail page
- Navigation to favorites page (AppBar icon)
- Loading, error, and empty states

**Key Components**:
```dart
class PokemonListPage extends StatefulWidget {
  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<PokemonListBloc>()
        ..add(GetPokemonListEvent(offset: 0, limit: 20)),
      child: PokemonListView(),
    );
  }
}

class PokemonListView extends StatefulWidget {
  final ScrollController _scrollController = ScrollController();
  
  @override
  void initState() {
    _scrollController.addListener(_onScroll);
  }
  
  void _onScroll() {
    if (_isBottom) {
      context.read<PokemonListBloc>().add(
        GetPokemonListEvent(offset: currentLength, limit: 20),
      );
    }
  }
  
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Pokédex'),
        actions: [
          IconButton(
            icon: Icon(Icons.favorite),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => FavoritesPage()),
            ),
          ),
        ],
      ),
      body: BlocBuilder<PokemonListBloc, PokemonListState>(
        builder: (context, state) {
          if (state is PokemonListLoaded) {
            return GridView.builder(
              controller: _scrollController,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 0.85,
              ),
              itemBuilder: (context, index) {
                return PokemonCard(
                  pokemon: state.pokemonList[index],
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PokemonDetailPage(
                        pokemonName: state.pokemonList[index].name,
                      ),
                    ),
                  ),
                );
              },
            );
          }
          // Handle loading, error states...
        },
      ),
    );
  }
}
```

---

#### `presentation/pages/pokemon_detail_page.dart`
**Purpose**: Detailed view of a single Pokémon

**Features**:
- Large Pokemon sprite (280x280)
- Gradient header background
- Pokemon ID display
- Abilities as chips
- Base experience with progress bar
- Favorite button (FloatingActionButton)
- MultiBlocProvider for detail + favorites

**Key Components**:
```dart
class PokemonDetailPage extends StatelessWidget {
  final String pokemonName;
  
  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => sl<PokemonDetailBloc>()
            ..add(GetPokemonDetailEvent(pokemonName)),
        ),
        BlocProvider(
          create: (_) => sl<FavoritesBloc>()
            ..add(LoadFavoritesEvent()),
        ),
      ],
      child: PokemonDetailView(pokemonName: pokemonName),
    );
  }
}

class PokemonDetailView extends StatelessWidget {
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(pokemonName.toUpperCase())),
      floatingActionButton: BlocBuilder<FavoritesBloc, FavoritesState>(
        builder: (context, favState) {
          final isFavorite = favState is FavoritesLoaded &&
              favState.isFavorite(pokemon.id);
              
          return FloatingActionButton(
            onPressed: () {
              context.read<FavoritesBloc>().add(
                ToggleFavoriteEvent(pokemon.id),
              );
            },
            child: Icon(
              isFavorite ? Icons.favorite : Icons.favorite_border,
              color: isFavorite ? Colors.red : null,
            ),
          );
        },
      ),
      body: BlocBuilder<PokemonDetailBloc, PokemonDetailState>(
        builder: (context, state) {
          if (state is PokemonDetailLoaded) {
            return SingleChildScrollView(
              child: Column(
                children: [
                  // Gradient header with sprite
                  Container(
                    height: 400,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Theme.of(context).colorScheme.primaryContainer,
                          Theme.of(context).colorScheme.surface,
                        ],
                      ),
                    ),
                    child: Column(
                      children: [
                        Image.network(
                          pokemon.frontDefaultSprite!,
                          height: 280,
                          width: 280,
                          fit: BoxFit.contain,
                        ),
                        Text('#${pokemon.id.toString().padLeft(3, '0')}'),
                      ],
                    ),
                  ),
                  
                  // Abilities, stats, etc.
                ],
              ),
            );
          }
          // Handle loading, error states...
        },
      ),
    );
  }
}
```

---

#### `presentation/pages/favorites_page.dart`
**Purpose**: Display all favorited Pokémon

**Features**:
- GridView layout (2 columns)
- Pull-to-refresh
- Empty state with guidance
- Navigation to detail page on card tap
- BlocProvider for FavoritesBloc

**Key Components**:
```dart
class FavoritesPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<FavoritesBloc>()..add(LoadFavoritesEvent()),
      child: FavoritesView(),
    );
  }
}

class FavoritesView extends StatelessWidget {
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Favorites'),
        centerTitle: true,
      ),
      body: BlocBuilder<FavoritesBloc, FavoritesState>(
        builder: (context, state) {
          if (state is FavoritesLoaded) {
            if (state.favorites.isEmpty) {
              return EmptyStateWidget(
                message: 'No favorites yet',
                icon: Icons.favorite_border,
                subtitle: 'Tap the heart icon on any Pokémon to add it here!',
              );
            }
            
            return RefreshIndicator(
              onRefresh: () async {
                context.read<FavoritesBloc>().add(LoadFavoritesEvent());
              },
              child: GridView.builder(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 0.85,
                ),
                itemCount: state.favorites.length,
                itemBuilder: (context, index) {
                  return PokemonCard(
                    pokemon: state.favorites[index],
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PokemonDetailPage(
                          pokemonName: state.favorites[index].name,
                        ),
                      ),
                    ),
                  );
                },
              ),
            );
          }
          // Handle loading, error states...
        },
      ),
    );
  }
}
```

---

#### Presentation: Widgets

#### `presentation/widgets/pokemon_card.dart`
**Purpose**: Reusable card component for displaying Pokemon in grid

**Features**:
- Card with elevation and rounded corners
- Pokemon sprite image
- Pokemon name (capitalized)
- Pokemon ID with # prefix
- Tap callback for navigation

```dart
class PokemonCard extends StatelessWidget {
  final Pokemon pokemon;
  final VoidCallback onTap;
  
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (pokemon.frontDefaultSprite != null)
              Image.network(
                pokemon.frontDefaultSprite!,
                height: 96,
                width: 96,
              ),
            SizedBox(height: 8),
            Text(
              pokemon.name.toUpperCase(),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              '#${pokemon.id.toString().padLeft(3, '0')}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
```

---

#### `presentation/widgets/loading_widget.dart`
**Purpose**: Consistent loading state UI

```dart
class LoadingWidget extends StatelessWidget {
  final String message;
  
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text(message),
        ],
      ),
    );
  }
}
```

**Usage**: All BLoC loading states use this

---

#### `presentation/widgets/error_widget.dart`
**Purpose**: Consistent error state UI with retry

```dart
class ErrorDisplay extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 80, color: Colors.red),
          SizedBox(height: 16),
          Text(message),
          SizedBox(height: 16),
          ElevatedButton(
            onPressed: onRetry,
            child: Text('Retry'),
          ),
        ],
      ),
    );
  }
}
```

**Usage**: All BLoC error states use this

---

#### `presentation/widgets/empty_state_widget.dart`
**Purpose**: Consistent empty state UI

```dart
class EmptyStateWidget extends StatelessWidget {
  final String message;
  final IconData icon;
  final String? subtitle;
  
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 80, color: Colors.grey),
          SizedBox(height: 16),
          Text(message),
          if (subtitle != null) ...[
            SizedBox(height: 8),
            Text(subtitle!, style: TextStyle(color: Colors.grey)),
          ],
        ],
      ),
    );
  }
}
```

**Usage**: Empty lists, no favorites, etc.

---

## 🔄 Data Flow

### Example: Viewing Pokemon List

```
User Action: Opens app
     │
     ▼
PokemonListPage
     │
     ├─ Creates BlocProvider<PokemonListBloc>
     ├─ Dispatches GetPokemonListEvent(offset: 0, limit: 20)
     │
     ▼
PokemonListBloc
     │
     ├─ Emits PokemonListLoading
     ├─ Calls getPokemonList use case
     │
     ▼
GetPokemonList (Use Case)
     │
     ├─ Calls repository.getPokemonList(0, 20)
     │
     ▼
PokemonRepositoryImpl
     │
     ├─ Checks networkInfo.isConnected
     │
     ├─ If ONLINE:
     │    ├─ Calls remoteDataSource.getPokemonList(0, 20)
     │    ├─ PokemonRemoteDataSourceImpl fetches from API
     │    ├─ Returns List<PokemonModel>
     │    ├─ Caches via localDataSource.cachePokemonList()
     │    └─ Returns Right(List<Pokemon>)
     │
     ├─ If OFFLINE:
     │    ├─ Calls localDataSource.getCachedPokemonList()
     │    ├─ PokemonLocalDataSourceImpl reads from Hive
     │    └─ Returns Right(List<Pokemon>) or Left(CacheFailure)
     │
     ▼
GetPokemonList (Use Case)
     │
     ├─ Returns Either<Failure, List<Pokemon>>
     │
     ▼
PokemonListBloc
     │
     ├─ Folds Either result
     ├─ On success: Emits PokemonListLoaded(pokemonList)
     ├─ On failure: Emits PokemonListError(message)
     │
     ▼
PokemonListPage (BlocBuilder)
     │
     ├─ Rebuilds UI based on state
     ├─ Shows GridView with PokemonCards
     │
     ▼
User sees Pokemon list
```

---

### Example: Adding to Favorites

```
User Action: Taps heart icon on detail page
     │
     ▼
PokemonDetailPage (FloatingActionButton onPressed)
     │
     ├─ context.read<FavoritesBloc>()
     ├─ Dispatches ToggleFavoriteEvent(pokemonId)
     │
     ▼
FavoritesBloc
     │
     ├─ Checks current FavoritesLoaded state
     ├─ Checks if currently favorited
     │
     ├─ If NOT favorited:
     │    ├─ Calls addFavorite use case
     │    │
     │    ▼
     │  AddFavorite (Use Case)
     │    │
     │    ├─ Calls repository.addFavorite(pokemonId)
     │    │
     │    ▼
     │  PokemonRepositoryImpl
     │    │
     │    ├─ Calls localDataSource.addFavorite(pokemonId)
     │    │
     │    ▼
     │  PokemonLocalDataSourceImpl
     │    │
     │    ├─ favoritesBox.put(pokemonId, pokemonId)
     │    └─ Stores in Hive
     │
     ├─ On success: Dispatches LoadFavoritesEvent
     │
     ▼
FavoritesBloc (LoadFavoritesEvent)
     │
     ├─ Emits FavoritesLoading
     ├─ Calls getFavorites use case
     │
     ▼
GetFavorites (Use Case)
     │
     ├─ Calls repository.getFavorites()
     │
     ▼
PokemonRepositoryImpl
     │
     ├─ Calls localDataSource.getFavorites()
     │
     ▼
PokemonLocalDataSourceImpl
     │
     ├─ Gets all favorite IDs from favoritesBox
     ├─ Filters pokemonBox for matching Pokemon
     └─ Returns List<PokemonModel>
     │
     ▼
FavoritesBloc
     │
     ├─ Emits FavoritesLoaded(favorites, favoriteIds)
     │
     ▼
PokemonDetailPage (BlocBuilder<FavoritesBloc>)
     │
     ├─ Rebuilds FloatingActionButton
     ├─ Heart icon changes to filled (red)
     │
     ▼
User sees filled heart icon
```

---

## 📊 Key Design Patterns

### 1. **Clean Architecture**
- Clear separation of concerns
- Domain layer has no dependencies
- Data layer depends on domain
- Presentation layer depends on domain

### 2. **Repository Pattern**
- Abstract data access
- Single source of truth
- Offline-first strategy

### 3. **BLoC Pattern**
- Unidirectional data flow
- Separation of business logic from UI
- Testable business logic

### 4. **Dependency Injection**
- Loose coupling
- Easy testing with mocks
- Centralized configuration

### 5. **Either Pattern (Functional Error Handling)**
- Type-safe error handling
- No exceptions in business logic
- Explicit error states

### 6. **Factory Pattern**
- fromJson/toJson for models
- Type adapters for Hive

---

## 🧪 Testing Strategy

### Unit Tests
- **Use Cases**: Mock repository, test business logic
- **BLoCs**: Use bloc_test, test state transitions
- **Repositories**: Mock data sources, test offline/online scenarios
- **Data Sources**: Mock http client and Hive boxes

### Widget Tests
- **Pages**: Test UI rendering for different states
- **Widgets**: Test PokemonCard, LoadingWidget, etc.

### Integration Tests
- End-to-end user flows
- Real API calls with test data

---

## 🔐 Best Practices Implemented

1. **Immutability**: All entities and models are immutable
2. **Equatable**: Value comparison for states and events
3. **Const Constructors**: Performance optimization
4. **Null Safety**: Full null safety enabled
5. **Code Generation**: Hive adapters auto-generated
6. **Error Handling**: Consistent with Either pattern
7. **State Management**: Single source of truth with BLoC
8. **Caching**: Offline-first for better UX
9. **Dependency Injection**: Centralized with get_it
10. **Clean Code**: Follows SOLID principles

---

## 🚀 Getting Started

### 1. Install Dependencies
```bash
flutter pub get
```

### 2. Generate Code
```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

### 3. Run App
```bash
flutter run -d macos
```

### 4. Run Tests
```bash
flutter test
```

---

## 📝 Adding New Features

To add a new feature following Clean Architecture:

### 1. Create Domain Layer
```
lib/features/your_feature/domain/
├── entities/your_entity.dart
├── repositories/your_repository.dart
└── usecases/your_usecase.dart
```

### 2. Create Data Layer
```
lib/features/your_feature/data/
├── models/your_model.dart
├── datasources/your_datasource.dart
└── repositories/your_repository_impl.dart
```

### 3. Create Presentation Layer
```
lib/features/your_feature/presentation/
├── bloc/
│   ├── your_bloc.dart
│   ├── your_event.dart
│   └── your_state.dart
├── pages/your_page.dart
└── widgets/your_widget.dart
```

### 4. Register in DI
Add to `lib/core/di/injection_container.dart`:
```dart
// BLoC
sl.registerFactory(() => YourBloc(useCase: sl()));

// Use Case
sl.registerLazySingleton(() => YourUseCase(sl()));

// Repository
sl.registerLazySingleton<YourRepository>(
  () => YourRepositoryImpl(dataSource: sl()),
);

// Data Source
sl.registerLazySingleton<YourDataSource>(
  () => YourDataSourceImpl(),
);
```

---

## 🎓 Learning Resources

For more detailed explanations:
- [PHASE_0_Introduction.md](PHASE_0_Introduction.md) - Project setup
- [PHASE_1_Clean_Architecture.md](PHASE_1_Clean_Architecture.md) - Architecture theory
- [PHASE_2_Domain_Layer.md](PHASE_2_Domain_Layer.md) - Business logic
- [PHASE_3_Data_Layer.md](PHASE_3_Data_Layer.md) - Data management
- [PHASE_4_Presentation_Layer.md](PHASE_4_Presentation_Layer.md) - UI/BLoC
- [PHASE_5_Hive_and_Favorites.md](PHASE_5_Hive_and_Favorites.md) - Offline storage

---

## 📄 License

This project is for educational purposes demonstrating Clean Architecture in Flutter.

---

**Last Updated**: December 2025  
**Flutter Version**: 3.24.5  
**Dart Version**: 3.5.4
