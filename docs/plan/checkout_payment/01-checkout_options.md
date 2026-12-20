# Checkout and payment / 01 — Checkout options

_Status: **approved** · 2026-12-20 · P1, P2 = (a) · assumptions V1-V15 confirmed (user)._

- **Goal:** the server tells the checkout page what can be chosen right now: as soon as possible or not, the slots of two
  days, and the transfer methods, all in Cairo time.
- **Branch:** `feat/checkout-options` (from `develop`)
- **API (`onCall`, region and instance cap from the global options):** `checkoutOptions` (new)
- **Out of scope:** any Flutter code (05, 06) · prices and fees (`previewCart`) · `placeOrder`, the real hold, maintenance and
  version checks (02) · receipts (03) · anything on prod
- **Decision points for the user:** resolved (P1, P2)
- **Starts after:** `address/02` task 06a is merged (both change `functions/src/core/delivery-area.ts`)

## Decisions (user, 2026-12-20: both (a))

Both are about the page (06), but they decide what the server sends.

- **P1 A pickup slot before noon.** Pickup takes 20 minutes, so the first slot after the opening is 11:30 ص. The time sheet
  has three titles and «الظهر» starts at 12:00.
  (a) slots before 12:00 go under «الظهر», its first one · (b) pickup slots start at 12:00 too, half an hour is lost.
  **My pick: (a)**
- **P2 The time before an address is chosen.** The design writes «حوالي 45 دقيقة» on `firsttime`, but the minutes come from the
  area, and there is no area yet.
  (a) «في أقرب وقت» alone, with no minutes · a tap on «وقت محدد» marks the address card «أضف عنوان التوصيل», as the confirm
  button does · (b) a general number from the config, which may change after the address is chosen. **My pick: (a)**

## Assumptions (user confirmed, 2026-12-20)

**Days and hours**
- V1 A day here is a working day, from the opening to the closing: 2:00 ص on Friday still belongs to Thursday. The server
  always sends two: the one that is open or opens next, and the one after it
- V2 After midnight, while open, the two days are `tonight` and `today` (tabs «الليلة» and «اليوم»). At any other time `today`
  and `tomorrow`
- V3 Cairo time comes from Node itself (`Intl`), summer time included, no package. On the two nights a year the clock
  changes, a slot can look an hour long or show twice. Its real time is still right
- V4 Seconds are ignored, as in the app's own opening hours
- V5 No `openingHours` in the config, or bad ones → `internal` + log. The app treats missing hours as always open on Home, but
  checkout cannot make slots without them

**As soon as possible**
- V6 `closed`: the same moments Home counts as closed: outside the hours, from `lastOrder` on, or closed by hand. Closed by
  hand sends no opening time (breakdown D3)
- V7 `ended`: still open, but now + the minutes passes the closing. 45 minutes: 2:15 ص is the last moment, 2:16 is `ended`,
  2:30 is `closed`
- V8 By phone area: no minutes and no slots, only open or closed (L8)

**Slots**
- V9 First slot = the opening, or now when it is open, + the minutes, rounded up to the half hour. An exact half hour stays.
  The last slot ends at the closing or before it
- V10 Closed by hand: the first day has no slots, the second has all of them (breakdown D3)
- V11 A day with no slots left is still sent, empty: this is the «انتهت فترات اليوم» case

**Transfer**
- V12 The last moment of a transfer: closing − the minutes for as soon as possible, the start of the slot − the minutes for a
  set time. Less than 15 minutes from now → `transfer: false` for that choice (T1). 15 is fixed in the code, the hold
  itself comes from the config
- V13 It is decided per choice: ordering at 9:05 م, the slot of 10:00 is cash only, 10:30 takes a transfer
- V14 A mistake in `config/payments` never stops cash. A method with a bad value is off and logged. A missing doc, or a bad
  `holdMinutes` or `reviewMinutes`, turns both off and is logged. `null` = the owner switched it off, no log
- V15 The numbers and names of the accounts are not in the answer: they are shown only on the transfer page, from the order (02)

## Request and response (final)

```
checkoutOptions({ type: 'pickup' } | { type: 'delivery', areaId: string | null })
→ {
    place: 'ok' | 'byPhone' | 'none' | 'closed' | 'missing',       // pickup: always ok
    asap: { state: 'ok', minutes: int | null, transfer: bool }     // minutes null: byPhone, none, closed, missing
        | { state: 'ended' }
        | { state: 'closed', opensAt: int | null },                // minute of the day, null = closed by hand
    days: [ { day: 'tonight' | 'today' | 'tomorrow',
              date: 'YYYY-MM-DD',                                  // the date of its opening
              slots: [ { start: ISO 8601 UTC, from: int, to: int, transfer: bool } ] } ],
                                                                   // two days when place is ok, else []
    transfers: ('vodafoneCash' | 'instapay')[] }                   // the methods that are on, in this order
```

`from` and `to` are minutes of the day in Cairo, ready to show: the app never converts a time zone. `start` is what
`placeOrder` gets back. `to` of a slot that ends at midnight is `0`. `transfer` is always `false` for a by phone area and
`true` when there is no usable area yet. It does not look at `transfers`.

| Error | When |
|---|---|
| `unauthenticated` | no signed-in user |
| `invalid-argument` | wrong type, unknown key, missing `areaId` on delivery, `areaId` on pickup, bad id |
| `internal` | bad `config/app` (hours, `pickupMinutes`), anything else |

## Firestore

```
config/app        public read (exists)
  + pickupMinutes int ≥ 1 (20)
  + branch { name, address, mapsUrl }      read by the app only (05). Its phone is `restaurantPhone`, its hours `openingHours`
config/payments   server only (closed by today's rules)
  vodafoneCash { number: 01 + 9 digits, name } | null
  instapay { address, name, link: https url | null } | null
  holdMinutes int ≥ 15 (60) · reviewMinutes int ≥ 1 (10)
```

This changes the breakdown draft: no `branch.phone`, one branch has one phone.

New files: `functions/src/core/{cairo-time,opening-hours,config-doc}.ts` · `functions/src/checkout/{payments,times,request,
checkout-options}.ts` · `functions/seed/config-data.ts`. Only `checkout-options.ts` reads Firestore.

---

## 01 — Cairo time

- **Layer:** backend (pure TS)
- **Goal:** from an instant to the Cairo clock and back.
- **Touch:** create `functions/src/core/cairo-time.ts` (`cairoClock(instant) → { date, minute }` · `cairoInstant(date, minute)`,
  where a minute of 1440 or more falls on the next date · `addDays(date, n)`) · `functions/test/unit/core/cairo-time.test.ts`
- **Do NOT touch:** `resetSoldOut`, any package
- **Done when:** tests: winter (+2) and summer (+3) both ways · 23:59 and 00:00 · end of a month and of a year · minute 1620 =
  3:00 the next day · a time that does not exist on the spring night moves forward, never throws · the result does not
  depend on the machine's own time zone (`TZ` changed) · build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** one addition: a bad date, minute or day count throws `RangeError` in place of a quiet `NaN`. A skipped time on the spring night moves
  forward by the hour, a repeated one on the autumn night takes its first showing (+3). 45 new tests (unit 904), a change to local time getters fails 7 of them.

## 02 — Config reader in core

- **Layer:** backend (refactor, no behavior change)
- **Goal:** `readConfigDoc` serves checkout as well as the cart.
- **Touch:** create `functions/src/core/config-doc.ts` (`readConfigDoc`, moved from `functions/src/cart/config-docs.ts`, which
  imports it)
- **Do NOT touch:** existing tests (they pass unchanged)
- **Done when:** one copy only · build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** no deviation. `readConfigDoc` had no other importer. Unit 904 and functions 81 pass unchanged.

## 03 — Opening hours and working days

- **Layer:** backend (pure TS)
- **Goal:** the hours of the config, and the two working days around now (V1, V2, V4-V6).
- **Touch:** create `functions/src/core/opening-hours.ts` (`readOpeningHours(appData) → { opens, closes, lastOrder | null,
  closedByHand }` · `workingDays(hours, now) → [first, second]`, each `{ day, date, opensAt, closesAt, lastOrderAt }` as
  instants) · `functions/test/unit/core/opening-hours.test.ts`
- **Do NOT touch:** the app's `opening_hours.dart` and `service_status.dart`
- **Done when:** the same strict rules as `AppConfig._openingHours`: `HH:mm`, opens ≠ closes, `lastOrder` strictly inside, absent
  `closedNow` = false · missing or bad hours → `ConfigError('app')` · tests for 11:00 → 3:00: 10:59, 11:00, 23:59, 0:30, 2:59,
  3:00 (the day changes here) · hours that do not cross midnight · names of the two days at 0:30, 5:00 and 14:00
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** missing `openingHours` is an error here (V5), the app treats it as open. Hours that do not cross midnight, after the closing: [`today` (ended),
  `tomorrow`], the only reading the response names allow. `closedByHand` is ignored by `workingDays` (06, 07 use it) · no last order → `lastOrderAt: null`. 51 new tests (unit 955).

## 04 — Minutes on the area

- **Layer:** backend (pure TS)
- **Goal:** `DeliveryArea` keeps the `minutes` the reader already checks.
- **Touch:** `functions/src/core/delivery-area.ts` (`minutes: number | null`) · the tests that build or compare an area:
  `functions/test/unit/core/delivery-area.test.ts` · `unit/cart/{delivery,bill}.test.ts` ·
  `unit/address/check-address.test.ts`
- **Do NOT touch:** the `previewCart` answer (no minutes in the bill)
- **Done when:** tests: fixed fee → its minutes · by phone with and without minutes · fixed fee with no minutes is still a bad
  doc · every bill number unchanged · build, lint, `test:unit`, `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** no deviation. No new tests: the existing area tests now check the minutes (fixed 30, by phone 45 or `null`). `previewCart` builds its own
  object, no minutes in the answer. Unit 955, functions 81.

## 05 — Payment and pickup config

- **Layer:** backend (pure TS)
- **Goal:** read `config/payments` without ever stopping cash (V14), and the pickup time.
- **Touch:** create `functions/src/checkout/payments.ts` (`readPayments(data) → { vodafoneCash, instapay, holdMinutes,
  reviewMinutes, problems: string[] }` with the names of the bad fields, never their values · `transfersOf(payments)` ·
  `readPickupMinutes(appData)`) · `functions/test/unit/checkout/payments.test.ts`
- **Do NOT touch:** `cart/config-docs.ts`
- **Done when:** tests: both on · each one `null` → off, no problem · bad number, blank name, a link that is not `https` → that
  method off, the other stays, one problem · missing doc, `holdMinutes` 14 or a fraction → both off · `pickupMinutes` missing
  or 0 → `ConfigError('app')`
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** a bad `holdMinutes` or `reviewMinutes` is `null`, both methods off. An absent method key or `link` is a bad value (off and logged), only `null`
  is the owner's switch. Problems are top level names (`payments` for a missing doc), extra keys ignored. 45 new tests (unit 1000).

## 06 — As soon as possible

- **Layer:** backend (pure TS)
- **Goal:** the `asap` part, with the last moment of its transfer (V6-V8, V12).
- **Touch:** create `functions/src/checkout/times.ts` (`asapOf({ hours, days, minutes, now })`, `canTransfer(until, now)`) ·
  `functions/test/unit/checkout/times.test.ts`
- **Do NOT touch:** `opening-hours.ts`
- **Done when:** tests, hours 11:00 → 3:00, last order 2:30: 45 minutes at 2:00 → transfer on (exactly 15 left) · 2:01 → off ·
  2:15 → ok · 2:16 → `ended` · 2:29 → `ended` · 2:30 → `closed` with 660 · pickup 20 at 2:25 → ok with transfer · 2:29 → ok,
  no transfer · no minutes → `ok` until 2:29 · closed by hand → `closed` with `null`, even inside the hours · 5:00 → `closed`
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** no deviation. Seconds are cut before every check. `minutes: null` → `ok` with `transfer: true`: the by phone `false` is about the place,
  08 sets it. No last order → closed from the closing. 24 new tests (unit 1024).

## 07 — Slots

- **Layer:** backend (pure TS)
- **Goal:** the two days with their slots (V9-V13).
- **Touch:** `functions/src/checkout/times.ts` (`slotDays({ hours, days, minutes, now })`) · its test file
- **Do NOT touch:** `asapOf`
- **Done when:** tests: 8:55 م + 45 → first 10:00 م, last 2:30 – 3:00 ص, 10 slots · exactly on a half hour stays · tomorrow, 45 →
  30 slots from 12:00 · pickup 20 tomorrow → 31 from 11:30 · 0:40 → `tonight` from 1:30 (3 slots) and `today` from 12:00 · 1:46
  → `tonight` empty · 5:00 → `today` from 12:00 · closing at 2:45 → last slot 2:00 – 2:30 · closed by hand → first day empty,
  second full · 9:00 م: the 10:00 slot takes a transfer, at 9:05 it does not and 10:30 does · `to` of 11:30 م is 0 · both
  clock change nights: no overlap, no slot after the closing
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** no deviation. `minutes` is a number in the type: 08 calls `slotDays` only for place ok. Slots are 30 real minutes, labels are true clock
  readings (V3): spring shows 11:30 م – 1:00 ص, autumn 11:30 م – 11:00 م then 11:00 – 11:30 م twice. For 06: that label. 22 new tests (unit 1046).

## 08 — `checkoutOptions`

- **Layer:** backend (callable)
- **Goal:** the callable, with at most 3 docs read per call.
- **Touch:** create `functions/src/checkout/request.ts` (`parseCheckoutOptions`) · `functions/src/checkout/checkout-options.ts`
  (`handleCheckoutOptions(data, auth, now)`) · `functions/src/index.ts` · tests
  `functions/test/unit/checkout/request.test.ts` · `functions/test/functions/checkout-options.test.ts` ·
  `functions/test/unit/index.test.ts`
- **Do NOT touch:** `previewCart`
- **Done when:** tests: every row of the error table · pickup reads no area · delivery with an area ok, by phone, closed, missing,
  bad doc and `null` → its `place`, `days: []` for all but ok · a bad payment method → the answer comes, one log with the
  field name and no value · the answer holds no account number or name · region and instance cap · build, lint,
  `test:unit`, `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** a bad area doc → `missing`, as `previewCart`. One `getAll`: 2 docs for pickup and no area, 3 with an area. `pickupMinutes` is read for
  pickup only. Bad payments: one `warn` with the field names. 21 unit (1067), 25 functions (106).

## 09 — Seed and rules test

- **Layer:** backend (seed)
- **Goal:** test values for checkout, without losing what was typed by hand on `hika-dev` (known issue, cart 01 nit 4).
- **Touch:** create `functions/seed/config-data.ts` (the data of `config/app`, `config/loyalty`, `config/payments` ·
  `missingKeys(current, data)`) · `functions/seed/seed-config.ts`: writes only the keys a doc does not have yet, prints
  what it added and what it kept · `functions/test/unit/seed/config-data.test.ts` ·
  `functions/test/rules/firestore.rules.test.ts`
- **Do NOT touch:** `firestore.rules` (`config/payments` is closed already) · the other seeds · the values seeded today
- **Done when:** tests: an empty doc gets everything · a key that exists stays, `null` too · the seeded docs pass the readers of 03
  and 05 · rules: `config/payments` refused for a guest and a signed-in user · made-up numbers only, no real account
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** no deviation. `missingKeys` looks at top level keys only: a key that is there is never changed, so a later change of a seeded value is
  made by hand. Known issue cart 01 nit 4 is fixed and deleted. Made-up accounts only. 16 unit (1083), 4 rules (136).

## 10 — Review, sample answers, deploy

- **Layer:** wiring
- **Goal:** the user sees real answers before the merge, then `hika-dev` gets the callable.
- **Touch:** none (Build's progress files only)
- **Steps:** `@code-reviewer` opus · PR · a table of sample answers from the Emulator for the user: a 45 minute area at 9:00 م,
  0:40, 2:05, 2:20, 2:40, 5:00 · pickup at 9:00 م · a by phone area open and closed · closed by hand · → «تمام» → merge →
  from `develop`: deploy `checkoutOptions`, `seed:config --dev`
- **Done when:** the user okayed the table · the callable answers on `hika-dev` · `restaurantPhone` and every other value typed by
  hand there is unchanged
- **Model:** Opus
- **Owner:** Shared
- **Status:** done
- **Result:** the user okayed the Emulator table (2026-12-21), PR #86 merged. `checkoutOptions` deployed to `hika-dev` (answers `unauthenticated` with
  no user) · `seed:config --dev` added `pickupMinutes`, `branch` and `config/payments`; `restaurantPhone` and every other value unchanged.

---

**Order:** 01 → 10. 10 tasks (breakdown said 8). No phone run: nothing on the screen changes.

**For 02:** `placeOrder` uses the same `asapOf` and `slotDays` to check the chosen time, and `payments` for the account copy and
the hold: the earlier of now + `holdMinutes` and the last moment of V12.
**For 05:** `pickupMinutes` is not needed by the app, `branch` is · ask again when the page opens, the method or the area
changes, the time sheet opens, and the app comes back.
**For 06:** P1, P2 · the «انتهت فترات اليوم» text and its button say «الغد», but after midnight the next day is called «اليوم»:
settle the words there · both transfer cards off: `place` by phone → «لهذه المنطقة», else «لضيق الوقت».
