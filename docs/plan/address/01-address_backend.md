# Address / 01 — Address backend

_Status: **approved** · 2026-12-19 · P1 = (a) · assumptions G1-G15 confirmed (user)._
_Built with a minimum order per area. Dropped by the user after that (E7 review L7): `address/02` task 06a takes it out of the
server and the seed. The contract and the schema below are the new ones; G2, G7, A4 and the task texts are as built._

- **Goal:** the server knows the delivery areas, puts the fee, the minimum order and the free delivery of the chosen area
  in the cart bill, and saves and deletes the customer's addresses with all their rules.
- **Branch:** `feat/address-backend` (from `develop`)
- **API (`onCall`, region and instance cap from the global options):**
  `previewCart({ …, areaId })` (changed) · `saveAddress({ … })` (new) · `deleteAddress({ id })` (new)
- **Out of scope:** any Flutter code (02-05) · the area check in `placeOrder`, cash only, min order on pickup (E7) ·
  distance and nearest area (app domain, 02) · admin screens for the areas · App Check (E11) · anything on prod
- **Decision points for the user:** resolved (P1)
- **Starts after:** E5 is merged (breakdown)

## Decision (user, 2026-12-19: (a))

- **P1 «تراجع» after deleting an address whose area is closed.** Undo saves the address again (breakdown D4), but a new
  address needs an open area (A10), so this undo would fail and the customer loses the address. The design has this
  case: «بيت العائلة» is in a closed area and can be deleted.
  (a) undo is the one exception: the address comes back even when its area is closed, as it was and in its old place in
  the list · (b) undo is refused with «تعذر حفظ العنوان». **My pick: (a)**. No risk: the cart, and later the order,
  check the area again anyway

## Assumptions (user confirmed, 2026-12-19)

**Areas**
- G1 An area doc is read strictly, with the same rules on the server and in the app (02). A bad doc = the area does not
  exist. `fee: null` = by phone; a missing `fee` key is a bad doc, so a typing mistake never turns a price into «by
  phone». A fee is 1 ج.م or more: an area with no fee at all has no design
- G2 An area with a fee needs `minutes`; a by phone area may leave it `null`. `minOrder` is 0 or more, also for by phone
  areas (A4). `center` is required, `limitKm` is optional (absent or `null` = 1 km, used by the app only)

**Bill**
- G3 No `areaId` (absent or `null`) → `delivery: null`, `deliveryFee: null`, every other number as today. The E5 app
  ignores the new `delivery` key (checked: `cartPreviewFromJson` reads the keys it knows)
- G4 `deliveryFee` is what the customer pays: the fee, `0` when delivery is free, `null` when there is no fee to add (no
  area, by phone, closed, missing). `total = subtotal − discount − balance + (deliveryFee ?? 0)`
- G5 Delivery is free when the offer is on, the items after the code reach its minimum (B5 of cart/01) and the area has
  a fixed fee. The waived fee joins `savings` (R5)
- G6 By phone: `freeDelivery` is `null`, so no strip and no «مجانا» (A5). Closed, missing or no area: `freeDelivery`
  stays, as cart/03 P2 already shows the strip before an area is chosen
- G7 Minimum order: on the subtotal before the code (Q1), `left = max(0, minOrder − subtotal)`. Closed and missing areas
  send no minimum, so they never disable the button (A3)
- G8 The balance still never pays the fee. Points never count it. A cart where every line is out still shows the fee: its
  button is already disabled (cart/03 P4)

**Addresses**
- G9 The **app makes the id** of a new address (a Firestore auto id) and `saveAddress` creates or replaces that doc. This
  changes the breakdown draft (`id?`): when the answer is lost and the customer taps again, nothing is saved twice and
  there is no false «هذا الاسم مستخدم». An address deleted on another phone while it is edited here is created again,
  with the checks of a new one
- G10 Text is cleaned, not refused: NFC, hidden characters removed, line breaks and repeated spaces become one space,
  trimmed. Then description 10-200, name of «آخر» 1-20 characters. `home` / `work` carry no name
- G11 Names are compared as the customer sees them: `home` = «البيت», `work` = «العمل», `other` = its typed name (Latin
  letters in any case). So a typed «البيت» blocks the choice «البيت» and the other way round
- G12 The area must exist. It must also be open when the address is new or its area changed (A10). Editing an address
  whose area was removed by the admin needs a new area
- G13 The limit comes from `config/app.maxAddresses` (int ≥ 1). Missing or bad → `internal` + log, no silent 5. It counts
  for a new address only: lowering it later never blocks an edit
- G14 `deleteAddress` deletes the doc at once, location included. Deleting a missing address is a success (second tap,
  second phone)
- G15 Error contract below. Logs hold the uid and an error code only, never the address, the name or the location

## Requests and responses (final)

```
previewCart({ lines, promoCode, useBalance, areaId?: string | null })
→ { …as cart/01,
    deliveryFee: int | null,                                    // G4
    delivery: null
      | { areaId, state: 'ok', fee, free: bool }                  // fee = the area fee, also when free
      | { areaId, state: 'byPhone' }
      | { areaId, state: 'closed' }
      | { areaId, state: 'missing' } }

saveAddress({
  id,                                   // made by the app (G9)
  label: 'home' | 'work' | 'other',
  name: string | null,                  // other: required · home / work: null
  areaId, description,
  location: { lat, lng } | null,
  restoreCreatedAt?: int | null })      // «تراجع» only (P1): the old createdAt in ms
→ {}

deleteAddress({ id }) → {}
```

| Error | When | `details` |
|---|---|---|
| `unauthenticated` | no signed-in user | — |
| `invalid-argument` | wrong type, unknown or missing key, bad id, bad location (a bug or a script) | — |
| `invalid-argument` | description or name length after cleaning | `{ fields: ['description' \| 'name'] }` |
| `failed-precondition` | a business rule, first match in this order | `{ reason: 'profile' \| 'limit' \| 'areaMissing' \| 'areaClosed' \| 'nameTaken' }` |
| `internal` | bad config, anything else | — |

Payload limits: ids match `^[A-Za-z0-9_-]{1,100}$` · raw `description` ≤ 1000 and raw `name` ≤ 100 characters (before
cleaning) · `lat` −90 to 90, `lng` −180 to 180, finite · `restoreCreatedAt` a whole number, 1 to now · unknown keys refused.

## Firestore

```
delivery_areas/{id}         public read · admin / server write
  name string · group 'city' | 'village' · fee int ≥ 1 | null (by phone) · minutes int ≥ 1 | null
  open bool · center { lat, lng } · limitKm number > 0 | null | absent
users/{uid}/addresses/{id}  owner get + list · written by the callables only
  label · name string | null · areaId · description · location { lat, lng } | null · createdAt · updatedAt
config/app.maxAddresses     int ≥ 1 (5)
```

New files: `functions/src/core/doc-fields.ts` · `payload.ts` · `delivery-area.ts` (used by cart and address) ·
`functions/src/cart/delivery.ts` · `functions/src/address/request.ts` · `check-address.ts` · `save-address.ts` ·
`delete-address.ts`. Only the two callables read or write Firestore.

---

## 01 — Shared doc and payload readers

- **Layer:** backend (refactor, no behavior change)
- **Goal:** one copy of the strict readers before a 4th user needs them (cart 01 review nit 1).
- **Touch:**
  - create `functions/src/core/doc-fields.ts`: `DocMap`, `BadDoc`, `readDoc`, `readInt`, `readBool`, `readNonEmptyString`,
    `asDocMap`, `isPresent`, `toDate`, moved from `functions/src/cart/menu-docs.ts`; that file and
    `functions/src/cart/promo.ts` import them
  - create `functions/src/core/payload.ts`: `isDocId`, `asRecord`, `hasOnlyKeys`, moved from
    `functions/src/cart/request.ts`, which imports them
  - create `functions/test/unit/core/doc-fields.test.ts`, `functions/test/unit/core/payload.test.ts`
- **Do NOT touch:** existing tests (they must pass unchanged) · `config-docs.ts` (02)
- **Done when:** no copy of these helpers is left in the three `cart/` files · tests for each helper: valid, wrong type,
  missing, fraction, id with `/` · build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `isId` is now `isDocId` (same pattern). The `menu-docs` and `promo` copies were identical, so nothing changed for a caller. 75 new tests (unit 542).

## 02 — `ConfigError` in core

- **Layer:** backend (refactor, no behavior change)
- **Goal:** `saveAddress` reports a bad config the same way `previewCart` does.
- **Touch:**
  - `functions/src/core/errors.ts`: `ConfigError` and `ConfigDocName` moved here; `toHttpsError` turns it into `internal`
    and logs `{ uid, code: 'config-<doc>' }`
  - `functions/src/cart/config-docs.ts`: imports it, and uses `core/doc-fields.ts` instead of its own readers (`BadDoc` →
    `ConfigError` with the doc name)
  - `functions/src/cart/preview-cart.ts`: its own `ConfigError` branch goes
  - `functions/test/unit/core/errors.test.ts` (new cases) · `functions/test/unit/cart/config-docs.test.ts` (import path only)
- **Do NOT touch:** other files · the log text (`previewCart failed`, `config-loyalty`)
- **Done when:** tests: `ConfigError` → `internal`, log without the reason text · the existing `previewCart` test for a
  missing `config/loyalty` passes unchanged · build, lint, `test:unit`, `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** no behavior change. The readers of `config-docs.ts` throw `BadDoc`, and one private helper turns it into a `ConfigError` with the doc name. The reason text inside the error changed a little; it is never logged or sent. 4 new tests.

## 03 — Delivery area reader

- **Layer:** backend (pure TS)
- **Goal:** a raw `delivery_areas` doc → a typed area, or `null` (G1, G2).
- **Touch:** create `functions/src/core/delivery-area.ts`: `DeliveryArea { id, fee: number | null, minOrder, open }` ·
  `readDeliveryArea(id, data)`; `name`, `group`, `minutes`, `center`, `limitKm` are checked, not kept · create
  `functions/test/unit/core/delivery-area.test.ts`
- **Do NOT touch:** `functions/src/cart/`
- **Done when:** tests: fixed fee · by phone (`fee: null`) · `fee` absent, 0, negative, fraction → null · fixed fee without
  `minutes` → null · by phone without `minutes` ✓ · `minOrder` 0 ✓, negative → null · unknown `group` · blank `name` ·
  `open` missing · `center` missing, out of range · `limitKm` absent, null, 0.5 ✓, 0 → null · undefined data → null ·
  build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** no deviation. A by phone area may leave `minutes` out, but a value there must be a whole number ≥ 1. `center` is a `{ lat, lng }` map: a Firestore `GeoPoint` is a bad doc. 66 new tests.

## 04 — Delivery in the bill

- **Layer:** backend (pure TS)
- **Goal:** the fee, free delivery and minimum order in `buildBill` (G3-G8).
- **Touch:**
  - create `functions/src/cart/delivery.ts`: `deliveryOf({ areaId, area, subtotal, freeReached })` → `BillDelivery`
    (`area: null` → `missing`; closed wins over by phone)
  - `functions/src/cart/bill.ts`: input `delivery: { areaId, area: DeliveryArea | null } | null`; `deliveryFee`,
    `delivery`, `freeDelivery`, `savings` and `total` as G3-G6
  - `functions/src/cart/preview-cart.ts`: passes `delivery: null` (until 05)
  - create `functions/test/unit/cart/delivery.test.ts` · `functions/test/unit/cart/bill.test.ts` (new cases, the full key
    list gets `delivery`) · `functions/test/functions/preview-cart.test.ts` (full bill gets `delivery: null`)
- **Do NOT touch:** the code, points and balance math
- **Done when:** tests use the design numbers (free delivery from 470, code 50, balance 17):
  445, fee 25 → total 403, left 75, savings 50 · fee 35 → 413 · 565, fee 25 → free, `deliveryFee` 0, total 498, savings
  75 · 445 by phone → fee null, `freeDelivery` null, total 378, savings 50 · 565 by phone → still not free · 80, fee 25,
  minimum 100 → left 20, total 105 · minimum on the subtotal before the code (110, code 20, minimum 100 → left 0) ·
  exactly at the minimum → 0 · by phone below its minimum → left · closed → fee null, total 378, `freeDelivery` kept, no
  minimum · missing → same · offer off → fee paid · no area → same bill as before · balance larger than the items does not
  pay the fee · nothing billed → total = fee · mutation check · build, lint, `test:unit`, `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** no deviation. `deliveryOf`: first match of missing, closed, by phone, ok. 29 new tests, 28 mutations all caught.

## 05 — `previewCart` takes the area

- **Layer:** backend
- **Goal:** the callable reads the chosen area and prices with it.
- **Touch:** `functions/src/cart/request.ts` (`areaId: string | null`, absent = `null`) ·
  `functions/src/cart/preview-cart.ts` (`delivery_areas/{areaId}` joins round 1) ·
  `functions/test/unit/cart/request.test.ts` · `functions/test/functions/preview-cart.test.ts`
- **Do NOT touch:** `bill.ts`, `delivery.ts` (a bug found → its own commit, say so in `Result:`)
- **Done when:** tests: `areaId` absent, null, valid, empty string, with `/`, a number · handler: open area → full
  response field by field · free delivery reached · by phone · closed · no such doc → `missing` · bad doc → `missing` · no
  `areaId` → no `delivery_areas` path read · still at most 2 `getAll` calls · build, lint, `test:unit`, `test:functions`
  clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** no deviation. A bad area doc and a missing one both give `missing`. The «2 `getAll` calls» test now sends an area too. 14 new tests.

## 06 — Rules

- **Layer:** backend (Rules)
- **Goal:** everyone reads the areas, the owner reads their addresses, no client writes either.
- **Touch:** `firestore.rules`: `match /delivery_areas/{id}` → read `true`, write `false` ·
  `match /users/{uid}/addresses/{id}` → get, list for the owner, write `false` ·
  `functions/test/rules/firestore.rules.test.ts`
- **Do NOT touch:** other rules blocks, `storage.rules`
- **Done when:** tests: areas get and list as guest ✓ and signed in ✓, create / update / delete ✗ · addresses get and list
  as owner ✓, other user ✗, guest ✗ · owner create, update, delete ✗ · collection group query on `addresses` ✗ · the old
  test «deny get on a sub-collection of own profile» moves to a path that stays closed (`wallet_transactions`) · the
  other tests pass unchanged · `test:rules` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** no deviation. The collection group query is refused for a guest too. 21 new tests (rules 132).

## 07 — Address request parser

- **Layer:** backend (pure TS)
- **Goal:** the unknown payloads become typed requests, or say what is wrong (G10, limits above).
- **Touch:** create `functions/src/address/request.ts`: `cleanText(raw)` · `parseSaveAddress(data, now)` →
  `{ ok: true, value } | { ok: false, fields: ('description' | 'name')[] }` (empty `fields` = bad payload, no details) ·
  `parseDeleteAddress(data)` → `{ ok: true, value } | { ok: false }` · create `functions/test/unit/address/request.test.ts`
- **Do NOT touch:** other `src` files
- **Done when:** tests: each label · `home` with a name → refused · `other` without a name, blank, 20, 21 characters ·
  description 9, 10, 200, 201 after cleaning · both fields bad → both listed · line breaks and double spaces → one space ·
  zero-width and bidi characters removed · 10 spaces → too short · raw length limits · location null, edges, past the
  edges, NaN, extra key · `restoreCreatedAt` absent, null, valid, in the future, a fraction · unknown key · non-object ·
  build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `other` with `name: null` → `fields: ['name']`, like a blank one; a bad payload wins over field errors. Length = UTF-16 units, as Dart's `String.length`. NFC runs after the hidden characters are removed, so a split letter is composed. 113 new tests. For 02: Dart has no built-in NFC.

## 08 — Address checks

- **Layer:** backend (pure TS)
- **Goal:** the business rules of a save in one pure function (P1, G11-G13).
- **Touch:** create `functions/src/address/check-address.ts`: `readStoredAddress(id, data)` → `{ id, label, name, areaId }`
  or `null` (a bad doc still counts in the limit) · `readMaxAddresses(appData)` → int or `ConfigError('app')` ·
  `checkAddress({ request, stored, storedCount, area, maxAddresses })` → `null` or the first reason in the order `limit` →
  `areaMissing` → `areaClosed` → `nameTaken` · create `functions/test/unit/address/check-address.test.ts`
- **Do NOT touch:** other `src` files
- **Done when:** tests: new at 4 of 5 ✓, at 5 → limit, edit at 5 ✓, edit above a lowered limit ✓ · new in a closed area →
  areaClosed · edit, same closed area ✓ · edit to another closed area → areaClosed · missing area: new, edit, undo →
  areaMissing · undo in a closed area ✓ (P1) · undo at the limit → limit · second `home` → nameTaken · editing `home`
  itself ✓ · typed «البيت» with `home` saved, and the other way round → nameTaken · same typed name, other letter case →
  nameTaken · order of the reasons · `maxAddresses` missing, 0, fraction → `ConfigError` · mutation check · build, lint,
  `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** one input more than planned: `exists` (a doc with this id is stored, also a bad one), so a customer can repair a bad address: it counts as an edit, and a closed area is accepted because the old one is unknown. A bad doc never causes `nameTaken`. `ADDRESS_LABELS` is exported from `request.ts`. 69 new tests.

## 09 — `saveAddress` callable

- **Layer:** backend
- **Goal:** create, edit or bring back an address in one transaction.
- **Touch:**
  - create `functions/src/address/save-address.ts`: `handleSaveAddress(data, auth, now = new Date())` — no auth →
    `unauthenticated` · parse → `invalid-argument` · one transaction: read `users/{uid}`, `config/app`,
    `delivery_areas/{areaId}` and all `users/{uid}/addresses` → no user doc → reason `profile` → `checkAddress` → `set` the
    whole doc: `createdAt` = the stored one, else `restoreCreatedAt`, else server time · `updatedAt` = server time · other
    errors → `toHttpsError`
  - `functions/src/index.ts`: export `saveAddress` · `functions/test/unit/index.test.ts` (export list, cap, region)
  - create `functions/test/functions/save-address.test.ts`
- **Do NOT touch:** `request.ts`, `check-address.ts` (a bug found → its own commit, say so in `Result:`) · Rules
- **Done when:** tests: no auth · bad payload without details · short description → `fields` · no profile · new address →
  the stored doc field by field · edit keeps `createdAt`, moves `updatedAt`, removes the location when `null` · the same new
  request twice → one doc, success · undo → same id and `createdAt`, in a closed area too · each reason comes back in
  `details` · two saves at once with 4 stored → one saved, one `limit` · missing `maxAddresses` → `internal` · the log has
  no address text · another user's address with the same id is untouched · build, lint, `test:unit`, `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** a stored `createdAt` is kept when it is a real timestamp, also on an undo of an address that still exists; a bad one is replaced, so the save repairs the doc. The export-list test has a shorter title. 28 new tests (functions 73).

## 10 — `deleteAddress` callable

- **Layer:** backend
- **Goal:** delete one of the caller's own addresses (G14).
- **Touch:** create `functions/src/address/delete-address.ts`: `handleDeleteAddress(data, auth)` ·
  `functions/src/index.ts` · `functions/test/unit/index.test.ts` · create `functions/test/functions/delete-address.test.ts`
- **Do NOT touch:** `save-address.ts`
- **Done when:** tests: no auth · bad id, unknown key · own address deleted, the others stay · missing address → success ·
  another user's address with the same id stays · delete then undo through `handleSaveAddress` → the same doc except
  `updatedAt` · `firebase emulators:start --only functions` lists both new callables · build, lint, `test:unit`,
  `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** no deviation. A plain delete with no existence check, so a missing address succeeds. The functions emulator loads both new callables in `europe-west1`. 10 new tests (unit 867, functions 81).

## 11 — Seed

- **Layer:** backend (seed)
- **Goal:** the 8 design areas on the Emulator and `hika-dev`.
- **Touch:**
  - create `functions/seed/areas-data.ts` + `functions/seed/seed-areas.ts` + script `seed:areas` in `functions/package.json`
    (`--dev` with the same fixed dev project guard as the other seeds) · all areas open, names without brackets:

    | id | name | group | fee | minutes | minOrder |
    |---|---|---|---|---|---|
    | `city-a` | منطقة أ | city | 15 | 30 | 100 |
    | `city-b` | منطقة ب | city | 20 | 40 | 100 |
    | `city-c` | منطقة ج | city | 25 | 45 | 100 |
    | `city-d` | منطقة د | city | 30 | 60 | 100 |
    | `village-banayin` | البنائين | village | 40 | 50 | 150 |
    | `village-b` | قرية ب | village | 45 | 55 | 150 |
    | `village-c` | قرية ج | village | 50 | 60 | 150 |
    | `village-d` | قرية د | village | null | null | 150 |

  - points: the city areas about 1 km apart around a center, the villages 3 to 6 km away · option `--center <lat,lng>`
    moves them all, so the nearest area can be tried where the phone is (address/04) without writing a real place in the
    repo · default = a made-up test center · `limitKm` null, 2 on `village-c`
  - `functions/seed/seed-config.ts`: `maxAddresses: 5`
- **Do NOT touch:** `src/`, Rules, the other seeds
- **Done when:** `seed:areas` and `seed:config` run on the Emulator and print what they wrote · every seeded area passes
  `readDeliveryArea` (unit test in `functions/test/unit/seed/areas-data.test.ts`) · a bad `--center` exits 1 and writes
  nothing · no prod project id in `seed/` · build, lint clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** no deviation. `city-a` sits on the center, the default center is made up (27, 29). Use `npm run seed:areas -- --center="<lat>,<lng>"` (with `=`, needed for a negative latitude). An unknown argument exits 1. 34 new tests. Bad `--center` with `--dev` not run: it is checked before Firebase starts.

## 12 — Deploy to `hika-dev`

- **Layer:** ops
- **Goal:** `hika-dev` has the areas, the new rules and the three callables, so 02 can be built against it.
- **Steps:** after the user's «تمام» and the merge, from `develop`: read `config/app` on `hika-dev` first, because
  `seed:config` replaces it (a value typed there by hand, like the restaurant phone, is written back after the seed) ·
  `firebase deploy --only firestore:rules,functions -P dev` · `seed:config --dev` · `seed:areas --dev` ·
  `functions:list` shows `previewCart`, `saveAddress`, `deleteAddress` in `europe-west1`
- **Do NOT touch:** code · prod
- **Done when:** the steps ran · a cart opened in the E5 app still gets its bill · `build.md` has the log line
- **Model:** Opus
- **Owner:** Shared
- **Status:** done
- **Result:** deployed from `develop`; only `maxAddresses` changed in `config/app`. The user checked the cart on the phone (2026-12-19).

---

**Order:** 01 → 02 → … → 11 → `@code-reviewer` opus → PR → stop → merge → 12.
12 tasks (breakdown said 10: the shared readers became two small tasks, the deploy got its own).

**Stop for the user** (no app change, so no phone run, as in cart/01): the PR, the test counts and 5 sample bills from
the Emulator: fixed fee · free delivery · below the minimum · by phone · closed.

**For 02:** the stored last bill of E5 has no `delivery` key, so the strict parser needs a rule for old copies · the app
cleans text the same way (G10) so both count the same length · the id of a new address is made once per form, not per tap.

**For the prod release (E7 / E11 list):** `config/app.maxAddresses` and `delivery_areas` on prod.
