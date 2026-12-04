# App Shell / 01 — App Config

- **Goal:** Firestore-backed `AppConfig` (gate fields only) readable as a Bloc, with `flutter_bloc` and `cloud_firestore` wired into the project, Emulator opt-in, and `ApiResult` equality fixed.
- **Branch:** `feat/shell-app-config` (from `develop`)
- **API:** Firestore read `config/app` (single document, public)
- **Out of scope:** auth fields · opening hours · zones · tiers · promo/banner fields — added by their epics. No Bloc UI consumers yet (03 and 04 use it).
- **Decision points for the user:** all resolved in breakdown — D1 (b) E2 fields only, D3 (a) Emulator opt-in flag.
- **Assumptions:**
  1. `AppConfigBloc` is a global singleton registered in DI (`registerLazySingleton`), provided above the router via `MultiBlocProvider` in `App`. It is **not** `registerFactory` — it lives for the app lifetime.
  2. `FirestoreProvider` is a thin wrapper that returns `FirebaseFirestore.instance` and optionally connects to the Emulator. Registered in DI.
  3. The Firestore data source does a single `get()`, not a snapshot listener — config changes on restart, not live. Splash triggers the read; no periodic refresh in E2.
  4. `AppConfig.fromJson` fails loudly on missing required fields (`minSupportedVersion`, `latestVersion`, `isUnderMaintenance`). Optional fields (`maintenanceMessage`, `maintenanceReturnTime`) default to `null`.
  5. `ApiResult` gets `Equatable` so Bloc tests can `expect(result, ApiSuccess(x))`.

---

## 01 — Packages + FirestoreProvider

- **Layer:** wiring
- **Goal:** add `flutter_bloc`, `bloc_concurrency`, `cloud_firestore` (+ `bloc_test` dev); create `FirestoreProvider` with Emulator opt-in via `--dart-define=USE_EMULATOR=true`.
- **Touch:**
  - `pubspec.yaml`: add `flutter_bloc`, `bloc_concurrency`, `cloud_firestore`; dev: `bloc_test`
  - create `lib/core/firebase/firestore_provider.dart`: class with `FirebaseFirestore get instance`; in constructor, if `const bool.fromEnvironment('USE_EMULATOR')` is true, calls `useFirestoreEmulator('localhost', 8080)` once
  - `lib/core/di/injection.dart`: register `FirestoreProvider` as lazy singleton
  - `lib/bootstrap.dart`: call `configureDependencies()` after `Firebase.initializeApp` (already does)
- **Do NOT touch:** router, theme, any widget.
- **Tests:** `test/core/firebase/firestore_provider_test.dart` — `should return FirebaseFirestore instance when accessed` (integration-style, needs `setupFirebaseCoreMocks` or skip on CI).
- **Done when:** `flutter pub get` succeeds, `dart analyze` clean, existing tests pass, `FirestoreProvider` resolves from DI.
- **Model:** Sonnet · **Owner:** Claude · **Status:** todo

## 02 — ApiResult Equatable

- **Layer:** domain (core)
- **Goal:** fix known issue — `ApiSuccess` / `ApiFailure` have no value equality; add `Equatable`.
- **Touch:**
  - `lib/core/result/api_result.dart`: `ApiResult extends Equatable`, `ApiSuccess.props => [data]`, `ApiFailure.props => [failure]`
  - `test/core/result/api_result_test.dart`: create
- **Do NOT touch:** `Failure` (already has `Equatable`).
- **Tests:** `should be equal when two ApiSuccess have the same data` · `should not be equal when ApiSuccess data differs` · `should be equal when two ApiFailure have the same failure` · `should not be equal when ApiSuccess and ApiFailure compared`.
- **Done when:** analyze clean, tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** todo

## 03 — AppConfig entity + data source

- **Layer:** domain + data
- **Goal:** `AppConfig` entity with the 5 E2 fields, and a Firestore data source that reads `config/app`.
- **Touch:**
  - create `lib/features/app_config/domain/entities/app_config.dart`: `final class AppConfig extends Equatable` with `minSupportedVersion` (String), `latestVersion` (String), `isUnderMaintenance` (bool), `maintenanceMessage` (String?), `maintenanceReturnTime` (String?); `fromJson(Map<String, dynamic>)` factory; `props`
  - create `lib/features/app_config/data/data_sources/app_config_remote_data_source.dart`: reads `config/app` document via `FirestoreProvider`, returns raw `Map`; throws on missing doc
  - `test/features/app_config/domain/entities/app_config_test.dart`
  - `test/features/app_config/data/data_sources/app_config_remote_data_source_test.dart`
- **Do NOT touch:** DI (task 04 wires it), router, existing features.
- **Tests:**
  - Entity: `should parse all fields when fromJson has complete data` · `should default optional fields to null when fromJson omits them` · `should throw when fromJson missing required field`
  - Data source: `should return map when document exists` · `should throw ServerFailure when document does not exist` (use `FakeFirebaseFirestore` from `fake_cloud_firestore` or manual mock with `mocktail`)
- **Done when:** analyze clean, tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** todo

## 04 — Repository + use case + AppConfigBloc

- **Layer:** domain + data + presentation
- **Goal:** full vertical slice from Firestore to Bloc state.
- **Touch:**
  - create `lib/features/app_config/domain/repositories/app_config_repository.dart`: abstract interface, `Future<ApiResult<AppConfig>> getAppConfig()`
  - create `lib/features/app_config/data/repositories/app_config_repository_impl.dart`: calls data source, maps to entity, catches exceptions → `ApiFailure`
  - create `lib/features/app_config/domain/usecases/get_app_config.dart`: `GetAppConfig implements UseCase<AppConfig, NoParams>`
  - create `lib/features/app_config/presentation/bloc/app_config_bloc.dart`: events `sealed class AppConfigEvent` with `LoadAppConfig`; states `sealed class AppConfigState` with `AppConfigInitial`, `AppConfigLoading`, `AppConfigLoaded(AppConfig)`, `AppConfigError(Failure)`
  - `lib/core/di/injection.dart`: register data source, repository, use case, Bloc (Bloc as `registerLazySingleton` — global, lives for app lifetime)
  - `lib/app.dart`: wrap `MaterialApp.router` in `MultiBlocProvider` providing `AppConfigBloc` from DI
  - tests for repository, use case, Bloc
- **Do NOT touch:** router, theme, existing widgets.
- **Tests:**
  - Repository: `should return AppConfig when data source succeeds` · `should return NetworkFailure when data source throws`
  - Use case: `should delegate to repository`
  - Bloc (`bloc_test`): `should emit Loading then Loaded when LoadAppConfig succeeds` · `should emit Loading then Error when LoadAppConfig fails`
- **Done when:** analyze clean, all tests pass, `AppConfigBloc` available from DI as a global singleton.
- **Model:** Sonnet · **Owner:** Claude · **Status:** todo

## 05 — Firestore rules + seed data

- **Layer:** wiring
- **Goal:** open `config/{docId}` for public read; seed data script for the Emulator; rules test.
- **Touch:**
  - `firestore.rules`: add `match /config/{docId}` with `allow read: if true; allow write: if false;` **before** the deny-all wildcard
  - `functions/test/rules/firestore.rules.test.ts`: add `config/app` tests — read allowed (unauth + auth), write denied (unauth + auth), list on `config` collection allowed
  - create `functions/seed/seed-config.ts` (or `.mjs`): script that writes the 5 fields to `config/app` on the Emulator for local testing
- **Do NOT touch:** Flutter code, storage rules, other Firestore paths.
- **Tests:** (in `functions/test/rules/firestore.rules.test.ts`)
  - `should allow read on config/app when unauthenticated`
  - `should allow read on config/app when authenticated`
  - `should deny write on config/app when unauthenticated`
  - `should deny write on config/app when authenticated`
  - `should allow list on config collection when unauthenticated`
  - Existing deny-all tests still pass
- **Done when:** `npm test` in functions/ passes all rules tests, `firestore.rules` deploys cleanly.
- **Model:** Sonnet · **Owner:** Claude · **Status:** todo

---

## After all tasks
- `@code-reviewer` (`sonnet`) on `git diff develop...HEAD` → manual check that `AppConfigBloc` resolves from DI → PR to `develop`.
- Next: `02-connectivity`.
