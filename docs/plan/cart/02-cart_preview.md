# Cart / 02 — Cart preview (app data)

_Status: **approved** · 2026-12-18 · P1-P3 = (a) · assumptions C1-C12 confirmed (user)._

- **Goal:** the app can price its cart with `previewCart` (01), keep the last bill on the device for offline (D4),
  and change the cart the way the cart screen and edit need it: replace a line (C1 merge), clear with undo, take
  the new prices (A3). The menu item gets `showInCart` (C3). No screen yet: 03 shows all of it.
- **Branch:** `feat/cart-preview` (from `develop`, after `cart/01` is merged and on `hika-dev`)
- **API:** callable `previewCart({ lines, promoCode, useBalance })` → the bill (contract: `01-cart_pricing.md` §
  «Request and response (final)»)
- **Out of scope:** the cart screen, `CartPageBloc`, debounce, offline snackbar, banners (03) · code field, balance
  switch (04) · edit pages, «تغيير الصاروخ» (05) · cross-sell row (06) · delivery fee, min order strip (E6) ·
  any `functions/` change
- **Decision points for the user:** resolved (P1-P3)

## Decisions (user, 2026-12-18: all = (a))

- **P1 `RemoveLine` (breakdown row 02).** `CartLineQtyChanged(key, 0)` already removes a line (`Cart.withQty` < 1).
  (a) no new use case: the trash at qty 1 and «إزالة» on a sold-out / removed line both send qty 0 · (b) a
  `RemoveLine` use case + event that does the same. **My pick: (a)**: same behavior, no new code (CLAUDE.md 2)
- **P2 «إفراغ السلة» and the code.** (a) clear removes the lines only, the code stays (it can come from Offers
  before any line, «سيطبق في السلة»); undo puts the lines back · (b) clear removes the lines and the code; undo
  puts both back. **My pick: (a)**: the customer who chose a code in Offers keeps it, and the discounts card shows it
  with «إزالة» once the cart has lines again
- **P3 End of the sub-feature (nothing new on the screen).** (a) task 11 sends the app's own request to the
  callable on the Emulator and parses the answer with the app's model (contract check) · `@code-reviewer` · PR ·
  Build stops with the PR, the test counts and the check result; the user's «تمام» = merge · no phone run (first
  one after 03) · (b) same without the stop. **My pick: (a)**: a key the server does not know fails every preview
  (`invalid-argument`), so the contract is checked once on a real server before 03 builds on it

## Assumptions (user confirmed, 2026-12-18)

- C1 `PreviewCart` runs on a cart with lines only: 03 never calls it for an empty cart (the empty state needs no
  bill). An empty cart throws `ArgumentError` (a bug, not a state)
- C2 A successful preview is stored on the device by the repository with the cart and `useBalance` it priced
  (`pricing_{uid}`, D4): `{ cart, useBalance, response }`, the raw server answer, read back with the same strict
  parser. A failed write changes nothing for the caller (the preview is still returned; same as the cart's bad
  value remove). Nothing is stored on a failure
- C3 Last bill (D4, for offline and for `priceerror`): stored cart and `useBalance` equal to the current ones →
  `FullBill(preview)` · else `LocalBill(subtotal, unavailable)`: subtotal = Σ `unitPrice × qty` of the lines on
  the device, leaving out lines the stored preview marked `soldOut` / `mealPartOut` / `removed` (same key);
  `unavailable` = those statuses, so the lines stay faded offline · nothing stored, a bad stored value (removed) or
  a read failure → `LocalBill` from the cart alone. The bill is a hint: the server decides at checkout (E7)
- C4 Errors: the existing mapper, no new `Failure`: `unavailable` / `deadline-exceeded` → `NetworkFailure` (03: K3
  offline, no banner) · everything else (`unauthenticated`, `failed-precondition`, `invalid-argument`,
  `internal`) → `ServerFailure` (03: `priceerror` banner) · an answer that does not parse, or whose line keys are
  not the cart's keys in order → `ServerFailure` (never a half bill)
- C5 Request: lines in cart order · `key` = `CartLine.key` · `name` and `note` are never sent (the server refuses
  unknown keys; the note is already inside the key) · `size` / `addonIds` / `flavors` / `picks` as stored ·
  `promoCode` as stored (04's field stops at 20 characters, the server limit is 30) · more than 50 lines → the
  server refuses → `priceerror`; no line limit in the app (50 different lines is not a real order)
- C6 Replace (C1): old key found → the new line's key is the old key or is new → put in the old line's place ·
  the new key is another line's → that line takes `min(sum, 20)` and the newer price, in its own place, the old
  line goes, `merged: true` · old key gone (the cart changed meanwhile) → a plain `Cart.add`, `merged` when it
  joined a line · merged and capped together → the merge notice only (the stepper shows 20)
- C7 Undo: the `CartBloc` keeps the cleared lines until the next cart change or account change · «تراجع» puts
  them back only while the cart still has no lines (an add after the clear → undo does nothing, no notice)
- C8 New prices (A3, missing from the breakdown row): `CartPreview.changedPrices` (key → new unit price of each
  `priceChanged` line) → `Cart.withPrices` sets them; an unknown key is skipped. 03 sends it when the cart tab is
  left. No notice. The next preview then says `ok` for those lines
- C9 `MenuItem.showInCart`: the model reads it as required (`as bool`, a doc without it is a bad doc, menu E2);
  the entity parameter defaults to `false`, so the ~50 test files that build a `MenuItem` stay as they are.
  `hika-dev` is re-seeded with it in `cart/01` task 11, before this sub-feature ships
- C10 Notices go through the shell like the E4 cart notices: merged → «تم دمج الصنف مع صنف مماثل» (success tone) ·
  cleared → «تم إفراغ السلة» with «تراجع» (`showHikaUndoSnackbar`, 6 s). Nothing sends replace or clear until
  03 / 05, so nothing changes on the phone yet
- C11 The callable plugin can give nested `Map<Object?, Object?>`: the data source returns the answer as it comes
  (`Object?`) and the model reads any `Map` (a test with a nested `Map<Object?, Object?>`)
- C12 No new package: `cloud_functions` and `shared_preferences` are already in `pubspec.yaml`

## Domain shape

```
sealed LineStatus     LineOk(unitPrice) · LinePriceChanged(unitPrice, oldUnitPrice) · LineSoldOut(unitPrice)
                      LineMealPartOut(unitPrice, outItemId) · LineRemoved()          isBilled: ok, priceChanged
sealed CodeState      CodeApplied(code, discount) · CodeBelowMin(code, minOrder, left) · CodeNotFound(code)
                      CodeExpired(code, endsAt) · CodeUsed(code)
BalanceState          available · minUse · applied · left · canUse (available >= minUse)
Points                points · value
FreeDelivery          minOrder · left
CartPreview           lines (key → LineStatus, cart order) · subtotal · code? · freeDelivery? · balance? ·
                      points? · deliveryFee? · savings · total · footerStrip · changedPrices
sealed FooterStrip    NoStrip · FreeDeliveryLeft(left, progress 0-1) · FreeDeliveryReached       (E6 adds min order)
PricedCart            cart · useBalance · preview        (the stored last preview)
sealed CartBill       FullBill(preview) · LocalBill(subtotal, unavailable: key → LineStatus)
```

---

## 01 — Preview entities

- **Layer:** domain
- **Goal:** the bill the server gives, as typed values (shape above).
- **Touch:** create `lib/features/cart/domain/entities/cart_preview.dart` (`LineStatus`, `CodeState`,
  `BalanceState`, `Points`, `FreeDelivery`, `FooterStrip`, `CartPreview`; all `Equatable`, sealed where shown) ·
  create `test/features/cart/domain/entities/cart_preview_test.dart`
- **Do NOT touch:** `cart.dart`, `cart_line.dart`, data, presentation
- **Done when:** tests: `isBilled` per status · `footerStrip`: no free delivery → `NoStrip`, left 75 of 400 →
  `FreeDeliveryLeft(75, 0.8125)`, left 0 → reached · `changedPrices` has only the `priceChanged` lines · `canUse`
  at, below and above `minUse` · equality · analyze clean · tests pass · no `package:flutter` import
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 31 tests. Every constructor parameter is named and `required`, the nullable ones too. The entities do not check
  ranges: `footerStrip` trusts the server (`minOrder` ≥ 1, `left` 0 to `minOrder`).

## 02 — Cart: replace and prices

- **Layer:** domain
- **Goal:** the pure cart operations for edit (C6) and new prices (C8).
- **Touch:** `lib/features/cart/domain/entities/cart_line.dart`: `withUnitPrice(int)` on `CartLine` (both lines) ·
  `lib/features/cart/domain/entities/cart.dart`: `typedef CartReplace = ({Cart cart, bool merged, bool capped})` ·
  `CartReplace replace(String oldKey, CartLine line)` · `Cart withPrices(Map<String, int> prices)` ·
  `test/features/cart/domain/entities/cart_test.dart`, `cart_line_test.dart`
- **Do NOT touch:** `add`, `withQty`, `withPromoCode` behavior
- **Done when:** tests: replace with the same key (qty and price from the new line, place kept) · new key in place
  · merge into another line (qty summed, newer price, the other line's place, old line gone, `merged`) · merge
  capped at 20 (`merged` and `capped`) · old key gone → added at the end / merged into a match · code kept ·
  `withPrices` sets known keys, skips unknown, keeps qty and order · `withUnitPrice` keeps the key · negative price
  throws · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 20 tests. `capped` can be true with `merged`, or when the old key is gone and the plain add passes 20. A negative
  price in `withPrices` throws (the `CartLine` check).

## 03 — Pricing contract and use cases

- **Layer:** domain
- **Goal:** price the cart and get the last bill (C1-C3).
- **Touch:**
  - create `lib/features/cart/domain/entities/cart_bill.dart`: `PricedCart`, `CartBill` (`FullBill`, `LocalBill`)
  - create `lib/features/cart/domain/repositories/cart_pricing_repository.dart`:
    `Future<ApiResult<CartPreview>> preview({required String uid, required Cart cart, required bool useBalance})`
    (stores it on success, C2) · `Future<ApiResult<PricedCart?>> lastPreview(String uid)`
  - create `lib/features/cart/domain/usecases/preview_cart.dart` (`({uid, cart, useBalance})`, empty cart →
    `ArgumentError`) · `load_last_bill.dart` (`({uid, cart, useBalance})` → `ApiResult<CartBill>`, always success,
    C3)
  - tests under `test/features/cart/domain/usecases/` with a mocktail repository
- **Do NOT touch:** `cart_repository.dart`, data, presentation
- **Done when:** tests: `PreviewCart` passes the result and the failure up · empty cart throws, no call ·
  `LoadLastBill`: same cart and switch → `FullBill` · other `useBalance` → `LocalBill` · changed qty → `LocalBill`
  with the device sum · sold-out / meal part / removed lines left out and listed in `unavailable` · a stored key no
  longer in the cart ignored · nothing stored → sum of all lines · read failure → sum of all lines · analyze clean ·
  tests pass · no `package:flutter` import
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 12 tests. «Same cart» is `Cart` equality, so another code, price or line order also gives a `LocalBill`. A
  `priceChanged` line counts at its device price there (C3).

## 04 — Cart use cases: replace, clear, restore, prices

- **Layer:** domain
- **Goal:** the cart changes 03 and 05 send, each saved (P2, C6-C8).
- **Touch:** create under `lib/features/cart/domain/usecases/`: `replace_line.dart` (`({uid, cart, oldKey, line})`
  → `ApiResult<CartReplace>`) · `clear_cart.dart` (`({uid, cart})` → saves the cart with no lines and the same
  code → `ApiResult<Cart>`) · `restore_cart.dart` (`({uid, cart, lines})`: the cart has lines → `ApiSuccess(cart)`
  with no save · else saves the lines back with the current code) · `accept_line_prices.dart` (`({uid, cart,
  prices})` → `ApiResult<Cart>`) · one test file each under `test/features/cart/domain/usecases/`
- **Do NOT touch:** the E4 use cases, `cart.dart` (a bug found → own commit, say so in `Result:`)
- **Done when:** tests per use case: saves the new cart and returns it · a save failure passes up unchanged ·
  `ReplaceLine` returns `merged` / `capped` from the domain · `ClearCart` keeps the code · `RestoreCart` on a cart
  with lines saves nothing · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 12 tests. `AcceptLinePrices` always saves, even when no price matches a line: the caller does not send an empty map.

## 05 — Preview JSON

- **Layer:** data
- **Goal:** the request the server expects and a strict read of its answer (C4, C5, C11).
- **Touch:** create `lib/features/cart/data/models/cart_preview_model.dart`:
  `Map<String, dynamic> previewRequestToJson(Cart cart, {required bool useBalance})` ·
  `CartPreview cartPreviewFromJson(Object? json)` (every field must be there, `null` allowed where 01 says so ·
  unknown `status` / `state` → `FormatException` · `endsAt` ISO 8601 · ints through `readInt`, any `Map` accepted) ·
  `Map<String, dynamic> pricedCartToJson(Cart, bool, Object? response)` · `PricedCart pricedCartFromJson(Object?)`
  (uses `cartFromJson`) · create `test/features/cart/data/models/cart_preview_model_test.dart` and the fixture
  `test/fixtures/cart/preview_response.json` (the 01 contract: a sized pizza with add-ons, a meal, code applied,
  balance on, points, free delivery)
- **Do NOT touch:** `cart_model.dart` (reuse `cartToJson` / `cartFromJson` as they are)
- **Done when:** tests: request of an item line (size, add-ons, flavors) and a meal line, exact map, no `name` /
  `note` · no code → `promoCode: null` · the fixture parses field by field · each code state and line status ·
  `null` code, free delivery, balance, points, fee · a missing field throws (also a missing nullable one) · unknown
  status throws · bad `endsAt` throws · nested `Map<Object?, Object?>` parses · stored form round trip · analyze
  clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 79 tests. A line whose values do not fit its status and a repeated line key are refused too; `endsAt` becomes local
  time like the app's other dates. The fixture uses the dev seed's ids and prices, so task 11 can compare it directly.

## 06 — Pricing data sources and repository

- **Layer:** data
- **Goal:** call `previewCart`, keep the last answer, map every error (C2-C4).
- **Touch:** create under `lib/features/cart/data/`: `data_sources/cart_pricing_remote_data_source.dart`
  (`FunctionsProvider`, `httpsCallable('previewCart').call<Object?>(json)` → `result.data`; errors pass through) ·
  `data_sources/cart_pricing_local_data_source.dart` (`LocalStorage`, key `pricing_{uid}`: `read` · `write` ·
  `remove`) · `repositories/cart_pricing_repository_impl.dart`: `preview` → parse → line keys must equal the cart's
  in order → write the stored form (`CacheException` ignored, comment why) → `ApiSuccess` · `FirebaseException` →
  `mapFirebaseException` · parse error or key mismatch → `ServerFailure` · `lastPreview`: nothing → `null` · bad
  value → removed (its `CacheException` ignored) → `null` · read `CacheException` → `CacheFailure` · tests for the
  three files under `test/features/cart/data/`
- **Do NOT touch:** `firebase_failure_mapper.dart`, the cart data source and repository
- **Done when:** tests: request sent to `previewCart` with the model's map · success stored under `pricing_{uid}`
  and returned · store fails → still success · `unavailable` → `NetworkFailure` · `internal` / `invalid-argument`
  / `unauthenticated` → `ServerFailure` · bad answer → `ServerFailure`, nothing stored · keys out of order →
  `ServerFailure` · `lastPreview` cases above · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 44 tests. The shared mapper also gives `NotFoundFailure`, `PermissionFailure` and `RateLimitFailure`: 03 shows
  `priceerror` for everything that is not `NetworkFailure`. Offline on iOS comes as `unknown` → `ServerFailure` (C4 as
  written): in `known-issues.md`, waits for the user.

## 07 — Menu item `showInCart`

- **Layer:** domain + data (menu)
- **Goal:** the cross-sell flag on the menu item (C3, C9).
- **Touch:** `lib/features/menu/domain/entities/menu_item.dart` (`showInCart`, default `false`, in `props`) ·
  `lib/features/menu/data/models/menu_item_model.dart` (`json['showInCart'] as bool`) ·
  `test/features/menu/data/models/menu_item_model_test.dart` (and its fixture map, if it has one)
- **Do NOT touch:** other `MenuItem` users, the meal model
- **Done when:** tests: `true` and `false` read · missing → the doc is refused (same as `isNew`) · wrong type →
  refused · every existing menu test still passes · analyze clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 4 tests. Two more test files got `'showInCart': false` in their raw item maps (`menu_mapper_test.dart`,
  `menu_repository_impl_test.dart`): the required field would refuse those docs. No assertion changed.

## 08 — `CartBloc`: replace and new prices

- **Layer:** presentation
- **Goal:** the global cart takes an edited line and the new prices (C6, C8, C10).
- **Touch:** `lib/features/cart/presentation/bloc/cart_event.dart` (`CartLineReplaced(oldKey, line)`,
  `CartPricesAccepted(prices)`) · `cart_state.dart` (`CartMergedNotice`) · `cart_bloc.dart` (same pattern as
  `_changeQty`: `_cartToChange`, `_saveFailed`) · `lib/core/router/shell_page.dart` (merged → success snackbar) ·
  `lib/core/l10n/app_ar.arb` + `app_en.arb` (`cartLineMerged`) + `flutter gen-l10n` · `lib/core/di/injection.dart`
  (register `ReplaceLine`, `AcceptLinePrices`, pass them to `CartBloc`) · `test/features/cart/presentation/bloc/
  cart_bloc_test.dart` · `test/core/router/shell_page_test.dart` · `test/core/di/injection_test.dart`
- **Do NOT touch:** the add / qty / promo flows (their tests must pass unchanged, only the bloc constructor in
  `buildBloc` grows)
- **Done when:** tests: replace in place → new cart, no notice · merged → `CartMergedNotice` · capped only →
  `CartCappedNotice` · save fails → `CartSaveFailedNotice`, cart unchanged · no uid → save failed · load failed →
  reads again first · prices accepted → new cart, no notice · shell shows «تم دمج الصنف مع صنف مماثل» · DI
  resolves the new use cases · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 15 tests. `app_en.arb` stays empty (architecture decision, every key falls back to Arabic). `add_to_cart_test.dart` and
  `use_promo_code_test.dart` build a real `CartBloc`, so they got the two new constructor arguments only.

## 09 — `CartBloc`: clear and undo

- **Layer:** presentation
- **Goal:** «إفراغ السلة» with «تراجع» (P2, C7, C10).
- **Touch:** `cart_event.dart` (`CartCleared`, `CartRestoreRequested`) · `cart_state.dart` (`CartClearedNotice`) ·
  `cart_bloc.dart` (keeps the cleared lines; dropped on any other event that changes the cart or the account) ·
  `lib/core/router/shell_page.dart` (cleared → `showHikaUndoSnackbar`, «تراجع» sends `CartRestoreRequested`) ·
  `app_ar.arb` + `app_en.arb` (`cartCleared`) + `flutter gen-l10n` · `injection.dart` (register `ClearCart`,
  `RestoreCart`, pass them to `CartBloc`) · the same three test files as 08
- **Do NOT touch:** the 08 events, the add / qty / promo flows
- **Done when:** tests: clear → no lines, code kept, `CartClearedNotice` · restore → lines back, no notice ·
  restore after an add → nothing changes · restore after an account change → nothing · restore twice → the second
  does nothing · clear fails to save → `CartSaveFailedNotice`, lines kept, nothing to undo · shell: «تم إفراغ
  السلة» with «تراجع», tap sends `CartRestoreRequested` · DI resolves · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 25 tests. One `onChange` drops the kept lines when the cart or the account really changes: a code set after the clear
  ends the undo too (C7), an event that leaves the cart equal or fails to save does not. A clear on a cart with no lines
  saves nothing and shows nothing (double tap).

## 10 — Wiring: pricing

- **Layer:** wiring
- **Goal:** 03 can get `PreviewCart` and `LoadLastBill` from `get_it`.
- **Touch:** `lib/core/di/injection.dart` (`CartPricingRemoteDataSource`, `CartPricingLocalDataSource`,
  `CartPricingRepository`, `PreviewCart`, `LoadLastBill`, all lazy singletons like the cart ones) ·
  `test/core/di/injection_test.dart`
- **Do NOT touch:** other registrations
- **Done when:** tests: both use cases resolve · analyze clean · all tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 2 tests. The DI test uses a mock `FunctionsProvider`, like the fake Firestore one there.

## 11 — Contract check on the Emulator

- **Layer:** check (no code kept)
- **Goal:** the app's request is accepted by the real `previewCart` and its answer parses (P3).
- **Steps:** from this branch, `functions` built from `develop`: start the Firestore, Auth and Functions
  emulators · `seed:config`, `seed:menu`, `seed:offers` · an Emulator user with a `users/{uid}` doc +
  `seed:test-user --uid <uid> --balance 100` · send the request map from the task 05 test (a sized pizza with
  add-ons, a meal, `HIKA20`, `useBalance: true`) to the callable with the Emulator auth token · the answer: HTTP 200,
  then parsed by `cartPreviewFromJson` in a throwaway test (not committed) · a difference with the fixture → fix the
  fixture or the model in its own commit, say so in `Result:`
- **Do NOT touch:** `functions/`, Rules (a server bug → stop, write it in `build.md`)
- **Done when:** 200 + parsed · the answer (no uid) pasted in `Result:` (3 lines max: the key numbers)
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** HTTP 200 and parsed, the answer equals the fixture: subtotal 635, `HIKA20` -50, balance -100, points 380 / 19, savings
  130, total 485. No code / unknown / `OLD10` / `FETEER15` parse to their states too (635 / 535 / 535 / 535). Sent over
  HTTP, not through the plugin; `belowMin` and the line statuses other than `ok` only in unit tests.

---

**Order:** 01 → 02 → 03 → 04 → 05 → 06 → 07 → 08 → 09 → 10 → 11 → `@code-reviewer` opus → PR → stop (P3) → merge.
11 tasks (breakdown said 8: prices on leave (A3) and the contract check were added, the bloc is split in two).
