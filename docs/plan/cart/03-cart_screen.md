# Cart / 03 — Cart screen

_Status: **approved** · 2026-12-18 · P1-P5 = (a) · assumptions S1-S16 confirmed (user)._

- **Goal:** the cart tab shows the real cart: lines with their choices, steppers, the full bill from `previewCart`,
  alerts (price changed, sold out), the free delivery strip, «إتمام الطلب» and the empty state.
- **Branch:** `feat/cart-screen` (from `develop`, after `cart/02` is merged)
- **API:** callable `previewCart` through `PreviewCart` / `LoadLastBill` (02) · `WatchMenu` · `WatchPromoCodes`
- **Design:** `M5-15-Cart` variants `noarea` (the base in E5, D1) · `alerts` · `closed` · `loading` · `offline` ·
  `priceerror` · `max` · `empty` · `cleared`
- **Out of scope:** «الخصومات» card, balance row (04) · «تعديل», line tap, «تغيير الصاروخ» (05) · «أضف إلى طلبك»
  (06) · area row, fee, min order strip (E6) · the real checkout (E7) · «طلبك السابق» (E8) · any `functions/` change
- **Decision points for the user:** resolved (P1-P5)

## Decisions (user, 2026-12-18: all = (a), P4 texts as listed)

- **P1 The bill while a change is being priced.** After each + or −, the server needs about a second.
  (a) the bill shows the skeleton and the button loses its total until the answer comes (review C4) · a cart that did
  not change since the last visit shows its saved bill at once, with no skeleton · (b) the old numbers stay until the
  new ones come. **My pick: (a)**: never a total that does not match the quantities on the screen
- **P2 Free delivery strip before the area is known.** The breakdown puts the strip in 03, but the `noarea` design
  draws none, and every E5 cart has no area. (a) show it: «تبقى 75 ج.م للتوصيل المجاني», and once reached «التوصيل
  مجاني لهذا الطلب» with «مجانا» in the fee row · (b) no strip until E6. **My pick: (a)**: the Offers page already
  promises it to everybody, and it makes the order bigger. E6 hides it for an address out of range
- **P3 A tap on «إتمام الطلب».** (a) the table below · (b) also block the tap while a sold-out line is in the cart.
  **My pick: (a)**: the alert already says the line is not counted (A4)

  | State | Result |
  |---|---|
  | bill ready | opens `/checkout` (placeholder until E7) |
  | bill being priced | the button shows its spinner, then does what the answer says |
  | offline | snackbar «لا يوجد اتصال بالإنترنت» + «إعادة المحاولة» (runs the tap again) |
  | `priceerror` | opens `/checkout`: the banner says prices may change there, and E7 prices again |
  | closed | opens `/checkout`: «يمكن الطلب لوقت لاحق» |
  | every line sold out or removed | the button is disabled, with a reason under it (P4) |

- **P4 Texts the design does not have.** Same look as the designed alerts, new text only. **My pick:**

  | Case | Text |
  |---|---|
  | item sold out | «نفد هذا الصنف اليوم ولن يحسب في الطلب» + «إزالة» |
  | whole meal sold out | «نفدت هذه الوجبة اليوم ولن تحسب في الطلب» + «إزالة» |
  | item or choice gone from the menu (01 P1) | «لم يعد هذا الاختيار متاحا ولن يحسب في الطلب» + «إزالة» |
  | more than one price changed | one alert: «تغيرت أسعار 3 أصناف في السلة» (old prices struck on the lines) |
  | nothing left to order | under the disabled button: «لا توجد أصناف متاحة في السلة» |
  | the saved cart cannot be read | full screen: «تعذر تحميل السلة» + «إعادة المحاولة» |

- **P5 The main button layout.** Review C6 wants «إتمام الطلب» at the start and the total at the end. The built
  `HikaButton` centers both together, on the item and meal pages too (accepted in menu W8), while all three designs
  draw them apart. (a) change the core button: the three screens match their designs · (b) keep it centered
  everywhere. **My pick: (a)**: a small change in one file, one look everywhere

## Assumptions (user confirmed, 2026-12-18)

**Pricing**
- S1 Two blocs, both factories: `CartPageBloc` = bill, pricing state, checkout tap · `CartMenuBloc` = live menu and
  codes (photos, choice names, best sellers, offers line). The lines always come from the global `CartBloc`
- S2 «Cart tab open» = the page is the visible one (`TickerMode.valuesOf(context).enabled`: go_router turns it off for
  a hidden tab, the navigator for a page under another one). Cart changes while hidden price nothing (A2); opening
  prices at once, a change waits 400 ms, the last one wins
- S3 Back online while the cart is open → prices again (D4). Online / offline comes from the global
  `ConnectivityBloc`, sent by the page: a known offline skips the call
- S4 A `NetworkFailure` or a known offline = offline (no banner, K3) · any other failure = `priceerror` banner
- S5 A `LocalBill` (D4) shows «المجموع», «رسوم التوصيل» and «الإجمالي» (= the sum) only
- S6 While pricing, the line alerts and the faded lines stay as the last answer said, so nothing blinks
- S7 Leaving the cart (another tab, or a page opened over it) sends `CartPricesAccepted` with the changed prices
  (A3). The price alert is gone on the next visit

**Lines**
- S8 The price on a line = unit price × quantity (design: 2 × 30 = 60); the alert names the unit prices
- S9 Choices line: size (only when the item has more than one) · flavors («رانش 2») · add-ons · for a meal its picks
  with their size, joined with «و». Names come from the live menu; a name that is not found is left out
- S10 The note is not shown on the line (not in the design); 05 shows it on the edit page
- S11 Alert names: «أصبح سعر بيتزا سجق متوسط 180 ج.م بدلا من 170 ج.م» (item name + size as the menu writes them; the
  sample's «بيتزا السجق المتوسطة» cannot be built from data) · «نفد صاروخ جمبري اليوم ولن تحسب الوجبة في الطلب»
- S12 «الحد الأقصى 20 قطعة» replaces «الحد الأقصى 20 من نفس الصنف» everywhere (one rule, one text, review C5)

**Page**
- S13 The closed banner is the Menu one in the cart's neutral colors
- S14 The offers line in the empty state shows while any offer runs (a code or a discounted item); the best sellers
  row reuses the Menu card (K4), so cards are 132 wide, not the 120 drawn
- S15 Snackbars stay where the shell shows them (over the bottom nav), not above the footer as drawn. They do not
  cover «إتمام الطلب»
- S16 A session lost while on the cart tab shows the empty state (known issue, auth 08 #5: the guest state of tabs is
  decided in E7 / E10) · no new package

## Texts (ARB, `app_ar.arb` + `app_en.arb` + `flutter gen-l10n` in the task that uses them)

`cartClear` إفراغ السلة · `cartYourOrder` طلبك · `cartAddMore` إضافة أصناف أخرى · `cartBill` الفاتورة · `cartSubtotal`
المجموع · `cartCodeDiscount` خصم الكود · `cartDeliveryFee` رسوم التوصيل · `cartDeliveryFeeLater` تحدد بعد اختيار
المنطقة · `cartDeliveryFree` مجانا · `cartTotal` الإجمالي · `cartPoints` «ستضاف 260 نقطة بقيمة 13 ج.م إلى رصيدك بعد
التوصيل» (plural: 3-10 «نقاط») · `cartSavings` «وفرت 50 ج.م في هذا الطلب» · `cartFreeDeliveryLeft` «تبقى 75 ج.م للتوصيل
المجاني» · `cartFreeDeliveryReached` التوصيل مجاني لهذا الطلب · `cartCheckout` إتمام الطلب · `cartLoadingLabel` جار تحميل
السلة · `cartPriceErrorTitle` تعذر تحديث الأسعار · `cartPriceErrorMessage` الأسعار المعروضة من آخر تحديث وقد تتغير عند
إتمام الطلب · `cartPriceChanged` · `cartMealPartOut` · `cartRemoveLine` إزالة · `cartEmptyTitle` السلة فارغة ·
`cartEmptyMessage` اختر من القائمة وابدأ طلبك · `cartEmptyAction` تصفح القائمة · `cartEmptyOffers` تصفح العروض وأكواد
الخصم · the P4 texts. Reused: `retry`, `offlineTitle`, `menuSectionBestSellers`, `menuClosed*`, `menuQtyInCart`,
`menuMealComponentsJoin`, `mealPickWithSize`, `itemFlavorCount`.

## State shape

```
CartPageState   cart (the one priced) · pricing: CartPricing { idle, pricing, ready, offline, failed }
                bill: CartBill? (null = skeleton) · statuses: key → LineStatus (kept while pricing, S6)
                checkoutPending · outcome: CheckoutOutcome? { open, offline } with a growing seq
CartPageEvent   sealed CartPricingEvent: CartPageOpened(uid, cart, online) · CartPageCartChanged(uid, cart) ·
                CartPageOnlineChanged(online) · CartPageRetried     → one restartable handler
                CartCheckoutTapped                                  → droppable
CartMenuState   menu? · bestSellers · hasOffers
```

The page uses `bill` only when `state.cart` equals the `CartBloc` cart; else it shows the skeleton.

---

## 01 — Line details

- **Layer:** domain
- **Goal:** the photo and the choice names of a cart line from the live menu (S9).
- **Touch:** create `lib/features/cart/domain/utils/line_details.dart`: `LineDetails lineDetails(CartLine line,
  Menu? menu)` = `({String? imageUrl, SizeKey? size, List<({String name, int count})> flavors, List<String> addons,
  List<({String name, SizeKey? size})> picks})` · create `test/features/cart/domain/utils/line_details_test.dart`
- **Do NOT touch:** `cart_line.dart`, the menu entities
- **Done when:** tests: sized item · one-size item → no size · flavors with counts in menu order · add-ons in menu
  order · meal picks in slot order with sizes · unknown add-on / flavor / pick left out · item gone · `null` menu →
  size only, no photo · analyze clean · tests pass · no `package:flutter` import
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 15 tests. A meal pick always keeps its size (as on the meal page); the «more than one size» rule is for item
  lines. Item gone or `null` menu → the size stays as saved. The record holds lists, so it has no value equality: do
  not select on it.

## 02 — Core button and stepper

- **Layer:** presentation (core)
- **Goal:** the button layout of P5 and a + that looks off but still answers (C5).
- **Touch:** `lib/core/widgets/hika_button.dart` (`primary` with a `price`: label at the start, price at the end ·
  new `priceLoading`: label at the start, no price, so it does not jump · screen readers still hear
  `buttonWithPrice`) · `lib/core/widgets/qty_stepper.dart` (`QtyStepper.compact` + `onMaxTap`: used when
  `onIncrement` is null, + drawn in `textDisabled`) · `lib/core/dev/design_gallery/control_sections.dart` · tests
  mirrored, `test/features/menu/presentation/widgets/item_bottom_bar_test.dart` (finders only)
- **Do NOT touch:** other variants, `QtyStepper.large`, `item_bottom_bar.dart`
- **Done when:** tests: label at the start and price at the end in RTL · `priceLoading` keeps the label in place ·
  no price → centered as today · long label at 130 % wraps, no overflow · one semantics label · `onMaxTap` fires, and
  without it + stays disabled · analyze clean · all tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 11 tests. Side padding with a price = 14 for all three pages (the designs draw 14, 14 and 20), gap at least 6, so
  «إضافة إلى السلة» + 3 digits fit one line at 360 wide; 4 digits wrap there (no overflow). To see in task 16.

## 03 — `CartPageBloc`: pricing

- **Layer:** presentation
- **Goal:** the bill of the open cart, always for the right cart (P1, S2-S6).
- **Touch:** create `lib/features/cart/presentation/bloc/cart_page_{bloc,event,state}.dart` (`PreviewCart`,
  `LoadLastBill`, debounce `Duration` injected, 400 ms by default; `useBalance` is `false` until 04) · create
  `test/features/cart/presentation/bloc/cart_page_bloc_test.dart`
- **Do NOT touch:** `cart_bloc.dart`
- **Done when:** tests: open with no saved bill → skeleton, then ready · open with a `FullBill` of the same cart →
  shown while pricing · cart changed → skeleton, one call after 400 ms · 3 quick changes → one call with the last cart
  · an older answer never shows · empty cart → idle, no call (02 C1) · known offline → no call, `LoadLastBill` result
  · `NetworkFailure` → offline · `ServerFailure` → failed with the last bill · back online → prices again, only when
  open and not ready · retry from failed · statuses kept while pricing, dropped with their line · `null` uid → idle ·
  analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 37 tests. While pricing only a `FullBill` is shown, a `LocalBill` goes back to the skeleton. Statuses come from the
  bill: on a `LocalBill` the price alerts go and the sold-out lines stay. Offline while `ready` keeps the bill. The
  debounce timer can live 400 ms after the bloc closes: router tests (15) may need one more pump.

## 04 — `CartPageBloc`: checkout tap

- **Layer:** presentation
- **Goal:** the P3 table.
- **Touch:** the three `cart_page_*` files and their test from 03
- **Do NOT touch:** the pricing handlers' behavior (the 03 tests pass unchanged)
- **Done when:** tests, one per row of the table: ready → `open` · pricing → `checkoutPending`, then `open` / `offline`
  by the answer · offline → prices again first, still offline → `offline` · failed → `open` · no billed line → nothing
  · second tap while pending ignored · a cart change while pending cancels it · same outcome twice = two states (seq) ·
  analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 25 tests. `CartPageState.nothingToOrder` says no line is billed (footer, 10). A pending tap whose answer bills no
  line ends with no outcome. An `open` can arrive while the cart is hidden: the page must ignore it then (14). An
  offline tap can show the skeleton for a moment before the snackbar: to see in task 16.

## 05 — `CartMenuBloc`

- **Layer:** presentation
- **Goal:** menu data for the lines and the empty state (S1, S14).
- **Touch:** create `lib/features/cart/presentation/bloc/cart_menu_{bloc,event,state}.dart` (`WatchMenu`,
  `WatchPromoCodes`, injected clock; `LiveSource`, `bestSellersOf`, `buildOffers`) · create its test
- **Do NOT touch:** `OffersBloc`, `MenuBloc`, the utils
- **Done when:** tests: menu → best sellers without sold out · live change updates · menu failure → no row, no error
  (photos fall back to the placeholder) · `hasOffers` with a running code, a discounted item, only an ended code, none
  · codes failure → items only · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 17 tests. A failure after good data keeps it. `hasOffers` has no timer: an offer that ends while the cart stays open
  keeps the line until the next change. It counts a sold-out discounted item, like the Offers page.

## 06 — Shared menu widgets

- **Layer:** presentation (menu, shell)
- **Goal:** reuse the Menu parts in the cart (S12-S14).
- **Touch:** create `lib/features/menu/presentation/widgets/best_sellers_row.dart` (moved out of `menu_page.dart`, same
  look) · `menu_page.dart` (uses it) · `closed_banner.dart` (`tone`, default `info`) · `meal_pick_labels.dart` +
  `item_size_picker.dart` (one shared `sizeName(l10n, SizeKey)` in place of two switches) · ARB: `cartQtyCapped` new
  text, `navCartItems` plurals («السلة قطعة واحدة» «السلة قطعتان» «السلة 4 قطع» «السلة 22 قطعة») · tests of these files +
  `shell_page_test.dart`, `hika_bottom_nav_test.dart` (texts only)
- **Do NOT touch:** the Menu page look, `BestSellerCard`, `ItemAddButton`
- **Done when:** Menu page tests pass unchanged · banner in both tones · cart tab label for 0, 1, 2, 4, 22 · analyze
  clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 15 tests. `BestSellersRow` takes `onOpen` (11 passes it). 100 reads «السلة 100 قطعة». The `closed` design draws the
  banner line in `textSecondary`, `InlineAlert` draws it in `textPrimary`: left as is, for the user in task 16. The
  banner keeps the Menu's outer padding: 13 sets the cart's spacing.

## 07 — Cart line

- **Layer:** presentation
- **Goal:** one line of «طلبك» (design `noarea`, `alerts`, `max`).
- **Touch:** create `lib/features/cart/presentation/widgets/cart_line_row.dart` (64 photo or placeholder, name, choices,
  price, `QtyStepper.compact`, bottom border) · create `lib/features/cart/presentation/line_choices_text.dart` · test
  files mirrored
- **Do NOT touch:** the bloc files; no «تعديل» and no tap on the line (05)
- **Done when:** tests: choices «متوسط وبطاطس بالجبن», a meal, flavors «رانش 2», none → no line · price × qty · price
  changed → old price struck, spoken «بدلا من» · sold out / part out / removed → price in `textDisabled` · trash at 1 ·
  + at 20 looks off and calls `onMaxTap` · stepper group label has the name · 130 % font at 360 wide, no overflow ·
  analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 27 tests. Added an optional `alert` slot: the design draws the alert box inside the line's border. Only a price
  change shows the live price, with the old one struck; the other statuses keep the line's own. A flavor always shows its
  count («باربكيو 1»). No photo at 64: the name's second line is cut (core widget) → asked in task 16.

## 08 — Alerts

- **Layer:** presentation
- **Goal:** what changed, said in the right place (P4, S11).
- **Touch:** create `lib/features/cart/presentation/widgets/cart_line_alert.dart` (warning box under a line, «إزالة») ·
  `cart_price_alert.dart` (`InlineAlert` neutral, one or many) · `cart_price_error.dart` (`InlineAlert` error + retry) ·
  ARB · tests mirrored
- **Do NOT touch:** `InlineAlert`; no «تغيير الصاروخ» (05)
- **Done when:** tests: each P4 text · part out with the item name, and «نفد صنف من هذه الوجبة اليوم ولن تحسب في الطلب»
  when the menu does not know it · one change names the line and both prices · 2, 3 and 11 changes in the right plural
  · ok lines → nothing · «إزالة» and retry call back · live region · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 31 tests. Wording added in the same sentence: 2 «صنفين», 11+ «11 صنفا», 100+ «100 صنف» (asked in task 16). The count
  is of cart lines. 13 passes `CartLineAlert` only when the status is not billed, else the row adds its alert gap.

## 09 — Bill card

- **Layer:** presentation
- **Goal:** «الفاتورة» in every state (P1, P2, S5).
- **Touch:** create `lib/features/cart/presentation/widgets/cart_bill_card.dart` (rows, total, points, savings box) ·
  `cart_bill_skeleton.dart` (label `cartLoadingLabel`) · `lib/core/utils/formatters.dart` (`moneyOff(50)` → «−50 ج.م»,
  the minus kept on the left of the number in RTL) · ARB · tests mirrored
- **Do NOT touch:** `money()`; no balance row (04)
- **Done when:** tests: full bill 445 / −50 / fee later / 395 · no code or a code not applied → no code row · free
  delivery reached → «مجانا» · points and savings lines only when there · points plurals (5, 20, 260) · `LocalBill` →
  3 rows · total equals the preview's total · 130 % font, no overflow · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 30 tests. A `LocalBill` says «تحدد بعد اختيار المنطقة» for the fee. A code that takes 0 off has no row. A known fee
  shows as an amount (server sends none yet). The star icon stands for the coins of the design (asked in task 16). The
  card has no title and no margin: 13 adds «الفاتورة».

## 10 — Footer

- **Layer:** presentation
- **Goal:** the strip and the main button over the bottom nav (R2, R8, P2, P5).
- **Touch:** create `lib/features/cart/presentation/widgets/cart_footer.dart` (`FooterStrip` → text + 4 px bar ·
  `HikaButton.primary` large with the total) · ARB · test mirrored
- **Do NOT touch:** `HikaButton`
- **Done when:** tests: left → text + bar at `progress` · reached → green text and a full green bar · `NoStrip`, a
  `LocalBill` or the skeleton → no strip · no bill → `priceLoading` · pending → spinner, no second tap · nothing to
  order → disabled + reason · button total = bill total · 130 % font · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 21 tests. The button keeps the bill total when nothing can be ordered («0 ج.م», R8). Min order strip: nothing (E6).
  The strip uses the app's scooter icon, the design a truck. It hides while pricing, so the footer height moves (asked
  in task 16).

## 11 — Empty state

- **Layer:** presentation
- **Goal:** the redesigned empty cart (R6b) without the previous order card (E8).
- **Touch:** create `assets/illustrations/ill_empty_pizza_box.svg` (the 120 × 96 drawing inside `M5-15-Cart`, variant
  `empty`, copied as is) · `lib/core/widgets/hika_illustration.dart` (`emptyPizzaBox`) · create
  `lib/features/cart/presentation/widgets/cart_empty_view.dart` · ARB · tests mirrored
- **Do NOT touch:** `EmptyState` (other layout), `ill_empty_cart.svg`
- **Done when:** tests: drawing, title, line, button · best sellers row with its title only when there are items · + on
  a sized item opens the item page, on a simple one adds it · offers line only with `hasOffers` → `/offers` · button →
  Menu tab · 360 × 640 scrolls, no overflow · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 13 tests. `HikaIllustrations` got an `aspectRatio` (default 1): the drawing is 120 x 96. The view only reports taps,
  13 wires the routes. «تصفح القائمة» has the core 16 side padding, the design draws 24.

## 12 — `CartBloc`: read the cart again

- **Layer:** presentation
- **Goal:** a cart that could not be read is never shown as empty (P4, last row).
- **Touch:** `lib/features/cart/presentation/bloc/cart_event.dart` (`CartReloaded`) · `cart_bloc.dart` ·
  `test/features/cart/presentation/bloc/cart_bloc_test.dart`
- **Do NOT touch:** the other events
- **Done when:** tests: failed load, then reload works → the cart, `loadFailed` off · fails again → still
  `loadFailed`, as a new state (the page shows the retry was tried) · not failed, or no uid → nothing · analyze clean ·
  tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 6 tests. A failed retry sends the existing `CartSaveFailedNotice`, so the shell also shows «تعذر تحديث السلة». No
  «reading» state: the error screen stays until the answer.

## 13 — Cart page

- **Layer:** presentation
- **Goal:** the parts of 06-11 as one page, for every state.
- **Touch:** create `lib/features/cart/presentation/pages/cart_page.dart`: header (`h1`, 56, «إفراغ السلة» only with
  lines → `CartCleared`) · scroll: closed banner, price error, price alert, «طلبك» card (lines + «إضافة أصناف أخرى» →
  Menu tab), «الفاتورة» · footer · or the empty view · or the load error · ARB · create
  `test/features/cart/presentation/pages/cart_page_test.dart`
- **Do NOT touch:** the router, DI, the widgets of 07-11 (a bug found → own commit, say so in `Result:`)
- **Done when:** tests: each state of the design list above · a bill of another cart → skeleton · + − trash and
  «إزالة» send `CartLineQtyChanged` · + at 20 → snackbar «الحد الأقصى 20 قطعة» · clear sends `CartCleared` · retry ·
  load failed → error with retry, not empty · only the changed line rebuilds on a quantity change · analyze clean ·
  tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 36 tests. `CartLineQtyChanged` sends no capped notice, so the page shows the «الحد الأقصى 20 قطعة» snackbar. The load
  error uses `ErrorFullScreen` with its default second line (asked in task 16). 14 sends the `CartPage*` events, 15 adds
  `CartMenuStarted`. «إزالة» in `CartLineAlert` sat 12 too far in: fixed in its own commit.

## 14 — Page life and checkout

- **Layer:** presentation
- **Goal:** open, leave, connection and the checkout result (S2, S3, S7, P3).
- **Touch:** `cart_page.dart` (visibility from `TickerMode`, listeners on `CartBloc`, `ConnectivityBloc` and
  `CartPageBloc`) · `cart_page_test.dart`
- **Do NOT touch:** `CartPageBloc`, `ShellPage`
- **Done when:** tests: shown → `CartPageOpened` once · hidden → cart changes send nothing · shown again → opened with
  the current cart · hidden with changed prices → `CartPricesAccepted` once, with none → nothing · connection change
  sent while visible only · `open` → `/checkout` · `offline` → snackbar, «إعادة المحاولة» sends the tap again ·
  analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 30 tests. Added `AppRoutes.checkout` (route in 15). Closing the page while visible counts as leaving. Only lines still
  at the old price are accepted. Connection not known yet = online. A pending checkout tap survives leaving and coming
  back; an answer that arrives while hidden is dropped.

## 15 — Wiring

- **Layer:** wiring
- **Goal:** the cart tab opens the real page.
- **Touch:** `lib/core/router/app_router.dart` (cart tab with both blocs · `/checkout` pushed over the shell with
  `pageBuilder: MaterialPage(key: state.pageKey, …)` → `PlaceholderTabPage`, title «إتمام الطلب») · `app_routes.dart` ·
  `lib/core/di/injection.dart` (both blocs, `registerFactory`) · `test/core/router/app_router_test.dart`,
  `test/core/di/injection_test.dart`
- **Do NOT touch:** other routes
- **Done when:** tests with the real router: cart tab shows `CartPage` · another tab and back → one more preview · a
  page pushed over the cart and back → one more preview (pins S2 to go_router's behavior) · `/checkout` opens with a
  back button · DI resolves · analyze clean · all tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 9 tests, with the real router: one more preview per visit, as S2 says. `CartMenuBloc` only watches: the menu and codes
  syncs are started at app start and by Home, Offers and Menu.

## 16 — Phone run

- **Layer:** check
- **Goal:** the cart on a real phone against `hika-dev`.
- **Steps (check list for the user):** add a pizza with a size and add-ons, a meal, a sauce → cart tab: lines, choices,
  bill · + and − fast → one skeleton, then the right total · trash at 1 · 20 pieces → + off, snackbar · «إفراغ السلة» →
  «تراجع» brings it back · a code from Offers → discount row · airplane mode: change a quantity → «المجموع» only, no
  banner, «إتمام الطلب» → snackbar; back online → full bill · Claude changes a price and marks an item sold out on
  `hika-dev` → alerts; leave the tab and come back → price alert gone; then Claude puts both back · empty cart: drawing,
  best sellers, offers line · biggest font · «إتمام الطلب» → placeholder page
- **Do NOT touch:** prod
- **Done when:** the user says «تمام»
- **Model:** Opus
- **Owner:** Shared
- **Status:** done
- **Result:** «تمام» on 2026-12-19, after a fix round. Changed by the user from the plan: the cart is priced in the
  background after a change from any page (A2 / S2, one `CartPageBloc` for the app) · the strip stays while pricing (P2) ·
  an item on offer shows its old price struck · no closed banner (S13). The live alerts step (`hika-dev`) was not run.

---

**Order:** 01 → 02 → … → 15 → `@code-reviewer` opus → PR → 16 (phone run) → «تمام» → merge. No `hika-dev` deploy (no
backend change).
16 tasks, as the breakdown said.
