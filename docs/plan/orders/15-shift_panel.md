# Orders / 15 — Shift panel

_Status: **approved** · 2026-12-26 · assumptions B1-B13 confirmed (user) · built on `00-staff-bot.md` T21-T23, T26 («bot T…» here)._

- **Goal:** the cashier runs the shift from one pinned message on top of the alerts group: what is sold out today, kitchen busy, orders closed and open again. All
  of it goes back by itself at 3:00 ص, and the owner hears when the orders close and open.
- **Branch:** `feat/shift-panel` (from `develop`)
- **API:** `telegramWebhook` (01) takes the taps of the panel · new triggers `shiftPanel` on `public/catalog` and `shiftConfig` on `config/app` · `resetSoldOut` (E4) grows ·
  writes `menu_items`, `combos` (`soldOut`, `sizes[].soldOut`) and `config/app` (`closedNow`, `kitchenBusy`)
- **Out of scope:** prices, discounts, codes and every other edit (the admin app, E12) · an add-on or a flavor that ran out: the cashier calls (bot T22) · what the
  app shows for closed, busy and sold out (built) · more minutes on the orders while busy · any Flutter code · anything on prod
- **Decision points for the user:** none, all in `00-staff-bot.md`
- **Starts after:** orders/14 is merged (`staff_state`), and `menu/10` (`public/catalog`)

## Assumptions (user confirmed, 2026-12-26)

**The panel**
- B1 One message in the alerts group, always the state of now: orders open or closed, kitchen busy or not, what is sold out today. The two triggers redraw it
  after any change, whoever made it: a tap, the nightly reset, the admin app later. A change shows in it a few seconds after the tap
- B2 The bot sends it with no sound, and **the user pins it once by hand**: a bot pins only as an admin of the group, and it is an admin nowhere (01 T5). Somebody
  deleted it → the next change sends a new one, to be pinned again
- B3 «المطبخ مشغول» ↔ «المطبخ رجع عادي»: one tap. The app says that orders take longer (built), it stops nothing and changes no time
- B4 «اقفل الطلبات» asks «متأكد» (60 seconds, 01 P2). «افتح الطلبات»: one tap. An order already sent goes on as usual
- B5 Every tap says who did it only to the owner: «الطلبات اتقفلت 9:15 م · {name}» and «الطلبات اتفتحت 9:50 م · {name}», in the owner group with sound. Nothing for sold
  out and busy (bot T21)

**«نفد اليوم»**
- B6 It opens a message of its own under the panel, no sound: the sections, then the items of one with a ✓ on what is sold out, «القسم كله», «الأحجام», «حفظ»,
  «رجوع». So the panel never changes under the hand of somebody who is ticking. After «حفظ» or «إغلاق» it is deleted
- B7 The ticks live in the buttons themselves: Telegram sends the buttons of a message back with every tap. No doc and no read for a tick
- B8 «حفظ» writes only what this person changed, so two people ticking at once do not undo each other. Example: Mahmoud ticks «بيتزا بسطرمة» while Sara ticks
  «صاروخ تونة»: both are sold out
- B9 «الأحجام» lists the items that have sizes, then the sizes of one: «كبير» sold out and the rest still sold. The meals are a section of their own
- B10 A ✓ on a whole section marks each of its items; an item added to it later is not marked
- B11 A message left open for hours still works: its save checks each item again. An item that is gone from the menu is skipped

**3:00 ص (bot T26)**
- B12 `resetSoldOut` also turns `closedNow` and `kitchenBusy` off, only when one is on. The owner gets «الطلبات اتفتحت 3:00 ص لوحدها» with no sound. The
  restaurant is closed at that hour anyway, so the first order comes at the opening
- B13 The by phone orders that waited for a closing by hand get the next opening from `openingDue` (03 L26): 11:00 ص

## Texts

```
الوردية                                   نفد اليوم · بيتزا
الطلبات مفتوحة · 11:00 ص إلى 3:00 ص       [ ✓ بيتزا بسطرمة ]  [ بيتزا مارجريتا ]
المطبخ عادي                               [ بيتزا سجق ]       [ بيتزا تونة ]
نفد اليوم                                 [ القسم كله ]       [ الأحجام ]
بيتزا بسطرمة                              [ حفظ ]             [ رجوع ]
بيتزا سجق · كبير
[ نفد اليوم ]
[ المطبخ مشغول ]
[ اقفل الطلبات ]
```

| Part | Text |
|---|---|
| Orders | «الطلبات مفتوحة · 11:00 ص إلى 3:00 ص» · «الطلبات مقفولة» |
| Kitchen | «المطبخ عادي» · «المطبخ مشغول» |
| Sold out | «نفد اليوم» and one line each · none: «مفيش حاجة نفدت» |
| Buttons | «نفد اليوم» · «المطبخ مشغول» / «المطبخ رجع عادي» · «اقفل الطلبات» / «افتح الطلبات» · «متأكد · اقفل الطلبات» · «رجوع» · «إغلاق» |
| Toasts | «اتحفظ» · «مفيش تغيير» · 01's «انتهى الوقت اضغط تاني» and «حصل خطأ جرب تاني» |

## How it works

```
panel tap ──▶ webhook ──▶ config/app (closedNow, kitchenBusy) + staff_state/shift { by, at } ──▶ shiftConfig ──▶ panel redrawn · owner told
«نفد اليوم» ──▶ webhook ──▶ public/catalog (1 read) ──▶ the picker ──▶ ticks: only the buttons ──▶ «حفظ» ──▶ menu_items, combos
             ──▶ the catalog triggers (menu/10) ──▶ public/catalog ──▶ shiftPanel ──▶ panel redrawn · the app shows it
resetSoldOut 3:00 ص ──▶ the same two paths
```

```
staff_state/panel   { messageId, key }        server only · key: a hash of what it shows, so no edit when nothing changed
staff_state/shift   { closedNow, by, at }     server only · who closed or opened last
button data         {action}:{0|1}:{id}       0 or 1 = sold out when the picker opened (B8) · ≤ 64 bytes: an id of 50 characters at most
```

New files: `functions/src/shift/{panel,picker,shift-writes,handle-shift-tap,sync-panel}.ts`. No new package, no new secret, no new index.

## Server calls

| Moment | Function calls | Firestore | Telegram |
|---|---|---|---|
| closed, open, busy | 1 webhook + 2 triggers (`shiftConfig`, `openingDue`) | 1-2 writes · 3 reads, 1 write | answer, panel edit, owner message |
| a tick, «رجوع» | 1 webhook | none · a screen of the picker 1 read | answer, buttons edit |
| «حفظ», 3 items | 1 webhook + 6 catalog triggers | 3 reads, 3 writes · 6 reads, 4 writes | answer, delete, 1-3 panel edits |
| 3:00 ص | inside `resetSoldOut` | 1 read, at most 1 write | panel edit |

`shiftPanel` runs at every change of the menu. A busy evening ≈ 100 calls and 60 reads: far under the limits. On the phones a sold out mark costs 1 read per
open phone (menu/10), as counted there.

---

## 01 — What the panel shows

- **Layer:** backend (pure TS)
- **Goal:** the catalog and the config → the text, its buttons and its key (B1, «Texts»).
- **Touch:** create `functions/src/shift/panel.ts` · `functions/test/unit/shift/panel.test.ts`
- **Do NOT touch:** `core/catalog.ts` · `core/opening-hours.ts`
- **Done when:** tests, the whole text: open, closed, busy, both · nothing sold out · an item, a size, a meal, an item whose three sizes are out · over the limit →
  the count in place of the names · `<` in a name · build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 02 — The picker

- **Layer:** backend (pure TS)
- **Goal:** its screens, and what the ticks mean (B6-B10).
- **Touch:** create `functions/src/shift/picker.ts` (`sections`, `itemsOf`, `sizesOf`, `toggle(buttons, data)`, `changesOf(buttons)`) ·
  `functions/test/unit/shift/picker.test.ts`
- **Do NOT touch:** `staff/callback-data.ts` (the shift has its own prefix)
- **Done when:** tests: each screen from a catalog, in the order of the menu, the meals last · tick, untick, a whole section, twice · changes: only what differs from
  the opening · every data ≤ 64 bytes, an id over 50 → left out and logged · buttons that are not ours → refused · build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 03 — The writes

- **Layer:** backend (Firestore)
- **Goal:** sold out, busy, closed and open (B3, B4, B8, B11).
- **Touch:** create `functions/src/shift/shift-writes.ts` · `functions/test/functions/shift-writes.test.ts`
- **Do NOT touch:** any other field of the menu or the config
- **Done when:** Emulator tests: an item, a meal, one size of three (the other fields of the sizes as they were) · back again · an item gone → skipped, the rest
  written · two people at once → both · closed with `staff_state/shift` in one write · closed twice → nothing the second time · build, lint, `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 04 — The taps

- **Layer:** backend
- **Goal:** the webhook takes the taps of the panel and the picker, from the alerts group only.
- **Touch:** create `functions/src/shift/handle-shift-tap.ts` · `functions/src/staff/update.ts` (the buttons of the tapped message) · `functions/src/staff/webhook.ts` (the
  route) · `functions/test/functions/handle-shift-tap.test.ts` · `functions/test/unit/staff/update.test.ts`
- **Do NOT touch:** `staff/handle-tap.ts`
- **Done when:** Emulator tests with a fake Telegram: the picker from the panel to «حفظ» → written, deleted, «اتحفظ» · nothing changed → «مفيش تغيير» · «إغلاق», «رجوع» ·
  a tick reads nothing · «اقفل الطلبات» → «متأكد» → closed · «متأكد» after 61 seconds → 01 P2 · from another group → nothing · a message whose buttons Telegram no
  longer gives → «انتهى الوقت اضغط تاني» · build, lint, `test:unit`, `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 05 — The panel follows, the owner is told

- **Layer:** backend (triggers)
- **Goal:** the two triggers redraw the panel, and closed or open reaches the owner group (B1, B2, B5).
- **Touch:** create `functions/src/shift/sync-panel.ts` · `functions/src/index.ts` (`shiftPanel`, `shiftConfig`: `retry` on, one run at a time) ·
  `functions/test/functions/sync-panel.test.ts` · `functions/test/unit/index.test.ts`
- **Do NOT touch:** `openingDue` (03) · the six catalog triggers (menu/10)
- **Done when:** Emulator tests with a fake Telegram: no panel yet → sent silent, its id kept · a price changed → no edit · sold out → one edit · the panel deleted → a
  new one · closed → the owner's message with the name and the time, with sound · busy → none · closed from the console → the message with no name ·
  Telegram down → tried again · build, lint, `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 06 — 3:00 ص

- **Layer:** backend
- **Goal:** the night turns closed and busy off too (B12, B13).
- **Touch:** `functions/src/menu/reset-sold-out.ts` · its test in `functions/test/functions/`
- **Do NOT touch:** its schedule · how it clears the menu
- **Done when:** Emulator tests: both on → off, `staff_state/shift` with no name · one on → that one · both off → no write · a missing `config/app` → logged, the menu is
  still cleared · the owner's message is «لوحدها» with no sound · the E4 tests still pass · build, lint, `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 07 — Review, merge, deploy, try

- **Layer:** wiring
- **Goal:** the user runs a shift from the alerts group and sees it in the app.
- **Touch:** none (Build's progress files only)
- **Steps:** `@code-reviewer` opus on the whole branch: only `soldOut`, `closedNow` and `kitchenBusy` are ever written, which group a tap comes from, no name in a log ·
  PR · the user okays the merge on the review and the tests → from `develop`: deploy `telegramWebhook`, `shiftPanel`, `shiftConfig`, `resetSoldOut` → any small
  change brings the panel → **the user pins it** → with the app open: an item, a size and a whole section sold out, then back · busy → the banner on Home ·
  closed → «مغلق» in the app and the owner's message, then open · left closed for the night → open in the morning
- **Done when:** the user said «تمام» · the logs have no error
- **Model:** Opus
- **Owner:** Shared
- **Status:** todo

---

**Order:** 01 → 07.

**For E11:** the four groups of prod, and the panel pinned there. **For E12:** the admin app writes the same fields, the panel follows by itself.
