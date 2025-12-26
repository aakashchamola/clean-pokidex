# Phase 5: Hive Integration & Favorites Feature

## 📚 Learning Objectives

By the end of this phase, you will understand:

1. **Hive Database**
   - What is Hive and why use it?
   - NoSQL key-value database concepts
   - Type adapters and serialization
   - Box concept in Hive

2. **Offline-First Architecture**
   - Caching strategies
   - Data synchronization patterns
   - Handling offline scenarios
   - Cache invalidation

3. **Favorites Feature Integration**
   - Adding new features to existing Clean Architecture
   - Local data source pattern
   - State management for favorites
   - Persisting user preferences

4. **Clean Architecture Extension**
   - How to extend existing layers
   - Maintaining separation of concerns
   - Backward compatibility
   - Testing new features

---

## 🎯 What is Hive?

### Overview

**Hive** is a lightweight, fast NoSQL database written in pure Dart. It's perfect for Flutter apps because:

- **Fast**: Built for mobile performance
- **Lightweight**: Minimal overhead (~1.5MB)
- **Pure Dart**: No native dependencies
- **Type Safe**: Strongly typed with code generation
- **Encrypted**: Built-in encryption support
- **Cross-Platform**: Works on all platforms Flutter supports

### Key Concepts

```
┌─────────────────────────────────────────────────────────┐
│                     Hive Database                        │
│                                                          │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐  │
│  │   Box 1      │  │   Box 2      │  │   Box 3      │  │
│  │  (Pokémon)   │  │ (Favorites)  │  │  (Settings)  │  │
│  │              │  │              │  │              │  │
│  │  key: value  │  │  key: value  │  │  key: value  │  │
│  │  key: value  │  │  key: value  │  │  key: value  │  │
│  └──────────────┘  └──────────────┘  └──────────────┘  │
│                                                          │
└─────────────────────────────────────────────────────────┘
```

**Box**: A collection of key-value pairs (like a table in SQL)
**Key**: Unique identifier (String or int)
**Value**: Any Dart object (with proper adapter)

### Hive vs Other Solutions

| Feature | Hive | SQLite | SharedPreferences |
|---------|------|--------|-------------------|
| Speed | ⚡⚡⚡ Very Fast | ⚡⚡ Fast | ⚡ Moderate |
| Size | 1.5MB | 5-10MB | 1MB |
| Type Safety | ✅ Yes | ❌ No | ❌ Limited |
| Complex Queries | ❌ No | ✅ Yes | ❌ No |
| Relations | ❌ No | ✅ Yes | ❌ No |
| Best For | Cache, Preferences, Small Data | Large Datasets, Relations | Simple Key-Value |

---

## 🏗️ Favorites Feature Architecture

### How It Fits in Clean Architecture

```
┌─────────────────────────────────────────────────────────┐
│                  PRESENTATION LAYER                      │
│                                                          │
│  ┌─────────────┐  ┌──────────────┐  ┌────────────┐     │
│  │ Pokémon List│  │  Detail Page │  │ Favorites  │     │
│  │    Page     │  │  + ❤️ Button │  │    Page    │     │
│  └─────────────┘  └──────────────┘  └────────────┘     │
│         │                 │                 │           │
│         ▼                 ▼                 ▼           │
│  ┌──────────────────────────────────────────────────┐  │
│  │        PokemonListBloc  │  FavoritesBloc        │  │
│  └──────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────┘
                          │
                          ▼
┌─────────────────────────────────────────────────────────┐
│                    DOMAIN LAYER                          │
│                                                          │
│  Use Cases:                                              │
│  ┌────────────────┐  ┌──────────────────────────┐       │
│  │ GetPokemonList │  │ Favorites Use Cases:     │       │
│  │ GetPokemonDetail│  │ - GetFavorites          │       │
│  └────────────────┘  │ - AddFavorite           │       │
│                      │ - RemoveFavorite        │       │
│                      │ - IsFavorite            │       │
│                      └──────────────────────────┘       │
│                                                          │
│  Repository Interface:                                  │
│  - getPokemonList()                                     │
│  - getPokemonDetail()                                   │
│  - getFavorites()      ← NEW                            │
│  - addFavorite()       ← NEW                            │
│  - removeFavorite()    ← NEW                            │
│  - isFavorite()        ← NEW                            │
└─────────────────────────────────────────────────────────┘
                          │
                          ▼
┌─────────────────────────────────────────────────────────┐
│                     DATA LAYER                           │
│                                                          │
│  Repository Implementation                               │
│  └─────────────┬────────────────────────┐               │
│                │                        │               │
│                ▼                        ▼               │
│    ┌───────────────────┐   ┌──────────────────────┐    │
│    │  Remote Data      │   │  Local Data Source   │    │
│    │  Source (API)     │   │     (Hive) ← NEW     │    │
│    │                   │   │                      │    │
│    │ - fetchList       │   │ - cacheList          │    │
│    │ - fetchDetail     │   │ - cacheDetail        │    │
│    └───────────────────┘   │ - getFavorites       │    │
│            │               │ - addFavorite        │    │
│            │               │ - removeFavorite     │    │
│            │               │ - isFavorite         │    │
│            │               └──────────────────────┘    │
│            │                          │                │
│            ▼                          ▼                │
│     ┌──────────┐              ┌────────────┐          │
│     │ PokeAPI  │              │    Hive    │          │
│     │  (HTTP)  │              │  Database  │          │
│     └──────────┘              └────────────┘          │
└─────────────────────────────────────────────────────────┘
```

### Data Flow Example: Adding a Favorite

```
User taps ❤️ button
       │
       ▼
UI dispatches AddFavoriteEvent
       │
       ▼
FavoritesBloc receives event
       │
       ▼
Bloc calls AddFavorite use case
       │
       ▼
Use case calls repository.addFavorite()
       │
       ▼
Repository calls localDataSource.addFavorite()
       │
       ▼
Local data source saves to Hive box
       │
       ▼
Repository returns success
       │
       ▼
Use case returns Right(true)
       │
       ▼
Bloc emits FavoriteAdded state
       │
       ▼
UI updates ❤️ button to filled heart
```

---

## 📦 Implementation Strategy

### Step 1: Add Dependencies

We need three new packages:

```yaml
dependencies:
  hive: ^2.2.3              # Core Hive database
  hive_flutter: ^1.1.0      # Flutter integration
  path_provider: ^2.1.1     # Get device storage path

dev_dependencies:
  hive_generator: ^2.0.1    # Code generation for adapters
  build_runner: ^2.4.7      # Run code generation
```

### Step 2: Create Type Adapters

Hive needs to know how to serialize/deserialize our Pokemon entity:

```dart
// This will be generated by Hive
@HiveType(typeId: 0)
class PokemonModel extends Pokemon {
  @HiveField(0)
  final int id;
  
  @HiveField(1)
  final String name;
  
  @HiveField(2)
  final List<String> abilities;
  
  @HiveField(3)
  final int baseExperience;
  
  @HiveField(4)
  final String? frontDefaultSprite;
}
```

**TypeId**: Unique identifier for this type (0-223)
**HiveField**: Index of each field in storage

### Step 3: Initialize Hive

In `main.dart`, before running the app:

```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Hive
  final appDocumentDir = await getApplicationDocumentsDirectory();
  Hive.init(appDocumentDir.path);
  
  // Register adapters
  Hive.registerAdapter(PokemonModelAdapter());
  
  // Open boxes
  await Hive.openBox<PokemonModel>('pokemon_cache');
  await Hive.openBox<int>('favorites'); // Store Pokemon IDs
  
  // ... rest of initialization
}
```

### Step 4: Create Local Data Source

```dart
abstract class PokemonLocalDataSource {
  /// Cache operations
  Future<void> cachePokemonList(List<PokemonModel> pokemonList);
  Future<void> cachePokemonDetail(PokemonModel pokemon);
  Future<List<PokemonModel>> getCachedPokemonList();
  Future<PokemonModel> getCachedPokemonDetail(String name);
  
  /// Favorites operations
  Future<void> addFavorite(int pokemonId);
  Future<void> removeFavorite(int pokemonId);
  Future<bool> isFavorite(int pokemonId);
  Future<List<PokemonModel>> getFavorites();
}
```

### Step 5: Implement Caching Strategy

We'll use a **offline-first** strategy:

```
┌─────────────────────────────────────────────────────────┐
│             Offline-First Data Flow                      │
│                                                          │
│  1. User requests data                                   │
│         │                                                │
│         ▼                                                │
│  2. Check local cache (Hive)                            │
│         │                                                │
│         ├─ Cache Hit ──> Return cached data             │
│         │                (Show immediately)              │
│         │                                                │
│         └─ Cache Miss ──> Fetch from API                │
│                    │                                     │
│                    ▼                                     │
│             3. Network request                           │
│                    │                                     │
│                    ▼                                     │
│             4. Save to cache                             │
│                    │                                     │
│                    ▼                                     │
│             5. Return to user                            │
└─────────────────────────────────────────────────────────┘
```

Benefits:
- ✅ Instant loading from cache
- ✅ Works offline
- ✅ Reduced API calls
- ✅ Better user experience

---

## 🎨 UI Updates

### Detail Page with Favorite Button

```dart
// In PokemonDetailPage
FloatingActionButton(
  onPressed: () {
    context.read<FavoritesBloc>().add(
      ToggleFavoriteEvent(pokemon.id),
    );
  },
  child: BlocBuilder<FavoritesBloc, FavoritesState>(
    builder: (context, state) {
      final isFavorite = state is FavoritesList && 
                        state.favoriteIds.contains(pokemon.id);
      return Icon(
        isFavorite ? Icons.favorite : Icons.favorite_border,
        color: Colors.red,
      );
    },
  ),
)
```

### Favorites Page

A new page showing all favorite Pokémon:

```dart
class FavoritesPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Favorites')),
      body: BlocBuilder<FavoritesBloc, FavoritesState>(
        builder: (context, state) {
          if (state is FavoritesLoading) {
            return LoadingWidget();
          }
          if (state is FavoritesList) {
            return GridView.builder(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
              ),
              itemCount: state.favorites.length,
              itemBuilder: (context, index) {
                return PokemonCard(pokemon: state.favorites[index]);
              },
            );
          }
          return EmptyStateWidget(message: 'No favorites yet');
        },
      ),
    );
  }
}
```

---

## 🧪 Testing Strategy

### Local Data Source Tests

```dart
test('should cache pokemon list to Hive box', () async {
  // Arrange
  final pokemonList = [tPokemon1, tPokemon2];
  
  // Act
  await localDataSource.cachePokemonList(pokemonList);
  
  // Assert
  final box = Hive.box<PokemonModel>('pokemon_cache');
  expect(box.length, 2);
  expect(box.get('bulbasaur'), tPokemon1);
});

test('should return favorite pokemon when ids are stored', () async {
  // Arrange
  await localDataSource.addFavorite(1);
  await localDataSource.cachePokemonDetail(tPokemon1);
  
  // Act
  final result = await localDataSource.getFavorites();
  
  // Assert
  expect(result, [tPokemon1]);
});
```

### Use Case Tests

```dart
test('should get favorites from repository', () async {
  // Arrange
  when(() => mockRepository.getFavorites())
      .thenAnswer((_) async => Right([tPokemon1]));
  
  // Act
  final result = await usecase(NoParams());
  
  // Assert
  expect(result, Right([tPokemon1]));
  verify(() => mockRepository.getFavorites());
});
```

---

## 🎯 Benefits of This Approach

### 1. **Offline Support**
- App works without internet
- Data cached locally
- Seamless user experience

### 2. **Performance**
- Instant loading from cache
- Reduced API calls
- Lower bandwidth usage

### 3. **Clean Architecture Preserved**
- Local data source follows same pattern as remote
- Repository coordinates both sources
- Domain layer unchanged
- UI doesn't know about Hive

### 4. **User Preferences**
- Favorites persist across app restarts
- Fast access to favorite Pokémon
- No need for account/login

### 5. **Maintainability**
- Easy to add more features (e.g., notes, tags)
- Well-tested components
- Clear separation of concerns

---

## 📊 Implementation Checklist

- [ ] Add Hive packages to pubspec.yaml
- [ ] Initialize Hive in main.dart
- [ ] Create PokemonModel with HiveType annotation
- [ ] Generate type adapters with build_runner
- [ ] Create PokemonLocalDataSource interface
- [ ] Implement PokemonLocalDataSourceImpl
- [ ] Update PokemonRepository interface
- [ ] Update PokemonRepositoryImpl to use local data source
- [ ] Create Favorites use cases (4 total)
- [ ] Create FavoritesBloc with events and states
- [ ] Update DI container with new dependencies
- [ ] Add favorite button to detail page
- [ ] Create favorites list page
- [ ] Add navigation to favorites page
- [ ] Write tests for local data source
- [ ] Write tests for favorites use cases
- [ ] Write tests for FavoritesBloc
- [ ] Update README with offline support docs

---

## 🎓 Key Takeaways

1. **Hive is perfect for Flutter** - Fast, lightweight, type-safe
2. **Offline-first improves UX** - Instant loading, works anywhere
3. **Clean Architecture scales** - Easy to add new features
4. **Local data follows same pattern** - Consistent with remote data source
5. **Testing ensures quality** - Every layer gets tested

---

## 📚 Next Steps

After completing this phase, you'll have:
- ✅ Offline-first architecture
- ✅ Fast local caching
- ✅ Favorites feature
- ✅ Better user experience
- ✅ Production-ready app

Ready to implement? Let's start with adding the Hive packages! 🚀
