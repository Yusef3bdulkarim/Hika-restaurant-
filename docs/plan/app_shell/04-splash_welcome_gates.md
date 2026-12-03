# App Shell / 04 — Splash, Welcome & Gates

- **Goal:** splash screen loads config → version gates → maintenance gate → first-launch check → routes to welcome or home tabs. Force update, optional update, and maintenance screens block or warn as needed.
- **Branch:** `feat/shell-splash-welcome` (from `develop`, after 01-03 merged)
- **API:** Firestore `config/app` (via `AppConfigBloc`), `package_info_plus` for app version
- **Out of scope:** auth check / guest sheet / session-expired (E3) · deep links (E11) · welcome screen direction selection (M2-02-Directions: 3 directions × 3 texts — only direction ج text 1 shown in E2; selection UI is a later feature) · app store link (placeholder until store listing exists).
- **Decision points for the user:** D5 (a) static HikaLogo splash approved. All resolved.
- **Assumptions:**
  1. `SplashBloc` orchestrates the flow: fires `LoadAppConfig` on `AppConfigBloc`, waits for `AppConfigLoaded`, reads app version from `PackageInfo`, decides the route. No business logic in the splash page.
  2. Version comparison is `major.minor.patch` string comparison (split on `.`, compare integers). No semver package — 3 lines of code.
  3. Force update: `appVersion < minSupportedVersion` → navigate to force-update (dead end, store link only). Optional update: `appVersion < latestVersion && appVersion >= minSupportedVersion` → show dialog (dismissable), then continue. Neither: continue to maintenance check.
  4. Maintenance: `isUnderMaintenance == true` → navigate to maintenance screen (retry reloads config, call number, return time). `false` → continue.
  5. First launch: `shared_preferences` bool flag `isFirstLaunch` (default `true`). If `true` → welcome screen (marks `false`). If `false` → home tab.
  6. Welcome screen: static — `HikaLogo`, direction ج text 1 (from M2-02-Directions: a typography/branding statement), and a "start" button that goes to home. No swipe, no selection. The 3×3 direction/text choice UI comes in a later feature.
  7. `package_info_plus` is registered in DI as `PackageInfo` (async init in bootstrap or lazy).

---

## 01 — Packages + first-launch flag

- **Layer:** data
- **Goal:** add `package_info_plus`; create `IsFirstLaunch` and `MarkFirstLaunchDone` helpers using `LocalStorage` / `SharedPreferencesAsync`.
- **Touch:**
  - `pubspec.yaml`: add `package_info_plus`
  - create `lib/features/app_config/data/data_sources/first_launch_local_data_source.dart`: `isFirstLaunch()` reads bool from `SharedPreferencesAsync` (key `is_first_launch`, default `true`); `markFirstLaunchDone()` writes `false`
  - `lib/core/di/injection.dart`: register data source
  - `test/features/app_config/data/data_sources/first_launch_local_data_source_test.dart`
- **Do NOT touch:** router, existing features, `LocalStorage` (we use `SharedPreferencesAsync` directly for a simple bool — no JSON needed).
- **Tests:** `should return true when no value stored` · `should return false after markFirstLaunchDone` · `should handle storage exception as CacheFailure`.
- **Done when:** analyze clean, tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** todo

## 02 — Version comparison utility

- **Layer:** domain
- **Goal:** a pure function that compares two `major.minor.patch` version strings.
- **Touch:**
  - create `lib/features/app_config/domain/utils/version_compare.dart`: `int compareVersions(String a, String b)` — splits on `.`, compares each segment as `int`. Returns negative / zero / positive like `Comparable`.
  - `test/features/app_config/domain/utils/version_compare_test.dart`
- **Do NOT touch:** entities, Bloc, anything else.
- **Tests:** `should return 0 when versions are equal` · `should return negative when a < b` · `should return positive when a > b` · `should compare minor when major is equal` · `should compare patch when major and minor are equal`.
- **Done when:** analyze clean, tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** todo

## 03 — SplashBloc

- **Layer:** presentation
- **Goal:** Bloc that drives the splash flow: load config → version gate → maintenance gate → first launch → emit route decision.
- **Touch:**
  - create `lib/features/app_config/presentation/bloc/splash_bloc.dart`:
    - Events: `sealed class SplashEvent` with `StartSplash`
    - States: `sealed class SplashState extends Equatable` with `SplashLoading`, `SplashNavigate(SplashRoute)` where `SplashRoute` is an enum (`forceUpdate`, `optionalUpdate`, `maintenance`, `welcome`, `home`)
    - On `StartSplash`: reads `AppConfigBloc` state (or triggers load and waits), gets `PackageInfo.fromPlatform()`, compares versions, checks maintenance, checks first launch → emits `SplashNavigate`
  - `lib/core/di/injection.dart`: register `SplashBloc` as `registerFactory` (created per splash visit)
  - `test/features/app_config/presentation/bloc/splash_bloc_test.dart`
- **Do NOT touch:** AppConfigBloc (read-only), router, UI.
- **Tests (bloc_test):**
  - `should navigate to forceUpdate when app version below min`
  - `should navigate to optionalUpdate when app version below latest but above min`
  - `should navigate to maintenance when isUnderMaintenance is true`
  - `should navigate to welcome when first launch`
  - `should navigate to home when not first launch and no gates`
  - `should navigate to forceUpdate before checking maintenance` (priority order)
- **Done when:** analyze clean, all tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** todo

## 04 — Splash screen UI

- **Layer:** presentation
- **Goal:** splash page — static `HikaLogo` centered on `background`, listens to `SplashBloc` and navigates.
- **Touch:**
  - create `lib/features/app_config/presentation/pages/splash_page.dart`: `Scaffold(backgroundColor: background)` with centered `HikaLogo`; `BlocListener<SplashBloc>` navigates on `SplashNavigate` state
  - `lib/core/router/app_routes.dart`: add `splash` path/name
  - `lib/core/router/app_router.dart`: add splash `GoRoute` outside the shell, set as `initialLocation`
  - `test/features/app_config/presentation/pages/splash_page_test.dart`
- **Do NOT touch:** `ShellPage`, tab pages, theme.
- **Tests:** `should show HikaLogo when splash loads` · `should navigate to home when SplashBloc emits home` · `should navigate to forceUpdate when SplashBloc emits forceUpdate`.
- **Done when:** analyze clean, tests pass, app opens on splash.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 05 — Welcome screen

- **Layer:** presentation
- **Goal:** welcome page shown on first launch — branding statement (direction ج, text 1), start button.
- **Touch:**
  - create `lib/features/app_config/presentation/pages/welcome_page.dart`: `HikaLogo` + branding text (from ARB) + `HikaButton.primary` "start" that calls `context.go(AppRoutes.home)`; marks first launch done
  - `lib/core/router/app_routes.dart`: add `welcome` path/name
  - `lib/core/router/app_router.dart`: add welcome `GoRoute` outside the shell
  - `lib/core/l10n/app_ar.arb`: add `welcomeTitle`, `welcomeSubtitle`, `welcomeStart` keys
  - `test/features/app_config/presentation/pages/welcome_page_test.dart`
- **Do NOT touch:** splash (navigates here via route), shell.
- **Tests:** `should show branding text and start button` · `should navigate to home when start tapped` · `should mark first launch done when start tapped`.
- **Done when:** analyze clean, tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** todo

## 06 — Force update + maintenance screens

- **Layer:** presentation
- **Goal:** force-update screen (dead end, store link); maintenance screen (retry, call, return time).
- **Touch:**
  - create `lib/features/app_config/presentation/pages/force_update_page.dart`: `ErrorFullScreen`-style layout with illustration, title, message, `HikaButton.primary` "update" (placeholder URL — opens store when available), `HikaLinkButton` "later" hidden (dead end: no dismiss)
  - create `lib/features/app_config/presentation/pages/maintenance_page.dart`: illustration, `maintenanceMessage` from AppConfig, `maintenanceReturnTime` if present, `HikaButton.primary` "retry" (pops back to splash to re-check), `HikaLinkButton` "call" (placeholder tel: link)
  - `lib/core/router/app_routes.dart`: add `forceUpdate`, `maintenance` paths/names
  - `lib/core/router/app_router.dart`: add both as top-level `GoRoute`s outside the shell
  - `lib/core/l10n/app_ar.arb`: add keys — `forceUpdateTitle`, `forceUpdateMessage`, `forceUpdateButton`, `maintenanceTitle`, `maintenanceRetry`, `maintenanceCall`, `maintenanceReturnTime`
  - `test/features/app_config/presentation/pages/force_update_page_test.dart`
  - `test/features/app_config/presentation/pages/maintenance_page_test.dart`
- **Do NOT touch:** splash Bloc (navigates here), shell, existing widgets.
- **Tests:**
  - Force update: `should show update button` · `should not have back navigation` (no pop)
  - Maintenance: `should show retry button` · `should navigate to splash on retry` · `should show return time when available` · `should hide return time when null`
- **Done when:** analyze clean, tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** todo

## 07 — Optional update dialog + full wiring

- **Layer:** presentation + wiring
- **Goal:** dismissable optional-update dialog on splash flow; final wiring and full-flow test.
- **Touch:**
  - Modify `lib/features/app_config/presentation/pages/splash_page.dart`: when `SplashBloc` emits `optionalUpdate`, show `showHikaDialog` (title: update available, confirm: update, cancel: later); on cancel, Bloc continues to next gate check
  - `lib/features/app_config/presentation/bloc/splash_bloc.dart`: add `DismissOptionalUpdate` event that continues the flow past the version gate
  - `test/features/app_config/presentation/pages/splash_page_test.dart`: add optional update dialog tests
  - `test/app_test.dart`: update with full-flow smoke test
- **Do NOT touch:** force update page, maintenance page, shell.
- **Tests:**
  - `should show dialog when optional update available`
  - `should continue to home when dialog dismissed`
  - `should open store when dialog confirmed` (placeholder)
  - Smoke: `should show splash then navigate to home when no gates and not first launch`
- **Done when:** analyze clean, all tests pass, full flow works: splash → gates → welcome/home.
- **Model:** Sonnet · **Owner:** Claude · **Status:** todo

---

---

# Fix round — manual test findings F1-F9 (2026-12-03)

Findings are in `docs/progress.md`. Design pages: `M2-00-Flow`, `M2-00-States`, `M2-01-Routes`,
`M2-01-Splash*`, `M2-02-Welcome*`, `M2-02-Directions`, `M8-00-States`, `M8-33-General` (+ `M8-33-*` wrappers).

- **Decisions (user, 2026-12-03):**
  - F7: `androidStoreUrl`, `iosStoreUrl`, `restaurantPhone` → nullable fields in `config/app` (admin changes them with no release)
  - F5: `flutter_native_splash` as a dev_dependency (writes native files once, no Dart codegen)
  - Welcome: all 3 buttons as in the design; «إنشاء حساب» and «تسجيل الدخول» push a «قريبا» placeholder until E3
  - Optional update sheet: one fixed ARB line, not a config field
- **Assumptions:**
  1. Splash route order (`M2-01-Routes`): force update → maintenance → no net and no cache (first launch only) → home / welcome. Optional update sits after force update (existing flow, kept)
  2. Config failure + **not** first launch → home (design: «الأولوية للكاش»). Config failure + first launch → `NetworkFailure` = `M2-01-Splash-Offline`, any other failure = `M2-01-Splash-Error`. Both have «إعادة المحاولة»
  3. Slow: after 3 s of loading, splash shows spinner + «جار تجهيز القائمة» (no tashkeel / punctuation)
  4. Splash brand look = `primary` background + white logo 148. Problem states = `background` + logo 56 on top + illustration + full-width retry
  5. Copy is taken from the design, then cleaned (no tashkeel, no punctuation, hamza kept): e.g. «ساخن سريع هيكا», «هذا الإصدار لم يعد مدعوما ويستغرق التحديث دقيقة واحدة»
  6. Existing `HikaIllustrations` (`offline`, `serverError`, `appUpdate`, `maintenance`) at `screen` 140 replace the design's 160 drawings on splash (same art family, existing token)
- **Out of scope (deferred):** maintenance auto-refresh when it ends (design: «بتتحدث لوحدها»; needs a config listener → later) · `M8-33-MaintOrder` (active order card, E6) · `M2-01-Splash-Session` / `M8-33-Session` (E3) · `M2-01-Splash-ToHome` offline bar over cached menu (E4 menu cache) · `M2-01-AppIcon` (not a finding)

## 09 — Retry always reloads config (F9)
- **Layer:** presentation (Bloc)
- **Goal:** `StartSplash` always dispatches `LoadAppConfig`, so maintenance «إعادة المحاولة» gets a fresh config.
- **Touch:** `presentation/bloc/splash_bloc.dart` · `test/.../bloc/splash_bloc_test.dart`
- **Do NOT touch:** pages, `AppConfigBloc`.
- **Tests:** bug test first — `should reload config when StartSplash is added and config is already loaded` (fails before the fix).
- **Done when:** analyze clean, tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 10 — Splash problem states + retry (F1, F6 logic)
- **Layer:** presentation (Bloc)
- **Goal:** config failure → home when not first launch; on first launch → `SplashProblem(offline | error)` by failure type. `RetrySplash` event restarts the flow.
- **Touch:** `splash_bloc.dart`, `splash_event.dart`, `splash_state.dart` · `splash_bloc_test.dart`. `AppConfigError` must carry the `Failure` (check `app_config_state.dart`; add it if missing + its test)
- **Do NOT touch:** pages (task 12).
- **Tests:** bug test for F1 (`should emit offline problem when config fails with NetworkFailure on first launch`) · error problem on other failure · home when not first launch · retry reloads and navigates.
- **Done when:** analyze clean, tests pass.
- **Model:** Opus (flow logic) · **Owner:** Claude · **Status:** done

## 11 — Slow loading flag (F6)
- **Layer:** presentation (Bloc)
- **Goal:** `SplashLoading(isSlow: true)` after 3 s while still loading; timer cancelled on close / navigate.
- **Touch:** `splash_bloc.dart`, `splash_state.dart` · `splash_bloc_test.dart` (`fake_async` via `flutter_test`, no new package)
- **Done when:** analyze clean, tests pass (slow after 3 s, not slow when done before 3 s).
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 12 — Splash UI per design (F3, F6)
- **Layer:** presentation
- **Goal:** `M2-01-Splash` brand look, slow line, `-Offline` and `-Error` layouts with retry.
- **Touch:** `pages/splash_page.dart` (+ private widgets), `app_ar.arb` (offline / error / slow copy) · `splash_page_test.dart`
- **Do NOT touch:** Bloc, other pages.
- **Check:** which `HikaLogoVariant` matches the white 148 logo and the 56 circle logo; if none, raise it before coding.
- **Done when:** 4 states render per design, 360 / 430 px + 130 % font no overflow, analyze + tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** todo

## 13 — System bar style outside the shell (F4)
- **Layer:** presentation / wiring
- **Goal:** status bar matches each page: light icons on the red splash, dark icons on `background` pages (welcome, force update, maintenance, splash problem states). Transparent bar.
- **Touch:** `AnnotatedRegion<SystemUiOverlayStyle>` on those pages (shared const styles in `core/theme/` if used in 2+ places) · page tests check the region value
- **Done when:** user sees no gray bar on device; analyze + tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 14 — Native launch screen (F5)
- **Layer:** wiring (native)
- **Goal:** native launch = `primary` background + logo, same as the Flutter splash → no white flash. Android ≤ 11, Android 12+ splash API, iOS.
- **Touch:** `pubspec.yaml` (dev_dependency `flutter_native_splash` latest stable) · `flutter_native_splash.yaml` · generated files under `android/app/src/main/res/` and `ios/Runner/` · logo PNG in `assets/`
- **Do NOT touch:** Dart code.
- **Done when:** user sees red → red on device (dev flavor); `flutter test` still passes.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 15 — Welcome per design (F3, F8)
- **Layer:** presentation
- **Goal:** `M2-02-Welcome-C` (direction ج, text 1): logo 56 top start, 72 px Baloo headline on 3 lines (last word `textPrimary`), 48 × 4 bar, line, 3 buttons. «المتابعة دون حساب» = current `StartApp` flow. «إنشاء حساب» / «تسجيل الدخول» → `push` a «قريبا» placeholder (`PlaceholderTabPage` or a route E3 replaces).
- **Touch:** `pages/welcome_page.dart`, `app_ar.arb`, router (2 placeholder routes) · `welcome_page_test.dart`
- **Check:** 72 px headline is not a token → one local style or a new `display` token (raise before coding).
- **Done when:** matches design, 130 % font no overflow, analyze + tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 16 — Config fields for store + phone (F7)
- **Layer:** domain + data
- **Goal:** `AppConfig` gets nullable `androidStoreUrl`, `iosStoreUrl`, `restaurantPhone`; `fromJson` reads them (type-checked); seed script writes them.
- **Touch:** `domain/entities/app_config.dart` · `functions/scripts/seed-config.ts` · `app_config_test.dart`
- **Done when:** analyze clean, tests pass (present / missing / wrong type).
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 17 — URL launcher service (F7)
- **Layer:** data (core)
- **Goal:** `url_launcher` (latest stable) behind a small `core/` service: open store url by platform, dial phone; returns `ApiResult`, failure when url is null or cannot launch.
- **Touch:** `pubspec.yaml`, `lib/core/launcher/…`, `core/di/injection.dart`, Android `<queries>` (tel / https) + iOS `LSApplicationQueriesSchemes` · tests
- **Done when:** analyze clean, tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 18 — Force update page per design (F3, F7, F8)
- **Layer:** presentation
- **Goal:** `M8-33-General` force variant: illustration 140, «إصدار جديد من هيكا», message, full-width «تحديث التطبيق» opens the store; snackbar when it cannot open.
- **Touch:** `pages/force_update_page.dart`, `app_ar.arb` · `force_update_page_test.dart`
- **Done when:** button opens store on device, analyze + tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 19 — Optional update as bottom sheet (F3, F7, F8)
- **Layer:** presentation
- **Goal:** `M8-33-Optional`: sheet with handle, «يتوفر إصدار جديد», fixed ARB line, «تحديث» (opens store) + «ليس الآن» (`DismissOptionalUpdate`). Back / drag down = «ليس الآن».
- **Touch:** `pages/splash_page.dart`, `app_ar.arb` · `splash_page_test.dart`
- **Check:** `showHikaBottomSheet` has a header with close button; the design has none → raise before changing the core sheet.
- **Decisions (user, 2026-12-03):**
  1. `showHikaBottomSheet(title:)` becomes nullable: no title → no header row and no close button; the child draws its own title (not chosen: local sheet in the page = duplicated style; keep the header = off design)
  2. `HikaIllustrationSize.sheet` (96) + gallery row (not chosen: `inline` 120 = 24 taller than the design)
  3. «تحديث» opens the store and keeps the sheet open; open failure → `storeOpenFailed` line (error color, live region) under the buttons inside the sheet (not chosen: close and continue = a failure is hidden). Changed 2026-12-03 from a snackbar: the snackbar shows on the splash `Scaffold` under the sheet + scrim, and a `ScaffoldMessenger` + `Scaffold` inside the sheet crashes in its scroll view (unbounded height) or forces 90 % height around it
  4. Shared store helper in `app_config/presentation`, used by `ForceUpdatePage` and the sheet (not chosen: copy the same lines)
- **Extra touch (from the decisions):** `core/widgets/hika_bottom_sheet.dart`, `core/widgets/hika_illustration.dart`, gallery sections, `force_update_page.dart`, `app_router.dart` (`SplashPage(launcher:)`) + their tests
- **Split:** 19a core (sheet without title + `sheet` size + gallery) · 19b store helper + splash sheet + router + ARB
- **Done when:** analyze + tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 20 — Maintenance page per design (F3, F7, F8)
- **Layer:** presentation
- **Goal:** `M8-33-Maintenance`: illustration 140, «نعمل على تحسين التطبيق», admin message, blue return-time chip (`info` tokens, clock icon), primary «إعادة المحاولة», secondary «الاتصال بالمطعم» with phone icon (dials `restaurantPhone`; hidden when null).
- **Touch:** `pages/maintenance_page.dart`, `app_ar.arb` · `maintenance_page_test.dart`
- **Check:** `maintenanceReturnTime` is a `String` now; design shows a formatted time («حوالي 6:00 م») → keep string or move to `Timestamp` + `l10n.time()` (raise before coding).
- **Design copy (`M8-33-General` maintenance):** title «نعمل على تحسين التطبيق» · admin message (15, `textSecondary`) · chip «موعد العودة حوالي {time}» (min 32, pill, `info` bg / fg, 14 / 500, clock icon) · bottom, full width: primary «إعادة المحاولة» + secondary «الاتصال بالمطعم» with phone icon
- **Decisions (user, 2026-12-03):**
  1. `maintenanceReturnTime` → Firestore `Timestamp`, `DateTime?` in the entity, shown with `l10n.time()` (not chosen: keep `String` = admin free text, format not guaranteed)
  2. (2026-12-03) `HikaButton.secondary` gets an optional `icon` (core; `_ButtonBody` already draws it) + test + gallery row (not chosen: local button in the page = duplicated style; no icon = off design)
  3. (2026-12-03) dial failure → error snackbar `callOpenFailed` «تعذر فتح الاتصال», same as `ForceUpdatePage` (not chosen: error line under the buttons; the page has its own `Scaffold`, so the snackbar shows)
- **Extra touch (from the decisions):** `core/widgets/hika_button.dart`, gallery buttons section, `app_router.dart` (`MaintenancePage(launcher:)`) + `hika_button_test.dart`
- **Split:** 20a data + domain (Timestamp → `DateTime?`, data source converts `Timestamp.toDate()` so domain stays free of `cloud_firestore`; wrong type fails loudly — check how the repository maps it) · 20b page per design + dialer + ARB
- **Done when:** call opens dialer on device, analyze + tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 21 — Prod Firestore + config (F2)
- **Layer:** ops
- **Goal:** create Firestore in the prod project (`europe-west1`), deploy rules, seed `config/app` with the new fields.
- **Owner:** User approves every prod step; Claude gives the commands. No code change.
- **Status:** done (2026-12-03) — device check ✓ (Hika Prod → splash → welcome)

## 22 — Center the splash logo to match the native launch screen (F10)
- **Layer:** presentation
- **Finding F10 (user, device, 2026-12-03):** the logo jumps between the native launch screen and the Flutter splash. Native centers it (`launch_background.xml` `gravity="center"`; Android 12 splash API always centers the icon). Flutter lifts it: `_SplashBrand` wraps the logo in `Padding(bottom: 40)` inside `Center` → logo center 20 dp above the screen center.
- **Decision (user, 2026-12-03):** Flutter follows the native position (logo exactly centered); drop `_logoLift`. Not chosen: offset baked into the native PNG (breaks with the Android 12 icon mask and differs per system bar layout). Accepted: 20 dp off the `M2-01-Splash` frame.
- **Goal:** logo centered on the screen; comment says it must match the native launch screen. Slow line keeps `Alignment(0, 0.39)`.
- **Touch:** `pages/splash_page.dart` · `splash_page_test.dart`
- **Tests:** `should center the logo on the screen when brand look is shown` (fails while the lift is there).
- **Done when:** no jump on device (dev flavor, cold start from the icon), analyze + tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done (2026-12-03) — device check ✓

## Fix round — after all tasks
- Re-run manual cases 1-8 + new: slow splash, first launch offline → retry, welcome placeholders, store + call buttons, native launch, status bar.
- **Status:** done 2026-12-03 — R1-R4 ✓, R5 skipped (no weak net), R6-R12 ✓
- Setup: Hika Dev on the phone. Claude changes dev `config/app` (Firestore REST) before each case and resets it after. "Fresh" = clear app data (Settings → Apps → Hika Dev → Storage → Clear data).

| # | Case | Config | Steps | Expected |
|---|---|---|---|---|
| R1 | First launch online (F3, F8) | default | fresh, online, open | native screen = splash (no white flash, no logo jump, F5/F10) → splash → welcome per `M2-02-Welcome-C`, 3 buttons, auth ones → «قريبا» page |
| R2 | Second launch | default | close, open again | splash → tabs directly |
| R3 | First launch offline (F1, F6) | default | fresh, airplane on, open | `Splash-Offline` with retry · net on → retry → welcome |
| R4 | Offline with cache (F6 ToHome) | default | after R2, airplane on, open | goes home (cached config), offline bar shows |
| R5 | Slow splash (F6) | default | fresh, weak net (or 2G), open | after 3 s the slow hint shows; continues when loaded. Skip if it cannot be reproduced |
| R6 | Force update (F3, F7, F8) | `minSupportedVersion` 9.9.9 | open | page per design, button opens store, back blocked, hamza in copy. Check button height (48 now, design 52) |
| R7 | Optional update (F7, F8) | `latestVersion` 9.9.9 | open | sheet, «حدث» opens store + sheet stays, «ليس الآن» / back / drag / scrim → continue |
| R8 | Maintenance full (F7, F9) | maintenance on + message + return time + phone | open → call → turn maintenance off → retry | page per `M8-33`, call opens dialer, retry goes home without app restart |
| R9 | Maintenance bare | maintenance on, no message, no time, no phone | open | no message / chip / call, no gaps |
| R10 | Force + maintenance | both | open | force update wins |
| R11 | Status bar (F4) | — | during R1, R3, R6, R8 | status bar matches page background on every page outside the shell |
| R12 | Font 130 % | default | system font 130 %, R1 + R6 + R8 | no overflow |

# Review fix round — `@code-reviewer` findings (2026-12-03)

**Status: approved 2026-12-03** with 2 changes: exact host match in 25, blank phone → `null` in `fromJson` in 26. `@code-reviewer` (sonnet) on `develop...HEAD`: PASS WITH NITS. The user approved fixing R1, R2, R4 and R5 before the PR, and documenting R3 and R6. Not fixed: R7 (by design), R8 (button 48 vs 52), R9 test gaps beyond the tasks below.

## 23 — Validate config versions at the data boundary (R1)
- **Layer:** domain (entity `fromJson`) + utils test
- **Bug:** `compareVersions` uses `int.parse`. A malformed Firestore version (`""`, `1.2.0-beta`, `1.0.0+3`) throws inside the `StartSplash` handler, so the splash stays on loading with no retry.
- **Goal:** `AppConfig.fromJson` throws `FormatException` when `minSupportedVersion` or `latestVersion` is not `^\d+(\.\d+)*$`. The repository already maps it to `ServerFailure`, so the splash shows its problem state with retry. `compareVersions` stays as is: it only gets validated input.
- **Touch:** `domain/entities/app_config.dart` · `app_config_test.dart` (entity), `app_config_repository_impl_test.dart` (malformed → `ServerFailure`)
- **Tests:** `should throw FormatException when minSupportedVersion is malformed` · same for `latestVersion` · `should return ServerFailure when a version is malformed`
- **Done when:** a mutation (drop the check) fails the tests, analyze + tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done 2026-12-03

## 24 — WelcomeBloc tests + explicit failure behavior (R2)
- **Layer:** presentation (bloc)
- **Decision (user, 2026-12-03):** when `MarkFirstLaunchDone` fails, the app still goes home. Welcome shows again on the next launch, which is harmless. Not chosen: an error on the welcome page, because it would block the user over a local flag.
- **Goal:** `_onStartApp` handles the result with a `switch` (both cases emit `WelcomeNavigateHome`). A comment states the decision. Add the missing bloc test.
- **Touch:** `bloc/welcome_bloc.dart` · new `test/.../bloc/welcome_bloc_test.dart`
- **Tests:** `should mark first launch done and navigate home when start is pressed` · `should navigate home when marking first launch fails`
- **Model:** Sonnet · **Owner:** Claude · **Status:** done 2026-12-03

## 25 — Store host allowlist (R4, security)
- **Layer:** core (`UrlLauncherService`)
- **Goal:** `openStore` accepts only `https` links to `play.google.com` (Android) or `apps.apple.com` / `itunes.apple.com` (iOS). Any other host → `LaunchFailure`, so a tampered or mis-edited config cannot send users to an arbitrary site. The host must match exactly (`==`), never `endsWith` / `contains`.
- **Touch:** `core/launcher/url_launcher_service.dart` · `url_launcher_service_test.dart`
- **Tests:** `should fail when the store host is not allowed` (Android + iOS) · `should fail when the host only starts with an allowed host` (`play.google.com.evil.com`) · existing valid-store tests stay green.
- **Check:** prod / dev `config/app` `androidStoreUrl` already uses `play.google.com`.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 26 — Phone normalize + blank phone → `null` (R5)
- **Layer:** domain (entity `fromJson`) + core
- **Decision (user, 2026-12-03):** `AppConfig.fromJson` maps a blank `restaurantPhone` (`""` or spaces only) to `null`. This cleans the value at the boundary, it does not validate it: the config still loads. The maintenance page stays as is (`phone != null`), and later users of the phone get a clean value. Not chosen: a blank check in `maintenance_page.dart` (logic in the UI).
- **Goal:** `dial` strips spaces, `-`, `(` and `)` before the digit check. A phone with letters still shows the button and fails with the snackbar.
- **Touch:** `domain/entities/app_config.dart`, `core/launcher/url_launcher_service.dart` · `app_config_test.dart`, `url_launcher_service_test.dart`
- **Tests:** `should map a blank phone to null` · `should dial when the phone has dashes and brackets`
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 27 — Document deliberate splash choices (R3, R6)
- **Layer:** presentation (comments only, no behavior change)
- **Goal:** `splash_bloc.dart`: (R3) a comment on `_isFirstLaunch` saying that a read failure counts as "not first launch" and why, and a fix to the stale comment near the config-error branch. (R6) a class comment on why `SplashBloc` reads `AppConfigBloc` and `PackageInfo` directly: shared app-lifetime config state, and the app version is a platform fact, not a use case.
- **Touch:** `bloc/splash_bloc.dart`
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 28 — Re-review nits N1 + N3
- **Layer:** domain (entity `fromJson`) + presentation tests
- **Decision (user, 2026-12-03):** fix N1 and N3 from the re-review, skip N2 (tab / nbsp in phone)
- **Goal:** (N1) each version part has at most 9 digits, so `int.parse` in `compareVersions` can never overflow and leave the splash stuck. A longer part fails the config loudly like any malformed version. (N3) the welcome failure test also verifies `markFirstLaunchDone` was called
- **Touch:** `domain/entities/app_config.dart` · `app_config_test.dart`, `welcome_bloc_test.dart`
- **Tests:** `should throw FormatException when a $field part has more than 9 digits` · 9 digits added to the accept list · `verify` in the failure test
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## After all tasks
- `@code-reviewer` (`sonnet`) on `git diff develop...HEAD`. Done 2026-12-03 (PASS WITH NITS), then the review fix round 23-27, then a re-review of the fix commits only.
- Manual test on device/emulator:
  1. Splash → (force update blocks) → (maintenance blocks, retry) → (welcome on first launch) → tabs.
  2. Second launch: splash → tabs directly.
  3. Optional update dialog dismisses correctly.
  4. Font 130%: no overflow.
  5. Offline bar on connectivity change.
  6. Not-found: "go home" works.
- PR to `develop`. After merge: E2 done → M1 Skeleton milestone reached.
