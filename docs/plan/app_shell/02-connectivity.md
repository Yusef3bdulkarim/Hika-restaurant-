# App Shell / 02 — Connectivity

- **Goal:** a `ConnectivityBloc` (global singleton) that emits `true`/`false` from the device connectivity stream, so the shell can show/hide `OfflineBar`.
- **Branch:** `feat/shell-connectivity` (from `develop`)
- **API:** none (device sensor only)
- **Out of scope:** per-screen offline states (each feature's `ViewStatus`); actual reachability check (ping); Wi-Fi vs mobile distinction.
- **Decision points for the user:** none — straightforward wrapper.
- **Assumptions:**
  1. `connectivity_plus` `onConnectivityChanged` emits a `List<ConnectivityResult>`. We map it to `bool`: `true` when any result is not `ConnectivityResult.none`, `false` otherwise.
  2. `ConnectivityBloc` is a global singleton in DI (`registerLazySingleton`), provided above the router in `MultiBlocProvider` in `App`.
  3. No initial check event — the stream fires immediately on subscribe with current state. If `connectivity_plus` changes this, we add a check.
  4. The data source is a thin class (not abstract — no second implementation planned) for testability. It wraps `Connectivity().onConnectivityChanged` and exposes `Stream<bool>`.

---

## 01 — Connectivity data source + ConnectivityBloc

- **Layer:** data + presentation
- **Goal:** wrap `connectivity_plus` in a data source, wire it into a Bloc.
- **Touch:**
  - `pubspec.yaml`: add `connectivity_plus`
  - create `lib/features/connectivity/data/data_sources/connectivity_data_source.dart`: class `ConnectivityDataSource` with `Stream<bool> get onlineStream`; maps `Connectivity().onConnectivityChanged` → `bool`
  - create `lib/features/connectivity/presentation/bloc/connectivity_bloc.dart`: events `sealed class ConnectivityEvent` with `StartListening`; states `sealed class ConnectivityState extends Equatable` with `ConnectivityInitial`, `ConnectivityOnline`, `ConnectivityOffline`. On `StartListening`, subscribes to data source stream, emits `ConnectivityOnline` / `ConnectivityOffline`. Cancels subscription on `close`.
  - `lib/core/di/injection.dart`: register `ConnectivityDataSource` as lazy singleton, `ConnectivityBloc` as lazy singleton
  - `lib/app.dart`: add `ConnectivityBloc` to `MultiBlocProvider`, fire `StartListening` on create
- **Do NOT touch:** router, theme, existing widgets, app_config feature.
- **Tests:**
  - Data source (`test/features/connectivity/data/data_sources/connectivity_data_source_test.dart`): mock `Connectivity` with `mocktail`; `should emit true when connectivity has wifi` · `should emit false when connectivity has none` · `should emit true when connectivity has mobile`
  - Bloc (`test/features/connectivity/presentation/bloc/connectivity_bloc_test.dart`, `bloc_test`): `should emit Online when stream says connected` · `should emit Offline when stream says disconnected` · `should follow stream changes in order`
- **Done when:** analyze clean, all tests pass, `ConnectivityBloc` available from DI.
- **Model:** Sonnet · **Owner:** Claude · **Status:** todo

## 02 — Integration check

- **Layer:** wiring
- **Goal:** verify both global Blocs (`AppConfigBloc` + `ConnectivityBloc`) coexist in `MultiBlocProvider` without conflicts.
- **Touch:**
  - `test/app_test.dart`: update existing test to verify both Blocs are accessible from the widget tree
- **Do NOT touch:** any source besides the test.
- **Tests:** `should provide AppConfigBloc and ConnectivityBloc when app starts` (pump `App`, find both via `context.read`).
- **Done when:** analyze clean, all tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** todo

---

## After all tasks
- `@code-reviewer` (`sonnet`) on `git diff develop...HEAD` → PR to `develop`.
- Next: `03-shell_tabs`.
