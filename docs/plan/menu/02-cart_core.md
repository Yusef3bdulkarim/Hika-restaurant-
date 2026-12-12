# Menu / 02 — Cart core

_Status: **approved** · 2026-12-11 · C1-C4 = recommended · assumptions 1-10 confirmed (user)._

## Context

E4 needs a working cart so Menu (03), Item (04), Meal (05) and Offers (07) can be tried on a device end to end
(breakdown D2 = a). This sub-feature builds only the cart core: lines, local save per account, a global
`CartBloc`, the piece badge with a pulse, the shared «added» snackbar, and the gated add helper. The cart
screen, edit, promo validation and price summary stay in E5.

- **Goal:** one global, saved cart per signed-in account that any E4 screen can add to, with the badge and
  the shared add feedback.
- **Branch:** `feat/cart-core` (from `develop`, **after PR #28 is merged**). The plan doc is its first commit
  `docs(cart): plan cart core`
- **API:** none. `shared_preferences` JSON through the existing `LocalStorage` (`lib/core/storage/local_storage.dart`)
- **Out of scope:** cart screen, edit from cart, remove line use case, promo validation, price summary, min
  order (E5) · building a line from an item / meal and its price (03 / 04 / 05) · fly to cart animation and the
  cart tab key it needs (03, C4) · deleting a cart on account delete (E10)
- **Decision points for the user:** resolved (C1-C4)

## Decisions (user, 2026-12-11: all = recommended)

- **C1 Owner.** One cart per account, key `cart_{uid}`. Guest or needs phone → empty cart in memory, badge 0,
  stored carts untouched. Sign back in → that account's cart returns. Another account on the same phone →
  its own cart. Session lost keeps the stored cart (overview «cart kept»)
- **C2 Bad stored cart.** Load fails to parse → the bad value is removed, the cart starts empty, no message
  (nothing the user can do). The data layer returns `CacheFailure`, the Bloc handles it explicitly
- **C3 Max quantity** 20 per line. Quantity below 1 removes the line. An add that would pass 20 is capped at
  20 and shows «الحد الأقصى 20 من نفس الصنف»
- **C4 Fly to cart** moves to 03 (first use, the menu row is its source), with the cart tab key it targets.
  02 keeps the badge pulse and the snackbar

## Assumptions

1. Feature folder `lib/features/cart/` (domain · data · presentation). Cart domain imports `SizeKey` from
   `lib/features/menu/domain/entities/menu_item.dart` (cart builds on the menu)
2. A line stores the **ids** of the choices + a `name` and `unitPrice` snapshot (size, add-ons, flavors and an
   active discount already inside `unitPrice`; the caller computes it in 03 / 04 / 05). E5 re-prices from the
   live menu, the order callable (E6) is the truth
3. Line identity `key` = kind + product id + every choice + note (trimmed, empty = none), as a `jsonEncode`
   of a list (no separator clash). Add-on ids sorted, flavor counts sorted by id. Price is not in the key.
   Merge keeps the line's position and takes the newer `unitPrice`
4. Meal picks: one per slot, in slot order (`itemId` + `size?`), fixed slots included
5. Save fails → the cart stays as it was + snackbar «تعذر تحديث السلة». Adding works offline (local only)
6. Badge = pieces (sum of quantities). Pulse when the count goes up: scale 1.15 + 5 px `primaryTint` ring
   (M4-11 `fly` variant), `HikaMotion.moment` with `HikaMotion.spring`; no pulse with reduce motion
7. Every successful add shows «تمت الإضافة إلى السلة» with «عرض السلة» → cart tab (placeholder until E5),
   from one listener in the shell
8. Promo code stored as given (trimmed, empty = none), not validated (E5). Used by 07
9. All cart events run in order: one `on<CartEvent>` with `sequential()`, so an add after sign-in waits for
   that account's cart to load
10. No new package

## Local data (key `cart_{uid}`)

```
{ "promoCode": "HIKA20"?,
  "lines": [
    { "type": "item", "itemId", "name", "size"?: "medium", "addonIds": [..], "flavors": { "<id>": 2 },
      "note"?, "qty", "unitPrice" },
    { "type": "meal", "mealId", "name", "picks": [{ "itemId", "size"? }], "note"?, "qty", "unitPrice" } ] }
```

---

## 01 — Cart line

- **Layer:** domain
- **Goal:** the line entity with its identity key.
- **Touch:** `lib/features/cart/domain/entities/cart_line.dart`: `sealed class CartLine` (`key` `name` `note?`
  `qty` `unitPrice` · `withQty(int)`; a merge = the new line `.withQty(sum)` in the old position) · `ItemLine` (`itemId` `size?` `addonIds`
  `flavorCounts` `Map<String, int>`) · `MealLine` (`mealId` `picks`) · `MealPick` (`itemId` `size?`). Constructors
  normalize (note trim → null when empty · add-ons sorted) and throw `ArgumentError` on qty outside 1-20,
  repeated add-on id, flavor count < 1, negative `unitPrice`, empty `name` · `const maxLineQty = 20` ·
  `test/features/cart/domain/entities/cart_line_test.dart`
- **Do NOT touch:** menu files.
- **Tests:** same key when add-ons come in another order · same key when only qty or price differ · different
  key for another size / add-on / flavor count / note / pick · note «  » counts as no note · item and meal with
  the same id get different keys · each `ArgumentError` case
- **Done when:** analyze clean · tests pass
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 02 — Cart

- **Layer:** domain
- **Goal:** the pure cart operations.
- **Touch:** `lib/features/cart/domain/entities/cart.dart`: `Cart` (`lines` `promoCode?` · `pieces` · `isEmpty` ·
  `static const empty`) · `CartAdd add(CartLine)` with `typedef CartAdd = ({Cart cart, bool capped})`: same
  key → qty `min(sum, 20)`, newer `unitPrice`, position kept · `withQty(key, qty)`: < 1 removes, > 20 → 20,
  unknown key → same cart · `withPromoCode(String?)`: trim, empty → null · `test/.../entities/cart_test.dart`
- **Tests:** append a new line · merge a same-key line (qty summed, price updated, position kept) · cap at 20
  → `capped: true` · already 20 → cart unchanged + capped · `withQty` 0 removes · unknown key unchanged ·
  `pieces` sums quantities · promo trimmed / blank → null / replaced
- **Done when:** analyze clean · tests pass
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 03 — Contract + use cases

- **Layer:** domain
- **Goal:** the repository contract and the use cases the Bloc calls.
- **Touch:** `domain/repositories/cart_repository.dart` (`Future<ApiResult<Cart>> load(String uid)` ·
  `Future<ApiResult<void>> save(String uid, Cart cart)`) · `domain/usecases/`: `load_cart.dart` ·
  `add_to_cart.dart` (`({String uid, Cart cart, CartLine line})` → `cart.add` → save → `ApiResult<CartAdd>`) ·
  `change_line_qty.dart` (`({uid, cart, key, qty})` → `ApiResult<Cart>`) · `set_promo_code.dart`
  (`({uid, cart, code})` → `ApiResult<Cart>`). All implement `UseCase` (`lib/core/usecase/usecase.dart`) ·
  tests per use case with a mocktail repository
- **Tests:** saves the new cart and returns it · returns `capped` from the domain · passes a save failure up
  unchanged · `LoadCart` passes the repository result
- **Done when:** analyze clean · tests pass · no `package:flutter` import under `domain/`
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 04 — Cart JSON

- **Layer:** data
- **Goal:** strict read / write of the stored cart.
- **Touch:** `data/models/cart_model.dart`: `Map<String, dynamic> cartToJson(Cart)` · `Cart cartFromJson(Object?)`
  (casts fail with `TypeError`, unknown `type` / size → `FormatException` / `ArgumentError`, entity rules via
  the constructors) · `test/features/cart/data/models/cart_model_test.dart`
- **Tests:** round trip of an item line (size, add-ons, flavors, note) and a meal line (picks with and without
  size) and a promo code · absent `size` / `note` / `promoCode` → null · missing required field throws · unknown
  `type` throws · qty 0 in storage throws
- **Done when:** analyze clean · tests pass
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 05 — Data source + repository

- **Layer:** data
- **Goal:** load and save the cart per account.
- **Touch:** `data/data_sources/cart_local_data_source.dart` (`LocalStorage`, key `cart_{uid}`: `read` ·
  `write` · `remove`) · `data/repositories/cart_repository_impl.dart`: no value → `ApiSuccess(Cart.empty)` ·
  parse error (`TypeError` / `FormatException` / `ArgumentError`) → `remove` (its `CacheException` ignored) →
  `ApiFailure(CacheFailure())` (C2) · `CacheException` on read / write → `CacheFailure` · tests for both
- **Tests:** empty when nothing stored · the stored cart when valid · bad JSON → removed + `CacheFailure` ·
  remove fails → still `CacheFailure` · read / write exception → `CacheFailure` · writes under `cart_{uid}`
- **Done when:** analyze clean · tests pass
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 06 — CartBloc

- **Layer:** presentation
- **Goal:** the global cart state.
- **Touch:** `presentation/bloc/cart_bloc.dart` · `cart_event.dart` · `cart_state.dart`:
  - events (sealed): `CartUserChanged(String? uid)` · `CartLineAdded(CartLine)` · `CartLineQtyChanged(key, qty)`
    · `CartPromoCodeSet(String?)` · one `on<CartEvent>` with `sequential()`
  - state (`final class`): `uid?` · `cart` · `notice?` · notices (sealed, each with a growing `seq` so a
    repeat is a new state): `CartAddedNotice` · `CartCappedNotice` · `CartSaveFailedNotice`
  - same uid → nothing · null → empty cart · new uid → `LoadCart`: success → that cart, failure → empty, no
    notice (C2) · add / qty / promo with no uid or a save failure → cart unchanged + `CartSaveFailedNotice` ·
    add success → `CartAddedNotice`, or `CartCappedNotice` when capped
  - `test/features/cart/presentation/bloc/cart_bloc_test.dart` (`bloc_test`)
- **Tests:** one per branch above · add after `CartUserChanged` waits for the load (sequential) · two equal
  adds give two notices
- **Done when:** analyze clean · tests pass · Bloc depends only on use cases
- **Model:** Opus (money path) · **Owner:** Claude · **Status:** done

## 07 — Wiring + badge count

- **Layer:** wiring
- **Goal:** the cart lives above the router, follows the account and fills the badge.
- **Touch:** `lib/core/di/injection.dart` (data source, repository, 4 use cases, `CartBloc` as lazy singletons) ·
  `lib/app.dart` (`BlocProvider<CartBloc>.value` + `BlocListener<AuthBloc>`: `AuthSignedIn` → uid ·
  `AuthGuest` / `AuthNeedsPhone` → null · `AuthUnknown` → nothing) · `lib/core/router/shell_page.dart`
  (`BlocSelector<CartBloc, CartState, int>` pieces → `HikaBottomNav.cartCount`) · tests: `injection_test.dart`,
  `app_test.dart`, `shell_page_test.dart`
- **Do NOT touch:** `HikaBottomNav` (08)
- **Tests:** registrations resolve · sign in sends the uid, sign out sends null · badge shows the pieces
- **Done when:** analyze clean · all tests pass
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 08 — Badge pulse

- **Layer:** presentation (core widget)
- **Goal:** the cart badge pulses when the count goes up.
- **Touch:** `lib/core/widgets/hika_bottom_nav.dart` (cart marker becomes a small stateful pulse: scale 1.15 +
  5 px `primaryTint` ring, assumption 6) · `test/core/widgets/hika_bottom_nav_test.dart` · gallery sample in
  `navigation_sections.dart` if it shows the count · `lib/core/router/shell_page.dart` + its test (passes the uid
  as `cartOwner`, added 2026-12-12, user approved)
- **Tests:** pulses when the count goes up · no pulse when it goes down or stays · no pulse with
  `disableAnimations` · no pulse when it goes up with a new `cartOwner` (a load)
- **Done when:** analyze clean · tests pass
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 09 — Add feedback + gated add

- **Layer:** presentation
- **Goal:** one place shows the cart notices, one helper adds behind the account gate.
- **Touch:** `shell_page.dart` (`BlocListener<CartBloc>` on a new `notice`: added → `showHikaSnackbar` «تمت
  الإضافة إلى السلة» + «عرض السلة» → the cart tab via the existing `_onTabTap` · capped → «الحد الأقصى 20 من
  نفس الصنف» · save failed → «تعذر تحديث السلة») · `lib/features/cart/presentation/add_to_cart.dart`
  (`Future<bool> addToCart(BuildContext, CartLine)`: `requireAccount(context, AuthReason.general)` → mounted →
  `CartLineAdded` → `true`) · ARB keys `cartAdded` `cartView` `cartQtyCapped` (`{max}`) `cartSaveFailed` · tests
  `shell_page_test.dart` + `add_to_cart_test.dart`
- **Tests:** each notice shows its snackbar once · «عرض السلة» opens the cart tab · guest who cancels the gate →
  no event, `false` · signed in → event sent, `true`
- **Done when:** analyze clean · all tests pass · strings without tashkeel or punctuation
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

---

## Doc updates on approval

- `docs/plan/menu/00-breakdown.md` 02 row: 9 tasks · fly to cart + its tab key → 03 row · remove line → E5 ·
  total ≈ 57
- `docs/plan/00-project-overview.md` Auth line: «Guest cart replaces old account cart after login» → «guests have
  no cart (account first), one cart per account on the device»
- `docs/progress.md`: plan 02 approved, next task 02-01

## Verification

- Per task: `dart analyze` + `flutter test` + `/flutter-code-review`
- End of sub-feature: `@code-reviewer` **opus** on `git diff develop...HEAD` (money path)
- Device: nothing adds to the cart before 03 → the manual run (add, badge pulse, snackbar, «عرض السلة»,
  restart keeps the cart, sign out → 0, sign in → back, another account → its own cart) happens after 03
