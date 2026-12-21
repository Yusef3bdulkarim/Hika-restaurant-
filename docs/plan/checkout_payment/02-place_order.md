# Checkout and payment / 02 — Place order

_Status: **approved** · 2026-12-20 · P1, P2 = (a) · assumptions W1-W21 confirmed (user)._

- **Goal:** one callable turns the cart into an order. It prices and checks everything again, never makes the same order
  twice, and stops when anything differs from what the customer saw.
- **Branch:** `feat/place-order` (from `develop`)
- **API (`onCall`, region and instance cap from the global options):** `placeOrder` (new). `previewCart` keeps its contract
- **Out of scope:** any Flutter code (05-08) · receipt, changing the method, cancelling, the end of the hold (03) · Telegram
  (04) · status changes by the staff (the bot talk, E8) · adding points (E9) · anything on prod
- **Decision points for the user:** resolved (P1, P2)
- **Starts after:** 01 is merged

## Decisions (user, 2026-12-20: both (a))

- **P1 An order for tomorrow with an item that is out today.** Sold out flags are cleared every night and the app says «يعود غدا».
  (a) out today is out of every order, for tomorrow too, as the cart shows it now · (b) allowed when the slot is tomorrow: the
  cart, its bill and its texts change, and nobody is sure the item really is back. **My pick: (a)**
- **P2 A price that went down at confirm.** The customer pays less than they saw.
  (a) stop and show it, like every other change · (b) send the order with the lower total. **My pick: (a)**: the design
  already stops for a lower fee (`cfee`, 25 → 20), and one rule is easier to trust

## Assumptions (user confirmed, 2026-12-20)

**One order only**
- W1 The app makes the order id (a Firestore auto id), as for the addresses. The same id again → the same order comes back,
  with nothing written, even if the cart changed in between. An id that belongs to another account is refused
- W2 Everything is one transaction: order, number, code, balance. Two calls at once make one order, use a code once and never
  take more than the balance
- W3 The app can ask whether an order exists («جار التأكد»): reading an order that is not there says «not there», not «refused»

**What the customer saw**
- W4 The app sends only the lines it showed in the bill, with the price it showed. A line that is already faded in the cart is
  not sent, so it never stops the order
- W5 It also sends the discount, the fee and the balance it showed. Any difference → `changed` with the new bill, nothing
  written. A change in the points alone does not stop the order
- W6 All the changes come in one answer, so the alerts can be stacked: bill, time and transfer together
- W7 After `changed`, the app sends the new numbers with the same id

**Checks, in this order**
- W8 Profile → maintenance → old version → address → a waiting transfer → changes. The first four and the waiting transfer are
  refusals, with their reason
- W9 Delivery needs a saved address of this account. Its area and fee are read now. Closed or missing area → `changed`, and the bill
  says it, as `previewCart` does
- W10 The chosen slot must be one that 01 gives at this moment. As soon as possible must still be `ok`
- W11 By phone area: cash only, no set time, the fee stays `null` and the total has no fee. How the agreed fee is written
  later belongs to the bot talk
- W12 A waiting transfer stops a second transfer only, never cash (T8). An order whose hold is over does not count, even before
  the job of 03 closes it
- W13 The phone has the rules of the account phone, and may belong to another account (L4). The account phone never changes

**The order**
- W14 A number comes from `counters/orders` and goes up by one, first 1001. A missing counter stops orders with a log: starting again
  by itself would repeat numbers. `seed:config` creates it
- W15 Status: cash → `received`, transfer → `awaitingReceipt`. No points, no message to the staff here
- W16 The hold ends at the earlier of now + `holdMinutes` and the last moment of 01 V12. It is written in the order with a copy of
  the account to pay
- W17 The order keeps its own copy of names, choices, prices, photo links, address, area name and contact (breakdown A10). It
  also keeps the ids, which is enough to return the items to the cart (03) and to order again (E8). So there is no
  separate `cart` copy as in the breakdown draft
- W18 The kitchen note goes with its line: cleaned like an address, 500 characters at most on the server (140 in the app, where
  an emoji counts as one). Over it → refused as a bad request
- W19 An offer that ends before the slot still counts: prices are those of the moment of the order

**Security**
- W20 Orders are read by their owner only and written by the server only
- W21 Logs hold the uid, the order id and an error code. Never the phone, the address, the name, the note or an account

## Request and response (final)

```
placeOrder({
  id,
  lines: [ …as previewCart, + note: string | null ],           // only the billed ones, at the price shown (W4)
  promoCode: string | null, useBalance: bool,
  type: 'delivery' | 'pickup', addressId: string | null,       // delivery: required · pickup: null
  time: { kind: 'asap' } | { kind: 'slot', start: ISO },       // start = as checkoutOptions gave it
  phone, payment: 'cash' | 'vodafoneCash' | 'instapay',
  seen: { discount: int, deliveryFee: int | null, balance: int },
  appVersion })
→ { result: 'placed', number: int, status: 'received' | 'awaitingReceipt' }
| { result: 'changed',
    bill: …as previewCart,
    time: null | 'ended' | 'closed' | 'slotGone',
    transferOff: null | 'time' | 'byPhone' | 'methodOff' }
```

| Error | When | `details` |
|---|---|---|
| `unauthenticated` | no signed-in user | — |
| `invalid-argument` | wrong type, unknown or missing key, bad phone, an id of another account | — |
| `failed-precondition` | a refusal, first match in this order | `{ reason: 'profile' \| 'maintenance' \| 'update' \| 'addressMissing' }` or `{ reason: 'transferWaiting', orderId }` |
| `internal` | bad config or counter, anything else | — |

## Firestore

```
orders/{id}         owner get + list · server write
  uid · number int · status · createdAt
  type 'delivery' | 'pickup'
  address { id, label, name | null, areaId, areaName, description, location | null } | null (pickup)
  contact { name | null, phone }
  time { kind: 'asap', expectedAt } | { kind: 'slot', from, to } | null (by phone)
  lines [ { type: 'item', itemId, name, imageUrl | null, size | null, addons [{ id, name }],
            flavors [{ id, name, count }], note | null, qty, unitPrice, offerSaving }
        | { type: 'meal', mealId, name, imageUrl | null, picks [{ itemId, name, size | null }], note | null, qty, unitPrice } ]
  bill { subtotal, discount, deliveryFee | null, deliveryFree, balance, savings, total }
  code string | null · points { points, value } | null
  payment { method: 'cash' }
        | { method, to { …copy of the account }, holdUntil, reviewMinutes }
counters/orders     server only · last int (1000 at the start)
promo_redemptions/{uid}_{CODE}   server only · { uid, code, orderId, createdAt } (cart/01)
users/{uid}.balance              lowered by `bill.balance`
```

Later statuses, written by 03 and E8 only: `underReview` · `receiptRejected` · `preparing` · `onTheWay` · `ready` · `delivered` ·
`cancelled`.

New files: `functions/src/core/{text,phone,version,address-doc}.ts` · `functions/src/cart/read-cart.ts` ·
`functions/src/orders/{request,order-lines,compare,service-gate,build-order,place-order}.ts`. Only `read-cart.ts` and
`place-order.ts` read Firestore, only `place-order.ts` writes.

---

## 01 — Shared helpers in core

- **Layer:** backend (refactor, no behavior change)
- **Goal:** one copy of what orders need from address, auth and checkout.
- **Touch:** create `functions/src/core/text.ts` (`cleanText`, from `address/request.ts`) · `functions/src/core/phone.ts`
  (`isPhone`, from `auth/validators.ts`, used by `checkout/payments.ts` too) · `functions/src/core/address-doc.ts`
  (`readStoredAddress`, `ADDRESS_LABELS`, `AddressLabel`, from `address/`) · the files they leave ·
  `functions/test/unit/core/{text,phone}.test.ts`
- **Do NOT touch:** existing tests, except their import lines
- **Done when:** one copy of each · build, lint, `test:unit`, `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `StoredAddress` moved with `readStoredAddress`. `payments.ts` had the same phone rule (`/^01\d{9}$/`), now `isPhone`. One deviation:
  the `cleanText` tests moved as they are from `address/request.test.ts` to `core/text.test.ts`, none dropped. 16 `isPhone` tests. Unit 1099, functions 106.

## 02 — Names in the menu docs

- **Layer:** backend (pure TS)
- **Goal:** the readers keep the names and the photo they already check, for the copy in the order (W17).
- **Touch:** `functions/src/cart/menu-docs.ts` (`name`, `imageUrl` on item and meal · `name` on add-ons · flavors as
  `{ id, name }` in place of `optionIds`) · `functions/src/cart/price-item.ts` (flavor ids only) · tests
  `functions/test/unit/cart/{menu-docs,price-item,price-meal}.test.ts`
- **Do NOT touch:** any price or status rule · the `previewCart` answer
- **Done when:** the same docs are refused as before · a blank `imageUrl` reads as `null` · every price test passes with the same numbers
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** no deviation. A blank `imageUrl` is `null`, missing or null as before. The readers already checked every field, so the same docs are refused.
  Pricing compares flavor ids only. 14 tests. Unit 1113, functions 106.

## 03 — Area name and full address

- **Layer:** backend (pure TS)
- **Goal:** `DeliveryArea.name`, and an address with its description and location.
- **Touch:** `functions/src/core/delivery-area.ts` · `functions/src/core/address-doc.ts` (`readFullAddress`) · tests
  `functions/test/unit/core/{delivery-area,address-doc}.test.ts` and the ones that build an area
- **Do NOT touch:** `readStoredAddress` and the rules of `checkAddress`
- **Done when:** tests: home, work, other · no location · bad location or blank description → `null` · build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `name` was already required, now kept: the same areas are refused. `readFullAddress` is `null` for a blank description, a missing `location` key
  (only an explicit `null` means none, as the app) or a bad lat / lng. `areaName` stays out, it comes from the area at order time. The lat / lng
  check is in both `address-doc.ts` and `delivery-area.ts` (`doc-fields.ts` was not in Touch). 34 tests. Unit 1147, functions 106.

## 04 — One reader for the cart

- **Layer:** backend (refactor, no behavior change)
- **Goal:** `previewCart` and `placeOrder` read and price a cart with the same code, inside or outside a transaction.
- **Touch:** create `functions/src/cart/read-cart.ts` (`readCart(reader, uid, cart, now) → { user, app, bill, lines, items, meals }`,
  where `reader` is the database or a transaction) · `functions/src/cart/preview-cart.ts` uses it
- **Do NOT touch:** existing tests (they pass unchanged) · the number of reads of `previewCart`
- **Done when:** `preview-cart.ts` only checks the request and the caller, then returns the bill · build, lint, `test:unit`,
  `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `reader` is `Firestore | Transaction` (both have `getAll`, the categories query is the only branch). Same reads, failures and answer. One addition:
  `area: DeliveryArea | null` in the return (already read, no new read; `null` when none was sent or the doc is missing or bad) for 07 and 09.
  The transaction branch is covered only by the Emulator tests of 10. Unit 1147, functions 106.

## 05 — Request

- **Layer:** backend (pure TS)
- **Goal:** the unknown payload becomes a typed request, or is refused as a whole.
- **Touch:** `functions/src/cart/request.ts` (the line parser is exported and can take a `note`; `previewCart` still refuses it) · create
  `functions/src/orders/request.ts` (`parsePlaceOrder`) · tests `functions/test/unit/orders/request.test.ts` ·
  `unit/cart/request.test.ts`
- **Do NOT touch:** the limits of the cart request
- **Done when:** tests: each key missing, wrong, unknown · delivery with no address, pickup with one · bad phone · `start` not an ISO
  time · negative `seen` · a note is cleaned, blank → `null`, 501 → refused · `previewCart` with a note is still refused
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** no contract deviation. Every key required, `start` exactly as `toISOString` (as 01 sends it), `appVersion` with the app's rule (it moves
  to `core/version.ts` in 08). The note counts UTF-16 units after cleaning: 140 flag or family emoji pass the app and are refused here (W18
  accepted it, for the app plan). 121 tests. Unit 1268, functions 106.

## 06 — Lines of the order

- **Layer:** backend (pure TS)
- **Goal:** a priced line and its docs → the copy kept in the order (W17).
- **Touch:** create `functions/src/orders/order-lines.ts` · `functions/test/unit/orders/order-lines.test.ts`
- **Do NOT touch:** `price-item.ts`, `price-meal.ts`
- **Done when:** tests: fixed price, sized, add-ons, the same flavor twice, offer saving, note, meal with a swapped part · names come
  from the docs, never from the request · a line that is not billed throws (the caller compared first)
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `orderLinesOf(requestLines, pricedLines, items, meals)` pairs by index and checks key and type. `size` is the size key (the docs have no size
  name). Flavors `{ id, name, count }` in the request order. Billed = `ok | priceChanged` at the live price, as `bill.ts` says (07 stops a
  changed price before). Any other line or a missing doc throws. 23 tests. Unit 1291, functions 106.

## 07 — Compare with what the customer saw

- **Layer:** backend (pure TS)
- **Goal:** all the changes of one tap, or none (W4-W6, W9-W11).
- **Touch:** create `functions/src/orders/compare.ts` (`changesOf({ request, bill, area, payments, hours, pickupMinutes, now })`,
  with `asapOf`, `slotDays` and `canTransfer` of 01) · `functions/test/unit/orders/compare.test.ts`
- **Do NOT touch:** `checkout/times.ts`
- **Done when:** tests, each one alone → `changed`: price up, price down (P2), line out, part of a meal out, removed · fee up, down,
  free now, by phone now · code gone, smaller discount · balance lower · area closed, missing · as soon as possible `ended`,
  `closed` · slot passed, slot that never existed · transfer with 14 minutes left, by phone, method off · points alone →
  none · two changes → both in the answer · nothing → `null`
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `changesOf → { bill, time, transferOff } | null` (10 adds `result`). Lines: status not `ok` · discount, fee and balance used equal `seen` · points
  never. `transferOff` order (not in the plan): `byPhone` → `time` → `methodOff`, no `time` reason when the time itself is gone. A set time with no
  minutes (by phone, closed) is `slotGone`. `pickupMinutes` is `null` for delivery, as in 01. 41 tests. Unit 1332, functions 106.

## 08 — Maintenance and version

- **Layer:** backend (pure TS)
- **Goal:** no order during maintenance or from an app that is too old (menu 08 K2).
- **Touch:** create `functions/src/core/version.ts` (`compareVersions`, the app's rules) · `functions/src/orders/service-gate.ts` · tests
  mirrored
- **Do NOT touch:** the app's `version_compare.dart`
- **Done when:** tests: `1.2` = `1.2.0`, `1.10` > `1.9` · maintenance wins over an old version · a missing or bad field in
  `config/app` → `ConfigError('app')`
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `serviceGateOf(app, appVersion) → 'maintenance' | 'update' | null` reads `isUnderMaintenance` and `minSupportedVersion` as strictly as the app: a bad one
  is `ConfigError('app')`, even in maintenance. `isVersion` moved here from `orders/request.ts`, `compareVersions` an exact port. Maintenance first (W8),
  the app's splash checks the version first. 44 tests. Unit 1376, functions 106.

## 09 — Build the order

- **Layer:** backend (pure TS)
- **Goal:** the `orders/{id}` doc from the checked parts (W14-W17).
- **Touch:** create `functions/src/orders/build-order.ts` · `functions/test/unit/orders/build-order.test.ts`
- **Do NOT touch:** `bill.ts`
- **Done when:** tests: cash, transfer, pickup, set time, by phone (`time` and `deliveryFee` are `null`) · hold: 9:00 م → 10:00 م · 2:00 ص for
  45 minutes → 2:15 ص · 9:00 م for the slot of 10:00 م → 9:15 م · no name in the profile → `null` · the bill adds up:
  445 − 50 + 25 − 17 = 403 · a free fee is 0 with `deliveryFree: true` · only the chosen account is copied
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `buildOrder({ uid, number, now, request, bill, lines, address, area, user, payments, hours, pickupMinutes }) → OrderDoc`. Instants are `Date`, `createdAt` = the
  transaction's `now`, slot `{ from, to }` as instants (+30). `code` = the applied code only. The V12 moment and the 30 minutes are written again here
  (`times.ts` exports neither, not in Touch): for the review. A blank profile name is `ConfigError('user')`. 19 tests. Unit 1395, functions 106.

## 10 — `placeOrder`

- **Layer:** backend (callable)
- **Goal:** the transaction: read, check, compare, write (W1, W2, W8).
- **Touch:** create `functions/src/orders/place-order.ts` (`handlePlaceOrder(data, auth, now)`) · `functions/src/core/errors.ts`
  (`counter` in `ConfigDocName`) · `functions/src/index.ts` · `functions/test/functions/place-order.test.ts` ·
  `functions/test/unit/index.test.ts`
- **Do NOT touch:** `previewCart`
- **Done when:** Emulator tests: cash and transfer orders are stored as the schema says · numbers 1001, 1002 · code used, balance
  lowered, only when they count in the bill · the same id again → the same number, one order, balance taken once ·
  `changed` writes nothing, no number is lost · region and instance cap · build, lint clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** reads: the order and the address · the cart, payments and (transfer) waiting orders in parallel · the counter, only to place. 14 reads for a cash
  delivery with a code, 10 for a transfer pickup, 1-2 for the same id again. Waiting query on `uid` + `status` only (no index), the hold checked in code.
  `profile` from `readCart`'s refusal · `toHttpsError` logs the `orderId` · the same id again returns the stored status (may be a later one). Functions 121.

## 11 — Refusals and calls at the same time

- **Layer:** backend (tests, and fixes in 10 if one fails)
- **Goal:** prove what cannot be seen by eye.
- **Touch:** `functions/test/functions/place-order-guards.test.ts` · `functions/src/orders/place-order.ts` only for a fix
- **Do NOT touch:** the contract
- **Done when:** tests: every row of the error table and their order · address of another account → `addressMissing` · id of another
  account → `invalid-argument` · 5 calls at once with one id → one order · two ids at once with the same code → one uses it,
  the other gets `changed` · two ids at once with the balance → never below 0 · two transfers at once → one, the other
  `transferWaiting` · an order whose hold is over does not block · logs hold no phone, address, name or account number
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 27 Emulator tests: every error row and the refusal order in pairs, address or id of another account, waiting transfer (cash passes, an ended
  hold passes), 4 cases at the same time with the stored data checked strictly, logs with no private value. No bug in 10. On the Emulator a lock
  timeout can end the losing call as `internal` with nothing written: the tests accept it (user, (a), 2026-12-21). Functions 148.

## 12 — Rules

- **Layer:** backend (Rules)
- **Goal:** an order is read by its owner only (W3, W20).
- **Touch:** `firestore.rules` (`orders/{id}`: get when signed in and the doc is missing or owned · list only with
  `uid == request.auth.uid` · no write) · `functions/test/rules/firestore.rules.test.ts`
- **Do NOT touch:** the other matches
- **Done when:** tests: own order ✓ · missing order ✓ (empty) · another's order ✗ · guest ✗, missing order too · list with and without
  the uid filter · create, update, delete ✗ · `counters/orders` and `promo_redemptions` ✗
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `orders/{id}`: get when signed in and the order is missing or its `uid` is the caller's, list only on the own `uid`, no write. The counter and
  the redemptions stay closed by the catch-all (15 tests). The deny-all tests moved from `orders` to `unknown`. Rules 151.

## 13 — Counter seed

- **Layer:** backend (seed)
- **Goal:** `counters/orders` exists before the first order (W14).
- **Touch:** `functions/seed/config-data.ts` · `functions/seed/seed-config.ts` · `functions/test/unit/seed/config-data.test.ts`
- **Do NOT touch:** a counter that exists: a second run never lowers it
- **Done when:** tests: created at 1000 when missing, kept when there · printed with the other docs
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `counters/orders` created at `{ last: 1000 }` only when missing (`transaction.create` in the config transaction). One that exists is never
  written, even a lower one. Printed with the config docs, key names only. Tried twice on the Emulator: `added`, then `kept`. Unit 1402, functions 148.

## 14 — Review, sample orders, deploy

- **Layer:** wiring
- **Goal:** the user sees real orders before the merge, then `hika-dev` gets the callable.
- **Touch:** none (Build's progress files only)
- **Steps:** `@code-reviewer` opus on the whole branch, money and Rules first · PR · for the user, from the Emulator: the order docs of the
  design example (403 ج.م cash, the same by Vodafone Cash, pickup 378, by phone 378, set time) and a table of `changed`
  answers · → «تمام» → merge → from `develop`: rules, `placeOrder`, `previewCart`, `saveAddress`, `deleteAddress`,
  `completeProfile`, `checkoutOptions` (shared files changed), `seed:config --dev`
- **Done when:** the user okayed the samples · the cart and an address save still work on the phone against `hika-dev` · `placeOrder` answers there
- **Model:** Opus
- **Owner:** Shared
- **Status:** done
- **Result:** the user okayed the sample orders and, after the deploy from `develop`, the cart and an address save on the phone. `placeOrder` answers on
  `hika-dev` (`unauthenticated` with no user). `counters/orders` added at 1000. Review minor 1 kept as built (user, (a)).

---

**Order:** 01 → 14. 14 tasks (breakdown said 13).

**For 03:** one cancel step: status, balance back, `promo_redemptions` doc deleted · a waiting order is found by `uid` + `status`.
**For 05:** keep the id until a sure answer, also when the app closes: on the next open ask for that order once · «لم يصل الطلب» only after
the call itself ended and the server says the order is not there. A slow first call can still land after that, so the next
try must use the same id · after `placed`, show the order as stored, not the cart.
**For 06 and 07:** ask `checkoutOptions` again after `changed` with a `time` or a `transferOff` · `methodOff` has no drawn alert: the card
is gone and cash is chosen, its text is decided in plan 07.
**For the release (E11):** `counters/orders` and `config/payments` on prod.
