# E2 — App Shell · Breakdown

_Status: **approved** · 2026-11-30_
Based on `00-roadmap.md` (E2 row), `00-architecture.md`, `00-project-overview.md` (sections 4+6),
`HO-00-Decisions` (modules 2+8), `HO-00-States`.
Goal: app opens → splash (gate checks) → welcome or home tabs. The skeleton every feature plugs into.

## Design sources (to pull before implementation)

| Area | Expected pages | Notes |
|---|---|---|
| Splash | `M2-01-Splash` (or equivalent) | Routing logic, logo placement, states |
| Welcome | `M2-02-Directions` | 3 directions × 3 texts — direction **ج** (typography) + text **1** already chosen |
| Global gates | `M8-33` screens | Force update, optional update, maintenance. Session expired = E3 |
| States table | `HO-00-States` rows for screens 1, 2, 33 | Already in `docs/brief/design/project/`; extract E2 rows |

**Pull the M2 and M8 pages from the Design artifact into `docs/brief/design/project/` before the
first implementation task starts.**

## Sub-features (in order)

| # | Sub-feature | Branch | Contents | Depends on | ~Tasks |
|---|---|---|---|---|---|
| 01 | `app_config` | `feat/shell-app-config` | Add `flutter_bloc` + `bloc_concurrency` + `cloud_firestore` (+ `bloc_test` dev); `FirestoreProvider` with Emulator opt-in (D3); `ApiResult` Equatable (known issue); `AppConfig` entity (D1 scope); Firestore data source + repository + `GetAppConfig` use case; `AppConfigBloc` (global singleton, provided above router); Firestore rules (allow `config/app` read); seed data for Emulator; tests | E1 | 5 |
| 02 | `connectivity` | `feat/shell-connectivity` | Add `connectivity_plus`; connectivity data source (wraps `Connectivity().onConnectivityChanged` → `Stream<bool>`); `ConnectivityBloc` (global singleton, provided above router); tests | E1 | 2 |
| 03 | `shell_tabs` | `feat/shell-tabs` | Rewrite `app_router.dart` with `StatefulShellRoute` for 5 tabs (`HikaNavTab`); `ShellPage` wires `HikaBottomNav` to current tab + `ConnectivityBloc` → `OfflineBar` (D4); placeholder pages per tab; dev gallery route kept; `NotFoundPage` "go home"; text scale clamp (D2); `go` inside shell / `push` for detail — pattern documented; tests | 01, 02 | 4 |
| 04 | `splash_welcome_gates` | `feat/shell-splash-welcome` | Add `package_info_plus`; `IsFirstLaunch` + `MarkFirstLaunchDone` (shared_preferences flag); `SplashBloc` (loads AppConfig → version gate → maintenance gate → first launch → route); splash screen (D5); welcome screen (direction ج, text 1); force update screen (store link, dead end); optional update dialog (dismissable); maintenance screen (retry + call + return time); wire as initial route; tests | 01, 02, 03 | 7 |

| 05 | `weak_connection` | `feat/weak-connection` | (added 2026-12-26) W1-W6 of `00-weak-connection.md`: the start in 3 seconds, the error after 30, buttons in two tries, the receipt goes on by itself, two photos an item | `menu/10` | 17 |

**Total ≈ 18 tasks** (01-04). Sub-features 01 and 02 are independent of each other; 03 needs both
(Bloc packages from 01, `ConnectivityBloc` from 02); 04 depends on all three.

## Explicitly NOT in E2

Auth check in splash (E3) · guest sheet / session-expired sheet (E3) · deep link routing (E3/E11) ·
home screen content (E4) · any tab content beyond placeholders (E3+) · per-screen offline states
(each feature handles its own `ViewStatus`) · app icon (E11) · dark mode (not v1) · admin panel ·
Telegram.

## Packages added in E2 (latest stable at `flutter pub add` time)

`flutter_bloc` + `bloc_concurrency` (01) · `cloud_firestore` (01) · `bloc_test` dev (01) ·
`connectivity_plus` (02) · `package_info_plus` (04).
All approved in `00-architecture.md`.

## Firestore schema (E2 slice)

```
config/
  app                       ← single document, public read
    minSupportedVersion     "1.0.0"       // force update when app version < this
    latestVersion           "1.0.0"       // optional update when app version < this but >= min
    isUnderMaintenance      false
    maintenanceMessage      ""            // shown on maintenance screen
    maintenanceReturnTime   null          // optional, e.g. "10:00 م"
```

Later epics add their fields (opening hours, zones, tiers, promo, banners, FAQ, etc.) to the same
document. New fields are always nullable or have a default in the Firestore document, so older app
versions parse safely.

## Firestore rules (E2 addition)

```
match /config/{docId} {
  allow read: if true;      // AppConfig is public (no secrets in it)
  allow write: if false;    // admin-only via console / Cloud Functions
}
```

Rules test added to `functions/test/rules/firestore.rules.test.ts`.

## Known issues addressed in E2

| Issue (from progress.md) | Fix | Sub-feature |
|---|---|---|
| `NotFoundPage` has no way back home | "go home" button routes to `/` | 03 |
| `HikaBottomNav` overflows at >= 150 % font | Text scale clamp (D2) | 03 |
| `context.go` pages have no route below, `HikaAppBar` shows no back | Shell uses `go`; pushed pages use `push` — pattern documented | 03 |
| `ApiSuccess`/`ApiFailure` have no value equality | Add `Equatable` to `ApiResult` sealed family | 01 |

## Decision points (all approved)

1. **AppConfig scope** — **(b) E2 fields only** ✅ — `minSupportedVersion`, `latestVersion`,
   `isUnderMaintenance`, `maintenanceMessage`, `maintenanceReturnTime`; each epic adds its own.

2. **Text scale clamp** — **(a) Global clamp 1.3** ✅ — `MediaQuery` clamp in `App.build()`.

3. **Emulator connection** — **(a) Opt-in flag** ✅ — `--dart-define=USE_EMULATOR=true`;
   default dev runs use `hika-dev` remote.

4. **OfflineBar placement** — **(a) Shell level** ✅ — one `BlocBuilder<ConnectivityBloc>` in
   `ShellPage`.

5. **Splash visual** — **(a) Static HikaLogo** ✅ — centered on `background`, route after gate
   checks. Update if M2-01-Splash design shows otherwise.

## Review

- Every sub-feature: `@code-reviewer` (`sonnet`) on `git diff develop...HEAD` before its PR.
- After 04: manual test of the full flow on device/emulator:
  1. Splash → (force update blocks if version < min) → (maintenance blocks, retry works) →
     (welcome shows on first launch) → tabs.
  2. Second launch: splash → tabs directly (welcome skipped).
  3. Tabs: 5 tabs navigate, `HikaBottomNav` highlights, back works.
  4. Offline: bar appears/hides on connectivity change.
  5. Not-found: "go home" navigates to home tab.
  6. Font 130 %: no overflow in nav or screens.
