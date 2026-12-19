# E5 — Cart · Breakdown

_Status: **approved** · 2026-12-18 · D1-D4 = (a) · A1-A6 confirmed (user).
Built on the design review `00-design-review.md` (done 2026-12-18, artifact version `1797565994-01e7`) and the cart
core from E4 (`menu/02-cart_core.md`)._

Goal: a signed-in customer opens the cart tab, sees the lines priced by the server, changes quantities, edits a line,
applies one code, uses the balance and sees the full bill with points and savings. Delivery area, fee and min order
come with E6; «إتمام الطلب» leads to checkout in E7.

## Flow

```
Cart tab (M5-15) ── open / any change ──▶ previewCart (callable, debounced) ──▶ bill · alerts · code state · strip
   │ line tap / «تعديل» ──▶ Item (M4-12 edit) or Meal (M4-13 edit) ── «حفظ التعديل» ──▶ pop + line replaced (merge)
   │ «إضافة أصناف أخرى» ──▶ Menu tab        «أضف إلى طلبك» + ──▶ add directly
   │ «إفراغ السلة» ──▶ empty + snackbar «تم إفراغ السلة» «تراجع»
   │ «إتمام الطلب» ──▶ checks (offline · closed · preview not ready) ──▶ checkout (E7, D2)
Empty (M5-15 empty) ── «تصفح القائمة» ──▶ Menu tab · best sellers + / sized ──▶ Item · offers line ──▶ /offers
```

## Design sources (`docs/brief/design/project/`)

| Area | Pages | In E5 |
|---|---|---|
| Cart | `M5-15-*` (21) + `M5-15-Parts` | all but the area variants (D1) |
| Area variants | `M5-15-Location` `-OutRange` `-OutRangeSum` `-FeeChanged` `-AreaClosed` `-MinOrder` | **E6** (D1) |
| Edit mode | `M4-12-Edit` · `M4-13-Edit` | 05 |
| Previous order card | inside `M5-15-Empty` | **E8** (review R6) |
| States | `M5-00-States` (rows 15) | offline policy applied (K3) |

## Sub-features (in order)

| # | Sub-feature | Branch | Contents | Depends on | ~Tasks |
|---|---|---|---|---|---|
| 01 | `cart_pricing` (backend) | `feat/cart-pricing` | `functions/src/cart/`: **pure pricing module** (shared with E7 `placeOrder`): re-price each line from the menu docs (size, add-ons, flavors, meal picks, active item discount) · line status `ok · priceChanged(old, new) · soldOut · mealPartOut(itemId) · removed` · items subtotal (sold-out lines left out) · code check `applied · belowMin(min, left) · notFound · expired(endsAt) · used` (case-insensitive, Q3: below min keeps the code, no discount) · free delivery progress (threshold after the code, `config/app.freeDelivery`) · balance (D3: covers the items after the code only, min use from config, Q2) · points (D3: 3 % tier rate of the items subtotal, rounded down to the pound × points per pound, hidden when paused, Q4) · savings (code + item offers + free delivery fee once E6 has a fee, never balance, R5) · callable `previewCart` (signed-in with phone, input validated, cart size limits) · `promo_redemptions` read for «used» (empty until E7 writes it) · `config/loyalty` + `users/{uid}.balance` server-only (D3) · menu item `showInCart` flag in the seed (C3) · rules tests (no client read of `config/loyalty`, no client write of `balance`) · vitest unit tests for every rule above · emulator test of the callable · seed: dev test balance + loyalty config | E4 01 | 8 |
| 02 | `cart_preview` (app data) | `feat/cart-preview` | Domain `CartPreview` (lines by key with status, sealed `CodeState`, `BalanceState`, bill rows, points, savings, sealed `FooterStrip`) · `CartPricingRepository.preview(cart, useBalance)` → `ApiResult<CartPreview>` (callable, `FirebaseFunctionsException` → `Failure`) · last preview kept on the device with the cart it priced (`pricing_{uid}`, D4) · use cases `PreviewCart`, `RemoveLine` (moved from E4 02), `ReplaceLine` (C1 merge rule, max 20), `ClearCart` + `RestoreCart` (undo) · `CartBloc` events for replace / clear / restore + notices «تم دمج الصنف مع صنف مماثل» «تم إفراغ السلة» · menu `MenuItem.showInCart` (entity + model, fail loudly) | 01 | 8 |
| 03 | `cart_screen` | `feat/cart-screen` | Cart tab per `M5-15` (R1 blocks): header + «إفراغ السلة» (no dialog, undo) · «طلبك» lines (photo / placeholder, name, choices joined with «و», price, stepper with trash at 1, + disabled at 20 + snackbar «الحد الأقصى 20 قطعة») · «إضافة أصناف أخرى» → Menu tab · «الفاتورة» always open + points line + savings line · sticky footer: free delivery strip (R2) + «إتمام الطلب» with the total (= bill total, R8) · `CartPageBloc` (factory, `restartable` preview, 400 ms debounce) · loading = lines at once, bill skeleton, button without total (C4) · `priceerror` banner + retry · closed banner (`AppConfig` hours, existing helper) · offline: no banner, snackbar «لا يوجد اتصال بالإنترنت» + «إعادة المحاولة» on «إتمام الطلب» (K3) · alerts: price changed (old price struck) and sold-out meal part (faded, «إزالة», «تغيير الصاروخ» wired in 05) · «إتمام الطلب» per D2 · empty state R6b: 120 px pizza box drawing (new SVG asset), «تصفح القائمة», «الأكثر طلبا» row (K4 rule), offers line only when codes are live · cart tab aria «السلة 4 قطع» | 02 | 16 |
| 04 | `cart_discounts` | `feat/cart-discounts` | «الخصومات» card per `M5-15-Parts`: code collapsed «هل لديك كود خصم» → field «مثلا HIKA20» + «تطبيق» (`droppable`) → checking → applied chip + «خصم 50 ج.م» + «إزالة» · errors (not found + sub line, below min + «تبقى», expired with date, used) · applied then below min after a qty change (Q3) · another code → replaced + snackbar «تم استبدال الكود» · code from Offers («سيطبق في السلة») shows applied or its error on open · «تطبيق» offline → snackbar (K3) · balance: no switch at 0 (Q4), off by default, on → «سيخصم 17 ج.م من الإجمالي», below min disabled «يستخدم الرصيد بدءا من 15 ج.م», more than the items «سيخصم 60 ج.م ويتبقى 40 ج.م» (Q2) · switch state kept for the session only (D3) | 03 | 8 |
| 05 | `edit_from_cart` | `feat/cart-edit` | Line tap + «تعديل» (lines with choices only, R4) → Item page `M4-12-Edit` / Meal page `M4-13-Edit` prefilled from the line · «حفظ التعديل» → `ReplaceLine` → pop → merge snackbar when it joined another line (C1) · sold-out meal part «تغيير الصاروخ» → meal page edit with that slot open · removed item / meal → line shows removed, only «إزالة» · edit page error / not found states | 03 | 8 |
| 06 | `cross_sell` | `feat/cart-cross-sell` | «أضف إلى طلبك» row (no card, C3): flagged items, fixed price only, max 4, not in the cart, not sold out · + adds directly (gate not needed, already signed in) then stepper · no item left → no row | 02, 03 | 4 |
| 07 | `cart_redesign` | `feat/cart-redesign` | **Added 2026-12-19, runs right after 04.** Design round after the cart/03 phone run (review § Round 2, V2-V5): title-only header, «إفراغ السلة» in the last row of «طلبك», struck price = offer only and «كان 170 ج.م» for a changed price, no «وفرت» box, points coin. The empty cart (V1) is postponed | 04 | 5 |

**Total ≈ 52 tasks.** Main line 01 → 02 → 03. 04, 05, 06 run after 03 in any order (04 first: money path).

## Backend shape (draft, final in plan 01)

```
callable previewCart({ lines[], promoCode?, useBalance }) → {
  lines: [{ key, status, unitPrice, oldUnitPrice? , soldOutItemId? }],
  subtotal, code: { state, discount?, minOrder?, left?, endsAt? } | null,
  freeDelivery: { minOrder, left } | null,
  balance: { available, minUse, applied, left } | null,       // D3
  points: { points, value } | null,                            // null when paused (Q4)
  deliveryFee: null,                                           // E6 fills it; app shows «تحدد بعد اختيار المنطقة»
  savings, total }
config/loyalty  (server only)  pointsPaused · tiers [{ key, rate }] · pointsPerPound 20 · minBalanceUse 15
users/{uid}.balance  int, server written only (0 until E9)
promo_redemptions/{uid}_{code}  server only, written by E7 placeOrder
menu_items.showInCart  bool (seed: باكيت بطاطس · صوص تكساس · صوص شيدر · كانز)
```

## Decisions (user, 2026-12-18: all = (a))

- **D1 Delivery area before E6.** The area, fee and min order all need zones (E6).
  (a) E5 shows no area row: bill row «رسوم التوصيل» = «تحدد بعد اختيار المنطقة», total without delivery, no min order
  strip · E6 adds the area row, fee, min order strip and the area variants · (b) E5 builds a temporary area picker
  that E6 replaces. **Pick (a)**: nothing thrown away, the design already has this state (`noarea`, C2)
- **D2 «إتمام الطلب» before E7.** (a) runs the cart checks (offline snackbar, closed banner, preview not ready, sold-out
  lines) then pushes a placeholder `/checkout` page that E7 replaces (as the cart tab was a placeholder in E4) ·
  (b) hidden until E7. **Pick (a)**: the checks are E5 work and can be tried on the phone
- **D3 Balance and points before E9.** (a) build both now on the server: `users/{uid}.balance` (server written only,
  0 for real users until E9, dev seed gives a test account a balance) and `config/loyalty` (bronze rate for everyone,
  tiers in E9) · (b) hide the balance card and the points line until E9. **Pick (a)**: the design and Q2-Q4 are
  ready, E9 only adds earning, tiers and expiry
- **D4 Offline after a change.** The bill needs the server; offline the cart still changes (K3).
  (a) last preview kept on the device with the cart it priced: same cart → full bill from it · changed cart → bill
  shows «المجموع» from the line prices on the device, other rows wait for the connection, button total = that sum,
  preview runs again when back online · (b) changed cart offline → `priceerror` banner. **Pick (a)**: K3 says no
  banner offline

## Assumptions (user confirmed, 2026-12-18)

- A1 One callable `previewCart` for the bill and the code check («تطبيق» = preview with the code); no separate
  `validatePromo`. E7 `placeOrder` reuses the same pricing module, so cart and checkout never disagree
- A2 Preview runs on cart tab open, on each cart change (400 ms debounce, last one wins), on «تطبيق», on the balance
  switch and on «إعادة المحاولة». Not on every app start
- A3 Price changed: the line shows the new price with the old one struck and the alert until the cart tab is left;
  then the line keeps the new price (its snapshot is updated)
- A4 Sold-out lines stay in the cart, faded, left out of the bill; the customer removes them or edits the meal
- A5 Cart tab stays behind `requireAccount` (K1): no guest cart, no guest variant
- A6 No new packages: callable via `cloud_functions` (already in the architecture), drawing as an SVG asset

## Moved out of E5

- **E6:** area row, delivery fee, min order strip, out of range, fee changed, area closed, location (D1)
- **E7:** checkout page behind «إتمام الطلب» · `promo_redemptions` writes · min order on pickup (review C2)
- **E8:** «طلبك السابق» card in the empty cart (R6)
- **E9:** tiers, earning points, balance expiry (D3)

## Doc updates on approval (✓ done 2026-12-18)

- `00-roadmap.md` E5 row: min order → E6 · cross-sell, edit from cart, server preview, balance from `users.balance`
- `00-roadmap.md` E6 row: + cart area row, fee, min order strip, area variants
- `00-architecture.md` §5: `config/loyalty`, `promo_redemptions`, callable `previewCart`

## Review

`@code-reviewer` **opus** for every E5 sub-feature (money path). Phone run after 03, 04 and 05.
