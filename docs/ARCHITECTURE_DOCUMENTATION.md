# Architecture Documentation - Part 1: Clean Architecture Fundamentals

## 📚 Table of Contents
- [What is Clean Architecture?](#what-is-clean-architecture)
- [The Problem Clean Architecture Solves](#the-problem-clean-architecture-solves)
- [The Three Layers](#the-three-layers)
- [The Dependency Rule](#the-dependency-rule)
- [Entities vs Models](#entities-vs-models)
- [Real-World Example](#real-world-example)

---

## 🎯 What is Clean Architecture?

**Clean Architecture** is a software design philosophy created by Robert C. Martin (Uncle Bob) that separates the concerns of a software system into distinct layers, making the codebase:

- **Independent of Frameworks**: Your business logic doesn't depend on Flutter, Angular, or any specific framework
- **Testable**: Business rules can be tested without UI, database, web server, or external dependencies
- **Independent of UI**: The UI can change without changing the business logic
- **Independent of Database**: You can swap MongoDB for SQL, Hive for SharedPreferences, without affecting business logic
- **Independent of External Services**: Your business logic doesn't know or care about the outside world

### The Core Principle

> **"Source code dependencies must point only inward, toward higher-level policies."**

This means:
- **Inner layers** should NOT know about **outer layers**
- **Outer layers** CAN depend on **inner layers**
- Business logic is at the center, isolated from implementation details

---

## 🤔 The Problem Clean Architecture Solves

### Traditional "Spaghetti" Architecture

```dart
// ❌ BAD: Everything mixed together
class PokemonListPage extends StatefulWidget {
  @override
  _PokemonListPageState createState() => _PokemonListPageState();
}

class _PokemonListPageState extends State<PokemonListPage> {
  List<Pokemon> pokemonList = [];
  bool isLoading = false;
  
  @override
  void initState() {
    super.initState();
    fetchPokemon();
  }
  
  // UI knows about HTTP!
  Future<void> fetchPokemon() async {
    setState(() => isLoading = true);
    
    // Business logic mixed with UI
    final response = await http.get(
      Uri.parse('https://pokeapi.co/api/v2/pokemon'),
    );
    
    // JSON parsing in UI
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      setState(() {
        pokemonList = (data['results'] as List)
            .map((json) => Pokemon.fromJson(json))
            .toList();
        isLoading = false;
      });
    } else {
      // Error handling in UI
      setState(() => isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load Pokemon')),
      );
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: isLoading
          ? CircularProgressIndicator()
          : ListView.builder(
              itemCount: pokemonList.length,
              itemBuilder: (context, index) {
                return ListTile(title: Text(pokemonList[index].name));
              },
            ),
    );
  }
}
```

### Problems with This Approach:

1. **Impossible to Test Business Logic**: Can't test data fetching without building widgets
2. **Tight Coupling**: Changing API structure requires changing UI code
3. **No Offline Support**: Adding cache means rewriting the entire page
4. **Cannot Reuse Logic**: Want the same data in another screen? Copy-paste everything
5. **Hard to Maintain**: One change breaks multiple things
6. **No Error Recovery**: Limited error handling options
7. **Framework Dependent**: Tied to Flutter, can't port to web/backend

---

## 🏗️ The Three Layers

Clean Architecture organizes code into three distinct layers, each with specific responsibilities:

```
┌─────────────────────────────────────────────────────────┐
│               PRESENTATION LAYER                         │
│                  (Frameworks & Drivers)                  │
│   ┌─────────────────────────────────────────────┐       │
│   │  UI, Widgets, Pages, State Management       │       │
│   │  BLoC, Events, States, ViewModels           │       │
│   └─────────────────────────────────────────────┘       │
│                        │                                 │
│                        │ depends on                      │
│                        ▼                                 │
├─────────────────────────────────────────────────────────┤
│                  DOMAIN LAYER                            │
│                 (Business Logic)                         │
│   ┌─────────────────────────────────────────────┐       │
│   │  Entities, Use Cases, Repository Interfaces │       │
│   │  Pure Business Rules (No Dependencies)      │       │
│   └─────────────────────────────────────────────┘       │
│                        ▲                                 │
│                        │ implements                      │
│                        │                                 │
├─────────────────────────────────────────────────────────┤
│                   DATA LAYER                             │
│              (Data Sources & Implementations)            │
│   ┌─────────────────────────────────────────────┐       │
│   │  Models, Repository Implementations          │       │
│   │  API Clients, Local Storage, Cache           │       │
│   │  Network, Database, File System              │       │
│   └─────────────────────────────────────────────┘       │
└─────────────────────────────────────────────────────────┘
```

### Layer 1: Domain Layer (The Core)

**Location**: `lib/features/*/domain/`

**Contains**:
- **Entities**: Core business objects (pure Dart classes)
- **Use Cases**: Application-specific business rules
- **Repository Interfaces**: Contracts for data access (not implementations!)

**Characteristics**:
- ✅ Has ZERO external dependencies (no Flutter, no http, no Hive)
- ✅ Pure Dart code only
- ✅ Most stable layer (rarely changes)
- ✅ Can be tested with pure Dart tests
- ✅ Can be reused across platforms (Flutter, web, CLI, backend)

**Example - Entity**:
```dart
// ✅ GOOD: Pure Dart, no dependencies
class User {
  final String id;
  final String name;
  final String email;
  final DateTime createdAt;
  
  User({
    required this.id,
    required this.name,
    required this.email,
    required this.createdAt,
  });
  
  // Business logic can live here
  bool get isVerified => email.isNotEmpty;
  
  int get accountAgeInDays {
    return DateTime.now().difference(createdAt).inDays;
  }
}
```

**Example - Repository Interface**:
```dart
// ✅ GOOD: Abstract contract, no implementation details
abstract class UserRepository {
  Future<User> getUser(String id);
  Future<List<User>> getAllUsers();
  Future<void> createUser(User user);
  Future<void> deleteUser(String id);
}
```

**Example - Use Case**:
```dart
// ✅ GOOD: Single responsibility, reusable business logic
class GetUserProfile {
  final UserRepository repository;
  
  GetUserProfile(this.repository);
  
  Future<User> call(String userId) async {
    final user = await repository.getUser(userId);
    
    // Business logic: users must be verified to view profile
    if (!user.isVerified) {
      throw UnverifiedUserException();
    }
    
    return user;
  }
}
```

---

### Layer 2: Data Layer (Implementation Details)

**Location**: `lib/features/*/data/`

**Contains**:
- **Models**: Data transfer objects with JSON/DB serialization
- **Repository Implementations**: Concrete implementations of repository interfaces
- **Data Sources**: API clients, database handlers, local storage

**Characteristics**:
- ✅ Depends on Domain layer
- ✅ Contains framework-specific code (http, Hive, SQLite, etc.)
- ✅ Handles data transformation (JSON ↔ Entity)
- ✅ Deals with external systems (APIs, databases, files)
- ✅ Can be swapped without affecting domain

**Example - Model**:
```dart
// ✅ GOOD: Extends entity, adds serialization
class UserModel extends User {
  UserModel({
    required String id,
    required String name,
    required String email,
    required DateTime createdAt,
  }) : super(id: id, name: name, email: email, createdAt: createdAt);
  
  // Knows about JSON structure (implementation detail)
  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'],
      name: json['name'],
      email: json['email'],
      createdAt: DateTime.parse(json['created_at']),
    );
  }
  
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
```

**Example - Data Source**:
```dart
// ✅ GOOD: Handles API communication
abstract class UserRemoteDataSource {
  Future<UserModel> getUser(String id);
  Future<List<UserModel>> getAllUsers();
}

class UserRemoteDataSourceImpl implements UserRemoteDataSource {
  final http.Client client;
  
  UserRemoteDataSourceImpl(this.client);
  
  @override
  Future<UserModel> getUser(String id) async {
    final response = await client.get(
      Uri.parse('https://api.example.com/users/$id'),
    );
    
    if (response.statusCode == 200) {
      return UserModel.fromJson(json.decode(response.body));
    } else {
      throw ServerException();
    }
  }
}
```

**Example - Repository Implementation**:
```dart
// ✅ GOOD: Implements domain interface, uses data sources
class UserRepositoryImpl implements UserRepository {
  final UserRemoteDataSource remoteDataSource;
  final UserLocalDataSource localDataSource;
  
  UserRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
  });
  
  @override
  Future<User> getUser(String id) async {
    try {
      // Try remote first
      final user = await remoteDataSource.getUser(id);
      
      // Cache locally
      await localDataSource.cacheUser(user);
      
      return user;
    } on ServerException {
      // Fallback to cache
      return await localDataSource.getCachedUser(id);
    }
  }
}
```

---

### Layer 3: Presentation Layer (UI & State Management)

**Location**: `lib/features/*/presentation/`

**Contains**:
- **Pages/Screens**: UI widgets
- **Widgets**: Reusable UI components
- **State Management**: BLoC, Provider, Riverpod, etc.
- **Events & States**: User actions and UI states

**Characteristics**:
- ✅ Depends on Domain layer (uses entities and use cases)
- ✅ Contains Flutter-specific code
- ✅ Handles user interactions
- ✅ Displays data to users
- ✅ Most frequently changing layer

**Example - BLoC Event**:
```dart
// ✅ GOOD: Represents user actions
abstract class UserEvent {}

class LoadUserEvent extends UserEvent {
  final String userId;
  LoadUserEvent(this.userId);
}

class RefreshUserEvent extends UserEvent {}
```

**Example - BLoC State**:
```dart
// ✅ GOOD: Represents UI states
abstract class UserState {}

class UserInitial extends UserState {}

class UserLoading extends UserState {}

class UserLoaded extends UserState {
  final User user;
  UserLoaded(this.user);
}

class UserError extends UserState {
  final String message;
  UserError(this.message);
}
```

**Example - BLoC**:
```dart
// ✅ GOOD: Uses domain use cases, doesn't know about APIs
class UserBloc extends Bloc<UserEvent, UserState> {
  final GetUserProfile getUserProfile;
  
  UserBloc({required this.getUserProfile}) : super(UserInitial()) {
    on<LoadUserEvent>(_onLoadUser);
  }
  
  Future<void> _onLoadUser(
    LoadUserEvent event,
    Emitter<UserState> emit,
  ) async {
    emit(UserLoading());
    
    try {
      // Calls use case (doesn't know about repository or API)
      final user = await getUserProfile(event.userId);
      emit(UserLoaded(user));
    } catch (e) {
      emit(UserError(e.toString()));
    }
  }
}
```

**Example - Page Widget**:
```dart
// ✅ GOOD: Only concerned with UI
class UserProfilePage extends StatelessWidget {
  final String userId;
  
  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => UserBloc(getUserProfile: sl())
        ..add(LoadUserEvent(userId)),
      child: Scaffold(
        appBar: AppBar(title: Text('User Profile')),
        body: BlocBuilder<UserBloc, UserState>(
          builder: (context, state) {
            if (state is UserLoading) {
              return CircularProgressIndicator();
            }
            
            if (state is UserLoaded) {
              return Column(
                children: [
                  Text(state.user.name),
                  Text(state.user.email),
                ],
              );
            }
            
            if (state is UserError) {
              return Text('Error: ${state.message}');
            }
            
            return SizedBox.shrink();
          },
        ),
      ),
    );
  }
}
```

---

## ⚖️ The Dependency Rule

**The Golden Rule**: Dependencies can only point **INWARD**.

```
Presentation → Domain ✅
Presentation → Data ❌ (should go through Domain)

Data → Domain ✅
Data → Presentation ❌

Domain → Anything ❌ (must be pure)
```

### Why This Matters:

**Example: Changing from HTTP to GraphQL**

With Clean Architecture:
```
1. Domain Layer: ✅ No changes needed (doesn't know about HTTP)
2. Presentation Layer: ✅ No changes needed (uses entities)
3. Data Layer: ⚙️ Change RemoteDataSource implementation only
```

Without Clean Architecture:
```
1. UI widgets: ❌ Change all API calls
2. State management: ❌ Update state handling
3. Models: ❌ Update JSON parsing
4. Error handling: ❌ Rewrite error states
5. Caching: ❌ Reimplement cache logic
Result: Rewrite entire feature
```

---

## 🆚 Entities vs Models

A common point of confusion: **Why have both Entities and Models?**

### Entity (Domain Layer)

**Purpose**: Represent business concepts

```dart
// Entity: What IS a User in our business?
class User {
  final String id;
  final String name;
  final String email;
  
  User({required this.id, required this.name, required this.email});
  
  // Business logic
  bool get hasValidEmail => email.contains('@');
}
```

**Characteristics**:
- Pure Dart
- Business-focused
- No serialization
- Stable (rarely changes)

---

### Model (Data Layer)

**Purpose**: Transfer data between systems

```dart
// Model: How is User represented in JSON/Database?
class UserModel extends User {
  UserModel({
    required String id,
    required String name,
    required String email,
  }) : super(id: id, name: name, email: email);
  
  // API returns: { "user_id": "123", "full_name": "John", "email_address": "john@example.com" }
  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['user_id'],           // API uses "user_id"
      name: json['full_name'],        // API uses "full_name"
      email: json['email_address'],   // API uses "email_address"
    );
  }
  
  // Save to database: different format
  Map<String, dynamic> toDatabase() {
    return {
      'id': id,
      'user_name': name,
      'user_email': email,
      'synced_at': DateTime.now().toIso8601String(),
    };
  }
}
```

**Characteristics**:
- Extends Entity
- Knows about external formats (JSON, Database, Protocol Buffers)
- Changes when external systems change
- Multiple models can exist for one entity (API model, DB model, etc.)

### Why Separate Them?

**Scenario**: API changes `user_id` to `userId`

**With Separation**:
```dart
// Domain Layer: ✅ No changes
class User {
  final String id;  // Still the same
}

// Data Layer: ⚙️ Update only the model
class UserModel extends User {
  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['userId'],  // Changed from 'user_id'
      name: json['full_name'],
      email: json['email_address'],
    );
  }
}

// Presentation Layer: ✅ No changes
// All UI code still uses user.id
```

**Without Separation**:
```dart
// ❌ Must change everywhere user.id is used
// UserListPage, UserDetailPage, UserProfileWidget, etc.
```

---

## 📖 Real-World Example: Complete Flow

Let's build a "Get User By ID" feature from scratch.

### Step 1: Domain Layer (Pure Business Logic)

```dart
// domain/entities/user.dart
class User {
  final String id;
  final String name;
  final String email;
  final bool isPremium;
  
  User({
    required this.id,
    required this.name,
    required this.email,
    required this.isPremium,
  });
  
  // Business rule: Premium users get badge
  String get displayName => isPremium ? '⭐ $name' : name;
}

// domain/repositories/user_repository.dart
abstract class UserRepository {
  Future<User> getUserById(String id);
}

// domain/usecases/get_user_by_id.dart
class GetUserById {
  final UserRepository repository;
  
  GetUserById(this.repository);
  
  Future<User> call(String userId) async {
    // Validate business rule
    if (userId.isEmpty) {
      throw InvalidUserIdException();
    }
    
    return await repository.getUserById(userId);
  }
}
```

### Step 2: Data Layer (Implementation)

```dart
// data/models/user_model.dart
class UserModel extends User {
  UserModel({
    required String id,
    required String name,
    required String email,
    required bool isPremium,
  }) : super(id: id, name: name, email: email, isPremium: isPremium);
  
  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['user_id'],
      name: json['username'],
      email: json['email'],
      isPremium: json['subscription_type'] == 'premium',
    );
  }
}

// data/datasources/user_remote_datasource.dart
abstract class UserRemoteDataSource {
  Future<UserModel> getUserById(String id);
}

class UserRemoteDataSourceImpl implements UserRemoteDataSource {
  final http.Client client;
  
  UserRemoteDataSourceImpl(this.client);
  
  @override
  Future<UserModel> getUserById(String id) async {
    final response = await client.get(
      Uri.parse('https://api.example.com/users/$id'),
    );
    
    if (response.statusCode == 200) {
      return UserModel.fromJson(json.decode(response.body));
    } else {
      throw ServerException();
    }
  }
}

// data/repositories/user_repository_impl.dart
class UserRepositoryImpl implements UserRepository {
  final UserRemoteDataSource remoteDataSource;
  
  UserRepositoryImpl(this.remoteDataSource);
  
  @override
  Future<User> getUserById(String id) async {
    try {
      return await remoteDataSource.getUserById(id);
    } on ServerException {
      throw ServerFailure('Failed to fetch user');
    }
  }
}
```

### Step 3: Presentation Layer (UI)

```dart
// presentation/bloc/user_event.dart
abstract class UserEvent {}

class LoadUserEvent extends UserEvent {
  final String userId;
  LoadUserEvent(this.userId);
}

// presentation/bloc/user_state.dart
abstract class UserState {}
class UserInitial extends UserState {}
class UserLoading extends UserState {}
class UserLoaded extends UserState {
  final User user;
  UserLoaded(this.user);
}
class UserError extends UserState {
  final String message;
  UserError(this.message);
}

// presentation/bloc/user_bloc.dart
class UserBloc extends Bloc<UserEvent, UserState> {
  final GetUserById getUserById;
  
  UserBloc({required this.getUserById}) : super(UserInitial()) {
    on<LoadUserEvent>(_onLoadUser);
  }
  
  Future<void> _onLoadUser(
    LoadUserEvent event,
    Emitter<UserState> emit,
  ) async {
    emit(UserLoading());
    
    try {
      final user = await getUserById(event.userId);
      emit(UserLoaded(user));
    } catch (e) {
      emit(UserError(e.toString()));
    }
  }
}

// presentation/pages/user_page.dart
class UserPage extends StatelessWidget {
  final String userId;
  
  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => UserBloc(getUserById: sl())
        ..add(LoadUserEvent(userId)),
      child: Scaffold(
        body: BlocBuilder<UserBloc, UserState>(
          builder: (context, state) {
            if (state is UserLoaded) {
              return Text(state.user.displayName);  // Shows ⭐ for premium
            }
            return CircularProgressIndicator();
          },
        ),
      ),
    );
  }
}
```

---

## ✅ Benefits of Clean Architecture

### 1. Testability
```dart
// Test business logic WITHOUT UI, database, or API
test('premium users should have star in display name', () {
  final user = User(
    id: '1',
    name: 'John',
    email: 'john@example.com',
    isPremium: true,
  );
  
  expect(user.displayName, '⭐ John');
});
```

### 2. Flexibility
```dart
// Swap HTTP for GraphQL? Just change data source
class UserGraphQLDataSource implements UserRemoteDataSource {
  @override
  Future<UserModel> getUserById(String id) async {
    // GraphQL query instead of REST
  }
}
```

### 3. Maintainability
- Each layer has single responsibility
- Changes are isolated
- Easy to locate bugs

### 4. Scalability
- Add features without breaking existing code
- Multiple developers can work on different layers
- Code reuse across platforms

---

## 📝 Summary

| Layer | Purpose | Dependencies | Examples |
|-------|---------|--------------|----------|
| **Domain** | Business logic | None (pure Dart) | Entities, Use Cases, Repository Interfaces |
| **Data** | Data access | Domain + External libs | Models, API clients, Database, Repository Implementations |
| **Presentation** | User interface | Domain + Flutter | BLoC, Pages, Widgets, States, Events |

**Remember**: The dependency rule is sacred. Inner layers never depend on outer layers.

---

Part 2: State Management with BLoC Pattern

## 📚 Table of Contents
- [What is State Management?](#what-is-state-management)
- [Why BLoC Pattern?](#why-bloc-pattern)
- [BLoC Core Concepts](#bloc-core-concepts)
- [Events Deep Dive](#events-deep-dive)
- [States Deep Dive](#states-deep-dive)
- [BLoC Implementation](#bloc-implementation)
- [BlocProvider vs BlocBuilder](#blocprovider-vs-blocbuilder)
- [Advanced BLoC Patterns](#advanced-bloc-patterns)

---

## 🎯 What is State Management?

**State** = Data that changes over time in your application

### The Problem

```dart
// ❌ Without state management
class CounterPage extends StatefulWidget {
  @override
  _CounterPageState createState() => _CounterPageState();
}

class _CounterPageState extends State<CounterPage> {
  int counter = 0;
  
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text('Count: $counter'),
        ElevatedButton(
          onPressed: () => setState(() => counter++),
          child: Text('Increment'),
        ),
      ],
    );
  }
}

// Problems:
// 1. State is tied to widget (can't share with other screens)
// 2. Business logic mixed with UI
// 3. Hard to test
// 4. setState rebuilds entire widget tree
// 5. No separation of concerns
```

### The Solution: Separate State from UI

```
┌──────────────┐         ┌──────────────┐         ┌──────────────┐
│              │ Events  │              │ States  │              │
│   UI/Widget  │────────▶│     BLoC     │────────▶│   UI/Widget  │
│              │         │              │         │              │
└──────────────┘         └──────────────┘         └──────────────┘
                                │
                                │ Uses
                                ▼
                         ┌──────────────┐
                         │   Use Cases  │
                         │  (Business)  │
                         └──────────────┘
```

---

## 🤔 Why BLoC Pattern?

**BLoC** = **B**usiness **Lo**gic **C**omponent

Created by Google for Flutter, it's a design pattern that:

### 1. Separates Business Logic from UI

```dart
// ❌ BAD: Business logic in widget
class ProductPage extends StatefulWidget {
  @override
  _ProductPageState createState() => _ProductPageState();
}

class _ProductPageState extends State<ProductPage> {
  List<Product> products = [];
  
  @override
  void initState() {
    super.initState();
    loadProducts();
  }
  
  Future<void> loadProducts() async {
    final response = await http.get(Uri.parse('api.com/products'));
    if (response.statusCode == 200) {
      setState(() {
        products = parseProducts(response.body);
      });
    }
  }
  
  Widget build(BuildContext context) {
    return ListView.builder(/* ... */);
  }
}

// ✅ GOOD: Business logic in BLoC
class ProductPage extends StatelessWidget {
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ProductBloc(getProducts: sl())
        ..add(LoadProductsEvent()),
      child: BlocBuilder<ProductBloc, ProductState>(
        builder: (context, state) {
          if (state is ProductsLoaded) {
            return ListView.builder(/* ... */);
          }
          return CircularProgressIndicator();
        },
      ),
    );
  }
}
```

### 2. Reactive Programming

```
User Action → Event → BLoC → State → UI Updates
```

Changes flow in one direction (unidirectional data flow)

### 3. Testable

```dart
// Easy to test without building widgets
test('should emit [Loading, Loaded] when products are fetched', () async {
  final mockUseCase = MockGetProducts();
  final bloc = ProductBloc(getProducts: mockUseCase);
  
  when(mockUseCase(any)).thenAnswer((_) async => Right([product1, product2]));
  
  bloc.add(LoadProductsEvent());
  
  await expectLater(
    bloc.stream,
    emitsInOrder([
      ProductsLoading(),
      ProductsLoaded([product1, product2]),
    ]),
  );
});
```

### 4. Reusable

```dart
// Same BLoC can power multiple widgets
class HomePage extends StatelessWidget {
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ProductBloc(getProducts: sl()),
      child: Column(
        children: [
          FeaturedProductsWidget(),  // Uses ProductBloc
          ProductListWidget(),        // Uses ProductBloc
          ProductSearchWidget(),      // Uses ProductBloc
        ],
      ),
    );
  }
}
```

### 5. Platform Agnostic

```dart
// BLoC doesn't know about Flutter
// Can be used in:
// - Flutter mobile
// - Flutter web
// - Flutter desktop
// - AngularDart
// - Backend services
```

---

## 🧩 BLoC Core Concepts

### The BLoC Flow

```
┌─────────────────────────────────────────────────────────┐
│                                                          │
│  1. User taps button                                    │
│     │                                                    │
│     ▼                                                    │
│  2. Widget dispatches Event                             │
│     │                                                    │
│     ├─▶ context.read<MyBloc>().add(MyEvent());         │
│     │                                                    │
│     ▼                                                    │
│  3. BLoC receives Event                                 │
│     │                                                    │
│     ├─▶ on<MyEvent>(_onMyEvent);                       │
│     │                                                    │
│     ▼                                                    │
│  4. BLoC executes business logic                        │
│     │                                                    │
│     ├─▶ Calls use cases                                │
│     ├─▶ Processes data                                 │
│     ├─▶ Handles errors                                 │
│     │                                                    │
│     ▼                                                    │
│  5. BLoC emits State                                    │
│     │                                                    │
│     ├─▶ emit(MyState(...));                            │
│     │                                                    │
│     ▼                                                    │
│  6. BlocBuilder rebuilds with new state                │
│     │                                                    │
│     ├─▶ builder: (context, state) { ... }              │
│     │                                                    │
│     ▼                                                    │
│  7. UI updates                                          │
│                                                          │
└─────────────────────────────────────────────────────────┘
```

### Three Main Components

1. **Events**: What happened (user actions)
2. **States**: How things are (UI state)
3. **BLoC**: Event handler (business logic)

---

## 📨 Events Deep Dive

**Events** represent things that happen in your application.

### Creating Events

```dart
// Base class
abstract class ProductEvent extends Equatable {
  const ProductEvent();
  
  @override
  List<Object?> get props => [];
}

// Specific events
class LoadProductsEvent extends ProductEvent {}

class SearchProductsEvent extends ProductEvent {
  final String query;
  
  const SearchProductsEvent(this.query);
  
  @override
  List<Object?> get props => [query];
}

class FilterProductsEvent extends ProductEvent {
  final String category;
  final double minPrice;
  final double maxPrice;
  
  const FilterProductsEvent({
    required this.category,
    required this.minPrice,
    required this.maxPrice,
  });
  
  @override
  List<Object?> get props => [category, minPrice, maxPrice];
}

class AddToCartEvent extends ProductEvent {
  final String productId;
  final int quantity;
  
  const AddToCartEvent({
    required this.productId,
    this.quantity = 1,
  });
  
  @override
  List<Object?> get props => [productId, quantity];
}
```

### Event Best Practices

#### 1. Use Equatable

```dart
// ✅ GOOD: With Equatable
class LoadUserEvent extends UserEvent {
  final String userId;
  
  const LoadUserEvent(this.userId);
  
  @override
  List<Object?> get props => [userId];
}

// Two events with same userId are equal
final event1 = LoadUserEvent('123');
final event2 = LoadUserEvent('123');
print(event1 == event2);  // true

// Why this matters:
// - BLoC can deduplicate events
// - Easier testing
// - Prevents unnecessary processing
```

#### 2. Make Events Const

```dart
// ✅ GOOD: Const constructor
class RefreshEvent extends MyEvent {
  const RefreshEvent();
}

// Usage
bloc.add(const RefreshEvent());  // Same instance reused

// ❌ BAD: Non-const
class RefreshEvent extends MyEvent {
  RefreshEvent();
}

bloc.add(RefreshEvent());  // New instance every time
```

#### 3. Name Events After Actions

```dart
// ✅ GOOD: Action-based names
class LoadUserEvent extends UserEvent {}
class RefreshUserEvent extends UserEvent {}
class UpdateUserEvent extends UserEvent {}
class DeleteUserEvent extends UserEvent {}

// ❌ BAD: Unclear names
class UserEvent1 extends UserEvent {}
class DoSomethingEvent extends UserEvent {}
class ButtonPressedEvent extends UserEvent {}
```

#### 4. Keep Events Simple

```dart
// ✅ GOOD: Simple data container
class UpdateUserEvent extends UserEvent {
  final String userId;
  final String newName;
  
  const UpdateUserEvent({
    required this.userId,
    required this.newName,
  });
  
  @override
  List<Object?> get props => [userId, newName];
}

// ❌ BAD: Event contains logic
class UpdateUserEvent extends UserEvent {
  final String userId;
  final String newName;
  
  const UpdateUserEvent({
    required this.userId,
    required this.newName,
  });
  
  // ❌ Logic belongs in BLoC, not event
  bool validate() {
    return newName.isNotEmpty && userId.isNotEmpty;
  }
}
```

---

## 🎭 States Deep Dive

**States** represent the current condition of your application.

### Creating States

```dart
// Base class
abstract class ProductState extends Equatable {
  const ProductState();
  
  @override
  List<Object?> get props => [];
}

// Initial state
class ProductInitial extends ProductState {}

// Loading state
class ProductsLoading extends ProductState {}

// Success state
class ProductsLoaded extends ProductState {
  final List<Product> products;
  final bool hasReachedMax;
  
  const ProductsLoaded({
    required this.products,
    this.hasReachedMax = false,
  });
  
  @override
  List<Object?> get props => [products, hasReachedMax];
  
  // Helper method
  ProductsLoaded copyWith({
    List<Product>? products,
    bool? hasReachedMax,
  }) {
    return ProductsLoaded(
      products: products ?? this.products,
      hasReachedMax: hasReachedMax ?? this.hasReachedMax,
    );
  }
}

// Error state
class ProductError extends ProductState {
  final String message;
  
  const ProductError(this.message);
  
  @override
  List<Object?> get props => [message];
}

// Empty state
class ProductsEmpty extends ProductState {
  final String message;
  
  const ProductsEmpty([this.message = 'No products found']);
  
  @override
  List<Object?> get props => [message];
}
```

### State Best Practices

#### 1. Represent Every UI Condition

```dart
// ✅ GOOD: Complete state coverage
abstract class AuthState extends Equatable {}

class AuthInitial extends AuthState {}
class AuthLoading extends AuthState {}
class AuthAuthenticated extends AuthState {
  final User user;
  AuthAuthenticated(this.user);
}
class AuthUnauthenticated extends AuthState {}
class AuthError extends AuthState {
  final String message;
  AuthError(this.message);
}

// UI can handle all cases
Widget build(BuildContext context) {
  return BlocBuilder<AuthBloc, AuthState>(
    builder: (context, state) {
      if (state is AuthInitial) return SplashScreen();
      if (state is AuthLoading) return LoadingScreen();
      if (state is AuthAuthenticated) return HomeScreen(state.user);
      if (state is AuthUnauthenticated) return LoginScreen();
      if (state is AuthError) return ErrorScreen(state.message);
      return SizedBox.shrink();
    },
  );
}
```

#### 2. Use copyWith for State Updates

```dart
// ✅ GOOD: Immutable state with copyWith
class ProductsLoaded extends ProductState {
  final List<Product> products;
  final String searchQuery;
  final bool isSearching;
  
  const ProductsLoaded({
    required this.products,
    this.searchQuery = '',
    this.isSearching = false,
  });
  
  ProductsLoaded copyWith({
    List<Product>? products,
    String? searchQuery,
    bool? isSearching,
  }) {
    return ProductsLoaded(
      products: products ?? this.products,
      searchQuery: searchQuery ?? this.searchQuery,
      isSearching: isSearching ?? this.isSearching,
    );
  }
}

// Usage in BLoC
emit(state.copyWith(isSearching: true));
emit(state.copyWith(products: newProducts, isSearching: false));
```

#### 3. Include Helper Methods

```dart
class CartState extends Equatable {
  final List<CartItem> items;
  
  const CartState(this.items);
  
  // Helper: Calculate total
  double get total => items.fold(
    0.0,
    (sum, item) => sum + (item.price * item.quantity),
  );
  
  // Helper: Item count
  int get itemCount => items.fold(
    0,
    (sum, item) => sum + item.quantity,
  );
  
  // Helper: Check if item exists
  bool containsProduct(String productId) {
    return items.any((item) => item.productId == productId);
  }
  
  @override
  List<Object?> get props => [items];
}

// Usage in UI
BlocBuilder<CartBloc, CartState>(
  builder: (context, state) {
    return Text('Total: \$${state.total}');  // Use helper
  },
)
```

---

## 🎯 BLoC Implementation

### Basic BLoC Structure

```dart
class ProductBloc extends Bloc<ProductEvent, ProductState> {
  // Dependencies (use cases)
  final GetProducts getProducts;
  final SearchProducts searchProducts;
  
  // Constructor
  ProductBloc({
    required this.getProducts,
    required this.searchProducts,
  }) : super(ProductInitial()) {
    // Register event handlers
    on<LoadProductsEvent>(_onLoadProducts);
    on<SearchProductsEvent>(_onSearchProducts);
  }
  
  // Event handler
  Future<void> _onLoadProducts(
    LoadProductsEvent event,
    Emitter<ProductState> emit,
  ) async {
    emit(ProductsLoading());
    
    final result = await getProducts();
    
    result.fold(
      (failure) => emit(ProductError(failure.message)),
      (products) => emit(ProductsLoaded(products: products)),
    );
  }
  
  Future<void> _onSearchProducts(
    SearchProductsEvent event,
    Emitter<ProductState> emit,
  ) async {
    final currentState = state;
    if (currentState is ProductsLoaded) {
      emit(currentState.copyWith(isSearching: true));
    }
    
    final result = await searchProducts(event.query);
    
    result.fold(
      (failure) => emit(ProductError(failure.message)),
      (products) => emit(ProductsLoaded(
        products: products,
        searchQuery: event.query,
      )),
    );
  }
}
```

### Advanced: Handling Multiple Events

```dart
class TodoBloc extends Bloc<TodoEvent, TodoState> {
  final GetTodos getTodos;
  final AddTodo addTodo;
  final UpdateTodo updateTodo;
  final DeleteTodo deleteTodo;
  
  TodoBloc({
    required this.getTodos,
    required this.addTodo,
    required this.updateTodo,
    required this.deleteTodo,
  }) : super(TodoInitial()) {
    on<LoadTodosEvent>(_onLoadTodos);
    on<AddTodoEvent>(_onAddTodo);
    on<UpdateTodoEvent>(_onUpdateTodo);
    on<DeleteTodoEvent>(_onDeleteTodo);
    on<ToggleTodoEvent>(_onToggleTodo);
  }
  
  Future<void> _onLoadTodos(
    LoadTodosEvent event,
    Emitter<TodoState> emit,
  ) async {
    emit(TodosLoading());
    
    final result = await getTodos();
    
    result.fold(
      (failure) => emit(TodosError(failure.message)),
      (todos) => emit(TodosLoaded(todos)),
    );
  }
  
  Future<void> _onAddTodo(
    AddTodoEvent event,
    Emitter<TodoState> emit,
  ) async {
    if (state is TodosLoaded) {
      final currentState = state as TodosLoaded;
      
      final result = await addTodo(event.title);
      
      result.fold(
        (failure) => emit(TodosError(failure.message)),
        (newTodo) {
          final updatedTodos = List<Todo>.from(currentState.todos)
            ..add(newTodo);
          emit(TodosLoaded(updatedTodos));
        },
      );
    }
  }
  
  Future<void> _onToggleTodo(
    ToggleTodoEvent event,
    Emitter<TodoState> emit,
  ) async {
    if (state is TodosLoaded) {
      final currentState = state as TodosLoaded;
      
      final updatedTodos = currentState.todos.map((todo) {
        return todo.id == event.todoId
            ? todo.copyWith(isCompleted: !todo.isCompleted)
            : todo;
      }).toList();
      
      emit(TodosLoaded(updatedTodos));
      
      // Persist change
      final todoToUpdate = updatedTodos.firstWhere(
        (t) => t.id == event.todoId,
      );
      await updateTodo(todoToUpdate);
    }
  }
}
```

---

## 🔌 BlocProvider vs BlocBuilder

### BlocProvider

**Purpose**: Provides a BLoC instance to the widget tree

```dart
// ✅ GOOD: Provide BLoC at root
class MyApp extends StatelessWidget {
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => AuthBloc(
        checkAuthStatus: sl(),
        login: sl(),
        logout: sl(),
      )..add(CheckAuthStatusEvent()),
      child: MaterialApp(
        home: HomePage(),
      ),
    );
  }
}

// Child widgets can access the BLoC
class HomePage extends StatelessWidget {
  Widget build(BuildContext context) {
    final authBloc = context.read<AuthBloc>();
    // ...
  }
}
```

### MultiBlocProvider

**Purpose**: Provide multiple BLoCs

```dart
// ✅ GOOD: Multiple BLoCs
MultiBlocProvider(
  providers: [
    BlocProvider<AuthBloc>(
      create: (context) => AuthBloc(/* ... */),
    ),
    BlocProvider<ThemeBloc>(
      create: (context) => ThemeBloc(/* ... */),
    ),
    BlocProvider<LanguageBloc>(
      create: (context) => LanguageBloc(/* ... */),
    ),
  ],
  child: MyApp(),
)
```

### BlocBuilder

**Purpose**: Rebuild UI when state changes

```dart
BlocBuilder<ProductBloc, ProductState>(
  builder: (context, state) {
    // This function is called every time state changes
    
    if (state is ProductsLoading) {
      return CircularProgressIndicator();
    }
    
    if (state is ProductsLoaded) {
      return ListView.builder(
        itemCount: state.products.length,
        itemBuilder: (context, index) {
          return ProductCard(state.products[index]);
        },
      );
    }
    
    if (state is ProductError) {
      return Text('Error: ${state.message}');
    }
    
    return SizedBox.shrink();
  },
)
```

### BlocBuilder with buildWhen

**Purpose**: Control when to rebuild

```dart
// ✅ GOOD: Rebuild only when products change
BlocBuilder<ProductBloc, ProductState>(
  buildWhen: (previous, current) {
    // Rebuild only if products actually changed
    if (previous is ProductsLoaded && current is ProductsLoaded) {
      return previous.products != current.products;
    }
    return true;
  },
  builder: (context, state) {
    if (state is ProductsLoaded) {
      return ProductList(state.products);
    }
    return CircularProgressIndicator();
  },
)
```

### BlocListener

**Purpose**: Execute side effects (navigation, snackbars, dialogs)

```dart
BlocListener<AuthBloc, AuthState>(
  listener: (context, state) {
    // Don't rebuild UI, just execute side effects
    
    if (state is AuthError) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(state.message)),
      );
    }
    
    if (state is AuthAuthenticated) {
      Navigator.pushReplacementNamed(context, '/home');
    }
    
    if (state is AuthUnauthenticated) {
      Navigator.pushReplacementNamed(context, '/login');
    }
  },
  child: LoginForm(),
)
```

### BlocConsumer

**Purpose**: Combine BlocBuilder + BlocListener

```dart
BlocConsumer<CartBloc, CartState>(
  // Listen for side effects
  listener: (context, state) {
    if (state is CartUpdated) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Cart updated!')),
      );
    }
  },
  // Build UI
  builder: (context, state) {
    if (state is CartLoaded) {
      return CartItemsList(state.items);
    }
    return CircularProgressIndicator();
  },
)
```

---

## 🚀 Advanced BLoC Patterns

### 1. Optimistic Updates

```dart
Future<void> _onToggleFavorite(
  ToggleFavoriteEvent event,
  Emitter<ProductState> emit,
) async {
  if (state is ProductsLoaded) {
    final currentState = state as ProductsLoaded;
    
    // 1. Update UI immediately (optimistic)
    final updatedProducts = currentState.products.map((product) {
      return product.id == event.productId
          ? product.copyWith(isFavorite: !product.isFavorite)
          : product;
    }).toList();
    
    emit(ProductsLoaded(products: updatedProducts));
    
    // 2. Persist to backend
    final result = await toggleFavorite(event.productId);
    
    // 3. Rollback if failed
    result.fold(
      (failure) {
        emit(ProductsLoaded(products: currentState.products));
        emit(ProductError('Failed to update favorite'));
      },
      (_) {
        // Success, keep optimistic update
      },
    );
  }
}
```

### 2. Debouncing Events

```dart
class SearchBloc extends Bloc<SearchEvent, SearchState> {
  SearchBloc() : super(SearchInitial()) {
    on<SearchQueryChanged>(
      _onSearchQueryChanged,
      transformer: debounce(const Duration(milliseconds: 500)),
    );
  }
  
  Future<void> _onSearchQueryChanged(
    SearchQueryChanged event,
    Emitter<SearchState> emit,
  ) async {
    // This only executes 500ms after user stops typing
    emit(SearchLoading());
    final results = await searchRepository.search(event.query);
    emit(SearchLoaded(results));
  }
}

// Transformer helper
EventTransformer<E> debounce<E>(Duration duration) {
  return (events, mapper) => events.debounceTime(duration).flatMap(mapper);
}
```

### 3. Infinite Scroll with Pagination

```dart
class ProductListBloc extends Bloc<ProductListEvent, ProductListState> {
  static const int _pageSize = 20;
  
  ProductListBloc({required this.getProducts}) : super(ProductListInitial()) {
    on<LoadProductsEvent>(_onLoadProducts);
    on<LoadMoreProductsEvent>(_onLoadMoreProducts);
  }
  
  Future<void> _onLoadProducts(
    LoadProductsEvent event,
    Emitter<ProductListState> emit,
  ) async {
    emit(ProductListLoading());
    
    final result = await getProducts(offset: 0, limit: _pageSize);
    
    result.fold(
      (failure) => emit(ProductListError(failure.message)),
      (products) => emit(ProductListLoaded(
        products: products,
        hasReachedMax: products.length < _pageSize,
      )),
    );
  }
  
  Future<void> _onLoadMoreProducts(
    LoadMoreProductsEvent event,
    Emitter<ProductListState> emit,
  ) async {
    final currentState = state;
    if (currentState is ProductListLoaded && !currentState.hasReachedMax) {
      final result = await getProducts(
        offset: currentState.products.length,
        limit: _pageSize,
      );
      
      result.fold(
        (failure) {/* Handle error */},
        (newProducts) {
          emit(currentState.copyWith(
            products: [...currentState.products, ...newProducts],
            hasReachedMax: newProducts.length < _pageSize,
          ));
        },
      );
    }
  }
}
```

---

## 📝 Summary

### BLoC Pattern Checklist

- ✅ Events represent user actions
- ✅ States represent UI conditions
- ✅ BLoC handles business logic
- ✅ Use BlocProvider to inject BLoC
- ✅ Use BlocBuilder to rebuild on state changes
- ✅ Use BlocListener for side effects
- ✅ Keep BLoC testable (inject dependencies)
- ✅ Make events and states const and use Equatable
- ✅ Use copyWith for immutable state updates

---

Part 3: Dependency Injection

## 📚 Table of Contents
- [What is Dependency Injection?](#what-is-dependency-injection)
- [The Problem DI Solves](#the-problem-di-solves)
- [Manual DI vs get_it](#manual-di-vs-get_it)
- [Service Locator Pattern](#service-locator-pattern)
- [Setting up get_it](#setting-up-get_it)
- [Registration Types](#registration-types)
- [Best Practices](#best-practices)
- [Testing with DI](#testing-with-di)

---

## 🎯 What is Dependency Injection?

**Dependency Injection (DI)** is a design pattern where objects receive their dependencies from external sources rather than creating them internally.

### Simple Analogy

**Without DI (Making your own coffee):**
```dart
class Developer {
  void work() {
    // Developer makes their own coffee
    final coffeeBeans = CoffeeBeans();
    final grinder = Grinder();
    final water = Water();
    final machine = CoffeeMachine(grinder, water);
    final coffee = machine.brew(coffeeBeans);
    
    // Now can code
    code();
  }
}

// Problems:
// 1. Developer must know how to make coffee
// 2. Can't easily switch to tea
// 3. Hard to test (can't mock coffee)
// 4. Tightly coupled to CoffeeMachine
```

**With DI (Coffee delivered to you):**
```dart
class Developer {
  final Beverage beverage;  // Dependency injected
  
  Developer(this.beverage);  // Constructor injection
  
  void work() {
    drink(beverage);  // Don't care if it's coffee, tea, or energy drink
    code();
  }
}

// Usage
final developer = Developer(Coffee());  // Inject coffee
// OR
final developer = Developer(Tea());     // Inject tea

// Benefits:
// 1. Developer doesn't know/care how beverage is made
// 2. Easy to switch beverages
// 3. Easy to test (inject mock beverage)
// 4. Loosely coupled
```

---

## 🤔 The Problem DI Solves

### Problem 1: Tight Coupling

```dart
// ❌ BAD: Tightly coupled
class UserRepository {
  final http.Client client = http.Client();  // Creates own dependency
  final Hive database = Hive.box('users');   // Creates own dependency
  
  Future<User> getUser(String id) async {
    final response = await client.get(Uri.parse('api.com/users/$id'));
    // ...
  }
}

// Problems:
// 1. Can't use a different http client
// 2. Can't mock for testing
// 3. Can't swap Hive for SQLite
// 4. UserRepository controls its dependencies
```

```dart
// ✅ GOOD: Loosely coupled
class UserRepository {
  final HttpClient client;      // Dependency injected
  final Database database;      // Dependency injected
  
  UserRepository({
    required this.client,
    required this.database,
  });
  
  Future<User> getUser(String id) async {
    final response = await client.get('api.com/users/$id');
    // ...
  }
}

// Usage
final repository = UserRepository(
  client: http.Client(),
  database: HiveDatabase(),
);

// Testing
final repository = UserRepository(
  client: MockHttpClient(),
  database: MockDatabase(),
);

// Benefits:
// 1. Can use any HTTP client
// 2. Easy to mock
// 3. Can swap storage
// 4. Dependencies are explicit
```

---

### Problem 2: Hard to Test

```dart
// ❌ BAD: Cannot test without real API
class ProductService {
  Future<List<Product>> getProducts() async {
    final response = await http.get(
      Uri.parse('https://api.example.com/products'),
    );
    
    if (response.statusCode == 200) {
      return parseProducts(response.body);
    }
    throw Exception('Failed to load');
  }
}

// Test requires real API call
test('should get products', () async {
  final service = ProductService();
  final products = await service.getProducts();  // Makes real HTTP call!
  expect(products, isNotEmpty);
});
```

```dart
// ✅ GOOD: Testable with mocks
class ProductService {
  final ApiClient apiClient;
  
  ProductService(this.apiClient);
  
  Future<List<Product>> getProducts() async {
    final response = await apiClient.get('/products');
    return parseProducts(response);
  }
}

// Test with mock
test('should get products', () async {
  final mockClient = MockApiClient();
  when(mockClient.get('/products'))
      .thenAnswer((_) async => mockProductsJson);
  
  final service = ProductService(mockClient);
  final products = await service.getProducts();  // No real HTTP call!
  
  expect(products.length, 2);
  verify(mockClient.get('/products')).called(1);
});
```

---

### Problem 3: Complex Object Creation

```dart
// ❌ BAD: Manual dependency management
class MyApp extends StatelessWidget {
  Widget build(BuildContext context) {
    // Create all dependencies manually
    final client = http.Client();
    final cache = HiveCache();
    final networkInfo = NetworkInfo();
    
    final remoteDataSource = UserRemoteDataSource(client);
    final localDataSource = UserLocalDataSource(cache);
    
    final repository = UserRepository(
      remoteDataSource: remoteDataSource,
      localDataSource: localDataSource,
      networkInfo: networkInfo,
    );
    
    final getUserUseCase = GetUser(repository);
    final updateUserUseCase = UpdateUser(repository);
    
    final userBloc = UserBloc(
      getUser: getUserUseCase,
      updateUser: updateUserUseCase,
    );
    
    return BlocProvider(
      create: (_) => userBloc,
      child: HomePage(),
    );
  }
}

// Problems:
// 1. Duplicated setup code
// 2. Order of creation matters
// 3. Easy to make mistakes
// 4. Hard to maintain
```

```dart
// ✅ GOOD: DI container handles creation
class MyApp extends StatelessWidget {
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<UserBloc>(),  // DI container creates everything
      child: HomePage(),
    );
  }
}

// Benefits:
// 1. Single source of truth
// 2. Automatic dependency resolution
// 3. Centralized configuration
// 4. Easy to maintain
```

---

## 🔧 Manual DI vs get_it

### Manual Dependency Injection

**Pros:**
- No external package
- Full control
- Compile-time safety

**Cons:**
- Verbose
- Hard to manage large apps
- Lots of boilerplate

```dart
// Manual DI example
class AppDependencies {
  // Singletons
  late final http.Client httpClient;
  late final NetworkInfo networkInfo;
  
  // Repositories
  late final UserRepository userRepository;
  late final ProductRepository productRepository;
  
  // Use cases
  late final GetUser getUser;
  late final GetProducts getProducts;
  
  void init() {
    // External
    httpClient = http.Client();
    networkInfo = NetworkInfoImpl();
    
    // Repositories
    userRepository = UserRepositoryImpl(
      remoteDataSource: UserRemoteDataSourceImpl(httpClient),
      localDataSource: UserLocalDataSourceImpl(),
      networkInfo: networkInfo,
    );
    
    productRepository = ProductRepositoryImpl(
      remoteDataSource: ProductRemoteDataSourceImpl(httpClient),
      localDataSource: ProductLocalDataSourceImpl(),
      networkInfo: networkInfo,
    );
    
    // Use cases
    getUser = GetUser(userRepository);
    getProducts = GetProducts(productRepository);
  }
  
  // Factory methods for BLoCs
  UserBloc createUserBloc() => UserBloc(getUser: getUser);
  ProductBloc createProductBloc() => ProductBloc(getProducts: getProducts);
}

// Usage
final dependencies = AppDependencies()..init();

// In widgets
BlocProvider(
  create: (_) => dependencies.createUserBloc(),
  child: UserPage(),
)
```

---

### Using get_it (Service Locator)

**Pros:**
- Less boilerplate
- Automatic lazy loading
- Easy scope management
- Reset for testing

**Cons:**
- Runtime errors (not compile-time)
- Requires package

```dart
// get_it example
import 'package:get_it/get_it.dart';

final sl = GetIt.instance;  // sl = Service Locator

void setupDependencies() {
  // External
  sl.registerLazySingleton(() => http.Client());
  sl.registerLazySingleton<NetworkInfo>(() => NetworkInfoImpl());
  
  // Data sources
  sl.registerLazySingleton<UserRemoteDataSource>(
    () => UserRemoteDataSourceImpl(sl()),
  );
  sl.registerLazySingleton<UserLocalDataSource>(
    () => UserLocalDataSourceImpl(),
  );
  
  // Repositories
  sl.registerLazySingleton<UserRepository>(
    () => UserRepositoryImpl(
      remoteDataSource: sl(),
      localDataSource: sl(),
      networkInfo: sl(),
    ),
  );
  
  // Use cases
  sl.registerLazySingleton(() => GetUser(sl()));
  
  // BLoCs (Factory - new instance every time)
  sl.registerFactory(() => UserBloc(getUser: sl()));
}

// Usage
BlocProvider(
  create: (_) => sl<UserBloc>(),  // Clean and simple
  child: UserPage(),
)
```

---

## 🎯 Service Locator Pattern

**Service Locator** = Central registry that provides dependencies when requested

### How get_it Works

```
┌─────────────────────────────────────────────────────────┐
│                    Service Locator (GetIt)               │
│                                                          │
│  ┌──────────────────────────────────────────────────┐  │
│  │  Registered Services                             │  │
│  │                                                   │  │
│  │  'http.Client' → http.Client()                   │  │
│  │  'UserRepository' → UserRepositoryImpl()         │  │
│  │  'GetUser' → GetUser(repository)                 │  │
│  │  'UserBloc' → UserBloc(getUser)                  │  │
│  └──────────────────────────────────────────────────┘  │
│                                                          │
│  Request: sl<UserBloc>()                                │
│     │                                                    │
│     ├─▶ Look up UserBloc                               │
│     ├─▶ UserBloc needs GetUser                         │
│     ├─▶ Look up GetUser                                │
│     ├─▶ GetUser needs UserRepository                   │
│     ├─▶ Look up UserRepository                         │
│     ├─▶ Create UserBloc(getUser)                       │
│     └─▶ Return UserBloc instance                       │
│                                                          │
└─────────────────────────────────────────────────────────┘
```

---

## ⚙️ Setting up get_it

### 1. Add Dependency

```yaml
# pubspec.yaml
dependencies:
  get_it: ^7.6.0
```

### 2. Create Injection Container

```dart
// lib/core/di/injection_container.dart
import 'package:get_it/get_it.dart';
import 'package:http/http.dart' as http;

final sl = GetIt.instance;  // Global service locator instance

Future<void> init() async {
  //! Features
  // BLoCs
  sl.registerFactory(() => UserBloc(getUser: sl()));
  sl.registerFactory(() => ProductBloc(getProducts: sl()));
  
  // Use Cases
  sl.registerLazySingleton(() => GetUser(sl()));
  sl.registerLazySingleton(() => GetProducts(sl()));
  
  // Repositories
  sl.registerLazySingleton<UserRepository>(
    () => UserRepositoryImpl(
      remoteDataSource: sl(),
      localDataSource: sl(),
      networkInfo: sl(),
    ),
  );
  
  // Data Sources
  sl.registerLazySingleton<UserRemoteDataSource>(
    () => UserRemoteDataSourceImpl(sl()),
  );
  sl.registerLazySingleton<UserLocalDataSource>(
    () => UserLocalDataSourceImpl(sl()),
  );
  
  //! Core
  sl.registerLazySingleton<NetworkInfo>(() => NetworkInfoImpl());
  
  //! External
  sl.registerLazySingleton(() => http.Client());
  sl.registerLazySingleton(() => Hive.box<User>('users'));
}
```

### 3. Initialize in main.dart

```dart
// lib/main.dart
import 'core/di/injection_container.dart' as di;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize all dependencies
  await di.init();
  
  runApp(MyApp());
}
```

### 4. Use in Widgets

```dart
// lib/features/user/presentation/pages/user_page.dart
class UserPage extends StatelessWidget {
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<UserBloc>()..add(LoadUserEvent()),
      child: UserView(),
    );
  }
}
```

---

## 📦 Registration Types

### 1. registerFactory()

**Creates NEW instance every time**

```dart
// Register
sl.registerFactory(() => UserBloc(getUser: sl()));

// Usage
final bloc1 = sl<UserBloc>();
final bloc2 = sl<UserBloc>();

print(bloc1 == bloc2);  // false - different instances

// Use for:
// - BLoCs (each screen gets fresh BLoC)
// - View models
// - Anything that should not be shared
```

**Real Example:**
```dart
// Each page gets its own BLoC instance
class UserListPage extends StatelessWidget {
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<UserBloc>(),  // New instance
      child: UserListView(),
    );
  }
}

class UserDetailPage extends StatelessWidget {
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<UserBloc>(),  // Different instance
      child: UserDetailView(),
    );
  }
}
```

---

### 2. registerLazySingleton()

**Creates SINGLE instance when first requested**

```dart
// Register
sl.registerLazySingleton(() => UserRepository());

// Usage
final repo1 = sl<UserRepository>();
final repo2 = sl<UserRepository>();

print(repo1 == repo2);  // true - same instance

// Instance created only when first requested (lazy)
// Not created at registration time

// Use for:
// - Repositories
// - Use cases
// - Services that should be shared
// - Expensive objects (created once)
```

**Real Example:**
```dart
// Single repository instance shared across app
class UserBloc extends Bloc<UserEvent, UserState> {
  final GetUser getUser;
  
  UserBloc({required this.getUser}) : super(UserInitial());
}

class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
  final GetUser getUser;
  
  ProfileBloc({required this.getUser}) : super(ProfileInitial());
}

// Both BLoCs use the SAME GetUser instance
// Which uses the SAME UserRepository instance
```

---

### 3. registerSingleton()

**Creates instance IMMEDIATELY at registration**

```dart
// Register (instance created NOW)
final client = http.Client();
sl.registerSingleton(client);

// Usage
final client1 = sl<http.Client>();
final client2 = sl<http.Client>();

print(client1 == client2);  // true - same instance

// Difference from Lazy Singleton:
// - Instance created at registration (not lazy)
// - Use when you need instance immediately

// Use for:
// - Pre-initialized objects
// - External libraries
// - Things that must exist at startup
```

---

### 4. registerFactoryAsync()

**Async factory creation**

```dart
// Register
sl.registerFactoryAsync<Database>(() async {
  final db = await openDatabase('app.db');
  await db.execute('CREATE TABLE IF NOT EXISTS users...');
  return db;
});

// Usage (must await)
final db = await sl.getAsync<Database>();

// Use for:
// - Async initialization
// - Database connections
// - File system operations
```

---

### 5. registerLazySingletonAsync()

**Async lazy singleton**

```dart
// Register
sl.registerLazySingletonAsync<SharedPreferences>(
  () async => await SharedPreferences.getInstance(),
);

// Usage
final prefs = await sl.getAsync<SharedPreferences>();

// Use for:
// - SharedPreferences
// - Firebase initialization
// - Async singletons
```

---

## ✅ Best Practices

### 1. Register from Outer to Inner Layers

```dart
Future<void> init() async {
  //! External (outermost)
  sl.registerLazySingleton(() => http.Client());
  sl.registerLazySingleton(() => Hive.box('cache'));
  
  //! Core
  sl.registerLazySingleton<NetworkInfo>(() => NetworkInfoImpl());
  
  //! Data Layer
  sl.registerLazySingleton<UserRemoteDataSource>(
    () => UserRemoteDataSourceImpl(sl()),
  );
  sl.registerLazySingleton<UserLocalDataSource>(
    () => UserLocalDataSourceImpl(sl()),
  );
  sl.registerLazySingleton<UserRepository>(
    () => UserRepositoryImpl(
      remoteDataSource: sl(),
      localDataSource: sl(),
      networkInfo: sl(),
    ),
  );
  
  //! Domain Layer
  sl.registerLazySingleton(() => GetUser(sl()));
  sl.registerLazySingleton(() => UpdateUser(sl()));
  
  //! Presentation Layer (innermost)
  sl.registerFactory(() => UserBloc(getUser: sl(), updateUser: sl()));
}
```

### 2. Use Interfaces for Testability

```dart
// ✅ GOOD: Register interface, not implementation
sl.registerLazySingleton<UserRepository>(
  () => UserRepositoryImpl(/* ... */),
);

// In production: gets UserRepositoryImpl
final repo = sl<UserRepository>();

// In tests: can register MockUserRepository
sl.registerLazySingleton<UserRepository>(
  () => MockUserRepository(),
);
```

### 3. Group Related Registrations

```dart
Future<void> init() async {
  _initFeatures();
  _initCore();
  _initExternal();
}

void _initFeatures() {
  // User feature
  sl.registerFactory(() => UserBloc(getUser: sl()));
  sl.registerLazySingleton(() => GetUser(sl()));
  sl.registerLazySingleton<UserRepository>(() => UserRepositoryImpl(/* ... */));
  
  // Product feature
  sl.registerFactory(() => ProductBloc(getProducts: sl()));
  sl.registerLazySingleton(() => GetProducts(sl()));
  sl.registerLazySingleton<ProductRepository>(() => ProductRepositoryImpl(/* ... */));
}

void _initCore() {
  sl.registerLazySingleton<NetworkInfo>(() => NetworkInfoImpl());
}

void _initExternal() {
  sl.registerLazySingleton(() => http.Client());
}
```

### 4. Use Named Registrations for Multiple Implementations

```dart
// Register different implementations
sl.registerLazySingleton<Database>(
  () => HiveDatabase(),
  instanceName: 'hive',
);
sl.registerLazySingleton<Database>(
  () => SqliteDatabase(),
  instanceName: 'sqlite',
);

// Usage
final hiveDb = sl<Database>(instanceName: 'hive');
final sqliteDb = sl<Database>(instanceName: 'sqlite');
```

### 5. Reset for Testing

```dart
// test/helpers/test_injection_container.dart
void setupTestDependencies() {
  // Reset all registrations
  sl.reset();
  
  // Register mocks
  sl.registerFactory(() => MockUserBloc());
  sl.registerLazySingleton<UserRepository>(() => MockUserRepository());
}

// In tests
setUp(() {
  setupTestDependencies();
});

tearDown(() {
  sl.reset();
});
```

---

## 🧪 Testing with DI

### Without DI (Hard to Test)

```dart
// ❌ Cannot test - creates own dependencies
class UserService {
  Future<User> getUser(String id) async {
    final client = http.Client();  // Hard-coded dependency
    final response = await client.get(Uri.parse('api.com/users/$id'));
    return User.fromJson(json.decode(response.body));
  }
}

// Test must make real HTTP call
test('should get user', () async {
  final service = UserService();
  final user = await service.getUser('123');  // Real API call!
  expect(user.id, '123');
});
```

### With DI (Easy to Test)

```dart
// ✅ Testable - dependencies injected
class UserService {
  final HttpClient client;
  
  UserService(this.client);
  
  Future<User> getUser(String id) async {
    final response = await client.get('api.com/users/$id');
    return User.fromJson(json.decode(response));
  }
}

// Test with mock
test('should get user', () async {
  // Arrange
  final mockClient = MockHttpClient();
  when(mockClient.get('api.com/users/123'))
      .thenAnswer((_) async => '{"id": "123", "name": "John"}');
  
  final service = UserService(mockClient);
  
  // Act
  final user = await service.getUser('123');
  
  // Assert
  expect(user.id, '123');
  expect(user.name, 'John');
  verify(mockClient.get('api.com/users/123')).called(1);
});
```

### Testing with get_it

```dart
// production_injection_container.dart
void setupProduction() {
  sl.registerLazySingleton<UserRepository>(
    () => UserRepositoryImpl(/* ... */),
  );
}

// test_injection_container.dart
void setupTest() {
  sl.reset();
  sl.registerLazySingleton<UserRepository>(
    () => MockUserRepository(),
  );
}

// In tests
setUp(() {
  setupTest();
});

test('BLoC should load user', () async {
  final bloc = sl<UserBloc>();
  bloc.add(LoadUserEvent('123'));
  
  await expectLater(
    bloc.stream,
    emitsInOrder([
      UserLoading(),
      UserLoaded(mockUser),
    ]),
  );
});
```

---

## 📝 Summary

### DI Benefits
- ✅ Loose coupling
- ✅ Easy testing
- ✅ Flexibility
- ✅ Maintainability
- ✅ Reusability

### get_it Registration Types
| Type | Creates | When Created | Use For |
|------|---------|--------------|---------|
| `registerFactory()` | New instance each time | On request | BLoCs, ViewModels |
| `registerLazySingleton()` | Single instance | On first request | Repositories, Use Cases |
| `registerSingleton()` | Single instance | At registration | Pre-initialized objects |
| `registerFactoryAsync()` | New instance | Async on request | Async factories |
| `registerLazySingletonAsync()` | Single instance | Async on first request | SharedPreferences, Firebase |

---

Part 4: Data Layer, Repositories & Caching

## 📚 Table of Contents
- [Data Layer Overview](#data-layer-overview)
- [Repository Pattern](#repository-pattern)
- [Data Sources](#data-sources)
- [Models vs Entities](#models-vs-entities)
- [Hive Database Deep Dive](#hive-database-deep-dive)
- [Caching Strategies](#caching-strategies)
- [Error Handling](#error-handling)
- [HTTP vs Dio](#http-vs-dio)

---

## 🎯 Data Layer Overview

The **Data Layer** is responsible for:
- Fetching data from external sources (API, Database, Files)
- Transforming external data to domain entities
- Caching data for offline access
- Implementing repository contracts from domain layer

```
┌─────────────────────────────────────────────────────────┐
│                     DATA LAYER                           │
│                                                          │
│  ┌──────────────┐      ┌──────────────┐                │
│  │  Repository  │◀────▶│ Remote Data  │ (API)          │
│  │     Impl     │      │    Source    │                │
│  └──────┬───────┘      └──────────────┘                │
│         │                                                │
│         ├──────────────┐                                │
│         │              │                                │
│         ▼              ▼                                │
│  ┌──────────────┐ ┌──────────────┐                     │
│  │  Local Data  │ │    Models    │                     │
│  │    Source    │ │  (JSON/Hive) │                     │
│  └──────────────┘ └──────────────┘                     │
│         │                                                │
│         ▼                                                │
│     (Hive/SQLite/SharedPreferences)                     │
│                                                          │
└─────────────────────────────────────────────────────────┘
```

---

## 📦 Repository Pattern

**Repository** = Abstraction that mediates between domain and data layers

### Why Repository Pattern?

```dart
// ❌ WITHOUT Repository: UI knows about data sources
class ProductPage extends StatefulWidget {
  @override
  _ProductPageState createState() => _ProductPageState();
}

class _ProductPageState extends State<ProductPage> {
  Future<List<Product>> loadProducts() async {
    // Option 1: Try API
    try {
      final response = await http.get(Uri.parse('api.com/products'));
      return parseProducts(response.body);
    } catch (e) {
      // Option 2: Try cache
      try {
        final box = Hive.box<Product>('products');
        return box.values.toList();
      } catch (e) {
        throw Exception('No data available');
      }
    }
  }
}

// Problems:
// 1. UI knows about HTTP and Hive
// 2. Data access logic duplicated everywhere
// 3. Cannot test UI without external dependencies
// 4. Cannot change data source without changing UI
```

```dart
// ✅ WITH Repository: Clean separation
class ProductPage extends StatelessWidget {
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ProductBloc(getProducts: sl()),
      child: ProductView(),
    );
  }
}

class ProductBloc extends Bloc<ProductEvent, ProductState> {
  final GetProducts getProducts;
  
  // Bloc doesn't know about HTTP, Hive, or any data source
  // It only knows the repository interface
  Future<void> _onLoadProducts(/* ... */) async {
    final result = await getProducts();  // Repository handles everything
  }
}

// Benefits:
// 1. UI doesn't know about data sources
// 2. Data access logic centralized in repository
// 3. Easy to test (mock repository)
// 4. Easy to swap data sources
```

### Repository Structure

```dart
// 1. Domain Layer: Interface (Contract)
abstract class ProductRepository {
  Future<Either<Failure, List<Product>>> getProducts();
  Future<Either<Failure, Product>> getProductById(String id);
  Future<Either<Failure, void>> saveProduct(Product product);
}

// 2. Data Layer: Implementation
class ProductRepositoryImpl implements ProductRepository {
  final ProductRemoteDataSource remoteDataSource;
  final ProductLocalDataSource localDataSource;
  final NetworkInfo networkInfo;
  
  ProductRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
    required this.networkInfo,
  });
  
  @override
  Future<Either<Failure, List<Product>>> getProducts() async {
    // Check network connectivity
    if (await networkInfo.isConnected) {
      try {
        // Try remote first
        final products = await remoteDataSource.getProducts();
        
        // Cache for offline use
        await localDataSource.cacheProducts(products);
        
        return Right(products);
      } on ServerException {
        return Left(ServerFailure('Failed to fetch from server'));
      }
    } else {
      try {
        // Fallback to cache when offline
        final cachedProducts = await localDataSource.getCachedProducts();
        return Right(cachedProducts);
      } on CacheException {
        return Left(CacheFailure('No cached data available'));
      }
    }
  }
}
```

---

## 🔌 Data Sources

**Data Source** = Component that directly interacts with external systems

### Remote Data Source (API)

```dart
// Interface
abstract class ProductRemoteDataSource {
  Future<List<ProductModel>> getProducts();
  Future<ProductModel> getProductById(String id);
  Future<void> createProduct(ProductModel product);
}

// Implementation
class ProductRemoteDataSourceImpl implements ProductRemoteDataSource {
  final http.Client client;
  static const String baseUrl = 'https://api.example.com';
  
  ProductRemoteDataSourceImpl(this.client);
  
  @override
  Future<List<ProductModel>> getProducts() async {
    final response = await client.get(
      Uri.parse('$baseUrl/products'),
      headers: {'Content-Type': 'application/json'},
    );
    
    if (response.statusCode == 200) {
      final List<dynamic> jsonList = json.decode(response.body);
      return jsonList.map((json) => ProductModel.fromJson(json)).toList();
    } else if (response.statusCode == 404) {
      throw NotFoundException();
    } else if (response.statusCode >= 500) {
      throw ServerException();
    } else {
      throw ServerException();
    }
  }
  
  @override
  Future<ProductModel> getProductById(String id) async {
    final response = await client.get(
      Uri.parse('$baseUrl/products/$id'),
    );
    
    if (response.statusCode == 200) {
      return ProductModel.fromJson(json.decode(response.body));
    } else {
      throw ServerException();
    }
  }
  
  @override
  Future<void> createProduct(ProductModel product) async {
    final response = await client.post(
      Uri.parse('$baseUrl/products'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode(product.toJson()),
    );
    
    if (response.statusCode != 201) {
      throw ServerException();
    }
  }
}
```

### Local Data Source (Cache)

```dart
// Interface
abstract class ProductLocalDataSource {
  Future<List<ProductModel>> getCachedProducts();
  Future<void> cacheProducts(List<ProductModel> products);
  Future<ProductModel> getCachedProduct(String id);
  Future<void> cacheProduct(ProductModel product);
  Future<void> clearCache();
}

// Implementation with Hive
class ProductLocalDataSourceImpl implements ProductLocalDataSource {
  final Box<ProductModel> productBox;
  
  ProductLocalDataSourceImpl(this.productBox);
  
  @override
  Future<List<ProductModel>> getCachedProducts() async {
    try {
      return productBox.values.toList();
    } catch (e) {
      throw CacheException();
    }
  }
  
  @override
  Future<void> cacheProducts(List<ProductModel> products) async {
    try {
      await productBox.clear();
      for (final product in products) {
        await productBox.put(product.id, product);
      }
    } catch (e) {
      throw CacheException();
    }
  }
  
  @override
  Future<ProductModel> getCachedProduct(String id) async {
    try {
      final product = productBox.get(id);
      if (product == null) {
        throw CacheException();
      }
      return product;
    } catch (e) {
      throw CacheException();
    }
  }
  
  @override
  Future<void> cacheProduct(ProductModel product) async {
    try {
      await productBox.put(product.id, product);
    } catch (e) {
      throw CacheException();
    }
  }
  
  @override
  Future<void> clearCache() async {
    try {
      await productBox.clear();
    } catch (e) {
      throw CacheException();
    }
  }
}
```

---

## 🎭 Models vs Entities

### Entity (Domain Layer)

**Purpose**: Business object representing core concept

```dart
// domain/entities/product.dart
class Product extends Equatable {
  final String id;
  final String name;
  final double price;
  final String description;
  final DateTime createdAt;
  
  const Product({
    required this.id,
    required this.name,
    required this.price,
    required this.description,
    required this.createdAt,
  });
  
  // Business logic
  bool get isExpensive => price > 1000;
  bool get isNew => DateTime.now().difference(createdAt).inDays < 30;
  
  @override
  List<Object?> get props => [id, name, price, description, createdAt];
}
```

### Model (Data Layer)

**Purpose**: Data transfer object with serialization

```dart
// data/models/product_model.dart
@HiveType(typeId: 0)
class ProductModel extends Product {
  @HiveField(0)
  final String id;
  
  @HiveField(1)
  final String name;
  
  @HiveField(2)
  final double price;
  
  @HiveField(3)
  final String description;
  
  @HiveField(4)
  final DateTime createdAt;
  
  const ProductModel({
    required this.id,
    required this.name,
    required this.price,
    required this.description,
    required this.createdAt,
  }) : super(
    id: id,
    name: name,
    price: price,
    description: description,
    createdAt: createdAt,
  );
  
  // JSON serialization (for API)
  factory ProductModel.fromJson(Map<String, dynamic> json) {
    return ProductModel(
      id: json['product_id'],
      name: json['product_name'],
      price: (json['price'] as num).toDouble(),
      description: json['desc'] ?? '',
      createdAt: DateTime.parse(json['created_timestamp']),
    );
  }
  
  Map<String, dynamic> toJson() {
    return {
      'product_id': id,
      'product_name': name,
      'price': price,
      'desc': description,
      'created_timestamp': createdAt.toIso8601String(),
    };
  }
  
  // Convert from entity
  factory ProductModel.fromEntity(Product product) {
    return ProductModel(
      id: product.id,
      name: product.name,
      price: product.price,
      description: product.description,
      createdAt: product.createdAt,
    );
  }
}
```

### Why Separate?

**Scenario**: API changes field name from `product_name` to `name`

```dart
// ✅ With separation: Change only model
factory ProductModel.fromJson(Map<String, dynamic> json) {
  return ProductModel(
    id: json['product_id'],
    name: json['name'],  // ← Changed here only
    price: (json['price'] as num).toDouble(),
    // ...
  );
}

// Domain layer unchanged ✅
// Presentation layer unchanged ✅
// Only model updated ⚙️
```

```dart
// ❌ Without separation: Change everywhere
// Every widget using product.name needs update
// Every test needs update
// Every BLoC needs update
```

---

## 💾 Hive Database Deep Dive

**Hive** = Fast, lightweight NoSQL database written in pure Dart

### Why Hive?

| Feature | Hive | SQLite | SharedPreferences |
|---------|------|--------|-------------------|
| Speed | ⚡ Very Fast | 🐢 Slower | ⚡ Fast |
| Type Safety | ✅ Yes | ❌ No | ❌ Limited |
| Complex Objects | ✅ Yes | ⚙️ Manual | ❌ No |
| Size Limit | ❌ None | ❌ None | ⚠️ Limited |
| Relationships | ⚙️ Manual | ✅ Foreign Keys | ❌ No |
| Queries | ⚙️ Filter in Dart | ✅ SQL | ❌ No |
| Migration | ⚙️ Manual | ✅ Built-in | ❌ N/A |

**Best For**:
- Caching API responses
- Storing user preferences (beyond simple key-value)
- Offline-first apps
- Apps needing fast local storage

---

### Setting Up Hive

#### 1. Add Dependencies

```yaml
# pubspec.yaml
dependencies:
  hive: ^2.2.3
  hive_flutter: ^1.1.0

dev_dependencies:
  hive_generator: ^2.0.1
  build_runner: ^2.4.13
```

#### 2. Initialize Hive

```dart
// main.dart
import 'package:hive_flutter/hive_flutter.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Hive
  await Hive.initFlutter();
  
  // Register type adapters
  Hive.registerAdapter(ProductModelAdapter());
  Hive.registerAdapter(UserModelAdapter());
  
  // Open boxes
  await Hive.openBox<ProductModel>('products');
  await Hive.openBox<UserModel>('users');
  await Hive.openBox<int>('favorites');
  
  runApp(MyApp());
}
```

#### 3. Create Type Adapter

```dart
// data/models/product_model.dart
import 'package:hive/hive.dart';

part 'product_model.g.dart';  // Generated file

@HiveType(typeId: 0)  // Unique ID for this type
class ProductModel extends Product {
  @HiveField(0)  // Field index
  final String id;
  
  @HiveField(1)
  final String name;
  
  @HiveField(2)
  final double price;
  
  @HiveField(3)
  final String description;
  
  @HiveField(4)
  final DateTime createdAt;
  
  const ProductModel({
    required this.id,
    required this.name,
    required this.price,
    required this.description,
    required this.createdAt,
  }) : super(
    id: id,
    name: name,
    price: price,
    description: description,
    createdAt: createdAt,
  );
}
```

#### 4. Generate Adapter

```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

This generates `product_model.g.dart`:

```dart
// GENERATED CODE - DO NOT MODIFY BY HAND

class ProductModelAdapter extends TypeAdapter<ProductModel> {
  @override
  final int typeId = 0;

  @override
  ProductModel read(BinaryReader reader) {
    return ProductModel(
      id: reader.read(),
      name: reader.read(),
      price: reader.read(),
      description: reader.read(),
      createdAt: reader.read(),
    );
  }

  @override
  void write(BinaryWriter writer, ProductModel obj) {
    writer.write(obj.id);
    writer.write(obj.name);
    writer.write(obj.price);
    writer.write(obj.description);
    writer.write(obj.createdAt);
  }
}
```

---

### Using Hive

#### CRUD Operations

```dart
// Get box
final box = Hive.box<ProductModel>('products');

// CREATE
await box.put('product-1', product1);  // Key-value
await box.add(product2);               // Auto-generated key

// READ
final product = box.get('product-1');      // Get by key
final allProducts = box.values.toList();   // Get all
final firstFive = box.values.take(5);      // Get first 5

// UPDATE
await box.put('product-1', updatedProduct);

// DELETE
await box.delete('product-1');             // Delete one
await box.clear();                         // Delete all

// CHECK EXISTS
final exists = box.containsKey('product-1');

// COUNT
final count = box.length;
```

#### Filtering

```dart
// Get box
final box = Hive.box<ProductModel>('products');

// Filter expensive products
final expensiveProducts = box.values
    .where((product) => product.price > 1000)
    .toList();

// Filter by category
final electronics = box.values
    .where((product) => product.category == 'Electronics')
    .toList();

// Sort by price
final sortedByPrice = box.values
    .toList()
    ..sort((a, b) => a.price.compareTo(b.price));

// Complex query
final newExpensiveProducts = box.values
    .where((p) => p.price > 1000 && p.isNew)
    .toList();
```

#### Watching for Changes

```dart
// Listen to box changes
box.watch().listen((event) {
  print('Box changed!');
  print('Key: ${event.key}');
  print('Value: ${event.value}');
  print('Deleted: ${event.deleted}');
});

// Listen to specific key
box.watch(key: 'product-1').listen((event) {
  print('Product 1 changed!');
});
```

---

### Hive Best Practices

#### 1. Use Type-Safe Boxes

```dart
// ✅ GOOD: Type-safe
final Box<ProductModel> productBox = Hive.box<ProductModel>('products');
final product = productBox.get('1');  // Returns ProductModel?

// ❌ BAD: Not type-safe
final Box productBox = Hive.box('products');
final product = productBox.get('1');  // Returns dynamic
```

#### 2. Use Descriptive Box Names

```dart
// ✅ GOOD
await Hive.openBox<ProductModel>('product_cache');
await Hive.openBox<int>('user_favorites');
await Hive.openBox<String>('auth_tokens');

// ❌ BAD
await Hive.openBox('box1');
await Hive.openBox('data');
await Hive.openBox('cache');
```

#### 3. Close Boxes When Done

```dart
// Close specific box
await productBox.close();

// Close all boxes
await Hive.close();

// Check if box is open
if (!productBox.isOpen) {
  await Hive.openBox<ProductModel>('products');
}
```

#### 4. Handle Errors

```dart
try {
  await box.put('key', value);
} on HiveError catch (e) {
  print('Hive error: ${e.message}');
  throw CacheException();
} catch (e) {
  print('Unknown error: $e');
  throw CacheException();
}
```

#### 5. Use Lazy Boxes for Large Data

```dart
// Regular box: Loads all data into memory
final box = await Hive.openBox<ProductModel>('products');

// Lazy box: Loads data only when accessed
final lazyBox = await Hive.openLazyBox<ProductModel>('products');

// Access is async
final product = await lazyBox.get('1');
```

---

## 💡 Caching Strategies

### 1. Cache-First (Offline-First)

**Strategy**: Always check cache first, fetch from network only if cache miss

```dart
@override
Future<Either<Failure, List<Product>>> getProducts() async {
  try {
    // 1. Try cache first
    final cachedProducts = await localDataSource.getCachedProducts();
    
    if (cachedProducts.isNotEmpty) {
      // 2. Return cached data immediately
      return Right(cachedProducts);
    }
  } on CacheException {
    // Cache is empty, continue to network
  }
  
  // 3. Fetch from network
  if (await networkInfo.isConnected) {
    try {
      final products = await remoteDataSource.getProducts();
      
      // 4. Cache for next time
      await localDataSource.cacheProducts(products);
      
      return Right(products);
    } on ServerException {
      return Left(ServerFailure('Failed to fetch'));
    }
  } else {
    return Left(NetworkFailure('No internet connection'));
  }
}

// Best for:
// - News apps
// - Social media feeds
// - Content that changes infrequently
```

### 2. Network-First (Online-First)

**Strategy**: Always try network first, fallback to cache if network fails

```dart
@override
Future<Either<Failure, List<Product>>> getProducts() async {
  if (await networkInfo.isConnected) {
    try {
      // 1. Try network first
      final products = await remoteDataSource.getProducts();
      
      // 2. Update cache
      await localDataSource.cacheProducts(products);
      
      return Right(products);
    } on ServerException {
      // Network failed, fallback to cache
      try {
        final cachedProducts = await localDataSource.getCachedProducts();
        return Right(cachedProducts);
      } on CacheException {
        return Left(CacheFailure('No cached data'));
      }
    }
  } else {
    // 3. Offline: use cache
    try {
      final cachedProducts = await localDataSource.getCachedProducts();
      return Right(cachedProducts);
    } on CacheException {
      return Left(CacheFailure('No cached data'));
    }
  }
}

// Best for:
// - Stock prices
// - Weather data
// - Real-time information
```

### 3. Cache with Expiration

**Strategy**: Use cache if fresh, otherwise fetch new data

```dart
class ProductLocalDataSourceImpl implements ProductLocalDataSource {
  final Box<ProductModel> productBox;
  final Box<DateTime> metadataBox;
  static const Duration cacheValidity = Duration(hours: 1);
  
  ProductLocalDataSourceImpl(this.productBox, this.metadataBox);
  
  @override
  Future<List<ProductModel>> getCachedProducts() async {
    final lastUpdated = metadataBox.get('products_last_updated');
    
    if (lastUpdated == null) {
      throw CacheException();  // No cache
    }
    
    final cacheAge = DateTime.now().difference(lastUpdated);
    
    if (cacheAge > cacheValidity) {
      throw CacheException();  // Cache expired
    }
    
    return productBox.values.toList();
  }
  
  @override
  Future<void> cacheProducts(List<ProductModel> products) async {
    await productBox.clear();
    for (final product in products) {
      await productBox.put(product.id, product);
    }
    
    // Update timestamp
    await metadataBox.put('products_last_updated', DateTime.now());
  }
}

// Best for:
// - Product catalogs
// - User profiles
// - Configuration data
```

### 4. Stale-While-Revalidate

**Strategy**: Return cache immediately, fetch new data in background

```dart
@override
Future<Either<Failure, List<Product>>> getProducts() async {
  // 1. Return cached data immediately (if available)
  try {
    final cachedProducts = await localDataSource.getCachedProducts();
    
    // Emit cached data
    _productsController.add(Right(cachedProducts));
  } on CacheException {
    // No cache, continue
  }
  
  // 2. Fetch fresh data in background
  if (await networkInfo.isConnected) {
    try {
      final products = await remoteDataSource.getProducts();
      
      // 3. Update cache
      await localDataSource.cacheProducts(products);
      
      // 4. Emit fresh data
      _productsController.add(Right(products));
      
      return Right(products);
    } on ServerException {
      return Left(ServerFailure('Failed to fetch'));
    }
  }
  
  return Left(NetworkFailure('No connection'));
}

// Best for:
// - Apps where stale data is acceptable
// - Improving perceived performance
// - Instagram/Facebook-like feeds
```

---

## ⚠️ Error Handling

### Exception Hierarchy

```dart
// core/error/exceptions.dart

// Base exception
abstract class AppException implements Exception {
  final String message;
  AppException([this.message = 'An error occurred']);
}

// Server/API exceptions
class ServerException extends AppException {
  ServerException([String message = 'Server error']) : super(message);
}

class NotFoundException extends ServerException {
  NotFoundException([String message = 'Resource not found']) : super(message);
}

class UnauthorizedException extends ServerException {
  UnauthorizedException([String message = 'Unauthorized']) : super(message);
}

// Cache exceptions
class CacheException extends AppException {
  CacheException([String message = 'Cache error']) : super(message);
}

// Network exceptions
class NetworkException extends AppException {
  NetworkException([String message = 'No internet']) : super(message);
}
```

### Failure Hierarchy

```dart
// core/error/failures.dart

// Base failure
abstract class Failure extends Equatable {
  final String message;
  
  const Failure(this.message);
  
  @override
  List<Object> get props => [message];
}

// Concrete failures
class ServerFailure extends Failure {
  const ServerFailure(String message) : super(message);
}

class CacheFailure extends Failure {
  const CacheFailure(String message) : super(message);
}

class NetworkFailure extends Failure {
  const NetworkFailure(String message) : super(message);
}
```

### Exception → Failure Mapping

```dart
// Repository
@override
Future<Either<Failure, List<Product>>> getProducts() async {
  try {
    final products = await remoteDataSource.getProducts();
    return Right(products);
  } on ServerException catch (e) {
    return Left(ServerFailure(e.message));
  } on NotFoundException catch (e) {
    return Left(ServerFailure('Products not found'));
  } on NetworkException catch (e) {
    return Left(NetworkFailure(e.message));
  } catch (e) {
    return Left(ServerFailure('Unexpected error: $e'));
  }
}
```

---

## 🌐 HTTP vs Dio

### HTTP Package

**Pros**:
- ✅ Official Dart package
- ✅ Lightweight
- ✅ Simple API
- ✅ Good for basic requests

**Cons**:
- ❌ No interceptors
- ❌ No automatic retry
- ❌ Limited error handling
- ❌ No request/response transformation

```dart
// Using http
import 'package:http/http.dart' as http;

final response = await http.get(
  Uri.parse('https://api.example.com/products'),
  headers: {'Authorization': 'Bearer $token'},
);

if (response.statusCode == 200) {
  final data = json.decode(response.body);
  return data;
} else {
  throw ServerException();
}
```

### Dio Package

**Pros**:
- ✅ Interceptors (logging, auth, retry)
- ✅ Request/response transformation
- ✅ File upload/download with progress
- ✅ Timeout configuration
- ✅ Better error handling
- ✅ FormData support

**Cons**:
- ❌ Larger package size
- ❌ More complex API

```dart
// Using Dio
import 'package:dio/dio.dart';

final dio = Dio(BaseOptions(
  baseUrl: 'https://api.example.com',
  connectTimeout: Duration(seconds: 5),
  receiveTimeout: Duration(seconds: 3),
));

// Add interceptor
dio.interceptors.add(InterceptorsWrapper(
  onRequest: (options, handler) {
    options.headers['Authorization'] = 'Bearer $token';
    return handler.next(options);
  },
  onError: (error, handler) {
    if (error.response?.statusCode == 401) {
      // Refresh token
    }
    return handler.next(error);
  },
));

// Make request
try {
  final response = await dio.get('/products');
  return response.data;
} on DioException catch (e) {
  if (e.type == DioExceptionType.connectionTimeout) {
    throw NetworkException();
  } else if (e.response?.statusCode == 404) {
    throw NotFoundException();
  } else {
    throw ServerException();
  }
}
```

### When to Use Which?

**Use HTTP when**:
- Simple REST API calls
- Minimal requirements
- Package size matters
- No need for interceptors

**Use Dio when**:
- Need interceptors (auth, logging, retry)
- File uploads/downloads
- Complex error handling
- Request/response transformation
- Large production apps

---

Part 5: Folder Structure & Organization

## 📚 Table of Contents
- [Overview](#overview)
- [Clean Architecture Folder Structure](#clean-architecture-folder-structure)
- [Feature-Based Organization](#feature-based-organization)
- [Layer Structure](#layer-structure)
- [Core Components](#core-components)
- [File Naming Conventions](#file-naming-conventions)
- [Scaling Strategies](#scaling-strategies)
- [Common Pitfalls](#common-pitfalls)

---

## 🎯 Overview

**Good folder structure**:
- ✅ Makes code easy to find
- ✅ Enforces architectural boundaries
- ✅ Scales with project growth
- ✅ Improves team collaboration
- ✅ Facilitates testing

**Bad folder structure**:
- ❌ Mixed concerns
- ❌ Hard to navigate
- ❌ Difficult to test
- ❌ Architectural violations
- ❌ Becomes unmanageable

---

## 🏗️ Clean Architecture Folder Structure

### Basic Structure

```
lib/
├── main.dart                          # App entry point
├── core/                              # Shared across features
│   ├── constants/
│   │   ├── api_constants.dart
│   │   └── app_constants.dart
│   ├── error/
│   │   ├── exceptions.dart            # Data layer exceptions
│   │   └── failures.dart              # Domain layer failures
│   ├── network/
│   │   └── network_info.dart          # Connectivity checker
│   ├── utils/
│   │   ├── date_formatter.dart
│   │   └── validators.dart
│   └── widgets/                       # Reusable widgets
│       ├── custom_button.dart
│       └── loading_indicator.dart
│
├── features/                          # Feature modules
│   ├── authentication/
│   │   ├── data/
│   │   │   ├── datasources/
│   │   │   │   ├── auth_local_datasource.dart
│   │   │   │   └── auth_remote_datasource.dart
│   │   │   ├── models/
│   │   │   │   └── user_model.dart
│   │   │   └── repositories/
│   │   │       └── auth_repository_impl.dart
│   │   │
│   │   ├── domain/
│   │   │   ├── entities/
│   │   │   │   └── user.dart
│   │   │   ├── repositories/
│   │   │   │   └── auth_repository.dart
│   │   │   └── usecases/
│   │   │       ├── login.dart
│   │   │       ├── logout.dart
│   │   │       └── register.dart
│   │   │
│   │   └── presentation/
│   │       ├── bloc/
│   │       │   ├── auth_bloc.dart
│   │       │   ├── auth_event.dart
│   │       │   └── auth_state.dart
│   │       ├── pages/
│   │       │   ├── login_page.dart
│   │       │   └── register_page.dart
│   │       └── widgets/
│   │           ├── login_form.dart
│   │           └── password_field.dart
│   │
│   ├── products/
│   │   ├── data/
│   │   ├── domain/
│   │   └── presentation/
│   │
│   └── profile/
│       ├── data/
│       ├── domain/
│       └── presentation/
│
└── injection_container.dart           # Dependency injection setup
```

---

## 🎨 Feature-Based Organization

### Why Feature-Based?

```
# ❌ BAD: Layer-first (doesn't scale)
lib/
├── models/
│   ├── user.dart
│   ├── product.dart
│   ├── order.dart
│   └── ... (100+ files)
├── repositories/
│   ├── user_repository.dart
│   ├── product_repository.dart
│   └── ... (100+ files)
├── blocs/
│   ├── user_bloc.dart
│   ├── product_bloc.dart
│   └── ... (100+ files)
└── pages/
    ├── user_page.dart
    ├── product_page.dart
    └── ... (100+ files)

# Problems:
# - Hard to find related files
# - Difficult to understand feature scope
# - Can't work on features independently
# - Hard to delete features
```

```
# ✅ GOOD: Feature-first (scales well)
lib/
└── features/
    ├── authentication/    # All auth-related code
    │   ├── data/
    │   ├── domain/
    │   └── presentation/
    │
    ├── products/         # All product-related code
    │   ├── data/
    │   ├── domain/
    │   └── presentation/
    │
    └── orders/           # All order-related code
        ├── data/
        ├── domain/
        └── presentation/

# Benefits:
# ✅ Easy to find feature code
# ✅ Clear feature boundaries
# ✅ Can work on features independently
# ✅ Easy to delete/extract features
# ✅ Better for team collaboration
```

---

## 📂 Layer Structure

### Presentation Layer

```
features/products/presentation/
├── bloc/                              # State management
│   ├── product_list/
│   │   ├── product_list_bloc.dart
│   │   ├── product_list_event.dart
│   │   └── product_list_state.dart
│   │
│   └── product_detail/
│       ├── product_detail_bloc.dart
│       ├── product_detail_event.dart
│       └── product_detail_state.dart
│
├── pages/                             # Full screens
│   ├── product_list_page.dart
│   └── product_detail_page.dart
│
└── widgets/                           # Reusable components
    ├── product_card.dart
    ├── product_grid.dart
    └── add_to_cart_button.dart
```

**Naming Convention**:
- BLoC: `product_list_bloc.dart`
- Events: `product_list_event.dart`
- States: `product_list_state.dart`
- Pages: `product_list_page.dart`
- Widgets: `product_card.dart`

---

### Domain Layer

```
features/products/domain/
├── entities/                          # Business objects
│   ├── product.dart
│   └── category.dart
│
├── repositories/                      # Repository interfaces
│   └── product_repository.dart
│
└── usecases/                          # Business logic
    ├── get_products.dart
    ├── get_product_by_id.dart
    ├── search_products.dart
    └── filter_products.dart
```

**Naming Convention**:
- Entities: `product.dart` (singular noun)
- Repositories: `product_repository.dart`
- Use Cases: `get_products.dart` (verb + noun)

**Use Case Examples**:
- ✅ `login.dart`
- ✅ `get_products.dart`
- ✅ `update_profile.dart`
- ❌ `product_usecase.dart` (too vague)
- ❌ `usecase1.dart` (meaningless)

---

### Data Layer

```
features/products/data/
├── datasources/                       # External data access
│   ├── product_remote_datasource.dart # API calls
│   └── product_local_datasource.dart  # Cache/DB
│
├── models/                            # Data transfer objects
│   ├── product_model.dart
│   ├── product_model.g.dart           # Generated (Hive/JSON)
│   └── category_model.dart
│
└── repositories/                      # Repository implementations
    └── product_repository_impl.dart
```

**Naming Convention**:
- Remote Data Source: `product_remote_datasource.dart`
- Local Data Source: `product_local_datasource.dart`
- Models: `product_model.dart`
- Repository Impl: `product_repository_impl.dart`

---

## 🔧 Core Components

### Core Folder Structure

```
lib/core/
├── constants/                         # App-wide constants
│   ├── api_constants.dart
│   │   ├── API_BASE_URL
│   │   ├── API_TIMEOUT
│   │   └── Endpoints
│   │
│   ├── app_constants.dart
│   │   ├── APP_NAME
│   │   ├── VERSION
│   │   └── Cache durations
│   │
│   └── route_constants.dart
│       ├── LOGIN_ROUTE
│       ├── HOME_ROUTE
│       └── PRODUCT_DETAIL_ROUTE
│
├── error/                             # Error handling
│   ├── exceptions.dart                # Data layer exceptions
│   │   ├── ServerException
│   │   ├── CacheException
│   │   └── NetworkException
│   │
│   └── failures.dart                  # Domain layer failures
│       ├── ServerFailure
│       ├── CacheFailure
│       └── NetworkFailure
│
├── network/                           # Network utilities
│   ├── network_info.dart              # Connectivity checker
│   ├── http_client.dart               # Custom HTTP client
│   └── interceptors/
│       ├── auth_interceptor.dart
│       └── logging_interceptor.dart
│
├── utils/                             # Utility functions
│   ├── date_formatter.dart
│   ├── validators.dart
│   ├── string_extensions.dart
│   └── number_extensions.dart
│
├── theme/                             # App theming
│   ├── app_theme.dart
│   ├── app_colors.dart
│   ├── app_text_styles.dart
│   └── app_dimensions.dart
│
└── widgets/                           # Reusable widgets
    ├── custom_button.dart
    ├── custom_text_field.dart
    ├── loading_indicator.dart
    ├── error_widget.dart
    └── empty_state_widget.dart
```

---

### When to Put Code in Core?

**✅ Put in Core if**:
- Used by 3+ features
- Fundamental to app architecture
- Defines app-wide contracts (error handling)
- Shared utilities (date formatting, validators)

**❌ Don't put in Core if**:
- Used by only one feature
- Feature-specific logic
- Temporary/experimental code

**Examples**:

```dart
// ✅ GOOD: In core (used everywhere)
// lib/core/widgets/custom_button.dart
class CustomButton extends StatelessWidget {
  final String text;
  final VoidCallback onPressed;
  // Used in login, products, profile, etc.
}

// lib/core/utils/validators.dart
class Validators {
  static bool isValidEmail(String email) { /* ... */ }
  static bool isValidPhone(String phone) { /* ... */ }
  // Used by all forms
}

// ❌ BAD: In core (product-specific)
// lib/core/widgets/product_card.dart
class ProductCard extends StatelessWidget {
  // Should be in features/products/presentation/widgets/
}

// lib/core/utils/product_helper.dart
class ProductHelper {
  static double calculateDiscount(/* ... */) { /* ... */ }
  // Should be in features/products/domain/
}
```

---

## 📝 File Naming Conventions

### General Rules

1. **Use snake_case for files**: `product_list_page.dart`
2. **Match file name to main class**: `ProductListPage` in `product_list_page.dart`
3. **Be descriptive**: `get_products.dart` not `usecase1.dart`
4. **Use standard suffixes**:

```
# Pages
product_list_page.dart        → ProductListPage
user_profile_page.dart        → UserProfilePage

# Widgets
product_card.dart             → ProductCard
custom_button.dart            → CustomButton

# BLoC
product_list_bloc.dart        → ProductListBloc
product_list_event.dart       → ProductListEvent + concrete events
product_list_state.dart       → ProductListState + concrete states

# Use Cases
get_products.dart             → GetProducts
update_user_profile.dart      → UpdateUserProfile

# Repositories
product_repository.dart       → ProductRepository (interface)
product_repository_impl.dart  → ProductRepositoryImpl (implementation)

# Data Sources
product_remote_datasource.dart → ProductRemoteDataSource
product_local_datasource.dart  → ProductLocalDataSource

# Models
product_model.dart            → ProductModel
user_model.dart               → UserModel

# Entities
product.dart                  → Product
user.dart                     → User
```

---

### Class Naming

```dart
// ✅ GOOD: Clear, follows conventions
class ProductListPage extends StatelessWidget { }
class ProductCard extends StatelessWidget { }
class GetProducts implements UseCase { }
class ProductRepository { }
class ProductModel extends Product { }

// ❌ BAD: Unclear, doesn't follow conventions
class ProductList { }  // Is it a page? Widget? Model?
class Card { }         // Too generic
class Products { }     // Plural for class name
class ProductRepo { }  // Abbreviation
class PModel { }       // Abbreviation
```

---

## 📈 Scaling Strategies

### Small App (1-3 Features)

```
lib/
├── main.dart
├── core/
│   ├── error/
│   └── widgets/
│
└── features/
    ├── authentication/
    │   ├── data/
    │   ├── domain/
    │   └── presentation/
    │
    └── products/
        ├── data/
        ├── domain/
        └── presentation/
```

**Characteristics**:
- Simple structure
- Few shared components
- Direct navigation

---

### Medium App (4-10 Features)

```
lib/
├── main.dart
├── config/
│   ├── routes/
│   │   └── app_router.dart
│   └── theme/
│       └── app_theme.dart
│
├── core/
│   ├── constants/
│   ├── error/
│   ├── network/
│   ├── utils/
│   └── widgets/
│
├── features/
│   ├── authentication/
│   ├── products/
│   ├── cart/
│   ├── orders/
│   ├── profile/
│   └── settings/
│
└── injection_container.dart
```

**Characteristics**:
- Organized config
- More core utilities
- Centralized routing
- Dependency injection

---

### Large App (10+ Features)

```
lib/
├── main.dart
├── app.dart                           # App widget
│
├── config/
│   ├── routes/
│   │   ├── app_router.dart
│   │   └── route_guards.dart
│   ├── theme/
│   │   ├── light_theme.dart
│   │   └── dark_theme.dart
│   └── environment/
│       ├── dev_config.dart
│       ├── staging_config.dart
│       └── prod_config.dart
│
├── core/
│   ├── constants/
│   ├── error/
│   ├── network/
│   ├── storage/
│   ├── utils/
│   ├── widgets/
│   └── services/                      # App-wide services
│       ├── analytics_service.dart
│       ├── notification_service.dart
│       └── auth_service.dart
│
├── features/
│   ├── authentication/
│   ├── onboarding/
│   ├── products/
│   │   ├── data/
│   │   ├── domain/
│   │   └── presentation/
│   │       ├── bloc/
│   │       │   ├── product_list/
│   │       │   ├── product_detail/
│   │       │   ├── product_search/
│   │       │   └── product_filter/
│   │       ├── pages/
│   │       └── widgets/
│   │
│   ├── cart/
│   ├── checkout/
│   ├── orders/
│   ├── reviews/
│   ├── wishlist/
│   ├── profile/
│   ├── settings/
│   ├── notifications/
│   └── help/
│
├── shared/                            # Shared across multiple features
│   ├── domain/
│   │   ├── entities/
│   │   │   ├── address.dart
│   │   │   └── payment_method.dart
│   │   └── repositories/
│   │       └── analytics_repository.dart
│   │
│   └── data/
│       ├── models/
│       └── repositories/
│
└── injection_container.dart
```

**Characteristics**:
- Modular features
- Shared components
- Multiple BLoCs per feature
- Environment configs
- App-wide services

---

## 🚫 Common Pitfalls

### 1. Mixed Concerns

```
# ❌ BAD: Mixing layers
lib/features/products/
├── product.dart                    # Entity
├── product_model.dart              # Model
├── product_page.dart               # Page
└── product_repository.dart         # Repository

# Layer boundaries violated!
```

```
# ✅ GOOD: Clear layers
lib/features/products/
├── domain/
│   ├── entities/
│   │   └── product.dart
│   └── repositories/
│       └── product_repository.dart
│
├── data/
│   └── models/
│       └── product_model.dart
│
└── presentation/
    └── pages/
        └── product_page.dart
```

---

### 2. Circular Dependencies

```
# ❌ BAD: Features depending on each other
features/products/
└── domain/usecases/get_products.dart
    imports '../../../cart/domain/entities/cart.dart'

features/cart/
└── domain/usecases/add_to_cart.dart
    imports '../../../products/domain/entities/product.dart'

# Products depends on Cart
# Cart depends on Products
# = Circular dependency!
```

```
# ✅ GOOD: Use shared module
shared/domain/entities/
├── product.dart
└── cart.dart

features/products/
└── domain/usecases/get_products.dart
    imports '../../../../shared/domain/entities/product.dart'

features/cart/
└── domain/usecases/add_to_cart.dart
    imports '../../../../shared/domain/entities/cart.dart'
```

---

### 3. Too Much in Core

```
# ❌ BAD: Everything in core
lib/core/
├── widgets/
│   ├── product_card.dart           # Product-specific
│   ├── user_avatar.dart            # User-specific
│   ├── order_list_item.dart        # Order-specific
│   └── ... (50+ widgets)
```

```
# ✅ GOOD: Only truly shared widgets in core
lib/core/
└── widgets/
    ├── custom_button.dart          # Used everywhere
    ├── loading_indicator.dart      # Used everywhere
    └── error_widget.dart           # Used everywhere

lib/features/products/presentation/widgets/
└── product_card.dart               # Product-specific

lib/features/profile/presentation/widgets/
└── user_avatar.dart                # Profile-specific
```

---

### 4. Deep Nesting

```
# ❌ BAD: Too deep
lib/features/ecommerce/products/catalog/list/presentation/pages/widgets/cards/product_card.dart

# Hard to navigate
# Long import paths
# Unclear organization
```

```
# ✅ GOOD: Reasonable depth
lib/features/products/presentation/widgets/product_card.dart

# Easy to find
# Clear purpose
# Short imports
```

---

### 5. Inconsistent Naming

```
# ❌ BAD: Inconsistent
lib/features/
├── user_management/           # snake_case
├── Products/                  # PascalCase
├── orders-module/             # kebab-case
└── cart/                      # snake_case

lib/features/products/
├── getProducts.dart           # camelCase
├── ProductCard.dart           # PascalCase
└── product_model.dart         # snake_case
```

```
# ✅ GOOD: Consistent snake_case
lib/features/
├── user_management/
├── products/
├── orders/
└── cart/

lib/features/products/
├── get_products.dart
├── product_card.dart
└── product_model.dart
```

---

## ✅ Best Practices Checklist

### Project Organization
- ✅ Use feature-based structure
- ✅ Separate features by business domain
- ✅ Keep layers distinct within features
- ✅ Use `core/` for shared components only
- ✅ Create `shared/` for cross-feature entities

### File Naming
- ✅ Use snake_case for files
- ✅ Use descriptive names (no abbreviations)
- ✅ Match file name to main class
- ✅ Use standard suffixes (_page, _bloc, _model, etc.)

### Folder Structure
- ✅ Group by feature first, then by layer
- ✅ Keep folder depth reasonable (max 4-5 levels)
- ✅ One main class per file
- ✅ Keep related files together

### Scaling
- ✅ Start simple, add structure as needed
- ✅ Extract to `core/` when used by 3+ features
- ✅ Split large features into sub-features
- ✅ Use `shared/` for cross-cutting concerns

### Dependencies
- ✅ Avoid circular dependencies between features
- ✅ Features should not depend on each other
- ✅ Use `shared/` for common entities
- ✅ Core should not depend on features

---

## 📊 Real-World Example

### E-Commerce App Structure

```
lib/
├── main.dart
├── app.dart
│
├── config/
│   ├── routes/
│   │   └── app_router.dart
│   ├── theme/
│   │   ├── light_theme.dart
│   │   └── dark_theme.dart
│   └── environment/
│       └── environment.dart
│
├── core/
│   ├── constants/
│   │   ├── api_constants.dart
│   │   └── app_constants.dart
│   ├── error/
│   │   ├── exceptions.dart
│   │   └── failures.dart
│   ├── network/
│   │   └── network_info.dart
│   ├── utils/
│   │   ├── validators.dart
│   │   └── formatters.dart
│   └── widgets/
│       ├── custom_button.dart
│       ├── custom_text_field.dart
│       └── loading_indicator.dart
│
├── features/
│   ├── authentication/
│   │   ├── data/
│   │   │   ├── datasources/
│   │   │   │   ├── auth_local_datasource.dart
│   │   │   │   └── auth_remote_datasource.dart
│   │   │   ├── models/
│   │   │   │   └── user_model.dart
│   │   │   └── repositories/
│   │   │       └── auth_repository_impl.dart
│   │   ├── domain/
│   │   │   ├── entities/
│   │   │   │   └── user.dart
│   │   │   ├── repositories/
│   │   │   │   └── auth_repository.dart
│   │   │   └── usecases/
│   │   │       ├── login.dart
│   │   │       ├── logout.dart
│   │   │       └── register.dart
│   │   └── presentation/
│   │       ├── bloc/
│   │       │   ├── auth_bloc.dart
│   │       │   ├── auth_event.dart
│   │       │   └── auth_state.dart
│   │       ├── pages/
│   │       │   ├── login_page.dart
│   │       │   └── register_page.dart
│   │       └── widgets/
│   │           └── login_form.dart
│   │
│   ├── products/
│   │   ├── data/
│   │   │   ├── datasources/
│   │   │   │   ├── product_local_datasource.dart
│   │   │   │   └── product_remote_datasource.dart
│   │   │   ├── models/
│   │   │   │   └── product_model.dart
│   │   │   └── repositories/
│   │   │       └── product_repository_impl.dart
│   │   ├── domain/
│   │   │   ├── entities/
│   │   │   │   └── product.dart
│   │   │   ├── repositories/
│   │   │   │   └── product_repository.dart
│   │   │   └── usecases/
│   │   │       ├── get_products.dart
│   │   │       ├── get_product_details.dart
│   │   │       └── search_products.dart
│   │   └── presentation/
│   │       ├── bloc/
│   │       │   ├── product_list/
│   │       │   │   ├── product_list_bloc.dart
│   │       │   │   ├── product_list_event.dart
│   │       │   │   └── product_list_state.dart
│   │       │   └── product_detail/
│   │       │       ├── product_detail_bloc.dart
│   │       │       ├── product_detail_event.dart
│   │       │       └── product_detail_state.dart
│   │       ├── pages/
│   │       │   ├── product_list_page.dart
│   │       │   └── product_detail_page.dart
│   │       └── widgets/
│   │           ├── product_card.dart
│   │           └── product_grid.dart
│   │
│   ├── cart/
│   │   └── ... (same structure)
│   │
│   └── orders/
│       └── ... (same structure)
│
├── shared/
│   └── domain/
│       └── entities/
│           └── address.dart
│
└── injection_container.dart
```

---

## 🎯 Summary

### Key Principles
1. **Feature-First**: Organize by feature, then by layer
2. **Clear Boundaries**: Maintain distinct layers
3. **Shared Sparingly**: Only put truly shared code in `core/`
4. **Consistent Naming**: Follow conventions everywhere
5. **Scale Gradually**: Start simple, add complexity as needed

### File Organization
- `features/` → Feature modules
- `core/` → Shared utilities, widgets, constants
- `shared/` → Cross-feature domain entities
- `config/` → App-wide configuration

### Naming Conventions
- Files: `snake_case.dart`
- Classes: `PascalCase`
- Use standard suffixes: `_page`, `_bloc`, `_model`, `_impl`

---

## 🎓 Conclusion

**This completes the Architecture Documentation series!**

You now understand:
1. ✅ **Clean Architecture** principles (Part 1)
2. ✅ **BLoC Pattern** for state management (Part 2)
3. ✅ **Dependency Injection** with get_it (Part 3)
4. ✅ **Data Layer** with repositories and Hive (Part 4)
5. ✅ **Folder Structure** best practices (Part 5)

Apply these patterns consistently for:
- Maintainable code
- Testable architecture
- Scalable projects
- Team collaboration

---


**Further Reading**:
- [The Clean Architecture by Robert C. Martin](https://blog.cleancoder.com/uncle-bob/2012/08/13/the-clean-architecture.html)
- [Flutter TDD Clean Architecture Course](https://resocoder.com/flutter-clean-architecture-tdd/)
