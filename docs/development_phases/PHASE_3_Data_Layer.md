# PHASE 3 – Data Layer (Implementation)

> **Goal**: Implement the repository, connect to the API, and add caching with Hive.

---

## 1. What Is the Data Layer?

The **Data Layer** is where we implement the promises made by the Domain layer.

**Recall from Domain:**
```dart
abstract class PokemonRepository {
  Future<List<Pokemon>> getPokemonList();  // ← Just a promise
}
```

**Now in Data Layer:**
```dart
class PokemonRepositoryImpl implements PokemonRepository {
  @override
  Future<List<Pokemon>> getPokemonList() {
    // ACTUAL implementation with API + cache
  }
}
```

---

## 2. Data Layer Structure

```
data/
├── models/              ← DTOs (Data Transfer Objects)
│   └── pokemon_model.dart
├── datasources/         ← Where data comes from
│   ├── pokemon_remote_datasource.dart   (API)
│   └── pokemon_local_datasource.dart    (Hive)
└── repositories/        ← Combines remote + local
    └── pokemon_repository_impl.dart
```

---

## 3. Model vs Entity (The Key Difference)

### Entity (Domain)
```dart
class Pokemon {
  final int id;
  final String name;
  // Pure business object, no JSON knowledge
}
```

### Model (Data)
```dart
class PokemonModel extends Pokemon {
  PokemonModel({required super.id, required super.name});
  
  // Knows how to parse JSON
  factory PokemonModel.fromJson(Map<String, dynamic> json) {
    return PokemonModel(
      id: json['id'],
      name: json['name'],
    );
  }
  
  // Knows how to convert to JSON
  Map<String, dynamic> toJson() {
    return {'id': id, 'name': name};
  }
}
```

**Why separate?**
- API changes? Only update `PokemonModel`
- Entity stays stable
- Domain layer unaffected

---

## 4. Data Sources Pattern

### Remote Data Source (API)
```dart
abstract class PokemonRemoteDataSource {
  Future<List<PokemonModel>> fetchPokemonList(int limit, int offset);
  Future<PokemonModel> fetchPokemonDetail(String name);
}
```

### Local Data Source (Hive)
```dart
abstract class PokemonLocalDataSource {
  Future<void> cachePokemonList(List<PokemonModel> pokemons);
  Future<List<PokemonModel>> getCachedPokemonList();
  Future<void> cachePokemonDetail(PokemonModel pokemon);
  Future<PokemonModel> getCachedPokemonDetail(String name);
}
```

---

## 5. Repository Implementation Strategy

```dart
class PokemonRepositoryImpl implements PokemonRepository {
  final PokemonRemoteDataSource remoteDataSource;
  final PokemonLocalDataSource localDataSource;

  @override
  Future<List<Pokemon>> getPokemonList() async {
    try {
      // 1. Try to fetch from API
      final remotePokemons = await remoteDataSource.fetchPokemonList(20, 0);
      
      // 2. Cache the result
      await localDataSource.cachePokemonList(remotePokemons);
      
      // 3. Return as entities
      return remotePokemons;
    } catch (e) {
      // 4. If API fails, fallback to cache
      return await localDataSource.getCachedPokemonList();
    }
  }
}
```

**Strategy:**
1. **Try remote first** (fresh data)
2. **Cache it** (for offline)
3. **Fallback to cache if remote fails**

---

## 6. Exception Handling

```dart
// lib/core/error/exceptions.dart
class ServerException implements Exception {}
class CacheException implements Exception {}
```

**Exceptions → Failures:**
- **Exception**: Thrown by Data layer (technical error)
- **Failure**: Returned to Presentation layer (user-friendly)

---

## 7. Testing Strategy

### What We Test:

✅ **Model:**
- JSON → Model parsing
- Model → JSON serialization
- Model → Entity conversion

✅ **Remote Data Source:**
- Makes correct HTTP requests
- Handles 200 responses
- Throws exception on errors

✅ **Local Data Source:**
- Caches data correctly
- Retrieves cached data
- Throws exception when no cache

✅ **Repository:**
- Tries remote first
- Caches on success
- Falls back to local on failure
- Converts models to entities

---

## 8. The Files We'll Create

### Production Code
```
lib/features/pokemon/data/
├── models/
│   └── pokemon_model.dart
├── datasources/
│   ├── pokemon_remote_datasource.dart
│   └── pokemon_local_datasource.dart
└── repositories/
    └── pokemon_repository_impl.dart

lib/core/error/
└── exceptions.dart
```

### Tests
```
test/features/pokemon/data/
├── models/
│   └── pokemon_model_test.dart
├── datasources/
│   ├── pokemon_remote_datasource_test.dart
│   └── pokemon_local_datasource_test.dart
└── repositories/
    └── pokemon_repository_impl_test.dart

test/fixtures/
├── pokemon_list_response.json
└── pokemon_detail_response.json
```

---

## 9. Key Concepts

### Dependency Injection in Repository
```dart
class PokemonRepositoryImpl {
  final PokemonRemoteDataSource remoteDataSource;
  final PokemonLocalDataSource localDataSource;
  
  PokemonRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
  });
}
```

**Why?**
- Easy to swap implementations
- Easy to mock in tests
- Follows SOLID principles

### Model Extending Entity
```dart
class PokemonModel extends Pokemon {
  // Inherits all properties from Pokemon
  // Adds JSON parsing logic
}
```

**Benefit:** PokemonModel **IS A** Pokemon, so repository can return it as a Pokemon entity.

---

Ready to write the code! Let's start.
