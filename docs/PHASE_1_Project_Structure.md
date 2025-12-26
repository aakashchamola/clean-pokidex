# PHASE 1 – Project & Folder Structure

> **Goal**: Design a folder structure that reflects Clean Architecture principles and makes testing natural.

---

## 1. The Folder Structure We'll Build

```
clean-pokidex/
├── lib/
│   ├── main.dart                          ← App entry point
│   │
│   ├── core/                              ← Shared utilities
│   │   ├── error/
│   │   │   ├── failures.dart              ← Error types
│   │   │   └── exceptions.dart            ← Exception types
│   │   ├── network/
│   │   │   └── network_info.dart          ← Check internet connection
│   │   └── usecases/
│   │       └── usecase.dart               ← Base UseCase class
│   │
│   ├── features/                          ← Feature modules
│   │   └── pokemon/                       ← Pokemon feature
│   │       │
│   │       ├── domain/                    ← DOMAIN LAYER (Pure Dart)
│   │       │   ├── entities/
│   │       │   │   └── pokemon.dart       ← Pokemon entity
│   │       │   ├── repositories/
│   │       │   │   └── pokemon_repository.dart  ← Abstract contract
│   │       │   └── usecases/
│   │       │       ├── get_pokemon_list.dart
│   │       │       └── get_pokemon_detail.dart
│   │       │
│   │       ├── data/                      ← DATA LAYER (Implementation)
│   │       │   ├── models/
│   │       │   │   └── pokemon_model.dart ← API response model
│   │       │   ├── datasources/
│   │       │   │   ├── pokemon_remote_datasource.dart  ← API calls
│   │       │   │   └── pokemon_local_datasource.dart   ← Hive cache
│   │       │   └── repositories/
│   │       │       └── pokemon_repository_impl.dart    ← Implementation
│   │       │
│   │       └── presentation/              ← PRESENTATION LAYER (UI + BLoC)
│   │           ├── bloc/
│   │           │   ├── pokemon_list/
│   │           │   │   ├── pokemon_list_bloc.dart
│   │           │   │   ├── pokemon_list_event.dart
│   │           │   │   └── pokemon_list_state.dart
│   │           │   └── pokemon_detail/
│   │           │       ├── pokemon_detail_bloc.dart
│   │           │       ├── pokemon_detail_event.dart
│   │           │       └── pokemon_detail_state.dart
│   │           ├── pages/
│   │           │   ├── pokemon_list_page.dart
│   │           │   └── pokemon_detail_page.dart
│   │           └── widgets/
│   │               ├── pokemon_card.dart
│   │               └── search_bar.dart
│   │
│   └── injection_container.dart           ← Dependency injection setup
│
└── test/                                  ← MIRRORS lib/ structure
    ├── core/
    │   └── ...
    ├── features/
    │   └── pokemon/
    │       ├── domain/
    │       │   └── usecases/
    │       │       ├── get_pokemon_list_test.dart
    │       │       └── get_pokemon_detail_test.dart
    │       ├── data/
    │       │   ├── models/
    │       │   │   └── pokemon_model_test.dart
    │       │   ├── datasources/
    │       │   │   ├── pokemon_remote_datasource_test.dart
    │       │   │   └── pokemon_local_datasource_test.dart
    │       │   └── repositories/
    │       │       └── pokemon_repository_impl_test.dart
    │       └── presentation/
    │           ├── bloc/
    │           │   ├── pokemon_list_bloc_test.dart
    │           │   └── pokemon_detail_bloc_test.dart
    │           └── pages/
    │               └── pokemon_list_page_test.dart
    │
    └── fixtures/                          ← Mock data for tests
        ├── pokemon_list.json
        └── pokemon_detail.json
```

---

## 2. Understanding the Layers (In Our Structure)

### Domain Layer (`features/pokemon/domain/`)

**What lives here:**
- ✅ **Entities**: Pure business objects (e.g., `Pokemon` class)
- ✅ **Use Cases**: Business logic (e.g., "Get Pokemon List")
- ✅ **Repository Contracts**: Abstract interfaces

**Rules:**
- ❌ NO Flutter imports (`import 'package:flutter/...'`)
- ❌ NO external packages (http, dio, hive)
- ✅ ONLY pure Dart

**Why:**
This layer is **framework-agnostic**. You could use it in a CLI app, web app, or even backend.

**Testing:**
- ✅ **Easiest to test** (no mocking external services)
- ✅ Pure Dart = fast tests
- ✅ No widget building required

---

### Data Layer (`features/pokemon/data/`)

**What lives here:**
- ✅ **Models**: Data transfer objects (convert JSON ↔ Entity)
- ✅ **Data Sources**: API calls, Hive operations
- ✅ **Repository Implementation**: Combines remote + local data

**Rules:**
- ✅ CAN import http, dio, hive
- ✅ MUST implement Domain's repository contract
- ❌ NEVER imports Presentation layer

**Why:**
This layer is **replaceable**. Switch from REST to GraphQL? Just swap the remote data source.

**Testing:**
- ⚠️ **Medium difficulty** (need to mock HTTP responses)
- ✅ Test cache fallback logic
- ✅ Test error handling

---

### Presentation Layer (`features/pokemon/presentation/`)

**What lives here:**
- ✅ **BLoC**: State management (Events → States)
- ✅ **Pages**: Full-screen widgets
- ✅ **Widgets**: Reusable UI components

**Rules:**
- ✅ CAN import Flutter
- ✅ MUST depend on Domain layer (use cases)
- ❌ NEVER imports Data layer directly

**Why:**
UI is **dumb**. It only reacts to states. BLoC handles logic.

**Testing:**
- ✅ **BLoC tests** are critical (use `bloc_test` package)
- ⚠️ **Widget tests** are optional (verify UI updates)

---

## 3. The Dependency Flow (How Files Connect)

### ASCII Flow Diagram

```
┌─────────────────────────────────────────────────────────┐
│                    PRESENTATION                         │
│                                                         │
│  pokemon_list_page.dart                                 │
│         ↓ uses                                          │
│  pokemon_list_bloc.dart                                 │
│         ↓ calls                                         │
└─────────────────────────────────────────────────────────┘
                        ↓
┌─────────────────────────────────────────────────────────┐
│                      DOMAIN                             │
│                                                         │
│  get_pokemon_list.dart (UseCase)                        │
│         ↓ depends on (abstract)                         │
│  pokemon_repository.dart (interface)                    │
│                                                         │
└─────────────────────────────────────────────────────────┘
                        ↑
                   implemented by
                        ↑
┌─────────────────────────────────────────────────────────┐
│                       DATA                              │
│                                                         │
│  pokemon_repository_impl.dart                           │
│         ↓ uses                                          │
│  pokemon_remote_datasource.dart (API)                   │
│  pokemon_local_datasource.dart (Hive)                   │
│                                                         │
└─────────────────────────────────────────────────────────┘
```

### Step-by-Step Flow (User Taps "Load Pokemon")

1. **User Action**: Taps button in `pokemon_list_page.dart`
2. **Widget**: Triggers BLoC event → `context.read<PokemonListBloc>().add(LoadPokemonList())`
3. **BLoC**: Receives event, calls use case → `getPokemonList()`
4. **Use Case**: Calls repository (abstract) → `repository.getPokemonList()`
5. **Repository Impl**: Decides strategy:
   - Try API first → `remoteDataSource.fetchPokemons()`
   - If fails, fallback → `localDataSource.getCachedPokemons()`
6. **Remote Data Source**: Makes HTTP call → `http.get('https://pokeapi.co/...')`
7. **Repository Impl**: Converts `PokemonModel` → `Pokemon` entity
8. **Use Case**: Returns entity to BLoC
9. **BLoC**: Emits new state → `PokemonListLoaded(pokemons)`
10. **Widget**: Rebuilds with new state → Shows list

**Notice**: Widget never knows about HTTP, Hive, or API details. It only knows states.

---

## 4. Why This Structure?

### Feature-Based vs Layer-Based

**❌ Layer-Based (BAD for large apps)**
```
lib/
├── blocs/
│   ├── pokemon_list_bloc.dart
│   └── pokemon_detail_bloc.dart
├── models/
│   └── pokemon.dart
├── repositories/
│   └── pokemon_repository.dart
└── pages/
    └── pokemon_list_page.dart
```
**Problem**: To add a new feature, you touch 4 different folders. Hard to delete features.

**✅ Feature-Based (GOOD)**
```
lib/
└── features/
    ├── pokemon/       ← Everything Pokemon-related
    │   ├── domain/
    │   ├── data/
    │   └── presentation/
    └── favorites/     ← Easy to add new features
        ├── domain/
        ├── data/
        └── presentation/
```
**Benefit**: To delete Pokemon feature? Delete one folder. Clean.

---

## 5. Test Folder Structure (Critical!)

### Rule: `test/` MIRRORS `lib/`

```
lib/features/pokemon/domain/usecases/get_pokemon_list.dart
test/features/pokemon/domain/usecases/get_pokemon_list_test.dart
      ↑ same path                                        ↑ _test.dart suffix
```

**Why?**
- Easy to find tests
- Scales with codebase
- CI/CD tools expect this structure

### Test File Naming Convention

```
✅ get_pokemon_list_test.dart
✅ pokemon_repository_impl_test.dart
✅ pokemon_list_bloc_test.dart

❌ test_get_pokemon_list.dart  (wrong prefix)
❌ get_pokemon_list.test.dart  (wrong suffix)
```

### Fixtures (Mock Data)

```
test/fixtures/
├── pokemon_list.json         ← Mock API response
└── pokemon_detail.json       ← Mock detail response
```

**Why?**
- Reuse same mock data across tests
- Easy to update when API changes
- Tests are more readable

---

## 6. Core Folder (`lib/core/`)

### What Goes Here?

**Shared code** used by multiple features:

```
core/
├── error/
│   ├── failures.dart       ← Failure types (ServerFailure, CacheFailure)
│   └── exceptions.dart     ← Exception types (ServerException, CacheException)
├── network/
│   └── network_info.dart   ← Check if device has internet
└── usecases/
    └── usecase.dart        ← Base class for all use cases
```

### Example: `usecase.dart` (Base Class)

```dart
// This is a template ALL use cases will follow
abstract class UseCase<Type, Params> {
  Future<Type> call(Params params);
}

// Usage:
class GetPokemonList extends UseCase<List<Pokemon>, NoParams> {
  @override
  Future<List<Pokemon>> call(NoParams params) {
    // implementation
  }
}
```

**Why?**
- Consistency: All use cases have the same shape
- Testability: Easy to mock

---

## 7. Dependency Injection (`injection_container.dart`)

### What Is This File?

**One place** to wire up all dependencies.

```dart
// injection_container.dart
final sl = GetIt.instance; // Service Locator

void init() {
  // BLoCs
  sl.registerFactory(() => PokemonListBloc(getPokemonList: sl()));
  
  // Use Cases
  sl.registerLazySingleton(() => GetPokemonList(repository: sl()));
  
  // Repositories
  sl.registerLazySingleton<PokemonRepository>(
    () => PokemonRepositoryImpl(remoteDataSource: sl(), localDataSource: sl())
  );
  
  // Data Sources
  sl.registerLazySingleton<PokemonRemoteDataSource>(
    () => PokemonRemoteDataSourceImpl(client: sl())
  );
  
  // External
  sl.registerLazySingleton(() => http.Client());
}
```

**Why?**
- ✅ Easy to swap implementations (e.g., mock repository in tests)
- ✅ All dependencies in one place
- ✅ Interview-friendly (shows DI knowledge)

---

## 8. What Tests Go Where?

### Domain Layer Tests

**File**: `test/features/pokemon/domain/usecases/get_pokemon_list_test.dart`

**What we test:**
- ✅ Use case calls repository correctly
- ✅ Use case returns correct data

**What we DON'T test:**
- ❌ How repository fetches data (that's Data layer's job)

**Difficulty**: ⭐ (Easiest)

---

### Data Layer Tests

**File**: `test/features/pokemon/data/repositories/pokemon_repository_impl_test.dart`

**What we test:**
- ✅ Repository tries remote source first
- ✅ If remote fails, falls back to local cache
- ✅ Model → Entity conversion works
- ✅ Error handling

**Difficulty**: ⭐⭐ (Need to mock HTTP)

---

### Presentation Layer Tests (BLoC)

**File**: `test/features/pokemon/presentation/bloc/pokemon_list_bloc_test.dart`

**What we test:**
- ✅ Given event `LoadPokemonList`, expect states: `[Loading, Loaded]`
- ✅ Given event `LoadPokemonList`, if error, expect: `[Loading, Error]`

**Difficulty**: ⭐⭐ (Use `bloc_test` package)

---

### Widget Tests

**File**: `test/features/pokemon/presentation/pages/pokemon_list_page_test.dart`

**What we test:**
- ✅ When state is `Loading`, show `CircularProgressIndicator`
- ✅ When state is `Loaded`, show `ListView`
- ✅ When state is `Error`, show error message

**Difficulty**: ⭐⭐⭐ (Need to mock BLoC)

---

## 9. Common Questions

### Q: Why split `entities` and `models`?

**A:** 
- **Entity** = Business object (e.g., `Pokemon` with `name`, `id`, `abilities`)
- **Model** = Data transfer object (knows how to parse JSON)

Example:
```dart
// Domain layer (Entity)
class Pokemon {
  final int id;
  final String name;
  
  Pokemon({required this.id, required this.name});
}

// Data layer (Model)
class PokemonModel extends Pokemon {
  PokemonModel({required super.id, required super.name});
  
  factory PokemonModel.fromJson(Map<String, dynamic> json) {
    return PokemonModel(
      id: json['id'],
      name: json['name'],
    );
  }
}
```

**Why separate?**
- API changes? Only modify `PokemonModel`
- Entity stays stable → Domain layer unaffected

---

### Q: Why `repositories/` in both `domain/` and `data/`?

**A:**
- **Domain**: Abstract contract (`abstract class PokemonRepository`)
- **Data**: Concrete implementation (`class PokemonRepositoryImpl implements PokemonRepository`)

This is **Dependency Inversion** in action.

---

### Q: Do I HAVE to follow this structure?

**A:** For interviews? **YES.**

This structure shows:
- ✅ You understand Clean Architecture
- ✅ You think about testability
- ✅ You can scale apps

---

## 10. Layers at a Glance (Quick Reference)

| Layer | Imports Allowed | Testing Difficulty | Example Files |
|-------|----------------|-------------------|---------------|
| **Domain** | Pure Dart only | ⭐ Easy | `pokemon.dart`, `get_pokemon_list.dart` |
| **Data** | http, dio, hive | ⭐⭐ Medium | `pokemon_repository_impl.dart`, `pokemon_remote_datasource.dart` |
| **Presentation** | Flutter, bloc | ⭐⭐ Medium (BLoC), ⭐⭐⭐ Hard (Widgets) | `pokemon_list_bloc.dart`, `pokemon_list_page.dart` |

---

## 11. Folder Creation Checklist

Before Phase 2, we'll create:

```bash
lib/
├── core/
│   ├── error/
│   ├── network/
│   └── usecases/
└── features/
    └── pokemon/
        ├── domain/
        │   ├── entities/
        │   ├── repositories/
        │   └── usecases/
        ├── data/
        │   ├── models/
        │   ├── datasources/
        │   └── repositories/
        └── presentation/
            ├── bloc/
            ├── pages/
            └── widgets/

test/
├── fixtures/
└── features/
    └── pokemon/
        ├── domain/
        ├── data/
        └── presentation/
```

---

## 12. Key Takeaways

### Structure Principles

1. **Feature-based folders** (not layer-based)
2. **Test folder mirrors lib folder**
3. **Domain layer = pure Dart** (no external dependencies)
4. **Data layer = implementation details** (API, cache)
5. **Presentation layer = UI + state management**

### Dependency Flow

```
Presentation (uses) → Domain (defines) ← Data (implements)
```

### Testing Strategy

- **Most tests**: Domain layer (fast, easy)
- **Medium tests**: Data + BLoC (need mocks)
- **Fewest tests**: Widgets (slow, brittle)

---

## 13. Next Steps

**Before Phase 2**, make sure you understand:

1. Why we split features into `domain/`, `data/`, `presentation/`
2. Why test folder mirrors lib folder
3. The difference between Entity and Model
4. Where each type of test goes

**Mental Exercise**:
- If I add a "Favorites" feature, where do I create folders?
- If I test `GetPokemonList` use case, where does the test file go?

**Answer**:
1. `lib/features/favorites/domain/`, `data/`, `presentation/`
2. `test/features/pokemon/domain/usecases/get_pokemon_list_test.dart`

---

## Ready for Phase 2?

Confirm and we'll move to:

**PHASE 2 – Domain Layer (Unit Tests First)**

We'll:
1. Create the folder structure
2. Write documentation explaining Domain layer
3. Write tests FIRST (TDD approach)
4. Then write the actual code

This is where testing clicks!
