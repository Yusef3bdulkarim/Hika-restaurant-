# Cart / 04 — Cart discounts

_Status: **approved** · 2026-12-18 · P1-P4 = (a) · assumptions T1-T14 confirmed (user)._

- **Goal:** the «الخصومات» card in the cart: one discount code (type, check, apply, remove, every error) and the
  balance switch, with the balance row in the bill.
- **Branch:** `feat/cart-discounts` (from `develop`, after `cart/03` is merged)
- **API:** callable `previewCart` through `PreviewCart` (02) with `promoCode` and `useBalance`. No new call (A1)
- **Design:** `M5-15-Parts` (code and balance boards) · `M5-15-Cart` variants `noarea`, `codewrong`, `loading`, `offline`
- **Out of scope:** edit from cart (05) · cross-sell (06) · fee, min order (E6) · writing `promo_redemptions`, code and
  balance in the order (E7) · earning and expiry of the balance (E9) · the Offers page · any `functions/` change
- **Decision points for the user:** resolved (P1-P4)

## Decisions (user, 2026-12-18: all = (a))

- **P1 A typed code below its min.** The design draws it in the field with «تطبيق» still there; a code that was
  applied and then dropped below stays as a chip (Q3). (a) one behavior for both: the code is kept on the cart as a
  chip with «يطبق HIKA20 على الطلبات من 200 ج.م» + «تبقى 35 ج.م», and the discount comes by itself when the items reach
  200 · (b) as drawn: the typed code stays in the field, the customer taps «تطبيق» again after adding items.
  **My pick: (a)**: no second tap, and a code from Offers acts the same way
- **P2 A refused code (not found, expired, used).** It can be typed, or come unchecked from Offers. (a) the field shows
  it in red with its reason while the cart is open; leaving the cart drops it, and the next visit starts with «هل لديك
  كود خصم» · (b) it stays in red on every visit until another code is typed. **My pick: (a)**: same as the price alert
  (A3), and Offers stops saying «سيطبق في السلة» for a dead code
- **P3 Offline.** K3 covers «تطبيق» only. **My pick: (a)** = the table · (b) the switch and «إزالة» are off too

  | Action offline | Result |
  |---|---|
  | «تطبيق» | snackbar «لا يوجد اتصال بالإنترنت» + «إعادة المحاولة», the text stays in the field |
  | balance switch | same snackbar, the switch does not move |
  | «إزالة» | works: the code is on the device |
  | a code not checked yet, or a cart changed offline | the chip with no amount + «إزالة»; checked when back online |

- **P4 The field look.** The board draws the label over the field and «مثلا HIKA20» inside it. Every built field has
  its label inside, floating onto the border on focus. (a) the app's field: «كود الخصم» floats, «مثلا HIKA20» shows
  once it is focused · (b) a special field as drawn, for this card only. **My pick: (a)**: one field look in the app

## Assumptions (user confirmed, 2026-12-18)

**Code**
- T1 «تطبيق» saves the code on the cart, and the page prices the cart at once (no 400 ms wait for a code change).
  There is no separate check, so a quantity change in the middle cannot mix two answers
- T2 The field takes English letters and digits only, turned to capitals, 20 at most. Other characters are not
  typed. «تطبيق» or the keyboard's done on an empty field only focuses it
- T3 Collapsed by default. Opening it focuses the field. While checking: the field is read-only and the button shows its
  spinner. Applied or below min → the chip. «إزالة» → collapsed again, no undo
- T4 The red border and the reason go away when the text is edited. The last day comes from `lastDayOf` (as on the
  Offers tickets), so a code that ends at midnight names the right day
- T5 «تم استبدال الكود السابق» (the text already built) shows only when a code from Offers replaces another one. A code
  typed here never replaces a working one: the field is not there while a chip is
- T6 An applied code worth 0 ج.م (every line sold out) shows the chip with no amount
- T7 The network fails after «تطبيق» was tapped (the phone thought it was online): the code is kept, the chip has no
  amount, and the same snackbar shows

**Balance**
- T8 The switch is off by default and is kept while the app is open. A closed app or another account → off (D3)
- T9 The switch moves at once and the bill is priced again at once. Below the min, or when the server says the balance
  is 0: shown off
- T10 Sub line: off, or the answer is not here yet → «رصيدك 17 ج.م» · on and all of it used → «سيخصم 17 ج.م من الإجمالي» ·
  on and some left → «رصيدك 100 ج.م» + «سيخصم 60 ج.م ويتبقى 40 ج.م» · below min → «رصيدك 12 ج.م» + «يستخدم الرصيد بدءا من
  15 ج.م»
- T11 No balance row until the first answer says there is a balance (Q4). With it hidden the card holds the code only

**Page**
- T12 While pricing, the card keeps the last answer (design `loading`, 03 S6). With a `LocalBill` (03 S5) it shows no
  amounts: no «خصم», no «تبقى», no «سيخصم»
- T13 The footer hides while the code field is focused: with the keyboard open, footer + bottom nav would leave about
  100 px for the page on a small phone
- T14 E7 reads the code from the cart and `useBalance` from `CartPageBloc` · no new package · no DI change

## Texts (ARB, `app_ar.arb` + `app_en.arb` + `flutter gen-l10n` in the task that uses them)

`cartDiscounts` الخصومات · `cartHaveCode` هل لديك كود خصم · `cartCodeLabel` كود الخصم · `cartCodeExample` مثلا HIKA20 ·
`cartCodeApply` تطبيق · `cartCodeRemove` «إزالة الكود HIKA20» (screen reader) · `cartCodeBelowMin` «يطبق HIKA20 على الطلبات
من 200 ج.م» · `cartCodeLeft` «تبقى 35 ج.م» · `cartCodeNotFound` هذا الكود غير موجود · `cartCodeNotFoundHint` لا فرق بين الحروف
الكبيرة والصغيرة · `cartCodeExpired` «انتهت صلاحية هذا الكود يوم 15 أكتوبر» · `cartCodeUsed` سبق استخدام هذا الكود على حسابك ·
`cartUseBalance` استخدام الرصيد · `cartBalanceYours` «رصيدك 17 ج.م» · `cartBalanceMin` «يستخدم الرصيد بدءا من 15 ج.م» ·
`cartBalanceOff` «سيخصم 17 ج.م من الإجمالي» · `cartBalancePart` «سيخصم 60 ج.م ويتبقى 40 ج.م» · `cartBalanceRow` الرصيد.
Reused: `offerAmountOff` «خصم 50 ج.م», `cartRemoveLine` إزالة, `cartPromoReplaced`, `offlineTitle`, `retry`.

## What the code part shows

```
cart.promoCode null                        collapsed, or the open field (local state of the widget)
set, answer not here yet:  field open      field + spinner (checking)
                           field closed    chip, no amount (from Offers, or offline)
CodeApplied(discount)                      chip + «خصم 50 ج.م»
CodeBelowMin(minOrder, left)               chip + warning text (P1)
CodeNotFound / CodeExpired / CodeUsed      field with the code in it, red + reason (P2)
```

An answer counts only for the code it priced: `CartPageState` keeps the last answer with its cart, and a different
`promoCode` on the `CartBloc` cart means «not here yet».

---

## 01 — `CartPageBloc`: balance and last answer

- **Layer:** presentation
- **Goal:** the switch state, and the code and balance of the last answer (T1, T8, T9, T12).
- **Touch:** `lib/features/cart/presentation/bloc/cart_page_{bloc,event,state}.dart`: `CartBalanceToggled(bool
  useBalance)` as a `CartPricingEvent` (restartable, no wait) · state `useBalance` · `answer` (the priced cart, its
  `useBalance`, `CodeState?`, `BalanceState?`), kept while pricing, offline and failed · `CodeState? codeOf(Cart cart)`
  (null when the code differs from the answer's) · `PreviewCart` and `LoadLastBill` get the real `useBalance` · a
  change of the code prices with no debounce · `test/features/cart/presentation/bloc/cart_page_bloc_test.dart`
- **Do NOT touch:** `CartBloc`, the checkout handler; the 03 tests pass unchanged
- **Done when:** tests: toggle → one call at once with `useBalance: true` · toggle twice fast → the last one wins · a
  quantity change keeps the switch · a code set or removed → a call with no wait · quantity change → still 400 ms ·
  `codeOf` with the same code, another code, no code · the answer kept while pricing and after a failure · another uid →
  switch off and no answer · empty cart → no answer · toggle on an empty cart → no call · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 37 tests, full suite 3919. `answer` (`CartAnswer`) is not in `CartPageState.props`: the 03 tests compare whole states
  and stay unchanged. A toggle drops the old bill and a pending checkout tap, as a cart change does. The first background
  change of a stored cart that has a code is priced with no wait.

## 02 — `CartBloc`: no false «replaced»

- **Layer:** presentation
- **Goal:** a code typed over a refused one does not say it replaced a code (T5).
- **Touch:** `lib/features/cart/presentation/bloc/cart_event.dart` (`CartPromoCodeSet(code, {bool announceReplaced =
  true})`, in `props`) · `cart_bloc.dart` · `test/features/cart/presentation/bloc/cart_bloc_test.dart`
- **Do NOT touch:** `use_promo_code.dart` (Offers keeps the default), the other events
- **Done when:** tests: `announceReplaced: false` over another code → new cart, no notice · a failed save still gives
  `CartSaveFailedNotice` · the existing promo tests pass unchanged · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 3 tests, full suite 3922. As planned.

## 03 — Core text field

- **Layer:** presentation (core)
- **Goal:** what the code field needs from `HikaTextField` (P4, T2).
- **Touch:** `lib/core/widgets/hika_text_field.dart` (`hintText`: shown once the label floats · `errorDetail`: a second
  line in `textSecondary` under the error · `focusNode`, `onSubmitted`, `readOnly`, `inputFormatters`,
  `textCapitalization`) · `hika_field_parts.dart` (the frame draws `errorDetail`, the decoration takes the hint) ·
  `lib/core/dev/design_gallery/input_sections.dart` · tests mirrored
- **Do NOT touch:** the password, multiline and phone fields
- **Done when:** tests: hint hidden at rest, shown on focus, gone with text · error + detail read as one live region ·
  detail without an error → not shown · read-only keeps the normal look and no keyboard · formatters and submit work ·
  the existing field tests pass unchanged · analyze clean · all tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 19 tests, full suite 3941. The hint is `textDisabled` as on the board (`HikaSearchField` uses `textSecondary`) and
  keeps the Arabic reading order on the left side of an `ltr` field. Two gallery samples added.

## 04 — Core switch row

- **Layer:** presentation (core)
- **Goal:** the second sub line of the balance (T10).
- **Touch:** `lib/core/widgets/hika_switch.dart` (`HikaSwitchRow.detail`; with `positive` and on, the green goes to the
  last line only) · `lib/core/dev/design_gallery/selection_sections.dart` · `test/core/widgets/hika_switch_test.dart`
- **Do NOT touch:** `HikaSwitch`
- **Done when:** tests: one line on → green, as today · two lines on → the first in `textSecondary`, the second green ·
  two lines disabled → both `textSecondary`, title `textDisabled` · read as one toggle with both lines · 130 % font, no
  overflow · the existing tests pass unchanged · analyze clean · all tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 10 tests, full suite 3951. Two gallery samples added; the older one-line disabled sample still has the joined text.
  The row keeps its 56 minimum: the 64 and the side padding of the board belong to the card (07, 08).

## 05 — Code chip

- **Layer:** presentation
- **Goal:** the code that is on the cart: applied, below min, not checked yet (P1, P3, T6, T12).
- **Touch:** create `lib/features/cart/presentation/widgets/cart_code_chip.dart` (offers icon, the code left to right on
  `positiveTint`, «خصم 50 ج.م», «إزالة»; under it the warning text with its icon) · ARB · test mirrored
- **Do NOT touch:** `code_ticket.dart`
- **Done when:** tests: applied with an amount · discount 0, or no answer → no amount · below min → both lines, live
  region · amounts off (`LocalBill`) → the chip only · «إزالة» calls back and is read as «إزالة الكود HIKA20» · a
  20-character code at 360 wide and 130 % font, no overflow · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 21 tests, full suite 3972. `HikaIcons.offers` stands for the coupon glyph of the board, which `HikaIcons` does not have.
  The amount goes under the code when both do not fit on one line (a long code, or 130 % font at 360 wide).

## 06 — Code part

- **Layer:** presentation
- **Goal:** collapsed, field, checking, refused, and when to show the chip (table above, T2-T4).
- **Touch:** create `lib/features/cart/presentation/widgets/cart_code_section.dart` (stateful: owns the controller, the
  focus node and «open»; takes the promo code, the `CodeState?`, `isPricing`, `showAmounts`, `onApply`, `onRemove`,
  `onFocusChanged`) · `lib/features/cart/presentation/code_input_formatter.dart` (letters and digits, capitals, 20) ·
  ARB · tests mirrored
- **Do NOT touch:** the bloc files, `CartCodeChip`
- **Done when:** tests, one per row of the table, and: tap on «هل لديك كود خصم» opens and focuses · `hika 20` typed or
  pasted → `HIKA20` · 21st character not taken · apply sends the code · empty → focus only, nothing sent · checking →
  spinner, a second tap ignored · refused code from Offers → field open with it in red · each reason text, with the
  day for expired (ends at midnight → the day before) · edit clears the red · code gone from the cart → collapsed and
  the text cleared · controllers disposed · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 95 tests, full suite 4067. «تطبيق» closes the keyboard, so the footer is back while checking. Once the chip shows, pricing
  again keeps it. Unlike the board: floating label (P4), and the reason is as wide as the field, so it wraps at 360 wide.

## 07 — Balance part and bill row

- **Layer:** presentation
- **Goal:** the switch texts (T9-T12) and «الرصيد −17 ج.م» in the bill.
- **Touch:** create `lib/features/cart/presentation/widgets/cart_balance_row.dart` (`HikaSwitchRow`, `positive`) ·
  `cart_bill_card.dart` (row after the delivery fee when `balance.applied > 0`, `moneyOff`) · ARB · tests mirrored
- **Do NOT touch:** the other bill rows, `cart_bill_skeleton.dart`
- **Done when:** tests: each line of T10 · answer priced with the other switch position → «رصيدك» only · amounts off →
  «رصيدك» only · below min → disabled and off, even when the switch was on · bill: 60 / −60, balance row after the fee,
  total from the preview · applied 0 → no row · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 31 tests, full suite 4098. With the switch on and only «رصيدك» shown (new price pending, `LocalBill`), that line is green:
  `HikaSwitchRow` paints its last line. To check on the phone.

## 08 — Discounts card on the page

- **Layer:** presentation
- **Goal:** the card between the lines and the bill, wired to both blocs (P2, P3, T7, T13).
- **Touch:** create `lib/features/cart/presentation/widgets/cart_discounts_card.dart` (title «الخصومات», one card, a thin
  line between the parts) · `lib/features/cart/presentation/pages/cart_page.dart` (apply → `CartPromoCodeSet(code,
  announceReplaced: false)` · remove → `CartPromoCodeSet(null)` · switch → `CartBalanceToggled` · known offline →
  snackbar, nothing sent · leaving with a refused code → `CartPromoCodeSet(null)` · footer hidden while the field is
  focused) · ARB · tests mirrored, `cart_page_test.dart`
- **Do NOT touch:** the router, DI, `CartPageBloc`, `ShellPage`
- **Done when:** tests: with and without a balance (no thin line) · empty cart → no card · apply, remove and the switch
  send their events · offline: «تطبيق» and the switch → snackbar, nothing sent, the text stays; «إعادة المحاولة» tries
  again; «إزالة» still sends · the network fails after «تطبيق» → chip and snackbar, once · leaving with each refused
  state → the code dropped once; with applied, below min or unchecked → kept · focus hides the footer, losing it
  brings it back · a quantity change does not rebuild the code field or lose its text · analyze clean · all tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 66 tests, full suite 4164. Closing the keyboard takes the focus off the code field, so the footer comes back after the
  Android back button. The network failure after «تطبيق» is told once; leaving the page first drops it.

## 09 — Phone run

- **Layer:** check
- **Goal:** codes and balance on a real phone against `hika-dev`.
- **Setup (Claude):** re-run `seed:offers --dev` (HIKA20 ends a day after each seed; same data as `develop`) ·
  `seed:test-user --uid <uid> --balance 100 --dev` (also marks FETEER15 as used)
- **Steps (check list for the user):** items over 200 → type `hika20` → capitals, spinner, chip and the discount row · go
  under 200 with − → warning and «تبقى», no discount; back over → it returns by itself · «إزالة» · a wrong code, OLD10
  (expired), FETEER15 (used) → each reason; leave the cart and come back → collapsed · «استخدام» in Offers with HIKA20 →
  already in the cart · the keyboard open: the field and its button are visible · balance on → the sub line, the bill
  row and the total; items under 100 → «ويتبقى»; off again · close and open the app → switch off · airplane mode:
  «تطبيق» and the switch → snackbar, «إزالة» works · Claude sets the balance to 12, then 0 → disabled switch, then no
  switch · biggest font
- **Do NOT touch:** prod
- **Done when:** the user says «تمام»
- **Model:** Opus
- **Owner:** Shared
- **Status:** done
- **Result:** the user okayed every step on the phone (RMX2001, 2026-12-19), with balance 12 and 0, a changed price and a sold out item
  set live on `hika-dev` and put back. Built as it is, no answer from the user: the offers icon for the coupon glyph, the green «رصيدك» line while pricing.

---

**Order:** 01 → 02 → … → 08 → `@code-reviewer` opus → PR → 09 (phone run) → «تمام» → merge. No `hika-dev` deploy (no
backend change).
9 tasks (breakdown said 8: the phone run is its own task).
