# Phase 4: Presentation Layer with BLoC

## 📚 Learning Objectives

By the end of this phase, you will understand:

1. **BLoC Pattern Architecture**
   - Event-State-BLoC relationship
   - Stream-based state management
   - Separation of business logic from UI
   - Unidirectional data flow

2. **State Management with flutter_bloc**
   - BLoC creation and lifecycle
   - Event handling and state emission
   - BLoC testing with bloc_test
   - BLoC provider pattern

3. **Dependency Injection**
   - Service locator pattern with get_it
   - Dependency registration and retrieval
   - Managing singleton vs factory instances
   - Integration with BLoC

4. **UI Development**
   - BlocBuilder and BlocConsumer widgets
   - Reactive UI updates
   - Loading, error, and success states
   - Navigation and routing

---

## 🏗️ BLoC Pattern Overview

### What is BLoC?

**BLoC (Business Logic Component)** is a design pattern that separates:
- **Presentation**: UI widgets that display data
- **Business Logic**: Processing, validation, and state management
- **Data**: Repository and data source interactions

### Key Components

```
┌─────────────────────────────────────────────────────────┐
│                         UI/Widget                        │
│  (Dispatches Events & Listens to States)                │
└─────────────────────────────────────────────────────────┘
                          │ ▲
                    Event │ │ State
                          ▼ │
┌─────────────────────────────────────────────────────────┐
│                         BLoC                             │
│  - Receives Events                                       │
│  - Executes Use Cases                                    │
│  - Emits States                                          │
└─────────────────────────────────────────────────────────┘
                          │ ▲
                          ▼ │
┌─────────────────────────────────────────────────────────┐
│                    Domain Layer                          │
│  (Use Cases & Repositories)                              │
└─────────────────────────────────────────────────────────┘
```

### BLoC Lifecycle

1. **Widget** dispatches an **Event** to BLoC
2. **BLoC** receives event via event handler
3. **BLoC** executes **Use Case** from domain layer
4. **Use Case** returns **Either<Failure, Success>**
5. **BLoC** emits appropriate **State** based on result
6. **Widget** rebuilds with new state

---

## 🎯 Presentation Layer Structure

```
lib/features/pokemon/presentation/
├── bloc/
│   ├── pokemon_list/
│   │   ├── pokemon_list_bloc.dart
│   │   ├── pokemon_list_event.dart
│   │   └── pokemon_list_state.dart
│   └── pokemon_detail/
│       ├── pokemon_detail_bloc.dart
│       ├── pokemon_detail_event.dart
│       └── pokemon_detail_state.dart
├── pages/
│   ├── pokemon_list_page.dart
│   └── pokemon_detail_page.dart
└── widgets/
    ├── pokemon_card.dart
    ├── pokemon_stats.dart
    └── loading_widget.dart
```

---

## 📋 Events, States, and BLoC Implementation

### Events

Events represent user actions or system triggers that cause state changes.

#### Pokemon List Events

```dart
// Get initial list of Pokemon
class GetPokemonListEvent extends PokemonListEvent {
  final int limit;
  final int offset;
  
  const GetPokemonListEvent({
    this.limit = 20,
    this.offset = 0,
  });
}

// Load more Pokemon (pagination)
class LoadMorePokemonEvent extends PokemonListEvent {
  const LoadMorePokemonEvent();
}

// Refresh Pokemon list
class RefreshPokemonListEvent extends PokemonListEvent {
  const RefreshPokemonListEvent();
}
```

#### Pokemon Detail Events

```dart
// Get details for a specific Pokemon
class GetPokemonDetailEvent extends PokemonDetailEvent {
  final String name;
  
  const GetPokemonDetailEvent(this.name);
}
```

### States

States represent the UI's current condition based on data operations.

#### Common State Patterns

1. **Initial**: Before any action
2. **Loading**: During async operations
3. **Loaded**: Successfully retrieved data
4. **Error**: Operation failed

#### Pokemon List States

```dart
// Initial state
class PokemonListInitial extends PokemonListState {}

// Loading first page
class PokemonListLoading extends PokemonListState {}

// Successfully loaded
class PokemonListLoaded extends PokemonListState {
  final List<Pokemon> pokemonList;
  final bool hasReachedMax; // For pagination
  
  const PokemonListLoaded({
    required this.pokemonList,
    this.hasReachedMax = false,
  });
}

// Loading more items (pagination)
class PokemonListLoadingMore extends PokemonListState {
  final List<Pokemon> currentList;
  
  const PokemonListLoadingMore(this.currentList);
}

// Error occurred
class PokemonListError extends PokemonListState {
  final String message;
  
  const PokemonListError(this.message);
}
```

#### Pokemon Detail States

```dart
class PokemonDetailInitial extends PokemonDetailState {}

class PokemonDetailLoading extends PokemonDetailState {}

class PokemonDetailLoaded extends PokemonDetailState {
  final Pokemon pokemon;
  
  const PokemonDetailLoaded(this.pokemon);
}

class PokemonDetailError extends PokemonDetailState {
  final String message;
  
  const PokemonDetailError(this.message);
}
```

### BLoC Implementation

#### PokemonListBloc

```dart
class PokemonListBloc extends Bloc<PokemonListEvent, PokemonListState> {
  final GetPokemonList getPokemonList;
  
  PokemonListBloc({
    required this.getPokemonList,
  }) : super(PokemonListInitial()) {
    on<GetPokemonListEvent>(_onGetPokemonList);
    on<LoadMorePokemonEvent>(_onLoadMorePokemon);
    on<RefreshPokemonListEvent>(_onRefreshPokemonList);
  }
  
  Future<void> _onGetPokemonList(
    GetPokemonListEvent event,
    Emitter<PokemonListState> emit,
  ) async {
    emit(PokemonListLoading());
    
    final result = await getPokemonList(
      Params(limit: event.limit, offset: event.offset),
    );
    
    result.fold(
      (failure) => emit(PokemonListError(_mapFailureToMessage(failure))),
      (pokemonList) => emit(PokemonListLoaded(
        pokemonList: pokemonList,
        hasReachedMax: pokemonList.length < event.limit,
      )),
    );
  }
  
  String _mapFailureToMessage(Failure failure) {
    if (failure is ServerFailure) {
      return 'Server error occurred. Please try again.';
    } else if (failure is NetworkFailure) {
      return 'No internet connection. Please check your network.';
    } else if (failure is CacheFailure) {
      return 'Failed to load cached data.';
    }
    return 'Unexpected error occurred.';
  }
}
```

---

## 🧪 Testing BLoC

### Why Test BLoC?

- **Business Logic Validation**: Ensure correct event handling
- **State Emission Verification**: Confirm proper state transitions
- **Error Handling**: Test failure scenarios
- **Regression Prevention**: Catch breaking changes early

### Testing Tools

- **bloc_test**: Specialized package for BLoC testing
- **mocktail**: Mock dependencies (use cases)
- **flutter_test**: Core testing framework

### BLoC Test Structure

```dart
blocTest<PokemonListBloc, PokemonListState>(
  'description of what we are testing',
  
  // Setup - configure mocks and dependencies
  build: () {
    when(() => mockGetPokemonList(any()))
        .thenAnswer((_) async => Right(pokemonList));
    return PokemonListBloc(getPokemonList: mockGetPokemonList);
  },
  
  // Act - trigger event
  act: (bloc) => bloc.add(GetPokemonListEvent()),
  
  // Assert - verify state emissions
  expect: () => [
    PokemonListLoading(),
    PokemonListLoaded(pokemonList: pokemonList, hasReachedMax: false),
  ],
  
  // Verify - check interactions
  verify: (_) {
    verify(() => mockGetPokemonList(Params(limit: 20, offset: 0))).called(1);
  },
);
```

### Example Test Cases

#### 1. Success Case

```dart
test('should emit [Loading, Loaded] when data is retrieved successfully', () {
  // Arrange
  when(() => mockGetPokemonList(any()))
      .thenAnswer((_) async => Right(tPokemonList));
  
  // Act & Assert
  blocTest<PokemonListBloc, PokemonListState>(
    'emits [Loading, Loaded] when successful',
    build: () => PokemonListBloc(getPokemonList: mockGetPokemonList),
    act: (bloc) => bloc.add(const GetPokemonListEvent()),
    expect: () => [
      PokemonListLoading(),
      const PokemonListLoaded(
        pokemonList: tPokemonList,
        hasReachedMax: false,
      ),
    ],
  );
});
```

#### 2. Failure Case

```dart
test('should emit [Loading, Error] when getting data fails', () {
  // Arrange
  when(() => mockGetPokemonList(any()))
      .thenAnswer((_) async => Left(ServerFailure()));
  
  // Act & Assert
  blocTest<PokemonListBloc, PokemonListState>(
    'emits [Loading, Error] when server fails',
    build: () => PokemonListBloc(getPokemonList: mockGetPokemonList),
    act: (bloc) => bloc.add(const GetPokemonListEvent()),
    expect: () => [
      PokemonListLoading(),
      const PokemonListError('Server error occurred. Please try again.'),
    ],
  );
});
```

#### 3. Pagination Test

```dart
test('should load more pokemon when LoadMorePokemonEvent is added', () {
  // Arrange
  final initialList = [pokemon1, pokemon2];
  final moreList = [pokemon3, pokemon4];
  
  when(() => mockGetPokemonList(any()))
      .thenAnswer((_) async => Right(moreList));
  
  // Act & Assert
  blocTest<PokemonListBloc, PokemonListState>(
    'loads more pokemon',
    build: () => PokemonListBloc(getPokemonList: mockGetPokemonList),
    seed: () => PokemonListLoaded(
      pokemonList: initialList,
      hasReachedMax: false,
    ),
    act: (bloc) => bloc.add(const LoadMorePokemonEvent()),
    expect: () => [
      PokemonListLoadingMore(initialList),
      PokemonListLoaded(
        pokemonList: [...initialList, ...moreList],
        hasReachedMax: false,
      ),
    ],
  );
});
```

---

## 🎨 UI Implementation

### Page Structure

#### Pokemon List Page

```dart
class PokemonListPage extends StatelessWidget {
  const PokemonListPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pokédex')),
      body: BlocProvider(
        create: (context) => getIt<PokemonListBloc>()
          ..add(const GetPokemonListEvent()),
        child: const PokemonListView(),
      ),
    );
  }
}
```

### Widget with BLoC

#### BlocBuilder - For State-Based Rebuilds

```dart
class PokemonListView extends StatelessWidget {
  const PokemonListView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PokemonListBloc, PokemonListState>(
      builder: (context, state) {
        if (state is PokemonListInitial || state is PokemonListLoading) {
          return const Center(child: CircularProgressIndicator());
        } else if (state is PokemonListLoaded) {
          return ListView.builder(
            itemCount: state.pokemonList.length,
            itemBuilder: (context, index) {
              return PokemonCard(pokemon: state.pokemonList[index]);
            },
          );
        } else if (state is PokemonListError) {
          return Center(child: Text(state.message));
        }
        return const SizedBox.shrink();
      },
    );
  }
}
```

#### BlocConsumer - For State + Side Effects

```dart
BlocConsumer<PokemonDetailBloc, PokemonDetailState>(
  listener: (context, state) {
    // Side effects like showing snackbar, navigation
    if (state is PokemonDetailError) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(state.message)),
      );
    }
  },
  builder: (context, state) {
    // UI based on state
    if (state is PokemonDetailLoading) {
      return const CircularProgressIndicator();
    } else if (state is PokemonDetailLoaded) {
      return PokemonDetailsWidget(pokemon: state.pokemon);
    }
    return const SizedBox.shrink();
  },
)
```

### Custom Widgets

#### Pokemon Card Widget

```dart
class PokemonCard extends StatelessWidget {
  final Pokemon pokemon;
  
  const PokemonCard({
    Key? key,
    required this.pokemon,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(8),
      child: ListTile(
        title: Text(pokemon.name.toUpperCase()),
        subtitle: Text('Abilities: ${pokemon.abilities.join(', ')}'),
        trailing: Text('#${pokemon.id}'),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => PokemonDetailPage(pokemonName: pokemon.name),
            ),
          );
        },
      ),
    );
  }
}
```

---

## 💉 Dependency Injection with get_it

### What is Dependency Injection?

**Dependency Injection (DI)** is a design pattern where objects receive their dependencies from external sources rather than creating them internally.

### Benefits

1. **Testability**: Easy to inject mocks for testing
2. **Decoupling**: Components don't know about implementation details
3. **Flexibility**: Swap implementations easily
4. **Lifecycle Management**: Control singleton vs factory instances

### Service Locator Pattern with get_it

```dart
final getIt = GetIt.instance;

Future<void> setupDependencies() async {
  // External dependencies
  final dio = Dio();
  getIt.registerLazySingleton<Dio>(() => dio);
  
  // Core
  getIt.registerLazySingleton<NetworkClient>(
    () => DioNetworkClient(dio: getIt()),
  );
  
  // Data sources
  getIt.registerLazySingleton<PokemonRemoteDataSource>(
    () => PokemonRemoteDataSourceImpl(client: getIt()),
  );
  
  getIt.registerLazySingleton<PokemonLocalDataSource>(
    () => PokemonLocalDataSourceImpl(),
  );
  
  // Repository
  getIt.registerLazySingleton<PokemonRepository>(
    () => PokemonRepositoryImpl(
      remoteDataSource: getIt(),
      localDataSource: getIt(),
    ),
  );
  
  // Use cases
  getIt.registerLazySingleton(() => GetPokemonList(getIt()));
  getIt.registerLazySingleton(() => GetPokemonDetail(getIt()));
  
  // BLoC - Factory (new instance each time)
  getIt.registerFactory(
    () => PokemonListBloc(getPokemonList: getIt()),
  );
  
  getIt.registerFactory(
    () => PokemonDetailBloc(getPokemonDetail: getIt()),
  );
}
```

### Singleton vs Factory

- **Singleton** (`registerLazySingleton`): Single instance shared across app
  - Use for: Repositories, Data Sources, Use Cases, Network Client
  - Created on first access, reused afterwards

- **Factory** (`registerFactory`): New instance on each request
  - Use for: BLoCs (each screen gets its own instance)
  - Created fresh every time `getIt<T>()` is called

### Usage in main.dart

```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Hive
  await Hive.initFlutter();
  
  // Setup dependency injection
  await setupDependencies();
  
  runApp(const MyApp());
}
```

### Retrieving Dependencies

```dart
// In widgets
BlocProvider(
  create: (context) => getIt<PokemonListBloc>()
    ..add(const GetPokemonListEvent()),
  child: const PokemonListView(),
)

// In tests - mock the dependency
getIt.registerFactory<PokemonListBloc>(
  () => MockPokemonListBloc(),
);
```

---

## 🔄 Data Flow Example

Let's trace a complete flow from user action to UI update:

### 1. User Action
```dart
// User taps refresh button
FloatingActionButton(
  onPressed: () {
    context.read<PokemonListBloc>().add(const RefreshPokemonListEvent());
  },
  child: const Icon(Icons.refresh),
)
```

### 2. BLoC Receives Event
```dart
Future<void> _onRefreshPokemonList(
  RefreshPokemonListEvent event,
  Emitter<PokemonListState> emit,
) async {
  emit(PokemonListLoading());
  
  final result = await getPokemonList(const Params(limit: 20, offset: 0));
  // ...
}
```

### 3. Use Case Executes
```dart
// GetPokemonList use case
final result = await repository.getPokemonList(limit: 20, offset: 0);
```

### 4. Repository Fetches Data
```dart
// PokemonRepositoryImpl
try {
  final pokemonList = await remoteDataSource.fetchPokemonList(limit, offset);
  await localDataSource.cachePokemonList(pokemonList);
  return pokemonList;
} catch (e) {
  return await localDataSource.getCachedPokemonList();
}
```

### 5. BLoC Emits State
```dart
result.fold(
  (failure) => emit(PokemonListError(_mapFailureToMessage(failure))),
  (pokemonList) => emit(PokemonListLoaded(pokemonList: pokemonList)),
);
```

### 6. UI Rebuilds
```dart
BlocBuilder<PokemonListBloc, PokemonListState>(
  builder: (context, state) {
    if (state is PokemonListLoaded) {
      return ListView.builder(...); // Rebuilt with new data
    }
    // ...
  },
)
```

---

## 📝 Implementation Checklist

### Phase 4A: BLoC Events & States

- [ ] Create `pokemon_list_event.dart` with all list events
- [ ] Create `pokemon_list_state.dart` with all list states
- [ ] Create `pokemon_detail_event.dart` with detail events
- [ ] Create `pokemon_detail_state.dart` with detail states
- [ ] Write tests for events (equality, props)
- [ ] Write tests for states (equality, props)

### Phase 4B: BLoC Implementation

- [ ] Implement `PokemonListBloc` with event handlers
- [ ] Implement `PokemonDetailBloc` with event handlers
- [ ] Write comprehensive BLoC tests using `bloc_test`
- [ ] Test success scenarios
- [ ] Test error scenarios
- [ ] Test pagination scenarios

### Phase 4C: Dependency Injection

- [ ] Create `injection_container.dart`
- [ ] Register all dependencies (data sources, repositories, use cases)
- [ ] Register BLoCs as factories
- [ ] Initialize in `main.dart`
- [ ] Test DI setup

### Phase 4D: UI Implementation

- [ ] Create `pokemon_list_page.dart`
- [ ] Create `pokemon_detail_page.dart`
- [ ] Create reusable widgets (PokemonCard, etc.)
- [ ] Implement BlocProvider and BlocBuilder
- [ ] Add loading, error, and empty states
- [ ] Implement navigation
- [ ] Add pull-to-refresh
- [ ] Add pagination (infinite scroll)

### Phase 4E: Integration & Polish

- [ ] Test complete user flows
- [ ] Add error handling and user feedback
- [ ] Implement retry mechanisms
- [ ] Add animations and transitions
- [ ] Test on different screen sizes
- [ ] Performance optimization

---

## 🎓 Key Concepts to Remember

### 1. Unidirectional Data Flow
- Events flow **down** from UI to BLoC
- States flow **up** from BLoC to UI
- Never modify state directly from UI

### 2. Single Responsibility
- **Events**: Represent actions only
- **States**: Represent UI conditions only
- **BLoC**: Coordinates between domain and presentation
- **Widgets**: Display data only

### 3. Immutability
- All events and states should be immutable (`@immutable`, `const`)
- Use Equatable for value equality
- Never modify existing state objects

### 4. Testing Strategy
- Test BLoC in isolation with mocked dependencies
- Test widget behavior with BLoC mocks
- Integration tests for complete flows

### 5. Error Handling
- Always handle both success and failure paths
- Provide meaningful error messages to users
- Log errors for debugging
- Implement retry mechanisms

---

## 🚀 Next Steps

After completing this phase:

1. ✅ **BLoC Layer**: Fully tested business logic
2. ✅ **UI Layer**: Reactive, responsive interface
3. ✅ **DI Setup**: Properly injected dependencies
4. 📱 **Phase 5**: Local storage with Hive
5. 🎨 **Phase 6**: UI polish and advanced features
6. 🏆 **Final**: Complete, production-ready app

---

## 📚 Additional Resources

- [BLoC Official Documentation](https://bloclibrary.dev/)
- [flutter_bloc Package](https://pub.dev/packages/flutter_bloc)
- [bloc_test Package](https://pub.dev/packages/bloc_test)
- [get_it Package](https://pub.dev/packages/get_it)
- [Effective BLoC Pattern](https://www.didierboelens.com/blog/reactive-programming-streams-bloc/)

---

**Ready to implement?** Let's build the Presentation Layer step by step, starting with BLoC events and states, followed by comprehensive testing, and finally the UI implementation.
