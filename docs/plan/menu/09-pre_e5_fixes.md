# Menu / 09 — Fixes before E5

_Status: **approved** · 2026-12-18 · P1-P3 = recommended options, assumptions 1-5 approved with the plan (user, 2026-12-18)._

## Context

Three known issues from `docs/progress/known-issues.md` that Build can close before E5 cart starts.
Checked in the code on 2026-12-18 (`develop` at `455a816`):

| Known issue | Found in the code | In this plan |
|---|---|---|
| menu 05 F4: the cart line is built before the gate · a double tap can open two gates | `requireAccount` already returns the open gate's Future to a second call (auth 08), so one gate opens. But both calls get `true` → the line is added **twice** and the page calls `context.pop()` **twice**. Signed in, the gate answers at once and the page is popping (a popping route ignores taps), so this is a guest / needs-phone case only | tasks 01, 02 |
| `ApiSuccess` / `ApiFailure` have no value equality | already fixed in `371de59` (`Equatable` + tests in `test/core/result/api_result_test.dart`) | entry deleted in 03, no code |
| `FirestoreProvider` turns on the emulator from `USE_EMULATOR` alone | true. `FirebaseAuthProvider` and `FunctionsProvider` already check `!kReleaseMode`. `useFirestoreEmulator` returns `void`, so no `unawaited` is needed (the entry's «+ `unawaited`» does not apply) | task 03 |

- **Goal:** one add per tap through the gate, with the line priced after the gate · no Firestore emulator in a release build
- **Branch:** `feat/pre-e5-fixes` (from `develop`)
- **API:** none
- **Out of scope:** cart re-price from the live menu (E5) · the gate guard that a `go()` leaves set (review 08 #2) · the quick add line built at build time (E5 re-price covers it, see P2)
- **Decision points for the user:** resolved (P1-P3)

## Decisions (user)

| # | Question | Options | Decision |
|---|---|---|---|
| P1 | The item or meal goes sold out (or the meal is gone) while the guest is on the sign-in page. After the gate returns `true`, what happens? | (a) nothing is added, the page stays open and already shows the sold-out state from the live data, no extra message · (b) a snackbar on top | **(a)**: the page already says it, no new string |
| P2 | Where does the one-add-at-a-time guard live? | (a) in the shared `addToCart` helper, so the item page, the meal page and every quick add `+` get it · (b) only in the item and meal pages | **(a)**: one place, and a guest double tap on a quick `+` today adds 2 pieces and flies twice |
| P3 | `FirestoreProvider` guard has no unit test: `kReleaseMode` and `bool.fromEnvironment` are compile-time constants (both `false` in `flutter test`), same as the two other providers today | (a) no test, the change mirrors `FunctionsProvider` line by line, checked by review · (b) inject the flags to test them (new abstraction for one line) | **(a)** |

## Assumptions

1. A second `addToCart` call while one is still waiting on the gate returns `false` at once: no event, no gate, no pop, no fly
2. The guard is per `CartBloc` (an `Expando`, like `_open` in `account_gate.dart`) and clears in a `finally` when the first call ends, gate closed or not
3. The line is built by a callback the helper calls **after** the gate says `true` and the context is still mounted. The callback returns `null` when nothing can be added (P1) → `false`, no event
4. The price added is the one on screen at that moment (the live item / meal from the page's bloc). No price-change message (the cart shows prices; E5 re-prices)
5. Quick add `+` keeps building its line at build time and passes it as `() => line` (P2: guard only)

---

## 01 — `addToCart` builds the line after the gate, one add at a time
- **Layer:** presentation
- **Goal:** the helper takes a line callback called after the gate, and ignores a second call while one is open
- **Touch:**
  - `lib/features/cart/presentation/add_to_cart.dart`: signature `Future<bool> addToCart(BuildContext context, CartLine? Function() line)` · `Expando<bool>` per `CartBloc` (assumptions 1-3) · doc comment updated
  - `lib/features/menu/presentation/widgets/quick_add_button.dart`: pass `() => line`
  - `lib/features/menu/presentation/pages/item_details_page.dart`, `meal_details_page.dart`: wrap today's line in a callback, **no other change** (02 changes what they read)
  - `test/features/cart/presentation/add_to_cart_test.dart`
- **Do NOT touch:** `account_gate.dart`, `CartBloc`, the domain
- **Done when:** existing tests pass with the new signature · new tests: should send one `CartLineAdded` and return `false` to the second call when a guest taps twice before the gate closes · should send no event and return `false` when the line callback returns `null` after the gate · should not call the line callback when the gate returns `false` · should allow a new add after the first one ends (gate closed with no value)
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** as planned. The item page now reads `DateTime.now()` inside the callback (after the gate), as 02 asks.
  If the gate Future never completes (review 08 #2, out of scope) later adds return `false` at once instead of hanging: same outcome, nothing added

## 02 — Item and meal pages read the live state after the gate
- **Layer:** presentation
- **Goal:** the line comes from the bloc state when the gate returns, not from the tap
- **Touch:**
  - `lib/features/menu/presentation/pages/item_details_page.dart` `_add`: the callback reads `ItemDetailsBloc` state `item` + `selection` and returns `null` when either is null or `!canAdd(item, selection)` (P1) · `DateTime.now()` read inside the callback
  - `lib/features/menu/presentation/pages/meal_details_page.dart` `_add`: the callback reads `MealDetailsBloc` state `meal` + `selection`, `null` when null or `meal.isOut`
  - `test/features/menu/presentation/pages/item_details_page_test.dart`, `meal_details_page_test.dart`
  - `docs/progress/known-issues.md`: delete the «menu 05 review F4» entry
- **Do NOT touch:** the blocs, `toLine` / `toMealLine`, the add bar widgets
- **Done when:** per page, as a guest with the gate held open (the bug first, test fails before the fix): should add the line with the new price when the price changes while the gate is open · should add nothing and stay open when the item / meal goes out while the gate is open · should add one line and pop once when the add is tapped twice before the gate opens
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** as planned. The price and sold-out tests failed before the fix. The double-tap tests already passed thanks to 01's guard, so they stay as regression tests

## 03 — `FirestoreProvider` emulator only outside release
- **Layer:** wiring
- **Goal:** same guard as `FunctionsProvider`
- **Touch:**
  - `lib/core/firebase/firestore_provider.dart`: `if (!kReleaseMode && const bool.fromEnvironment('USE_EMULATOR'))` + the same «Never in a release build: the emulator has no TLS.» comment + `package:flutter/foundation.dart` import
  - `docs/progress/known-issues.md`: delete the `FirestoreProvider` entry and the `ApiSuccess` / `ApiFailure` equality entry (fixed in `371de59`)
- **Do NOT touch:** the other providers, `injection.dart`
- **Done when:** analyze clean · `test/core/firebase/firestore_provider_test.dart` passes · no new test (P3)
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** as planned, no deviation

---

## Phone check list (end of the sub-feature)

Dev build, signed out:
1. Item page → pick a size → tap «أضف» twice fast → one sign-in page opens → sign in → the cart badge says 1, the page closes once (you are back on the page you came from)
2. Same on a meal page
3. Menu row `+` twice fast as a guest → one sign-in page → after sign-in the cart has 1 piece, one fly
4. Signed in: item page add → the page closes, badge +1 (nothing changed for a signed-in user)
