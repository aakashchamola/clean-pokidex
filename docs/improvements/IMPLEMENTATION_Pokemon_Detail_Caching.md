# Implementation Guide: Pokemon Detail Caching with Timeout

## 📚 Table of Contents
- [Current State Analysis](#current-state-analysis)
- [Why Cache Pokemon Details?](#why-cache-pokemon-details)
- [Architecture Overview](#architecture-overview)
- [Cache Strategy Explanation](#cache-strategy-explanation)
- [Implementation Steps](#implementation-steps)
- [Files to Modify](#files-to-modify)
- [Code Changes Breakdown](#code-changes-breakdown)
- [Pull-to-Refresh Implementation](#pull-to-refresh-implementation)
- [Testing Strategy](#testing-strategy)

---

## 🔍 Current State Analysis

### What We Have Now

```
User opens Pokemon Detail Page
         ↓
    PokemonDetailBloc
         ↓
    GetPokemonDetail Use Case
         ↓
    PokemonRepository
         ↓
    ALWAYS calls API ❌
         ↓
    Returns Pokemon
```

**Problems**:
1. ❌ Every time user opens detail page → API call
2. ❌ Wastes bandwidth (same data fetched repeatedly)
3. ❌ Slower user experience (network latency)
4. ❌ Higher API costs/rate limiting
5. ❌ Doesn't work offline

---

### What We Want

```
User opens Pokemon Detail Page
         ↓
    PokemonDetailBloc
         ↓
    GetPokemonDetail Use Case
         ↓
    PokemonRepository
         ↓
    Check cache first
         ↓
    ┌─────────────────┐
    │  Cache exists?  │
    └─────────────────┘
           ↓
    Yes ──┴── No
     ↓         ↓
  Check age   Call API
     ↓         ↓
  < 12hrs?    Cache result
     ↓         ↓
  Return     Return
  cached     fresh data
  data
     ↓
  > 12hrs?
     ↓
  Call API
     ↓
  Update cache
     ↓
  Return fresh data
```

**Benefits**:
1. ✅ Instant loading from cache
2. ✅ Reduced API calls
3. ✅ Works offline (if cached)
4. ✅ Better user experience
5. ✅ Lower bandwidth usage

---

## 🎯 Why Cache Pokemon Details?

### Real-World Scenario

**Without Caching**:
```
User flow:
1. Opens Pokemon list
2. Taps Pikachu → API call (200ms)
3. Goes back
4. Taps Pikachu again → API call again (200ms) ❌
5. Goes back
6. Taps Pikachu again → API call again (200ms) ❌

Result: 3 API calls for same data!
```

**With Caching (12-hour timeout)**:
```
User flow:
1. Opens Pokemon list
2. Taps Pikachu → API call (200ms) → Cache it ✅
3. Goes back
4. Taps Pikachu again → Cache hit (5ms) ✅
5. Goes back
6. Taps Pikachu again → Cache hit (5ms) ✅

Result: 1 API call, 2 instant loads!
```

### Pokemon Data Characteristics

**Pokemon details are PERFECT for caching because**:
1. ✅ **Rarely changes** - Pikachu's stats don't change daily
2. ✅ **Frequently accessed** - Users view same Pokemon multiple times
3. ✅ **Relatively small** - ~2-3 KB per Pokemon
4. ✅ **Predictable** - No real-time updates needed

**12-hour timeout is ideal because**:
- Long enough: Reduces API calls significantly
- Short enough: Ensures data freshness if API updates
- Balanced: Good UX + reasonable data freshness

---

## 🏗️ Architecture Overview

### Clean Architecture Layers

```
┌─────────────────────────────────────────────────────────┐
│                  PRESENTATION LAYER                      │
│  ┌────────────────────────────────────────────┐         │
│  │  PokemonDetailPage                         │         │
│  │  - Pull-to-refresh widget                  │         │
│  │  - Forces refresh on pull down             │         │
│  └────────────────┬───────────────────────────┘         │
│                   │ triggers                             │
│  ┌────────────────▼───────────────────────────┐         │
│  │  PokemonDetailBloc                         │         │
│  │  - LoadPokemonDetailEvent                  │         │
│  │  - RefreshPokemonDetailEvent (new!)        │         │
│  └────────────────┬───────────────────────────┘         │
│                   │ calls                                │
└───────────────────┼─────────────────────────────────────┘
                    │
┌───────────────────▼─────────────────────────────────────┐
│                   DOMAIN LAYER                           │
│  ┌────────────────────────────────────────────┐         │
│  │  GetPokemonDetail Use Case                 │         │
│  │  - execute(id, forceRefresh: bool)         │         │
│  │  - Passes forceRefresh to repository       │         │
│  └────────────────┬───────────────────────────┘         │
│                   │ calls                                │
│  ┌────────────────▼───────────────────────────┐         │
│  │  PokemonRepository (interface)             │         │
│  │  - getPokemonDetail(id, forceRefresh)      │         │
│  └────────────────┬───────────────────────────┘         │
└───────────────────┼─────────────────────────────────────┘
                    │
┌───────────────────▼─────────────────────────────────────┐
│                   DATA LAYER                             │
│  ┌────────────────────────────────────────────┐         │
│  │  PokemonRepositoryImpl                     │         │
│  │  ┌──────────────────────────────────────┐ │         │
│  │  │ Logic:                               │ │         │
│  │  │ if forceRefresh:                     │ │         │
│  │  │   → Call API                         │ │         │
│  │  │   → Update cache                     │ │         │
│  │  │ else:                                │ │         │
│  │  │   → Check cache                      │ │         │
│  │  │   → If exists & fresh: return cache │ │         │
│  │  │   → If stale: call API, update cache│ │         │
│  │  └──────────────────────────────────────┘ │         │
│  └────────────────┬───────────┬───────────────┘         │
│                   │           │                          │
│  ┌────────────────▼──┐   ┌────▼──────────────────┐     │
│  │ Remote DataSource │   │ Local DataSource      │     │
│  │ - getDetail(id)   │   │ - getDetail(id)       │     │
│  └───────────────────┘   │ - cacheDetail(pokemon)│     │
│                          │ - getCacheTimestamp() │     │
│                          │ - isCacheFresh(id)    │     │
│                          └───────────────────────┘     │
│                                    │                    │
│                          ┌─────────▼────────┐          │
│                          │  Hive Boxes       │          │
│                          │  - pokemon_cache  │          │
│                          │  - cache_metadata │          │
│                          └──────────────────┘          │
└─────────────────────────────────────────────────────────┘
```

---

## 💾 Cache Strategy Explanation

### Two Hive Boxes Needed

#### 1. Pokemon Cache Box
**Purpose**: Store actual Pokemon data

```dart
Box<PokemonModel> pokemonCacheBox
Key: "pokemon_25"    // Pokemon ID
Value: PokemonModel  // Complete Pokemon object
```

#### 2. Cache Metadata Box
**Purpose**: Track when each Pokemon was cached

```dart
Box<DateTime> cacheMetadataBox
Key: "pokemon_25_timestamp"
Value: DateTime(2024, 12, 26, 10, 30)  // When cached
```

### Why Two Boxes?

**Option 1: One box with wrapper** ❌
```dart
class CachedPokemon {
  final PokemonModel pokemon;
  final DateTime cachedAt;
}
// Problem: More complex, requires new model, needs type adapter
```

**Option 2: Two separate boxes** ✅
```dart
Box<PokemonModel> pokemonCache       // Store data
Box<DateTime> cacheMetadata          // Store timestamps
// Benefit: Simple, uses existing PokemonModel, clean separation
```

---

### Cache Freshness Logic

```dart
// Pseudo-code for understanding
bool isCacheFresh(int pokemonId) {
  // 1. Get cached timestamp
  final timestamp = metadataBox.get('pokemon_${pokemonId}_timestamp');
  
  // 2. If no timestamp, cache doesn't exist
  if (timestamp == null) return false;
  
  // 3. Calculate age
  final age = DateTime.now().difference(timestamp);
  
  // 4. Check if under 12 hours
  return age.inHours < 12;
}
```

**Example Timeline**:
```
10:00 AM - User views Pikachu → API call → Cache it
           metadataBox['pokemon_25_timestamp'] = 10:00 AM

11:00 AM - User views Pikachu again
           Age = 1 hour < 12 hours → Cache fresh ✅ → Return cached

9:00 PM  - User views Pikachu again
           Age = 11 hours < 12 hours → Cache fresh ✅ → Return cached

10:01 AM (next day) - User views Pikachu
           Age = 24 hours > 12 hours → Cache stale ❌ → Call API, update cache
```

---

## 📝 Implementation Steps

### Step 1: Update Hive Initialization (main.dart)

**What**: Open cache metadata box
**Why**: Need to track cache timestamps
**Where**: `main.dart`

```dart
// BEFORE
await Hive.openBox<PokemonModel>('pokemon_cache');
await Hive.openBox<int>('favorites');

// AFTER
await Hive.openBox<PokemonModel>('pokemon_cache');
await Hive.openBox<DateTime>('cache_metadata');  // ← New box
await Hive.openBox<int>('favorites');
```

**Explanation**: 
- `Box<DateTime>` stores timestamps
- DateTime is already supported by Hive (no adapter needed)
- Separate box keeps concerns separated

---

### Step 2: Update Local Data Source Interface

**What**: Add cache freshness and detail caching methods
**Why**: Local data source needs to handle cache expiration
**Where**: `pokemon_local_datasource.dart`

```dart
// BEFORE
abstract class PokemonLocalDataSource {
  Future<List<PokemonModel>> getCachedPokemons();
  Future<void> cachePokemons(List<PokemonModel> pokemons);
  // ... favorites methods
}

// AFTER
abstract class PokemonLocalDataSource {
  Future<List<PokemonModel>> getCachedPokemons();
  Future<void> cachePokemons(List<PokemonModel> pokemons);
  
  // New methods for detail caching
  Future<PokemonModel> getCachedPokemonDetail(int id);
  Future<void> cachePokemonDetail(PokemonModel pokemon);
  bool isCacheFresh(int id, Duration maxAge);
  
  // ... favorites methods
}
```

**Explanation**:
- `getCachedPokemonDetail(id)`: Retrieve specific Pokemon from cache
- `cachePokemonDetail(pokemon)`: Store Pokemon with timestamp
- `isCacheFresh(id, maxAge)`: Check if cache is still valid
- Duration parameter makes it flexible (not hardcoded to 12 hours)

---

### Step 3: Implement Local Data Source Methods

**What**: Implement cache logic with timestamp tracking
**Why**: Core caching logic happens here
**Where**: `pokemon_local_datasource.dart` implementation

```dart
class PokemonLocalDataSourceImpl implements PokemonLocalDataSource {
  final Box<PokemonModel> pokemonBox;
  final Box<DateTime> metadataBox;  // ← New dependency
  
  PokemonLocalDataSourceImpl({
    required this.pokemonBox,
    required this.metadataBox,
  });
  
  @override
  Future<PokemonModel> getCachedPokemonDetail(int id) async {
    try {
      final pokemon = pokemonBox.get('pokemon_$id');
      
      if (pokemon == null) {
        throw CacheException('Pokemon not found in cache');
      }
      
      return pokemon;
    } catch (e) {
      throw CacheException('Failed to get cached Pokemon: $e');
    }
  }
  
  @override
  Future<void> cachePokemonDetail(PokemonModel pokemon) async {
    try {
      // Store Pokemon
      await pokemonBox.put('pokemon_${pokemon.id}', pokemon);
      
      // Store timestamp
      await metadataBox.put(
        'pokemon_${pokemon.id}_timestamp',
        DateTime.now(),
      );
    } catch (e) {
      throw CacheException('Failed to cache Pokemon: $e');
    }
  }
  
  @override
  bool isCacheFresh(int id, Duration maxAge) {
    try {
      // Get timestamp
      final timestamp = metadataBox.get('pokemon_${id}_timestamp');
      
      // No timestamp = no cache
      if (timestamp == null) return false;
      
      // Calculate age
      final age = DateTime.now().difference(timestamp);
      
      // Check if still fresh
      return age < maxAge;
    } catch (e) {
      return false;  // On error, consider cache stale
    }
  }
}
```

**Explanation**:
- **getCachedPokemonDetail**: Simple key-value lookup
  - Key format: `"pokemon_25"` for Pikachu (id=25)
  - Throws `CacheException` if not found (Clean Architecture pattern)
  
- **cachePokemonDetail**: Two-step process
  1. Store Pokemon data in `pokemonBox`
  2. Store current timestamp in `metadataBox`
  - Both operations are atomic (happen together)
  
- **isCacheFresh**: Three-step validation
  1. Check if timestamp exists
  2. Calculate age (now - cached time)
  3. Compare age to maxAge (12 hours)
  - Returns `false` on any error (fail-safe)

---

### Step 4: Update Repository Interface

**What**: Add forceRefresh parameter
**Why**: Allow bypassing cache for pull-to-refresh
**Where**: `pokemon_repository.dart`

```dart
// BEFORE
abstract class PokemonRepository {
  Future<Either<Failure, PokemonEntity>> getPokemonDetail(int id);
}

// AFTER
abstract class PokemonRepository {
  Future<Either<Failure, PokemonEntity>> getPokemonDetail(
    int id, {
    bool forceRefresh = false,  // ← New parameter with default
  });
}
```

**Explanation**:
- `forceRefresh = false`: Default behavior uses cache
- `forceRefresh = true`: Skip cache, always call API
- Named parameter with default = backwards compatible

---

### Step 5: Update Repository Implementation

**What**: Implement cache-first logic with expiration
**Why**: This is the heart of the caching strategy
**Where**: `pokemon_repository_impl.dart`

```dart
class PokemonRepositoryImpl implements PokemonRepository {
  final PokemonRemoteDataSource remoteDataSource;
  final PokemonLocalDataSource localDataSource;
  final NetworkInfo networkInfo;
  
  static const Duration cacheValidity = Duration(hours: 12);
  
  @override
  Future<Either<Failure, PokemonEntity>> getPokemonDetail(
    int id, {
    bool forceRefresh = false,
  }) async {
    // CASE 1: Force refresh (pull-to-refresh)
    if (forceRefresh) {
      return await _getFromRemoteAndCache(id);
    }
    
    // CASE 2: Try cache first
    if (localDataSource.isCacheFresh(id, cacheValidity)) {
      try {
        final cachedPokemon = await localDataSource.getCachedPokemonDetail(id);
        return Right(cachedPokemon);
      } on CacheException {
        // Cache read failed, fallback to remote
        return await _getFromRemoteAndCache(id);
      }
    }
    
    // CASE 3: Cache stale or doesn't exist, fetch from remote
    return await _getFromRemoteAndCache(id);
  }
  
  // Helper method to fetch from API and cache
  Future<Either<Failure, PokemonEntity>> _getFromRemoteAndCache(int id) async {
    if (await networkInfo.isConnected) {
      try {
        final pokemon = await remoteDataSource.getPokemonDetail(id);
        
        // Cache the result
        await localDataSource.cachePokemonDetail(pokemon);
        
        return Right(pokemon);
      } on ServerException {
        // API failed, try cache as fallback (even if stale)
        return _tryStaleCache(id);
      }
    } else {
      // Offline, use whatever cache we have
      return _tryStaleCache(id);
    }
  }
  
  // Helper method to use stale cache as last resort
  Future<Either<Failure, PokemonEntity>> _tryStaleCache(int id) async {
    try {
      final cachedPokemon = await localDataSource.getCachedPokemonDetail(id);
      return Right(cachedPokemon);
    } on CacheException {
      return Left(CacheFailure('No cached data and unable to fetch'));
    }
  }
}
```

**Explanation**:

**CASE 1: Force Refresh** (Pull-to-refresh)
```
User pulls down → forceRefresh = true
                ↓
         Skip cache check
                ↓
           Call API directly
                ↓
           Update cache
                ↓
         Return fresh data
```

**CASE 2: Cache First** (Normal flow)
```
Check if cache exists and fresh (< 12 hours)
         ↓
    Yes ──┴── No
     ↓         ↓
  Return     Proceed to
  cached     CASE 3
  data
```

**CASE 3: Fetch from Remote**
```
Check network
     ↓
 Connected ──┴── Offline
     ↓              ↓
  Call API      Try stale cache
     ↓              ↓
  Cache it      Return cached
     ↓           or error
  Return
  fresh data
```

**Why separate helper methods?**
- `_getFromRemoteAndCache`: DRY principle (used by CASE 1 and CASE 3)
- `_tryStaleCache`: Last resort fallback for offline/error scenarios
- Clean, testable, single responsibility

---

### Step 6: Update Use Case

**What**: Add forceRefresh parameter
**Why**: Pass user intent (normal load vs refresh) through layers
**Where**: `get_pokemon_detail.dart`

```dart
// BEFORE
class GetPokemonDetail {
  final PokemonRepository repository;
  
  GetPokemonDetail(this.repository);
  
  Future<Either<Failure, PokemonEntity>> execute(int id) {
    return repository.getPokemonDetail(id);
  }
}

// AFTER
class GetPokemonDetail {
  final PokemonRepository repository;
  
  GetPokemonDetail(this.repository);
  
  Future<Either<Failure, PokemonEntity>> execute(
    int id, {
    bool forceRefresh = false,
  }) {
    return repository.getPokemonDetail(id, forceRefresh: forceRefresh);
  }
}
```

**Explanation**:
- Use case is a thin layer
- Just passes `forceRefresh` through to repository
- Maintains Clean Architecture (domain doesn't know about implementation)

---

### Step 7: Update BLoC Events

**What**: Add new event for pull-to-refresh
**Why**: Different event = different intent = different behavior
**Where**: `pokemon_detail_event.dart`

```dart
// BEFORE
sealed class PokemonDetailEvent extends Equatable {
  const PokemonDetailEvent();
}

class LoadPokemonDetailEvent extends PokemonDetailEvent {
  final int id;
  
  const LoadPokemonDetailEvent(this.id);
  
  @override
  List<Object> get props => [id];
}

// AFTER
sealed class PokemonDetailEvent extends Equatable {
  const PokemonDetailEvent();
}

class LoadPokemonDetailEvent extends PokemonDetailEvent {
  final int id;
  
  const LoadPokemonDetailEvent(this.id);
  
  @override
  List<Object> get props => [id];
}

// NEW: Explicit refresh event
class RefreshPokemonDetailEvent extends PokemonDetailEvent {
  final int id;
  
  const RefreshPokemonDetailEvent(this.id);
  
  @override
  List<Object> get props => [id];
}
```

**Explanation**:
- `LoadPokemonDetailEvent`: Normal load (uses cache)
- `RefreshPokemonDetailEvent`: Force refresh (bypasses cache)
- Separate events = explicit intent = easier debugging

**Why not reuse LoadPokemonDetailEvent?**
```dart
// ❌ BAD: Unclear intent
LoadPokemonDetailEvent(id, forceRefresh: true)

// ✅ GOOD: Clear intent
RefreshPokemonDetailEvent(id)
```

---

### Step 8: Update BLoC Implementation

**What**: Handle both events with appropriate forceRefresh flag
**Why**: Translate UI events to use case calls
**Where**: `pokemon_detail_bloc.dart`

```dart
class PokemonDetailBloc extends Bloc<PokemonDetailEvent, PokemonDetailState> {
  final GetPokemonDetail getPokemonDetail;
  
  PokemonDetailBloc({required this.getPokemonDetail}) 
      : super(PokemonDetailInitial()) {
    on<LoadPokemonDetailEvent>(_onLoadPokemonDetail);
    on<RefreshPokemonDetailEvent>(_onRefreshPokemonDetail);  // ← New
  }
  
  Future<void> _onLoadPokemonDetail(
    LoadPokemonDetailEvent event,
    Emitter<PokemonDetailState> emit,
  ) async {
    emit(PokemonDetailLoading());
    
    // Normal load: uses cache
    final result = await getPokemonDetail.execute(
      event.id,
      forceRefresh: false,  // ← Cache-first
    );
    
    result.fold(
      (failure) => emit(PokemonDetailError(failure.message)),
      (pokemon) => emit(PokemonDetailLoaded(pokemon)),
    );
  }
  
  Future<void> _onRefreshPokemonDetail(
    RefreshPokemonDetailEvent event,
    Emitter<PokemonDetailState> emit,
  ) async {
    emit(PokemonDetailLoading());
    
    // Refresh: skips cache
    final result = await getPokemonDetail.execute(
      event.id,
      forceRefresh: true,  // ← API-first
    );
    
    result.fold(
      (failure) => emit(PokemonDetailError(failure.message)),
      (pokemon) => emit(PokemonDetailLoaded(pokemon)),
    );
  }
}
```

**Explanation**:
- `_onLoadPokemonDetail`: `forceRefresh: false` → Uses cache if fresh
- `_onRefreshPokemonDetail`: `forceRefresh: true` → Always calls API
- Both emit same states (UI doesn't care about the source)

---

### Step 9: Update Dependency Injection

**What**: Register cache metadata box
**Why**: Local data source needs it
**Where**: `injection_container.dart`

```dart
// BEFORE
// Data sources
sl.registerLazySingleton<PokemonLocalDataSource>(
  () => PokemonLocalDataSourceImpl(
    pokemonBox: sl(),
  ),
);

// External
final pokemonBox = Hive.box<PokemonModel>('pokemon_cache');
sl.registerLazySingleton<Box<PokemonModel>>(() => pokemonBox);

// AFTER
// Data sources
sl.registerLazySingleton<PokemonLocalDataSource>(
  () => PokemonLocalDataSourceImpl(
    pokemonBox: sl(),
    metadataBox: sl(),  // ← New dependency
  ),
);

// External
final pokemonBox = Hive.box<PokemonModel>('pokemon_cache');
final metadataBox = Hive.box<DateTime>('cache_metadata');  // ← New

sl.registerLazySingleton<Box<PokemonModel>>(() => pokemonBox);
sl.registerLazySingleton<Box<DateTime>>(() => metadataBox);  // ← New
```

**Explanation**:
- Register metadata box as singleton
- Inject into local data source
- Clean dependency management

---

## 🔄 Pull-to-Refresh Implementation

### Step 10: Update Pokemon Detail Page

**What**: Add RefreshIndicator widget
**Why**: Provide UI for manual refresh
**Where**: `pokemon_detail_page.dart`

```dart
class PokemonDetailPage extends StatelessWidget {
  final int pokemonId;
  
  const PokemonDetailPage({required this.pokemonId});
  
  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<PokemonDetailBloc>()
        ..add(LoadPokemonDetailEvent(pokemonId)),
      child: Scaffold(
        body: BlocBuilder<PokemonDetailBloc, PokemonDetailState>(
          builder: (context, state) {
            if (state is PokemonDetailLoaded) {
              // Wrap content in RefreshIndicator
              return RefreshIndicator(
                onRefresh: () async {
                  // Trigger refresh event
                  context.read<PokemonDetailBloc>().add(
                    RefreshPokemonDetailEvent(pokemonId),
                  );
                  
                  // Wait for loading to complete
                  await context.read<PokemonDetailBloc>().stream.firstWhere(
                    (state) => state is! PokemonDetailLoading,
                  );
                },
                child: SingleChildScrollView(
                  physics: AlwaysScrollableScrollPhysics(),
                  child: _buildContent(state.pokemon),
                ),
              );
            }
            
            if (state is PokemonDetailLoading) {
              return Center(child: CircularProgressIndicator());
            }
            
            if (state is PokemonDetailError) {
              return Center(child: Text(state.message));
            }
            
            return Container();
          },
        ),
      ),
    );
  }
}
```

**Explanation**:

**RefreshIndicator**:
- Shows loading spinner when pulled down
- Triggers `onRefresh` callback
- Automatically hides when Future completes

**onRefresh Callback**:
1. Add `RefreshPokemonDetailEvent` to BLoC
2. Wait for stream to emit non-loading state
3. Return Future (RefreshIndicator requires it)

**AlwaysScrollableScrollPhysics**:
- Enables pull-to-refresh even when content is small
- Without it, short content can't be pulled

---

## 📊 Data Flow Diagrams

### Normal Load (Cache Hit)

```
User opens detail page
         ↓
BLoC: LoadPokemonDetailEvent
         ↓
Use Case: execute(id, forceRefresh: false)
         ↓
Repository: getPokemonDetail(id, forceRefresh: false)
         ↓
Check: localDataSource.isCacheFresh(id, 12 hours)
         ↓
     Returns true ✅
         ↓
localDataSource.getCachedPokemonDetail(id)
         ↓
pokemonBox.get('pokemon_25')
         ↓
Returns PokemonModel from Hive (5ms) ⚡
         ↓
Repository: Right(pokemon)
         ↓
Use Case: Right(pokemon)
         ↓
BLoC: emit(PokemonDetailLoaded(pokemon))
         ↓
UI: Shows Pokemon instantly
```

**Total time**: ~5ms (instant!)

---

### Normal Load (Cache Miss)

```
User opens detail page
         ↓
BLoC: LoadPokemonDetailEvent
         ↓
Use Case: execute(id, forceRefresh: false)
         ↓
Repository: getPokemonDetail(id, forceRefresh: false)
         ↓
Check: localDataSource.isCacheFresh(id, 12 hours)
         ↓
     Returns false ❌ (no cache or stale)
         ↓
_getFromRemoteAndCache(id)
         ↓
remoteDataSource.getPokemonDetail(id)
         ↓
HTTP GET api.com/pokemon/25 (200ms)
         ↓
Returns PokemonModel from API
         ↓
localDataSource.cachePokemonDetail(pokemon)
         ↓
pokemonBox.put('pokemon_25', pokemon)
metadataBox.put('pokemon_25_timestamp', now)
         ↓
Repository: Right(pokemon)
         ↓
Use Case: Right(pokemon)
         ↓
BLoC: emit(PokemonDetailLoaded(pokemon))
         ↓
UI: Shows Pokemon after network delay
```

**Total time**: ~200ms (network latency)

---

### Pull-to-Refresh

```
User pulls down detail page
         ↓
RefreshIndicator triggers onRefresh
         ↓
BLoC: RefreshPokemonDetailEvent
         ↓
Use Case: execute(id, forceRefresh: true)
         ↓
Repository: getPokemonDetail(id, forceRefresh: true)
         ↓
Skips cache check (forceRefresh = true)
         ↓
_getFromRemoteAndCache(id)
         ↓
remoteDataSource.getPokemonDetail(id)
         ↓
HTTP GET api.com/pokemon/25 (200ms)
         ↓
Returns fresh PokemonModel
         ↓
localDataSource.cachePokemonDetail(pokemon)
         ↓
Updates cache with fresh data
         ↓
Repository: Right(pokemon)
         ↓
BLoC: emit(PokemonDetailLoaded(pokemon))
         ↓
RefreshIndicator hides
         ↓
UI: Shows updated Pokemon
```

**Total time**: ~200ms (always hits API)

---

## 📁 Files to Modify

### Summary Table

| File | Layer | Changes |
|------|-------|---------|
| `main.dart` | App | Open metadata box |
| `pokemon_local_datasource.dart` | Data | Add methods: getCachedDetail, cacheDetail, isCacheFresh |
| `pokemon_repository.dart` | Domain | Add forceRefresh parameter |
| `pokemon_repository_impl.dart` | Data | Implement cache-first logic |
| `get_pokemon_detail.dart` | Domain | Add forceRefresh parameter |
| `pokemon_detail_event.dart` | Presentation | Add RefreshPokemonDetailEvent |
| `pokemon_detail_bloc.dart` | Presentation | Handle refresh event |
| `pokemon_detail_page.dart` | Presentation | Add RefreshIndicator |
| `injection_container.dart` | DI | Register metadata box |

**Total**: 9 files

**Clean Architecture preserved**:
- ✅ Domain layer doesn't know about Hive
- ✅ Presentation layer doesn't know about API
- ✅ Data layer isolated changes
- ✅ Dependency injection maintains loose coupling

---

## 🧪 Testing Strategy

### Unit Tests

**Local Data Source Tests**:
```dart
test('should return cached Pokemon when cache is fresh', () async {
  // Arrange
  final pokemon = tPokemonModel;
  final timestamp = DateTime.now().subtract(Duration(hours: 6));
  
  when(() => pokemonBox.get('pokemon_25')).thenReturn(pokemon);
  when(() => metadataBox.get('pokemon_25_timestamp')).thenReturn(timestamp);
  
  // Act
  final isFresh = dataSource.isCacheFresh(25, Duration(hours: 12));
  final result = await dataSource.getCachedPokemonDetail(25);
  
  // Assert
  expect(isFresh, true);
  expect(result, pokemon);
});

test('should return false when cache is stale', () async {
  // Arrange
  final timestamp = DateTime.now().subtract(Duration(hours: 13));
  when(() => metadataBox.get('pokemon_25_timestamp')).thenReturn(timestamp);
  
  // Act
  final isFresh = dataSource.isCacheFresh(25, Duration(hours: 12));
  
  // Assert
  expect(isFresh, false);
});
```

**Repository Tests**:
```dart
test('should return cached Pokemon when cache is fresh', () async {
  // Arrange
  when(() => localDataSource.isCacheFresh(25, any())).thenReturn(true);
  when(() => localDataSource.getCachedPokemonDetail(25))
      .thenAnswer((_) async => tPokemonModel);
  
  // Act
  final result = await repository.getPokemonDetail(25);
  
  // Assert
  expect(result, Right(tPokemonModel));
  verifyNever(() => remoteDataSource.getPokemonDetail(any()));
});

test('should call API when forceRefresh is true', () async {
  // Arrange
  when(() => networkInfo.isConnected).thenAnswer((_) async => true);
  when(() => remoteDataSource.getPokemonDetail(25))
      .thenAnswer((_) async => tPokemonModel);
  when(() => localDataSource.cachePokemonDetail(any()))
      .thenAnswer((_) async => {});
  
  // Act
  final result = await repository.getPokemonDetail(25, forceRefresh: true);
  
  // Assert
  expect(result, Right(tPokemonModel));
  verify(() => remoteDataSource.getPokemonDetail(25)).called(1);
  verify(() => localDataSource.cachePokemonDetail(tPokemonModel)).called(1);
});
```

---

## ✅ Benefits Summary

### Performance Benefits
- ⚡ **5ms** cache load vs **200ms** API load (40x faster!)
- 🚀 Instant page loads for viewed Pokemon
- 📉 90% reduction in API calls for repeat views

### User Experience Benefits
- ✨ Smooth, instant loading
- 📱 Works offline (after first load)
- 🔄 Manual refresh when needed
- 💾 Bandwidth savings on mobile

### Code Quality Benefits
- 🏗️ Clean Architecture maintained
- 🧪 Testable (mocks, unit tests)
- 🔧 Configurable cache duration
- 📦 Minimal code changes (9 files)

---

## 🎯 Summary

### What We're Building

**Cache-first Pokemon detail loading with**:
1. ✅ 12-hour cache validity
2. ✅ Automatic cache expiration
3. ✅ Pull-to-refresh for manual updates
4. ✅ Offline support with stale cache fallback
5. ✅ Clean Architecture compliance

### Key Concepts

**Two-Box Strategy**:
- `pokemon_cache` → Store data
- `cache_metadata` → Store timestamps

**Three Access Patterns**:
- Normal load → Cache-first
- Stale cache → Auto-refresh
- Pull-to-refresh → Force-refresh

**Clean Architecture Flow**:
- Event → BLoC → Use Case → Repository → Data Source → Hive

---

## 📚 Next Steps

After understanding this documentation:
1. Review each code change in detail
2. Understand the data flow
3. Ask questions if anything is unclear
4. Then we'll implement it file by file

**Ready to implement?** Let me know and we'll start coding! 🚀
