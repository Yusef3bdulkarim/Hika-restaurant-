# Address / 02 — Address data (app)

_Status: **approved** · 2026-12-19 · assumptions H1-H20 confirmed (user), H18 = (b)._
_Change 2026-12-20, **approved** (user): no minimum order for the areas (user, E7 review L7) · new tasks 06a, 06b · 09 and 14 changed._

- **Goal:** the app knows the delivery areas, the saved addresses and the current delivery place, can save and delete an
  address, and prices the cart with an area. No screen yet: 03, 04 and 05 show all of it.
- **Branch:** `feat/address-data` (from `develop`)
- **API:** Firestore `delivery_areas` and `users/{uid}/addresses` (live reads) · callables `saveAddress`,
  `deleteAddress`, `previewCart` with `areaId` (contracts: `01-address_backend.md` § «Requests and responses (final)»,
  with no minimum order since 06a)
- **Out of scope:** areas sheet, cart row, fee row, sending the area from the cart page (03) · address
  form, phone location, `geolocator`, every message text (04) · my addresses, «التوصيل إلى», «تراجع» snackbar (05) · area
  and address in the order (E7) · any `functions/` change other than 06a · Rules · new packages (none needed)
- **Decision points for the user:** resolved (D1, D4 and A1-A14 of the breakdown, H1-H20 below)
- **Starts after:** E5 is merged (`address/01` ✓ merged and on `hika-dev`, PR #57)

## Assumptions (user confirmed, 2026-12-19)

**Areas**
- H1 One live listener for the areas, started with the app like the menu and the codes: Firestore keeps the copy used
  offline (A7), and a price changed by the admin arrives by itself
- H2 An area doc is read with the server's rules (G1, G2). A bad doc is left out, the other areas stay. `fee: null` = by
  phone, a missing `fee` key = a bad doc. `limitKm` absent or `null` = 1 km
- H3 No areas at all from the phone's copy = offline (`NetworkFailure`). No areas from the server = an empty list

**Nearest area and far warning** (used by 04)
- H4 The nearest area is the one whose point is closest, villages and by phone areas included. If that one is closed, or
  farther than its own limit → no area is filled in; the second nearest is never proposed (A5 and D1 of the review)
- H5 Far = the location is farther from the chosen area's point than its limit. Exactly at the limit is not far. The
  distance is a straight line, computed in the domain

**Addresses**
- H6 ✓ (user, 2026-12-19) Order of the list: oldest first, so a new address comes last, above «إضافة عنوان جديد». Using or editing an address
  never moves it, and «تراجع» brings it back to its old place
- H7 A bad address doc is left out of the list. No addresses from the phone's copy while offline = `NetworkFailure`: the app
  cannot tell «none» from «not loaded yet»
- H8 The app cleans the text as the server does (G10) before it counts and sends it. One step stays on the server only: NFC,
  which Dart does not have. In that rare case the server's answer marks the field
- H9 The app checks before sending: area chosen, exists, open when it is new or changed (A10) · description not empty, 10
  or more · a name chosen, the typed name not empty · name not used by another address, compared as in G11. The 200 and 20
  character limits are kept by the fields themselves (04)
- H10 The max number of addresses comes from `config/app.maxAddresses`. Not there → the app shows no limit and the server
  decides. A bad value fails the whole config, like `freeDelivery`
- H11 The id of a new address is asked for once per form (G9), works offline, and writes nothing
- H12 Errors of the two callables, with no new `Failure` type:

  | Server answer | App |
  |---|---|
  | no connection, timeout · `unknown` on iOS (same rule as `previewCart`, decided 2026-12-18) | `NetworkFailure` |
  | `invalid-argument` with `fields` | `ValidationFailure({'description': 'invalid'})` / `({'name': 'invalid'})`, or both |
  | reason `nameTaken` | `ValidationFailure({'name': 'taken'})` |
  | reason `areaMissing` · `areaClosed` | `ValidationFailure({'area': 'missing'})` · `({'area': 'closed'})` |
  | reason `limit` · `profile` | `ValidationFailure({'addresses': 'limit'})` · `({'profile': 'missing'})` |
  | anything else | the shared mapper, else `ServerFailure` |

**Current place**
- H13 Kept on the phone per account (D1) as `place_{uid}`: the kind and the ids only, never the address text or location. An
  address keeps its area id next to it, so the cart can be priced before the address list arrives
- H14 When the live address has another area (edited here or on another phone), the place follows it
- H15 The current address counts as deleted only when the **server's** list does not have it: never from the phone's copy,
  never after a failed read. Deleted here or on another phone → no place (L4)
- H16 An address just saved can become current before the live list has it. Its absence is ignored until the list shows it once
- H17 An area that is closed or removed keeps the choice (A2). `AreaMissing` tells 03 to show it like no choice
- H18 ✓ (user, 2026-12-19: (b)) A choice that cannot be written on the phone is applied all the same, with a notice that it
  is not saved (text in 03): the customer can go on with the order, and the next start of the app shows the old place
  again. This is not what the cart does (a change not saved is not applied there). A change the app makes by itself (H14,
  H15) is applied too, with no notice: the live lists give it again at the next start. A stored value that cannot be read = no place; a bad one is removed

**Cart**
- H19 `areaId` is always sent, `null` when there is none. An answer about another area, or whose fee does not fit its state,
  is refused → `ServerFailure` (never a wrong total). Until 03, `CartPageBloc` sends `null`: nothing changes on the phone
- H20 The kept last bill also remembers the area: another area → items total only (`LocalBill`). A bill kept by the E5 app
  has no area → it is dropped once, and the next answer replaces it

## Domain shape

```
GeoLocation            lat · lng                                     (plain Dart, no Firestore type)
AreaGroup              city · village
sealed AreaFee         FixedFee(amount, minutes) · FeeByPhone(minutes?)
DeliveryArea           id · name · group · fee · isOpen · center · limitKm
sealed AddressLabel    HomeLabel · WorkLabel · OtherLabel(name)
Address                id · label · areaId · description · location? · createdAt
AddressDraft           id · label · areaId · description · location?          (what a save sends)
AddressList            addresses · isFromServer                               (H15)
sealed DeliveryPlace   NoPlace · AreaPlace(areaId) · AddressPlace(addressId, areaId)        areaId → String?

sealed CartDelivery    DeliveryPriced(areaId, fee, isFree) · DeliveryByPhone(areaId)
                       DeliveryClosed(areaId) · DeliveryAreaMissing(areaId)
CartPreview            + delivery: CartDelivery?
PricedCart             + areaId: String?

DeliveryPlaceState     uid? · isReady (stored place read) · place · address? (live) · area: PlaceArea · notice?
sealed PlaceArea       NoArea · AreaPending (areas not here yet, or failed) · AreaFound(area) · AreaMissing
```

New feature folder: `lib/features/address/`. The cart never imports it: it gets an `areaId` string only.

---

## 01 — Entities

- **Layer:** domain
- **Goal:** areas, addresses and the place as typed values (shape above).
- **Touch:** create under `lib/features/address/domain/entities/`: `geo_location.dart` · `delivery_area.dart` (`AreaGroup`,
  `AreaFee`, `DeliveryArea`) · `address.dart` (`AddressLabel`, `Address`, `AddressDraft`, `AddressList`) ·
  `delivery_place.dart` · one test file each under `test/features/address/domain/entities/`
- **Do NOT touch:** any other feature
- **Done when:** tests: equality per type · `areaId` of each `DeliveryPlace` · the list in `AddressList` cannot be changed ·
  analyze clean · tests pass · no `package:flutter` import
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** shapes as planned. `AddressPlace` takes named ids so the two cannot be swapped. Ranges are checked by the data layer, not here. 46 new tests.

## 02 — Distance and nearest area

- **Layer:** domain
- **Goal:** fill the nearest area and know when a location is far (H4, H5).
- **Touch:** create `lib/features/address/domain/utils/area_distance.dart`: `double distanceKm(GeoLocation a, GeoLocation b)`
  (haversine) · `DeliveryArea? nearestArea(GeoLocation location, List<DeliveryArea> areas)` · `bool isFar(GeoLocation
  location, DeliveryArea area)` · create its test
- **Do NOT touch:** the entities
- **Done when:** tests: same point → 0 · a known pair within 1 % · order of the points does not matter · nearest of three ·
  nearest closed → null, not the second one · nearest past its limit → null · limit 2 km accepts 1.5 km, default 1 km does
  not · by phone area can be the nearest · empty list → null · `isFar` under, at and over the limit · analyze clean · tests
  pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** no deviations. Earth radius 6371 km, the known pair comes from a published example. Two areas at exactly the same distance: the first in the list wins. 12 new tests.

## 03 — Address rules

- **Layer:** domain
- **Goal:** clean the text and find every mistake before sending (H8, H9).
- **Touch:** create `lib/features/address/domain/utils/address_rules.dart`: `String cleanAddressText(String raw)` (the same
  hidden characters and space rules as `cleanText` in `functions/src/address/request.ts`, the same way of counting) ·
  `AddressErrors checkAddress({required String? areaId, required String description, required AddressLabel? label,
  required String addressId, required List<Address> addresses, required List<DeliveryArea> areas})` =
  `({AreaError? area, DescriptionError? description, NameError? name})` with enums `AreaError { notChosen, missing, closed }`,
  `DescriptionError { empty, short }`, `NameError { notChosen, empty, taken }` · create its test
- **Do NOT touch:** `functions/`
- **Done when:** tests: the cleaning cases of the server test (line breaks, repeated spaces, zero-width, bidi, trim) ·
  description empty, only spaces, 9, 10 after cleaning · area not chosen, not in the list, closed for a new address, closed
  and unchanged in an edit ✓, changed to a closed one · name not chosen, empty, second `HomeLabel`, editing the home
  address itself ✓, typed «البيت» with home saved and the other way round, same typed name in other letter case · several
  errors at once · all good → no errors · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** cleaning compared with the server's patterns over every Unicode character: identical, NFC aside (desktop Dart, not run on a phone). `checkAddress` takes raw text and cleans it itself. Left as is: the Turkish `İ` counts as `i` in the app only. 95 new tests.

## 04 — Contracts and use cases

- **Layer:** domain
- **Goal:** what the blocs of 02-05 can call.
- **Touch:**
  - create under `lib/features/address/domain/repositories/`: `delivery_areas_repository.dart` (`startSync`, `watchAreas`, as
    `PromoCodesRepository`) · `addresses_repository.dart` (`Stream<ApiResult<AddressList>> watchAddresses(String uid)`,
    `String newId(String uid)`, `Future<ApiResult<void>> save(AddressDraft draft, {DateTime? restoreCreatedAt})`,
    `Future<ApiResult<void>> delete(String id)`) · `delivery_place_repository.dart`
    (`Future<ApiResult<DeliveryPlace>> load(String uid)`, `Future<ApiResult<void>> save(String uid, DeliveryPlace place)`)
  - create under `lib/features/address/domain/usecases/`: `start_areas_sync.dart` · `watch_delivery_areas.dart` ·
    `watch_addresses.dart` · `new_address_id.dart` · `save_address.dart` (cleans the description and the typed name, then
    saves; `restoreCreatedAt` is for «تراجع» only) · `delete_address.dart` · `load_delivery_place.dart` ·
    `save_delivery_place.dart` · one test file each
- **Do NOT touch:** the entities and utils (a bug found → own commit, say so in `Result:`)
- **Done when:** tests with mocktail repositories: each use case passes its arguments and the result or failure through ·
  `SaveAddress` sends cleaned text and leaves the rest of the draft as it is · analyze clean · tests pass · no
  `package:flutter` import
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** repository signatures as planned. `SaveAddress` and `SaveDeliveryPlace` take a record; `SaveAddress` only cleans, the form calls `checkAddress` first. 17 new tests.

## 05 — Areas data

- **Layer:** data
- **Goal:** the live list of areas (H1-H3).
- **Touch:** create under `lib/features/address/data/`: `models/delivery_area_model.dart` (`deliveryAreaFromJson(id, json)`,
  readers from `core/utils/json_readers.dart`) · `models/geo_location_model.dart` (`geoLocationFromJson`,
  `geoLocationToJson`, used by 06 too) · `data_sources/delivery_areas_remote_data_source.dart` (`delivery_areas`, metadata
  changes included, as the codes) · `repositories/delivery_areas_repository_impl.dart` (`SharedLiveResult`) · tests mirrored
- **Do NOT touch:** `shared_live_result.dart`, `json_readers.dart`
- **Done when:** tests: the same cases as 01 task 03 (fixed fee · by phone · `fee` absent, 0, negative, fraction · fixed fee
  without `minutes` · by phone without `minutes` ✓ · `minOrder` 0 ✓, negative · unknown `group` · blank `name` · `open`
  missing · bad `center`, out of range · whole number `lat` / `lng` ✓ (the test areas sit on 27, 29, and Firestore gives
  an `int`) · `limitKm` absent, null, 0.5 ✓, 2 ✓, 0) · a bad doc left out, the others kept · empty from cache →
  `NetworkFailure` · empty from the server → empty list · listener error → its failure, `startSync` again restarts ·
  analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** compared with the server's reader on 4970 docs: same answer but for a name made only of U+0085 (the app drops it) and whole numbers past 64 bits (clamped); both come from `json_readers.dart`, left as is. 91 new tests.

## 06 — Addresses: live list

- **Layer:** data
- **Goal:** the customer's saved addresses, live (H6, H7, H11).
- **Touch:** create under `lib/features/address/data/`: `models/address_model.dart` (`addressFromJson(id, json)`: `home` /
  `work` with a name, or `other` without one → `FormatException`) · `data_sources/addresses_remote_data_source.dart`
  (`watchAddresses(uid)` ordered by `createdAt`, metadata changes included as the codes, Timestamp → `DateTime`, with
  `fromCache` · `newId(uid)` = the id of a new doc
  reference, no write) · `repositories/addresses_repository_impl.dart` (`watchAddresses`, `newId`) · tests mirrored
- **Do NOT touch:** the favorites files (same pattern, read only)
- **Done when:** tests: each label · location (whole numbers too) and `null` location · missing or wrong field refused · bad doc left out ·
  order by `createdAt` · `isFromServer` follows the snapshot · empty from cache → `NetworkFailure`, empty from the server →
  empty list · listener error → an `ApiFailure` item, never a raw error · `newId` writes nothing · analyze clean · tests
  pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** the repository class declares `implements` in 07, when `save` and `delete` exist. A missing `name` or `location` key is a bad doc (the server always writes both). A bad doc is hidden here but still counts in the server's limit. 43 new tests.

## 06a — No minimum order on the server

- **Layer:** backend (pure TS + seed)
- **Goal:** the areas and the `previewCart` answer have no minimum order (`address/01` was built with it).
- **Touch:**
  - `functions/src/core/delivery-area.ts`: `minOrder` leaves `DeliveryArea`; the reader neither needs nor checks the key
  - `functions/src/cart/delivery.ts`: `subtotal` leaves `DeliveryInput`; `minOrder` and `left` leave both `BillDelivery`
    states · `functions/src/cart/bill.ts`: the `deliveryOf` call only
  - `functions/seed/areas-data.ts`: no `minOrder` in the 8 areas
  - tests: `functions/test/unit/core/delivery-area.test.ts` · `unit/cart/delivery.test.ts` · `unit/cart/bill.test.ts` ·
    `unit/address/check-address.test.ts` · `unit/seed/areas-data.test.ts` · `functions/test/functions/preview-cart.test.ts` ·
    `save-address.test.ts` · `delete-address.test.ts`
- **Do NOT touch:** the minimum of a promo code (`promo.ts`, `belowMin`), `freeDelivery.minOrder`, `minBalanceUse`: three
  other rules that stay · every other number of the bill · Rules
- **Done when:** tests: area doc without `minOrder` ✓ · a doc that still has the old key, even a bad value, is read the same ·
  `delivery` is exactly `{ areaId, state, fee, free }` when ok and `{ areaId, state }` when by phone, closed or missing ·
  80 with fee 25 → total 105, no `left` in `delivery` · the seeded areas have no `minOrder` and pass the reader · the code
  and the free delivery offer keep their numbers in every test · build, lint, `test:unit`, `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** no deviations. An area doc that still has the old key is read the same. Promo code, free delivery and balance keep their numbers. Unit 859 (8 fewer: the cases of the dropped rule), functions 81. Not deployed yet.

## 06b — No minimum order in the app's areas

- **Layer:** domain + data
- **Goal:** `DeliveryArea` has no minimum order (01 and 05 were built with it).
- **Touch:** under `lib/features/address/`: `domain/entities/delivery_area.dart` · `data/models/delivery_area_model.dart` · their two
  tests · one argument or key less only in: `delivery_areas_repository_impl_test`, `watch_delivery_areas_test`,
  `address_rules_test`, `area_distance_test`
- **Do NOT touch:** the minimum of a promo code, `AppConfig.freeDeliveryMinOrder`, the other rules of the model
- **Done when:** tests: doc without `minOrder` ✓ · a doc that still has the old key, even a bad value, is read the same (as the
  server in 06a) · no `minOrder` left under `lib/features/address/` · analyze clean · all tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** no deviations. 5 tests for a doc that still has the old key, 8 of the dropped rule went with it.

## 07 — Addresses: save and delete

- **Layer:** core + data
- **Goal:** call the two callables and map every answer (H12).
- **Touch:**
  - `lib/core/firebase/firebase_failure_mapper.dart`: `mapCallableException(FirebaseException)` = the iOS `unknown` rule, now
    in `cart_pricing_repository_impl.dart` (`_callFailure`), then the shared mapper; that repository uses it · its test
  - `address_model.dart`: `addressDraftToJson(draft, {restoreCreatedAt})` · `addresses_remote_data_source.dart` (`save`,
    `delete`) · `addresses_repository_impl.dart` (`save`, `delete`) · their tests
- **Do NOT touch:** `mapFirebaseException`, `profile_repository_impl.dart` (`completeProfile` stays as it is, user 2026-12-18)
- **Done when:** tests: exact request map for home, work (`name: null`), other, with and without a location ·
  `restoreCreatedAt` in ms only when given · each row of the H12 table · both fields bad → both keys · `details` missing or
  malformed → `ServerFailure` · iOS `unknown` → `NetworkFailure`, Android → `ServerFailure` · the pricing repository tests
  pass unchanged · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** every row of H12 mapped. A `fields` list that also names an unknown field is a `ServerFailure`, not half an answer. `delete` uses the callable mapper only. The pricing repository uses the shared mapper, its tests are unchanged. 56 new tests.

## 08 — Stored place

- **Layer:** data
- **Goal:** keep the current place on the phone, per account (H13, H18).
- **Touch:** create under `lib/features/address/data/`: `models/delivery_place_model.dart` ·
  `data_sources/delivery_place_local_data_source.dart` (`LocalStorage`, key `place_{uid}`) ·
  `repositories/delivery_place_repository_impl.dart` · tests mirrored
- **Do NOT touch:** `local_storage.dart`, the cart storage files
- **Done when:** tests: each place round trip · nothing stored → `NoPlace` · unknown kind, missing id, not JSON → `NoPlace`
  and removed · failed remove changes nothing · read failure → `CacheFailure` · write failure → `CacheFailure` · two
  accounts do not mix · the stored map has ids only · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** stored as `kind` and ids only, `NoPlace` as `kind: none`. An empty id is a bad value too. `load` fails only when the read itself fails: the bloc (12) turns that into no place (H18). 34 new tests.

## 09 — Delivery in the bill

- **Layer:** domain + data (cart)
- **Goal:** `CartPreview` carries what the server says about the area (H19).
- **Touch:** `lib/features/cart/domain/entities/cart_preview.dart` (`CartDelivery`, `delivery`, required like the other
  fields) · `lib/features/cart/data/models/cart_preview_model.dart` (reads `delivery`) ·
  `test/fixtures/cart/preview_response.json` (`"delivery": null`) + new `preview_response_delivery.json` (a priced area,
  numbers of 01) · their two tests · one new argument only in the other tests that build a `CartPreview`:
  `app_router_test`, `cart_pricing_repository_impl_test`, `load_last_bill_test`, `preview_cart_test`,
  `cart_page_bloc_test`, `cart_page_test`, `cart_bill_card_test`, `cart_footer_test` (and any file E5 adds after cart/03)
- **Do NOT touch:** `footerStrip` (stays as it is: free delivery only), the cart widgets (03 adds the fee row)
- **Done when:** tests: each state parses · free → `deliveryFee` 0 · `deliveryFee` must be: `fee` or 0 when priced, `null` in
  every other state, else refused · `delivery` key missing → refused · unknown state → refused · priced with no `fee` or
  no `free` → refused · extra keys ignored (`hika-dev` still sends `minOrder` and `left` until 06a is deployed) · nested
  `Map<Object?, Object?>` · analyze clean · all tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** every rule checked against `delivery.ts` and `bill.ts`: none refuses a valid answer. One old test (a fee of 25 with no area) is now a refused answer, so it went. An answer with no `delivery` key is refused: the server of 01 must be on an environment before this app (E11, prod). 39 new tests.

## 10 — Price with the area

- **Layer:** domain + data (cart)
- **Goal:** send the area and remember it with the last bill (H19, H20).
- **Touch:** under `lib/features/cart/`: `domain/usecases/preview_cart.dart` and `load_last_bill.dart` (`areaId` in the params) ·
  `domain/repositories/cart_pricing_repository.dart` · `domain/entities/cart_bill.dart` (`PricedCart.areaId`) ·
  `data/models/cart_preview_model.dart` (request and stored form) · `data/repositories/cart_pricing_repository_impl.dart`
  (the answer's area must be the one sent · known issue «cart 02 review nit 1» fixed here: the request is built outside
  the `try`, only `TypeError` is caught) · `presentation/bloc/cart_page_bloc.dart` (`areaId: null` in its request, one
  line) · the tests of these files
- **Do NOT touch:** the rest of `cart_page_bloc.dart`
- **Done when:** tests: request with an area and with `null` · answer for another area → `ServerFailure`, nothing stored ·
  no area sent but a `delivery` came → `ServerFailure` · stored form round trip with and without an area · stored E5 form
  (no `areaId` key) → `null` and removed · same cart and area → `FullBill` · other area → `LocalBill` with the items total
  and the lines left out · a bug in the request building is not hidden as a failure · the E5 page tests pass with the new
  argument only · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** an area was sent but the answer has none → refused too. Known issue «cart 02 review nit 1» fixed; a `TypeError` inside the call itself still ends as `ServerFailure`, and no test can make the request building throw. `app_router_test` and `cart_page_test` got the argument too. 18 new tests.

## 11 — Max addresses in the config

- **Layer:** domain (`app_config`)
- **Goal:** the limit 04 and 05 show (H10).
- **Touch:** `lib/features/app_config/domain/entities/app_config.dart` (`int? maxAddresses`, optional parameter, in `props`) ·
  `test/features/app_config/data/repositories/app_config_repository_impl_test.dart`
- **Do NOT touch:** other `AppConfig` users
- **Done when:** tests: 5 · absent and `null` → `null` · 0, a fraction, a string → the config fails · analyze clean · all
  tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** parsed in `AppConfig.fromJson` like `freeDelivery`. 8 new tests; `dart format` also re-wrapped the older tests of that file, no change in them.

## 12 — `DeliveryPlaceBloc`

- **Layer:** presentation
- **Goal:** the global current place with its live area and address (H13-H18).
- **Touch:** create `lib/features/address/presentation/bloc/delivery_place_{bloc,event,state}.dart`: events
  `DeliveryPlaceUserChanged(uid?)`, `DeliveryPlaceChosen(place)` and two private ones for the live lists · one sequential
  handler as in `CartBloc`; the two subscriptions only add events, and are cancelled on an account change and on close ·
  notice `DeliveryPlaceSaveFailedNotice(seq)` · create its test
- **Do NOT touch:** `CartBloc`, `AuthBloc`
- **Done when:** tests: stored area → `AreaPending`, then `AreaFound` · stored address → its area id at once, then the live
  address · nothing stored → `NoPlace`, ready · area price changed live → new state · area closed → still the place ·
  area not in the list → `AreaMissing`, back → `AreaFound` · areas failed → `AreaPending` · choose an area after an
  address → no address · choose → saved, then emitted · save fails → the new place with a notice, twice =
  two notices · an automatic change whose save fails → applied, no notice · address
  area changed live → place follows and is saved · address not in the server's list → `NoPlace`, saved · not in the
  phone's copy → kept · list failure → kept · just saved address not in the list yet → kept, then seen, then deleted →
  `NoPlace` · deleted then chosen again (undo) → current · another account → its own place, the old lists no longer count
  · guest → empty state · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** a choice with no account is ignored. Areas that fail after they arrived → `AreaPending` again; a failed address list keeps the last address. The area comes from `place` / `area`, never from `address.areaId` (it can be behind after an edit). Each race guard has a test that fails without it. 53 new tests.

## 13 — Wiring

- **Layer:** wiring
- **Goal:** the areas start with the app and the place follows the account.
- **Touch:** `lib/core/di/injection.dart` (data sources, repositories, use cases, `DeliveryPlaceBloc` as lazy singletons) ·
  `lib/bootstrap.dart` (`StartAreasSync`) · create `lib/features/address/presentation/place_account_listener.dart` (same
  rules as `CartAccountListener`: unknown → wait) · `lib/app.dart` (provider + listener) · `test/core/di/injection_test.dart`
  · create `test/features/address/presentation/place_account_listener_test.dart`
- **Do NOT touch:** `cart_account_listener.dart`, other registrations, the router
- **Done when:** tests: everything resolves, the bloc is one instance · signed in → the uid, guest and phone step not done →
  `null`, unknown → nothing · analyze clean · all tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `app_test.dart` changed too: the new bloc in its setup, and one test that the app sends the uid to it (fails without the listener). No test covers the `StartAreasSync` line of `bootstrap.dart`, as with the other syncs. 12 new tests.

## 14 — Contract check on the Emulator

- **Layer:** check (no code kept)
- **Goal:** the real server, with 06a, accepts the app's requests, and the app reads its answers.
- **Steps:** from this branch start the Firestore, Auth and Functions emulators · `seed:config`, `seed:areas`, `seed:menu`,
  `seed:offers` · an Emulator user with a `users/{uid}` doc · with the maps built by the app's models, in a throwaway test
  (not committed): `previewCart` for `city-c`, `village-d`, a closed area (closed by hand), an unknown id and no area ·
  `saveAddress` new, same request again, edit, second «البيت», a short description · `deleteAddress`, then undo · read the
  area and address docs back through the app's models · a difference → fix the model in its own commit, say so in `Result:`
- **Do NOT touch:** Rules, `functions/` (a server bug → stop, write it in `build.md`)
- **Done when:** every answer parses to the expected type · no `minOrder` or `left` inside `delivery` · the 5 totals in `Result:`
  (3 lines max, no uid, no address text)
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** no model changed: every answer parsed, every H12 refusal a server can send matched. Cart of 185 (medium tuna pizza, 2 add-ons): `city-c` 210 (fee 25) · `village-d`, closed, unknown and no area 185. No `minOrder` or `left` in `delivery`. Over HTTP, not the Firebase plugins; `restoreCreatedAt` works as an int and as Android's Int64.

---

**Order:** 01 → … → 06 → 06a → 06b → 07 → … → 14 → `@code-reviewer` opus → PR → stop → merge → deploy. 07 and 08 may come
before 06a, 09 may not.
16 tasks (breakdown said 11: the limit in the config, the Emulator check and the address save got their own tasks, 06a and
06b came with the 2026-12-20 change).

**Stop for the user** (nothing new on the screen, so no phone run, as in cart/02): the PR, the test counts and the numbers
of task 14. «تمام» = merge.

**Deploy to `hika-dev` after the merge, from `develop`, in this order:** functions first, then `seed:areas --dev` (the old
`previewCart` treats an area doc without `minOrder` as missing). No `seed:config`, no Rules. The app works with the old and
the new server.

**For 03:** `CartPageBloc` gets the area from `DeliveryPlaceBloc` (wait for `isReady`) · fee row from `CartDelivery` · text of
the H18 notice (the place is chosen but not saved on the phone) · alphabetical order and search of the areas.
**For 04:** `NewAddressId` once per form · after a save send `DeliveryPlaceChosen(AddressPlace(id, areaId))`, also when the
current address was edited · texts of the H9 and H12 errors.
**For 05:** «تراجع» = `SaveAddress` with the old id and `restoreCreatedAt`, then choose it again if it was current (L4).
**For E10:** deleting the account also removes `place_{uid}`.
