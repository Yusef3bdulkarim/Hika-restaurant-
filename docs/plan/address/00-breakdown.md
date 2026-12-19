# E6 — Address · Breakdown

_Status: **approved** · 2026-12-19 · D1-D4 = (a) · A1-A14 confirmed (user).
Built on the design review `00-design-review.md` (artifact version `1797635600-e24d`) and the E5 cart._

Goal: a signed-in customer picks where the order goes (a saved address or an area only), sees the fixed fee, time and
minimum order of that area in the cart, and adds, edits, deletes and switches saved addresses. The fee depends on the
area only. The location is optional and only helps the courier.

## Flow

```
Cart row ── no place, no saved address ──▶ 7A areas ── tap an area ──▶ cart priced again
   │        ── saved addresses ──▶ «التوصيل إلى» ── tap a card ──▶ becomes current, sheet closes, cart priced again
   │                                   ├─ «إضافة عنوان جديد» ──▶ 7C ── saved ──▶ becomes current, back to the cart
   │                                   └─ «اختيار المنطقة فقط» ──▶ 7A
   └─ area closed ──▶ alert «تغيير المنطقة» ──▶ same as above
7A «منطقتي غير موجودة» ──▶ call the restaurant · pickup (D3) · back to the areas
27 my addresses (D2) ── tap a card ──▶ current, stays · ••• ──▶ edit (7C) / delete + undo · «إضافة الموقع» ──▶ 7C edit
7C ── «أنا في هذا العنوان الآن» ──▶ system alert ──▶ location found ──▶ nearest area filled in when none is chosen
```

## Design sources (`docs/brief/design/project/`)

| Part | Pages | In E6 |
|---|---|---|
| Areas sheet (7A) | `M2-07A-Area*` (7) | 03 |
| Cart parts | `M5-15-Location` `-OutRange` `-OutRangeSum` `-FeeChanged` `-AreaClosed` `-MinOrder` · `noarea`, `free` in `M5-15-Cart` | 03 |
| Address form (7C) | `M2-07C-Address*` (19) | 04 |
| «التوصيل إلى» sheet | `M5-15-Place*` (4) | 05 |
| My addresses (27) | `M7-27-*` (9) | 05 |
| Areas in About | `M7-32-Areas` | **E10** |
| Checkout address, out of range | `M5-16-FirstTime` `-OutRange` `-OutRangePay` `M5-19-OutRange` | **E7** |

## Sub-features (in order)

| # | Sub-feature | Branch | Contents | Depends on | ~Tasks |
|---|---|---|---|---|---|
| 01 | `address_backend` | `feat/address-backend` | `delivery_areas/{id}` schema, strict reader, dev seed (the 8 design areas) · `previewCart` takes `areaId`: fee, fee by phone, closed or missing area, min order on the subtotal before the code (Q1), free delivery waives the fee and joins the savings (R5) · callables `saveAddress` (new + edit) and `deleteAddress`: owner, phone step done, area exists and is open when it is new or changed, description 10-200, name once (A2), max 5 from config · rules: areas public read, own addresses read only, no client write · vitest unit tests for every rule, rules tests, emulator tests of the callables · deploy to `hika-dev` after the merge | E5 | 10 |
| 02 | `address_data` (app data) | `feat/address-data` | New feature `lib/features/address/` · domain: `DeliveryArea` (sealed fee: fixed / by phone), `Address`, sealed `DeliveryPlace` (none · area only · address), distance between two points, `nearestArea` and `isFar` (limit per area, 1 km default, D1 of the review), form rules · repositories: areas (live, offline copy), addresses (live list, save, delete), current place (D1) · use cases · global `DeliveryPlaceBloc`: current place + its live area, cleared when the address is deleted (L4) · cart: `PreviewCart` sends the area, `CartPreview` gets the delivery part, the kept last bill also remembers the area | 01 | 11 |
| 03 | `cart_delivery` | `feat/cart-delivery` | 7A sheet: two parts in alphabetical order, search from 8 areas up, closed row, by phone row, no results, not found (call · D3 · back), loading, offline with nothing saved, error · cart row in all its states · bill fee row (price, by phone, free: old fee struck + «مجانا», before an area) · footer: min order strip first, then free delivery, button disabled below the minimum (R2) · area closed alert · snackbar «تغيرت رسوم التوصيل إلى 35 ج.م» · until 05 the row always opens 7A | 02, E5 03 | 12 |
| 04 | `address_form` | `feat/address-form` | 7C page, new and edit: area field (7A), description, name (`البيت` / `العمل` once each, `آخر` + name field), errors under the fields + scroll to the first · saving (`droppable`), offline and server error snackbars, leave dialog · location: new package `geolocator` (in the architecture since discovery), Android + iOS permission texts, data source with typed results (found · approximate · service off · denied · denied for good · failed), nearest area filled in, far warning, «تحديث» «إزالة», return from the phone settings | 02, 03 | 14 |
| 05 | `my_addresses` | `feat/my-addresses` | Shared address card · 27 page: list, select, menu, delete + undo (D4), current deleted, limit, empty, loading, offline, error · entry point (D2) · «التوصيل إلى» sheet (base, closed, limit, by phone) and the cart row now opens it when there are saved addresses | 04 | 9 |

**Total ≈ 56 tasks**, strictly in this order. 01 is merged and deployed first: the phone build talks to `hika-dev`,
which is deployed from `develop` only (pipeline §6).

## Backend shape (draft: the final one is in `01-address_backend.md`)

```
delivery_areas/{id}        public read · server / admin write
  name · group: city | village · fee: int | null (null = by phone) · minutes: int | null · minOrder: int
  open: bool · center: { lat, lng } · limitKm: number | null (null = 1)
users/{uid}/addresses/{id} owner read · written by the callables only
  label: home | work | other · name (other only) · areaId · description · location: { lat, lng } | null
  createdAt · updatedAt
config/app.maxAddresses    5
callable saveAddress({ id?, label, name?, areaId, description, location? }) → { id }
callable deleteAddress({ id }) → {}
callable previewCart({ …, areaId? }) → { …, deliveryFee, delivery: null | {
  areaId, state: ok | byPhone | closed | missing, fee, free, minOrder, left } }
```

No `areaId` sent → the same answer as today, so the E5 app keeps working between the merges.

## Decisions (user, 2026-12-19: all = (a))

- **D1 Where the current place is kept.** It is an address or an area only.
  (a) on the phone, per account, like the cart: works offline at once; a new phone starts with «اختيار منطقة التوصيل»
  and the saved addresses one tap away · (b) on the server: the same on every phone, but each change waits for the
  connection. **My pick: (a)**
- **D2 How my addresses (27) opens before E10 builds the account tab.**
  (a) the temporary account page gets one real row «عناويني», E10 keeps it in the final page · (b) the page is built
  and tested but opens only from E10: until then nobody can edit or delete an address. **My pick: (a)**
- **D3 «استلام من الفرع» in «منطقتك غير موجودة في القائمة», before checkout exists (E7).**
  (a) from the cart it opens the temporary `/checkout` page set to pickup, as «إتمام الطلب» does today; E7 makes it
  real · when 7A was opened from the address form, only the call button and «الرجوع إلى المناطق» show, since there
  may be no cart · (b) hidden everywhere until E7. **My pick: (a)**
- **D4 Delete and «تراجع».**
  (a) deleted on the server at once, «تراجع» saves the same address again · undo with no connection → the usual
  snackbar with «إعادة المحاولة» · (b) hidden at once and deleted when the snackbar ends: undo never needs the
  connection, but closing the app in those seconds keeps the address. **My pick: (a)**: the screen always shows what
  is really saved

## Assumptions (user confirmed, 2026-12-19)

**Place and cart**
- A1 Current place = one address or one area. Choosing an area only removes the «الحالي» badge from every address
- A2 An area that closes keeps the choice: the cart shows the alert and no fee, and the fee comes back by itself when
  the area opens. An area removed by the admin: from the cart it looks like no choice, its address cards look closed
- A3 «إتمام الطلب» still opens checkout with no area and with a closed area (cart review C2). Only the minimum order
  disables it
- A4 Minimum order of a by phone area also applies (design: [قرية د] 150 ج.م)
- A5 A by phone area never shows the free delivery strip and never gets «مجانا»
- A6 The fee snackbar shows when the cart had a fee and the new one is different, whether the customer changed the place
  or the admin changed the price. Not on the first choice, and not when the new area is by phone (the row says it)
- A7 Offline, choosing a place still works: the row shows the saved fee of the area, the bill waits for the connection as
  in E5 (D4 there)
- A8 Areas and addresses need no account to be read by E10 later: areas are public, addresses are the owner's only

**Address**
- A9 The server checks everything again (max 5, name once, area, description). The app checks first, for quick errors
- A10 An address in a closed area can be edited and keeps its area. A new address, or a changed area, needs an open one
- A11 A found location less accurate than 100 m counts as «تعذر تحديد الموقع», after 15 seconds at most (the areas are
  about 1 km apart)
- A12 The phone settings buttons open the settings; coming back reads the state again without another tap
- A13 iOS permission texts are written now but checked on a device only when the iOS build starts (no Mac yet)
- A14 New package: `geolocator` 14.2.0 (baseflow.com, published December 2026, Dart ≥ 3.12, Flutter ≥ 3.44: both
  fit). Only the `address` data layer imports it; the distance is computed in the domain in plain Dart

## Needed from the user

- Restaurant phone for `config/app` on `hika-dev` (`null` today, so «الاتصال بالمطعم» would not show) → before 03
- Real list of neighborhoods and villages: fee or by phone, time, minimum order, map point, limit → test data until then

## Moved out of E6

- **E7:** address and area in checkout (`M5-16-FirstTime`, `-OutRange`), cash only for by phone areas, the server check
  of the area in `placeOrder`, min order on pickup, real pickup
- **E8:** by phone area in tracking and order details
- **E10:** final account tab, areas sheet in About (`M7-32-Areas` not redrawn yet), deleting the place with the account

## Doc updates on approval (✓ done 2026-12-19)

- `00-project-overview.md`: address, delivery fee, admin config, test data and open data lines (no distance tiers, no
  3 km, no extra details)
- `00-roadmap.md`: E6 row
- `00-architecture.md` §5: `delivery_areas`, `users/{uid}/addresses`, the two callables
- `00-discovery-notes.md`: one line, distance price dropped on 2026-12-19
- `HO-00-Decisions` already follows (re-pull 2026-12-19)

## Review

`@code-reviewer` **opus** for every sub-feature (01 and 02 touch the bill). Phone run after 03, 04 and 05; for 01 and 02
the user okays the Emulator numbers, as in cart 01 and 02.
