# Checkout and payment / 10 — By phone area while closed

_Status: **draft** · 2026-12-25 · P1-P6 decided (user) · assumptions C1-C10 and the E8 changes wait for the user's okay._

- **Goal:** an area with its fee by phone takes orders while the restaurant is closed. The order waits, and the restaurant calls the
  customer when it opens. Replaces the «restaurant closed» half of L8 (`00-design-review.md`).
- **Branch:** `feat/by-phone-while-closed` (from `develop`)
- **API:** `placeOrder` (same request, same answers) · the trigger `staffMessages`. `checkoutOptions` does not change
- **Out of scope:** the message at the opening (`orders/03`) · the order page and the Home card (`orders/06`, `orders/11`) · fixed fee
  areas, pickup and set times · the «No `checkoutOptions` call» change (Prep step 54) · anything on prod
- **Decision points for the user:** resolved (P1-P6)
- **Starts after:** `checkout_payment/09` is merged, and before `orders/01` (user, 2026-12-25)

## Decisions (user, 2026-12-25: P1, P2, P4 = (a), P3, P6 = (b), P5 follows P4)

- **P1 When it is taken** ✓ (a) (user, 2026-12-25): at any time the restaurant is closed, by its hours (from the last order to the
  opening) and by hand (`closedNow`) too. Closed by hand has no opening time, so nothing shown to the customer names an hour there
- **P2 What the customer sees** ✓ (a) (user, 2026-12-25): the design stays, only the texts change, no Claude Design round

  | Place | Closed by its hours | Closed by hand |
  |---|---|---|
  | checkout, time card, line 1 | «مغلق الآن ونفتح الساعة 11:00 ص» (as today) | «مغلق الآن» (as today) |
  | checkout, time card, line 2 | «يمكن إرسال الطلب الآن ويتصل بك المطعم بعد الفتح لتحديد رسوم التوصيل ووقت الوصول» | the same |
  | page 19, under «تم تسجيل طلبك» | «يتصل بك المطعم بعد الساعة 11:00 ص لتحديد رسوم التوصيل ووقت الوصول» | «يتصل بك المطعم بعد الفتح لتحديد رسوم التوصيل ووقت الوصول» |
  | the order page alert and the Home card (E8 06, 11) | as page 19 | as page 19 |

  «تأكيد الطلب» works, the payment stays cash only. The link «استلام من الفرع» leaves this card: the order is not blocked any more, and
  the choice is at the top of the page. «بعد الساعة 11:00 ص» stays true after the opening, so no page needs a clock for it.
- **P3 It closes or opens while the page is open** ✓ (b) (user, 2026-12-25), not Claude's pick: a by phone order is always taken on the
  first tap. Closed in between (page opened 2:25 ص, sent 2:32): it is taken as a waiting order, page 19 says the call comes after the
  opening. Opened in between (10:50 ص, sent 11:03): it is a normal by phone order. So `placeOrder` never answers `changed` for the
  time of a by phone order; the bill, the fee and the transfer are still compared (L5)
- **P4 The staff group** ✓ (a) (user, 2026-12-25): a silent card at night, one message with sound at the opening
  - The card of a waiting order comes silent. Its second line: «اتصل بالعميل بعد الفتح الساعة 11:00 ص لتحديد الرسوم», closed by hand
    «اتصل بالعميل بعد الفتح لتحديد الرسوم»
  - At the opening, one message with sound lists every order still waiting for its call, oldest first:

    ```
    طلبات مستنية المكالمة 2
    1021 · 2:40 ص · أحمد · 0112 345 6789 · قرية د
    1022 · 4:05 ص · سارة · 0100 123 4567 · قرية د
    ```

  - Closed by hand: the message comes when the admin takes `closedNow` off inside the opening hours; taken off outside them, it comes
    with the next opening
  - Built in two parts: the card here, the message in `orders/03` (its every minute job), a plan change there
- **P5 The order of the calls** ✓ follows from P4: the list is in the order they were sent and comes at the opening, before the new
  orders. The app cannot force who is called first
- **P6 A set time order sent at night from a fixed fee area** ✓ (b) (user, 2026-12-25), not Claude's pick: its card rings as today.
  Only a waiting by phone order comes silent

## Assumptions

- C1 «Closed» is what the server sees at the moment of the order: outside the hours, from the last order on, or `closedNow`. The same
  rule as today (01 V6)
- C2 A waiting order carries a new field `waitsForOpening { opensAt }`: the real moment of the next opening, `null` when closed by hand.
  At 2:32 ص, after the last order, the next opening is 11:00 ص of the coming working day
- C3 Every other order has `waitsForOpening: null`. An order of before this change has no such key: it reads as `null`, in the server and
  in the app
- C4 The field is written once and never changes. An order stops waiting when its fee is typed or it is cancelled (`orders/01`)
- C5 `status` stays `received` and `time` stays `null`: a new status would touch every plan of E8
- C6 The app sends what it sends today (as soon as possible). The page may show old times: the server decides, and page 19 reads the order
- C7 In the app a by phone area never stops the confirm button because of the time, open or closed
- C8 Prices, code and balance are those of the moment of the order. An item sold out tonight still stops the order until the 3:00 ص reset,
  as for a set time order today
- C9 Silent depends on the order, not on the clock: a card that Telegram takes late is silent too, the message at the opening rings
- C10 Between this plan and `orders/03` nothing rings at the opening. Only `hika-dev` runs in that time

## How it works

```
checkout, by phone area, closed ──▶ placeOrder (as soon as possible)
   closed now? ── yes ─▶ order: received, time null, waitsForOpening { opensAt | null }
                          ├▶ page 19: «يتصل بك المطعم بعد …»
                          ├▶ staffMessages: silent card, «اتصل بالعميل بعد الفتح …»
                          └▶ (orders/03) at the opening: one message with every waiting order
               └─ no ──▶ order as today, waitsForOpening null
```

```
orders/{id}  + waitsForOpening { opensAt: Timestamp | null } | null      server written, once
```

## Server calls

Nothing new here: the same one `placeOrder` and one `staffMessages` per order, no extra read or write.

---

## 01 — The next opening

- **Layer:** backend (pure TS)
- **Goal:** from the hours and an instant to the moment the restaurant opens next (C2).
- **Touch:** `functions/src/core/opening-hours.ts` (`nextOpening(hours, now): Date | null`, `null` when closed by hand) ·
  `functions/test/unit/core/opening-hours.test.ts`
- **Do NOT touch:** `workingDays`, `checkout/times.ts`
- **Done when:** tests, hours 11:00 → 3:00: 4:00 ص and 10:59 ص → 11:00 the same date · 2:32 ص and 11:30 م → 11:00 of the next working day ·
  hours that do not cross midnight, after the closing → tomorrow · closed by hand → `null`, inside and outside the hours · the two nights the
  clock changes · build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 02 — The time never stops a by phone order

- **Layer:** backend (pure TS)
- **Goal:** a by phone order with as soon as possible gives no time change, open or closed (P1, P3).
- **Touch:** `functions/src/orders/compare.ts` · `functions/test/unit/orders/compare.test.ts`
- **Do NOT touch:** the fee, bill and transfer checks · a closed or missing area (still its own change)
- **Done when:** tests: by phone at 4:00 ص, after the last order, closed by hand → `null` · the same with a changed price → `changed` with
  `time: null` · an area that turned by phone while closed → the fee change, `time: null` · a transfer → `byPhone` · a set time → `slotGone` as
  today · a fixed fee area while closed → `closed` as today · build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 03 — The order says it waits

- **Layer:** backend
- **Goal:** `placeOrder` writes `waitsForOpening`, and the order readers read it (C1-C5).
- **Touch:** `functions/src/orders/build-order.ts` · `functions/src/orders/order-doc.ts` (`StoredOrder.waitsForOpening`, a missing key =
  `null`, a bad value = `ConfigError('order')`) · `functions/test/unit/orders/{build-order,order-doc}.test.ts` ·
  `functions/test/functions/place-order.test.ts`
- **Do NOT touch:** `place-order.ts` (it already passes the hours and `now`) · the request and the answer
- **Done when:** tests: by phone at 4:00 ص → 11:00 · closed by hand → `opensAt: null` · by phone while open, fixed fee, set time, pickup →
  `null` · an order with no key reads as `null`, a bad one is refused · Emulator: a by phone order at 4:00 ص is placed, cash, with its
  field; the same id again → the same order · build, lint, `test:unit`, `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 04 — The staff card

- **Layer:** backend
- **Goal:** a waiting order comes silent and says when to call (P4, P6).
- **Touch:** `functions/src/staff/order-card.ts` (the second line) · `functions/src/staff/steps.ts` (the first card is silent) ·
  `functions/test/unit/staff/{order-card,steps}.test.ts`
- **Do NOT touch:** the rest of the card · the sound of any other order (a set time order still rings)
- **Done when:** tests, the whole text: 11:00 ص, closed by hand, by phone while open as today · silent for a waiting order, with sound for a by
  phone order while open and for a set time order at night · a receipt still rings · build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 05 — The app reads the field

- **Layer:** domain + data
- **Goal:** `Order` knows that it waits for the opening (C2, C3).
- **Touch:** `lib/features/orders/domain/entities/order.dart` (`WaitsForOpening(opensAt: DateTime?)`, `Order.waitsForOpening` nullable and
  not required, so the other orders do not change) · `lib/features/orders/data/models/order_model.dart` ·
  `test/features/orders/domain/entities/order_test.dart` · `test/features/orders/data/models/order_model_test.dart`
- **Do NOT touch:** `OrderTime`, `OrderStatus`
- **Done when:** tests: with a time, with `opensAt: null`, `null`, no key → `null` · `opensAt` missing or not a date → an error · two orders
  that differ only here are not equal · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 06 — The confirm button works while closed

- **Layer:** domain + presentation
- **Goal:** a by phone area never blocks the confirm because of the time (C7).
- **Touch:** `lib/features/checkout/domain/utils/draft_rules.dart` (`ConfirmBlock.byPhoneClosed` goes, no `noTime` for a by phone delivery) ·
  `lib/features/checkout/presentation/bloc/checkout_bloc.dart` · `lib/features/checkout/presentation/pages/checkout_page.dart` and
  `lib/features/checkout/presentation/widgets/checkout_footer.dart` (`isEnabled` goes: nothing turns the button off any more) · their tests,
  `test/features/checkout/domain/utils/build_order_request_test.dart` too
- **Do NOT touch:** `settleDraft` (the kept slot of U11, the reasons of a lost time) · `build_order_request.dart`
- **Done when:** tests: by phone closed by the hours and by hand, with nothing chosen and with a lost time → no block · its request says as soon
  as possible · no address, no phone → their blocks as before · back to a fixed fee area while closed → a time is asked for as today · a tap
  sends once · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 07 — The time card

- **Layer:** presentation
- **Goal:** the closed card of a by phone area says the order can be sent (P2).
- **Touch:** `lib/features/checkout/presentation/widgets/checkout_time_part.dart` (the new text, the pickup link and `onPickup` go) ·
  `lib/features/checkout/presentation/pages/checkout_page.dart` (no `onPickup` there) · `lib/core/l10n/app_ar.arb` and `app_en.arb`
  (`checkoutByPhoneClosed`) + the generated files · `test/features/checkout/presentation/widgets/checkout_time_part_test.dart` ·
  `test/features/checkout/presentation/pages/checkout_page_test.dart`
- **Do NOT touch:** the pickup link of the address part · the open card
- **Done when:** tests: 11:00 ص and closed by hand, each the whole text · no pickup link · 360 × 640 at 130 % font, no overflow · analyze
  clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 08 — Page 19

- **Layer:** presentation
- **Goal:** the line under «تم تسجيل طلبك» says when the call comes (P2).
- **Touch:** `lib/features/orders/presentation/order_placed_text.dart` · `lib/core/l10n/app_ar.arb` and `app_en.arb` (`placedByPhoneAfter`
  with the time, `placedByPhoneAfterOpening`) + the generated files · `test/features/orders/presentation/order_placed_text_test.dart`
- **Do NOT touch:** the title, the fee row, the other lines · `order_placed_page.dart`
- **Done when:** tests: opens at 11:00 ص → its text · closed by hand → its text · by phone while open → today's text · analyze clean ·
  tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 09 — Review, phone run, merge

- **Layer:** wiring
- **Goal:** the user sees a waiting order from the checkout to the group.
- **Touch:** none (Build's progress files only)
- **Steps:** `@code-reviewer` on the whole branch · PR · the app and the functions against the local Emulator, with the test hours changed
  there: a by phone area while closed → the new card, one tap, page 19 with the hour · `closedNow` on → the texts with no hour · the page
  opened while open, sent after the closing → taken at once · the page opened while closed, sent after the opening → today's text · a fixed fee
  area while closed → unchanged · «تمام» → merge → deploy `placeOrder` and `staffMessages` to `hika-dev` from `develop` → one waiting order
  → the silent card in the test group
- **Done when:** the user said «تمام» · the logs have no error
- **Model:** Opus
- **Owner:** Shared
- **Status:** todo

---

**Order:** 01 → 09.

## Changes in the E8 plans (written there after the user's okay)

- **orders/03**, the message at the opening (P4), two new tasks:
  - `dueAt` of a waiting order with no fee yet = its `opensAt`. The every minute job finds the first one due, reads `config/app` once, and when
    the restaurant is really open sends one message with **every** waiting order, then marks each `reminded.opening`. Marked after the send:
    a crash can send it twice, never skips it
  - still closed by hand at the opening → nothing is sent. A new trigger on `config/app` sends the message when `closedNow` goes off inside the
    hours; off outside them → each waiting order gets the next opening as its `dueAt`
  - a cancelled order or one with its fee is not in the list; an empty list sends nothing. More than one message only when the text is over
    Telegram's limit
  - reads: one per order that is `received` at the opening + one of the config, once a day. No read on a minute with nothing due
- **orders/05**: `waitsForOpening` stays on `Order` as it grows
- **orders/06** J7 and **orders/11**: before the fee, a waiting order shows the sentence of page 19 (P2) in place of «يتصل بك المطعم لتحديد
  رسوم التوصيل ووقت الوصول»
- **`00-design-review.md`** L8 and **`00-project-overview.md`** (Checkout): the new rule
