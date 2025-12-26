# PHASE 2 – Domain Layer (Unit Tests First)

> **Goal**: Build the heart of Clean Architecture—pure business logic that's easy to test.

---

## 1. What Is the Domain Layer?

### The Core Idea

The Domain Layer is the **HEART** of your app. It contains:

1. **Entities** – Business objects (e.g., `Pokemon`)
2. **Use Cases** – Actions users can perform (e.g., "Get Pokemon List")
3. **Repository Contracts** – Interfaces (the "what", not the "how")

### The Golden Rule

**Domain Layer = ZERO external dependencies**

```dart
// ✅ ALLOWED
import 'package:equatable/equatable.dart';  // For value comparison
import 'package:dartz/dartz.dart';          // For Either (success/failure)

// ❌ NOT ALLOWED
import 'package:flutter/material.dart';     // No Flutter!
import 'package:http/http.dart';            // No networking!
import 'package:hive/hive.dart';            // No storage!
```

**Why?**
- You could use this layer in a **CLI app**, **web backend**, or **different UI framework**
- Tests run **fast** (no widget building, no HTTP mocking)
- Business logic is **isolated** from implementation details

---

## 2. Understanding Entities

### What Is an Entity?

An **Entity** is a business object that represents something meaningful in your domain.

For Pokemon app:
- `Pokemon` entity represents a Pokemon creature
- It has properties like `id`, `name`, `abilities`, `baseExperience`

### Entity vs Model (Critical Difference)

```
┌─────────────────────────────────────────────────┐
│               ENTITY (Domain)                   │
│  • Business object                              │
│  • Knows nothing about JSON                     │
│  • Stable (rarely changes)                      │
│  • Example: Pokemon(id, name, abilities)        │
└─────────────────────────────────────────────────┘
                       vs
┌─────────────────────────────────────────────────┐
│               MODEL (Data)                      │
│  • Data transfer object                         │
│  • Knows how to parse JSON                      │
│  • Changes when API changes                     │
│  • Example: PokemonModel.fromJson(...)          │
└─────────────────────────────────────────────────┘
```

### Example: Entity

```dart
// Domain layer
class Pokemon {
  final int id;
  final String name;
  final List<String> abilities;
  final int baseExperience;

  Pokemon({
    required this.id,
    required this.name,
    required this.abilities,
    required this.baseExperience,
  });
}
```

**Notice**: No `fromJson`, no JSON logic. Just pure business properties.

---

## 3. Understanding Use Cases

### What Is a Use Case?

A **Use Case** represents **ONE action** a user can perform.

Examples:
- `GetPokemonList` – Fetch list of Pokemon
- `GetPokemonDetail` – Get details of one Pokemon
- `SearchPokemon` – Search by name
- `ToggleFavorite` – Add/remove from favorites

### The Use Case Pattern

Every use case follows this structure:

```dart
class GetPokemonList {
  final PokemonRepository repository;  // ← Depends on abstract interface

  GetPokemonList(this.repository);

  Future<List<Pokemon>> call() async {
    return await repository.getPokemonList();
  }
}
```

**Key Points:**
1. Takes repository in constructor (Dependency Injection)
2. Has ONE method: `call()` (so you can use it like a function)
3. Returns business objects (Entities), not Models

---

## 4. Understanding Repository Contracts

### What Is a Repository?

A **Repository** is an **abstraction** that says:

> "I need a way to get Pokemon data. I don't care HOW (API, cache, database)."

### The Interface (Abstract Class)

```dart
// Domain layer (abstract)
abstract class PokemonRepository {
  Future<List<Pokemon>> getPokemonList({int limit, int offset});
  Future<Pokemon> getPokemonDetail(String name);
}
```

**This is just a contract.** No implementation.

### Why Abstract?

```
┌──────────────────────────────────────────────────┐
│  Use Case                                        │
│  "I need to get Pokemon list"                    │
│      ↓ depends on                                │
│  PokemonRepository (abstract)                    │
│  "Someone will implement this"                   │
└──────────────────────────────────────────────────┘
                    ↑
                implemented by
                    ↑
┌──────────────────────────────────────────────────┐
│  PokemonRepositoryImpl (Data layer)              │
│  "I'll get it from API and cache in Hive"       │
└──────────────────────────────────────────────────┘
```

**Benefit for Testing:**
- In tests, we provide a **FAKE** implementation (mock)
- Use Case doesn't know the difference
- We test business logic in isolation

---

## 5. Error Handling (Failures vs Exceptions)

### The Problem

```dart
// ❌ BAD: What if this throws an exception?
Future<List<Pokemon>> getPokemonList() async {
  return await repository.getPokemonList();  // Might throw!
}
```

### The Solution: Either Type

We use `Either<Failure, Success>` from the `dartz` package:

```dart
import 'package:dartz/dartz.dart';

Future<Either<Failure, List<Pokemon>>> getPokemonList() async {
  try {
    final pokemons = await repository.getPokemonList();
    return Right(pokemons);  // Success
  } catch (e) {
    return Left(ServerFailure());  // Failure
  }
}
```

**What is `Either`?**
- It's a type that can be **EITHER** a failure **OR** a success
- `Left` = Failure
- `Right` = Success (think "right" = "correct")

### Failure Types

```dart
// lib/core/error/failures.dart
abstract class Failure {}

class ServerFailure extends Failure {}
class CacheFailure extends Failure {}
class NetworkFailure extends Failure {}
```

**Why separate Failure types?**
- UI can show different messages for different failures
- Easy to test specific error scenarios

---

## 6. Testing Philosophy (READ THIS CAREFULLY)

### What We Test in Domain Layer

✅ **DO TEST:**
- Use case calls repository correctly
- Use case handles errors correctly
- Business logic (if any)

❌ **DON'T TEST:**
- How repository fetches data (that's Data layer's job)
- JSON parsing (that's Model's job)
- UI updates (that's Presentation layer's job)

### Why Unit Tests Are Easy Here

```dart
// This is what we're testing:
class GetPokemonList {
  final PokemonRepository repository;

  Future<List<Pokemon>> call() {
    return repository.getPokemonList();
  }
}
```

**Questions we answer in tests:**
1. Does `call()` actually call `repository.getPokemonList()`?
2. Does it return the correct data?

That's it. Simple.

---

## 7. Your First Test (Anatomy Explained)

### Test Structure (The AAA Pattern)

Every test follows:
1. **Arrange** – Set up test data and mocks
2. **Act** – Execute the code being tested
3. **Assert** – Verify the result

### Example Test (Line-by-Line)

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

// 1️⃣ ARRANGE: Create a mock repository
class MockPokemonRepository extends Mock implements PokemonRepository {}

void main() {
  // 2️⃣ Variables we'll use in tests
  late GetPokemonList usecase;
  late MockPokemonRepository mockRepository;

  // 3️⃣ setUp runs BEFORE each test
  setUp(() {
    mockRepository = MockPokemonRepository();
    usecase = GetPokemonList(mockRepository);
  });

  // 4️⃣ Define test data
  final tPokemonList = [
    Pokemon(id: 1, name: 'bulbasaur', abilities: ['overgrow'], baseExperience: 64),
    Pokemon(id: 2, name: 'ivysaur', abilities: ['overgrow'], baseExperience: 142),
  ];

  // 5️⃣ THE ACTUAL TEST
  test('should get pokemon list from repository', () async {
    // ARRANGE: Tell mock what to return
    when(() => mockRepository.getPokemonList())
        .thenAnswer((_) async => tPokemonList);

    // ACT: Call the use case
    final result = await usecase.call();

    // ASSERT: Verify results
    expect(result, tPokemonList);
    verify(() => mockRepository.getPokemonList()).called(1);
  });
}
```

### Breaking Down Each Part

#### 1️⃣ Mock Repository
```dart
class MockPokemonRepository extends Mock implements PokemonRepository {}
```
**What is this?**
- A **FAKE** implementation of `PokemonRepository`
- We control what it returns
- We verify it was called correctly

**Why?**
- We're testing the Use Case, NOT the repository
- We don't want real API calls in unit tests

#### 2️⃣ Variables
```dart
late GetPokemonList usecase;
late MockPokemonRepository mockRepository;
```
**What is `late`?**
- "I'll initialize this later (in `setUp`), but I promise it will be ready before tests run"

#### 3️⃣ setUp
```dart
setUp(() {
  mockRepository = MockPokemonRepository();
  usecase = GetPokemonList(mockRepository);
});
```
**What does this do?**
- Runs **before every test**
- Creates fresh instances (no shared state between tests)

#### 4️⃣ Test Data
```dart
final tPokemonList = [
  Pokemon(id: 1, name: 'bulbasaur', ...),
];
```
**Convention**: Prefix test data with `t` (e.g., `tPokemonList`, `tPokemon`)

#### 5️⃣ The Test
```dart
test('should get pokemon list from repository', () async {
```
**Parts:**
- `test()` function from `flutter_test`
- First arg: Test description (should read like plain English)
- Second arg: The test function (marked `async` because we await)

#### 6️⃣ Arrange (Mock Setup)
```dart
when(() => mockRepository.getPokemonList())
    .thenAnswer((_) async => tPokemonList);
```
**Translation:**
- "When someone calls `mockRepository.getPokemonList()`"
- "Then answer with `tPokemonList`"

**Why `thenAnswer` not `thenReturn`?**
- `thenAnswer` is for `Future` (async)
- `thenReturn` is for synchronous values

#### 7️⃣ Act
```dart
final result = await usecase.call();
```
**This is what we're testing!**
- Call the use case
- Store the result

#### 8️⃣ Assert (Verification)
```dart
expect(result, tPokemonList);
verify(() => mockRepository.getPokemonList()).called(1);
```
**Two things we verify:**
1. `expect(result, tPokemonList)` – "Did we get the right data?"
2. `verify(...).called(1)` – "Was repository called exactly once?"

---

## 8. Testing Tools Explained (From Zero)

### flutter_test

```dart
import 'package:flutter_test/flutter_test.dart';
```

**What it provides:**
- `test()` – Define a test
- `expect()` – Assert expectations
- `setUp()` – Run code before each test
- `group()` – Organize related tests

### mocktail

```dart
import 'package:mocktail/mocktail.dart';
```

**What it provides:**
- `Mock` – Create fake implementations
- `when()` – Define mock behavior
- `verify()` – Check if methods were called
- `any()` – Match any argument

**Why mocktail over mockito?**
- No code generation (simpler for beginners)
- Null-safety friendly
- Cleaner syntax

---

## 9. Common Test Patterns

### Pattern 1: Test Success Path

```dart
test('should return pokemon list when call is successful', () async {
  // Arrange
  when(() => mockRepository.getPokemonList())
      .thenAnswer((_) async => tPokemonList);

  // Act
  final result = await usecase.call();

  // Assert
  expect(result, tPokemonList);
});
```

### Pattern 2: Test Error Path

```dart
test('should return ServerFailure when repository throws exception', () async {
  // Arrange
  when(() => mockRepository.getPokemonList())
      .thenThrow(ServerException());

  // Act
  final result = await usecase.call();

  // Assert
  expect(result, Left(ServerFailure()));
});
```

### Pattern 3: Verify Method Calls

```dart
test('should call repository.getPokemonList()', () async {
  // Arrange
  when(() => mockRepository.getPokemonList())
      .thenAnswer((_) async => tPokemonList);

  // Act
  await usecase.call();

  // Assert
  verify(() => mockRepository.getPokemonList()).called(1);
  verifyNoMoreInteractions(mockRepository);
});
```

---

## 10. What NOT to Test (Beginner Mistakes)

### ❌ Don't Test Framework Code

```dart
// ❌ BAD: Testing List behavior
test('should add pokemon to list', () {
  final list = <Pokemon>[];
  list.add(pokemon);
  expect(list.length, 1);  // This tests Dart's List, not YOUR code
});
```

### ❌ Don't Test Implementation Details

```dart
// ❌ BAD: Testing internal variables
test('should set _isLoading to true', () {
  // Don't test private variables
});
```

### ❌ Don't Test Multiple Things in One Test

```dart
// ❌ BAD: Testing too much
test('should do everything', () {
  // Tests loading, success, error, caching...
  // Split into separate tests!
});
```

### ✅ DO Test Behavior

```dart
// ✅ GOOD: Testing observable behavior
test('should return pokemon list when repository call succeeds', () {
  // Clear, focused, tests ONE thing
});
```

---

## 11. Running Tests (Commands)

### Run All Tests
```bash
flutter test
```

### Run Specific Test File
```bash
flutter test test/features/pokemon/domain/usecases/get_pokemon_list_test.dart
```

### Run Tests with Coverage
```bash
flutter test --coverage
```

### Watch Mode (Re-run on file changes)
```bash
flutter test --watch
```

---

## 12. Reading Test Output

### Successful Test
```
00:02 +1: should get pokemon list from repository
```
- `00:02` – Time taken
- `+1` – 1 test passed
- Green checkmark (in terminal with colors)

### Failed Test
```
00:02 +0 -1: should get pokemon list from repository [E]
  Expected: [Pokemon(id: 1, name: 'bulbasaur')]
  Actual: [Pokemon(id: 2, name: 'ivysaur')]
```
- `-1` – 1 test failed
- Shows what was expected vs actual

### Test Coverage
```
lib/features/pokemon/domain/usecases/get_pokemon_list.dart: 100%
```
- 100% = All lines were executed during tests

---

## 13. The Files We'll Create

### Domain Layer Files

```
lib/features/pokemon/domain/
├── entities/
│   └── pokemon.dart                    ← Business object
├── repositories/
│   └── pokemon_repository.dart         ← Abstract interface
└── usecases/
    ├── get_pokemon_list.dart           ← Use case 1
    └── get_pokemon_detail.dart         ← Use case 2
```

### Test Files

```
test/features/pokemon/domain/usecases/
├── get_pokemon_list_test.dart          ← Tests for use case 1
└── get_pokemon_detail_test.dart        ← Tests for use case 2
```

### Supporting Files

```
lib/core/
├── error/
│   └── failures.dart                   ← Failure types
└── usecases/
    └── usecase.dart                    ← Base class
```

---

## 14. Test-Driven Development (TDD) Workflow

We'll follow **RED → GREEN → REFACTOR**:

### 🔴 RED: Write a failing test

```dart
test('should get pokemon list from repository', () async {
  // ... test code ...
  expect(result, tPokemonList);
});
```

Run test → **FAILS** (because `GetPokemonList` doesn't exist yet)

### 🟢 GREEN: Write minimal code to pass

```dart
class GetPokemonList {
  final PokemonRepository repository;
  
  Future<List<Pokemon>> call() {
    return repository.getPokemonList();
  }
}
```

Run test → **PASSES**

### 🔵 REFACTOR: Improve code (if needed)

Clean up, add documentation, etc. Tests still pass.

---

## 15. Key Concepts Summary

### Domain Layer Rules

1. **Pure Dart only** (no Flutter, http, hive)
2. **Entities** = Business objects
3. **Use Cases** = User actions
4. **Repositories** = Abstract interfaces
5. **Failures** = Error types (not exceptions)

### Testing Rules

1. **Test behavior, not implementation**
2. **One test = One expectation**
3. **Mock dependencies**
4. **AAA pattern** (Arrange, Act, Assert)
5. **Run tests often**

### Why This Matters

| Without Tests | With Tests |
|--------------|------------|
| "Trust me, it works" | "Here's proof" |
| Break code easily | Catch regressions |
| Fear refactoring | Refactor confidently |
| Junior-level | Senior-level |

---

## 16. Common Beginner Questions

### Q: Why mock the repository?

**A:** Because we're testing the **use case**, not the repository.

If we use a real repository:
- Tests become slow (real API calls)
- Tests become flaky (network issues)
- We're testing TWO things (use case + repository)

### Q: What is `when()` doing?

**A:** Telling the mock: "When this method is called, return this value."

```dart
when(() => mock.method()).thenAnswer((_) async => value);
//      ↑ when this          ↑ return this
```

### Q: What is `verify()` doing?

**A:** Checking that a method was called.

```dart
verify(() => mock.method()).called(1);
//      ↑ check this was called once
```

### Q: Can I skip tests?

**A:** In interviews? **Absolutely not.** Tests show you're senior-level.

---

## 17. Next Steps (What We'll Do)

### Step 1: Create Core Files
- `failures.dart`
- `usecase.dart` (base class)

### Step 2: Create Entity
- `pokemon.dart`

### Step 3: Create Repository Contract
- `pokemon_repository.dart` (abstract)

### Step 4: Write Tests FIRST (TDD)
- `get_pokemon_list_test.dart`
- `get_pokemon_detail_test.dart`

### Step 5: Write Use Cases (to pass tests)
- `get_pokemon_list.dart`
- `get_pokemon_detail.dart`

### Step 6: Run Tests
- See them pass
- Celebrate 🎉

---

## 18. Mental Model Check

Before we code, answer these:

1. **What is a Use Case?**
   - A: An action a user can perform

2. **What does a Use Case depend on?**
   - A: Abstract repository interface

3. **Why mock the repository in tests?**
   - A: To test use case in isolation

4. **What does `when()` do?**
   - A: Defines mock behavior

5. **What does `verify()` do?**
   - A: Checks method was called

**If you can answer these, you're ready to code!**

---

## Ready to Write Code?

In the next steps, I'll:

1. Create the actual files
2. Write tests FIRST (you'll see them fail)
3. Write production code (you'll see tests pass)
4. Explain every single line

This is where testing becomes second nature.

**Confirm when ready to proceed!**
