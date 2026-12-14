---
name: flutter-feature
description: Flutter Clean Architecture reference and scaffolding with Bloc. Use when planning or creating a feature, endpoint, bloc, use case, repository, or tests, or when asking about layer boundaries, data flow, DI, networking or project structure. Triggers on "create feature", "new feature", "scaffold", "architecture", "how does X work".
allowed-tools: Read Write Edit Bash(find *) Bash(grep *)
---

# Flutter Clean Architecture — Bloc Reference

## Layers

```
Presentation → Domain ← Data
```

Domain depends on nothing. Presentation and Data depend on Domain, never on each other.

```
Screen → Bloc → UseCase → RepoInterface → RepoImpl → DataSource → API
  ↑                                                                 ↓
 UI  ←  State  ←  Entity  ←  ApiResult<Entity>  ←  Model  ←  JSON
```

## Directory Structure

```
lib/
├── core/
│   ├── di/injection.dart
│   ├── network/              (Dio setup, ApiEndpoints, ApiErrorHandler)
│   └── result/               (ApiResult, Failure)
└── features/{feature}/
    ├── data/
    │   ├── datasources/{feature}_remote_data_source.dart
    │   ├── models/           ({name}_model.dart, requests/, responses/)
    │   └── repositories/{feature}_repository_impl.dart
    ├── domain/
    │   ├── entities/{name}_entity.dart
    │   ├── repositories/{feature}_repository.dart
    │   └── usecases/{action}_usecase.dart
    └── presentation/
        ├── bloc/             ({feature}_bloc.dart, {feature}_event.dart, {feature}_state.dart)
        ├── screens/{feature}_screen.dart
        └── widgets/
test/   mirrors lib/ exactly
```

---

## Core: Result & Failure (pure Dart, no codegen)

```dart
sealed class Failure {
  final String message;
  const Failure(this.message);
}
final class ServerFailure extends Failure { const ServerFailure(super.message); }
final class NetworkFailure extends Failure { const NetworkFailure(super.message); }
final class UnauthorizedFailure extends Failure { const UnauthorizedFailure(super.message); }
final class ParsingFailure extends Failure { const ParsingFailure(super.message); }

sealed class ApiResult<T> { const ApiResult(); }
final class ApiSuccess<T> extends ApiResult<T> {
  final T data;
  const ApiSuccess(this.data);
}
final class ApiFailure<T> extends ApiResult<T> {
  final Failure failure;
  const ApiFailure(this.failure);
}
```

Always consume with `switch` — never `.when()`.

---

## Domain

```dart
// Entity — pure Dart, no JSON, no Flutter
class {Name}Entity extends Equatable {
  final String id;
  final String name;
  const {Name}Entity({required this.id, required this.name});

  @override
  List<Object?> get props => [id, name];
}

// Repository contract
abstract interface class {Feature}Repository {
  Future<ApiResult<List<{Name}Entity>>> getItems();
}

// Use case — one public method
class Get{Name}sUseCase {
  final {Feature}Repository _repository;
  const Get{Name}sUseCase(this._repository);

  Future<ApiResult<List<{Name}Entity>>> call() => _repository.getItems();
}
```

## Data

```dart
// Model — manual JSON. Required fields fail loudly (no `?? ''`).
class {Name}Model extends {Name}Entity {
  const {Name}Model({required super.id, required super.name});

  factory {Name}Model.fromJson(Map<String, dynamic> json) => {Name}Model(
        id: json['id'] as String,
        name: json['name'] as String,
      );

  Map<String, dynamic> toJson() => {'id': id, 'name': name};
}

// Data source — Dio, no Retrofit. Throws; never catches.
class {Feature}RemoteDataSource {
  final Dio _dio;
  const {Feature}RemoteDataSource(this._dio);

  Future<List<{Name}Model>> getItems() async {
    final response = await _dio.get(ApiEndpoints.items);
    final list = response.data['data'] as List<dynamic>;
    return list.map((e) => {Name}Model.fromJson(e as Map<String, dynamic>)).toList();
  }
}

// Repository impl — the ONLY place exceptions are caught
class {Feature}RepositoryImpl implements {Feature}Repository {
  final {Feature}RemoteDataSource _remote;
  const {Feature}RepositoryImpl(this._remote);

  @override
  Future<ApiResult<List<{Name}Entity>>> getItems() async {
    try {
      return ApiSuccess(await _remote.getItems());
    } catch (e) {
      return ApiFailure(ApiErrorHandler.handle(e)); // DioException → typed Failure, TypeError → ParsingFailure
    }
  }
}
```

## Presentation

```dart
// Events
sealed class {Feature}Event extends Equatable {
  const {Feature}Event();
  @override
  List<Object?> get props => [];
}
final class {Feature}Requested extends {Feature}Event { const {Feature}Requested(); }

// States
sealed class {Feature}State extends Equatable {
  const {Feature}State();
  @override
  List<Object?> get props => [];
}
final class {Feature}Initial extends {Feature}State { const {Feature}Initial(); }
final class {Feature}Loading extends {Feature}State { const {Feature}Loading(); }
final class {Feature}Loaded extends {Feature}State {
  final List<{Name}Entity> items;
  const {Feature}Loaded(this.items);
  @override
  List<Object?> get props => [items];
}
final class {Feature}Error extends {Feature}State {
  final String message;
  const {Feature}Error(this.message);
  @override
  List<Object?> get props => [message];
}

// Bloc — depends only on use cases
class {Feature}Bloc extends Bloc<{Feature}Event, {Feature}State> {
  final Get{Name}sUseCase _getItems;

  {Feature}Bloc(this._getItems) : super(const {Feature}Initial()) {
    on<{Feature}Requested>(_onRequested, transformer: droppable());
  }

  Future<void> _onRequested({Feature}Requested event, Emitter<{Feature}State> emit) async {
    emit(const {Feature}Loading());
    final result = await _getItems();
    switch (result) {
      case ApiSuccess(:final data):
        emit({Feature}Loaded(data));
      case ApiFailure(:final failure):
        emit({Feature}Error(failure.message));
    }
  }
}

// Screen — exhaustive switch on state
BlocBuilder<{Feature}Bloc, {Feature}State>(
  builder: (context, state) => switch (state) {
    {Feature}Initial() => const SizedBox.shrink(),
    {Feature}Loading() => const Center(child: CircularProgressIndicator()),
    {Feature}Loaded(:final items) => {Feature}List(items: items),
    {Feature}Error(:final message) => ErrorView(message: message),
  },
)
```

Transformers (`bloc_concurrency`): `droppable` ignore while busy (submit) · `restartable` keep latest
(search) · `sequential` queue in order · default `concurrent`.

## DI (get_it)

```dart
getIt
  ..registerLazySingleton(() => {Feature}RemoteDataSource(getIt<Dio>()))
  ..registerLazySingleton<{Feature}Repository>(() => {Feature}RepositoryImpl(getIt()))
  ..registerLazySingleton(() => Get{Name}sUseCase(getIt()))
  ..registerFactory(() => {Feature}Bloc(getIt())); // new Bloc per screen
```

Provide the Bloc with `BlocProvider` in the route definition.

---

## Tests (mocktail + bloc_test)

What to test per layer:
- **Use case:** delegates to the repository, applies its own validation
- **Repository impl:** success maps to `ApiSuccess`; each exception type maps to the right `Failure`
- **Model:** `fromJson` with valid JSON, missing required field throws, `toJson` round-trip
- **Bloc:** exact state sequence for success, each failure, and concurrency behavior
- **Widgets:** only critical flows

```dart
class Mock{Feature}Repository extends Mock implements {Feature}Repository {}

void main() {
  late Get{Name}sUseCase sut;
  late Mock{Feature}Repository repository;

  setUp(() {
    repository = Mock{Feature}Repository();
    sut = Get{Name}sUseCase(repository);
  });

  group('Get{Name}sUseCase', () {
    test('should return items when repository succeeds', () async {
      // Arrange
      when(() => repository.getItems()).thenAnswer((_) async => const ApiSuccess(tItems));
      // Act
      final result = await sut();
      // Assert
      expect(result, isA<ApiSuccess<List<{Name}Entity>>>());
      verify(() => repository.getItems()).called(1);
    });
  });
}
```

```dart
blocTest<{Feature}Bloc, {Feature}State>(
  'should emit [Loading, Loaded] when use case succeeds',
  setUp: () => when(() => useCase()).thenAnswer((_) async => const ApiSuccess(tItems)),
  build: () => {Feature}Bloc(useCase),
  act: (bloc) => bloc.add(const {Feature}Requested()),
  expect: () => const [{Feature}Loading(), {Feature}Loaded(tItems)],
);
```

---

## Scaffolding Checklist
- [ ] Domain has zero Flutter, Dio or JSON imports
- [ ] Data source throws; only the repository impl catches and maps to `Failure`
- [ ] `fromJson` casts required fields (no silent defaults)
- [ ] Bloc depends only on use cases; events and states are sealed + Equatable
- [ ] Transformer chosen deliberately for each event
- [ ] DI registered (lazy singleton for services, factory for Blocs); route + endpoint constant added
- [ ] Tests for every layer touched, mirroring `lib/`
