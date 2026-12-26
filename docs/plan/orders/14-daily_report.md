# Orders / 14 — Daily report

_Status: **approved** · 2026-12-26 · assumptions N1-N11 confirmed (user) · built on `00-staff-bot.md` T6, T19, T20 («bot T…» here). Takes the place of the daily summary
of orders/03 (P2 (a) there stays: it runs inside `orderTimers`)._

- **Goal:** every night at 4:00 ص the owner gets one silent message with the day: orders, money, who cancelled and why, money given back, the 3 most
  ordered, and the ratings with what was done about the bad ones.
- **Branch:** `feat/daily-report` (from `develop`)
- **API:** `orderTimers` (03) sends it · Telegram, the owner group
- **Out of scope:** «الطلبات اتقفلت» for the owner (15) · any report on demand, weekly or monthly · points and balance (E9) · any Flutter code · prod
- **Decision points for the user:** none, all in `00-staff-bot.md`
- **Starts after:** orders/04 is merged (ratings, «تم التواصل»)

## Assumptions (user confirmed, 2026-12-26)

- N1 The window is 4:00 ص to 4:00 ص, Cairo. An order counts on the day it **ended**, not the day it was made. Example: ordered Sunday 11:00 م for Monday 2:00 م
  → it is in Monday's money. By the day it was made it would never be in any report. So each delivered order is counted once
- N2 «لسه مفتوحة» = what is open at 4:00 ص, with the numbers: mostly a «تم التوصيل» nobody tapped, or a scheduled order. Its money comes on the day it is tapped
- N3 The revenue = `bill.total` of the delivered orders, cash and transfer apart. The delivery fees in it, the item offers (`bill.savings`) and the codes
  (`bill.discount`) on lines of their own
- N4 Cancels: how many by the customer, the restaurant, the transfer time. Each one by the restaurant on its line: number, sum, reason, who tapped. «لم يستلم»
  is one of them
- N5 Money given back = «تم رد المبلغ» tapped inside the window, each with its order and who tapped
- N6 The 3 most ordered: pieces of an item in the delivered orders, all its sizes together, a meal counts as itself
- N7 Ratings given inside the window: the average with one decimal and how many. Each 1 or 2 stars on its line with its words, then «تم التواصل · {name}» or
  «محدش كلمه»
- N8 An empty part is left out. A day with nothing at all → one line. Over 4096 characters → it goes on in a second message, no line is cut
- N9 Sent between 4:00 and 4:59 ص by the minute run, once: `staff_state/report-{date}` is written after the send. A crash between the two can send it twice,
  never skips it. Telegram down for the whole hour → no report that day, an error in the log
- N10 The same run deletes `staff_questions` older than a day (01 T20)
- N11 A bad order doc is left out and logged with its id, and the report says «طلب واحد ماتقراش» so the money is never silently wrong

## Text

```
تقرير يوم الأحد 21 ديسمبر

الطلبات 42 · توصيل 30 · استلام 12
اتسلمت 37 · اتلغت 4 · لسه مفتوحة 1
مفتوحة · 1039

الإيراد 12,450 ج.م
نقدي 25 طلب · 8,200 ج.م
تحويل 12 طلب · 4,250 ج.م
منه رسوم التوصيل 640 ج.م
عروض الأصناف 310 ج.م · أكواد 150 ج.م

الإلغاء · العميل 1 · المطعم 2 · وقت التحويل خلص 1
1021 · 403 ج.م · صنف غير متوفر · محمود
1033 · 180 ج.م · تعذر التوصيل · محمود

اترد للعملاء 403 ج.م
1021 · 403 ج.م · محمود

الأكثر طلبا
بيتزا مارجريتا 14 · بيتزا ميكس لحوم 11 · كانز 9

التقييم 4.3 من 5 · 12 تقييم
1024 · 2 من 5 · وصل باردا · المندوب · البيتزا وصلت باردة · تم التواصل · محمود
1030 · 1 من 5 · محدش كلمه
```

A day with nothing: «تقرير يوم الأحد 21 ديسمبر · مفيش طلبات». «الطلبات» = delivered + cancelled + open.

## How it works

```
orderTimers, 4:00-4:59 ص, no staff_state/report-{date}
  ──▶ delivered, cancelled, refunded, rated inside the window + open now (5 queries)
  ──▶ staff_messages of the ones that need a name ──▶ dailyReport (pure) ──▶ owner group, silent ──▶ record · old questions deleted
```

New files: `functions/src/staff/{daily-report,run-report}.ts`. No new package, no new secret: `orderTimers` gets `TELEGRAM_BOT_TOKEN` and `TELEGRAM_GROUPS`.
Indexes: each query filters one field (`stageAt.delivered`, `cancel.at`, `refund.collectedAt`, `rating.at`, `status`), made by Firestore on its own.

## Server calls

| Moment | Function calls | Firestore | Telegram |
|---|---|---|---|
| the report | none more | ≈ 60 reads of the record in that hour · 1 per delivered, cancelled, refunded, rated and open order · 1 per name · 1 write | 1 message |

100 orders a day with half rated ≈ 230 reads a night.

---

## 01 — The report's words

- **Layer:** backend (pure TS)
- **Goal:** the orders of a day and the names → the text or texts, and the window (N1-N8, N11).
- **Touch:** create `functions/src/staff/daily-report.ts` (`reportWindow(now)`, `dailyReport(day, input)`) · `functions/src/orders/order-doc.ts` (`bill.savings`
  read) · `functions/test/unit/staff/daily-report.test.ts` · `functions/test/unit/orders/order-doc.test.ts`
- **Do NOT touch:** anything that reads or sends
- **Done when:** tests, the whole text: the sample above · nothing at all · no cancel, no refund, no rating → their parts are out · a by phone order with its fee ·
  «لم يستلم» delivery and pickup · a typed cancel reason and a comment with `<` · two sizes of one item together, a meal · the same count twice in the 3
  most ordered → by name · unreadable orders counted · over the limit → two messages · the window in winter and summer time · build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 02 — The report is sent

- **Layer:** backend
- **Goal:** once a night inside `orderTimers`, and the old questions go (N9, N10).
- **Touch:** create `functions/src/staff/run-report.ts` · `functions/src/index.ts` (the two secrets on `orderTimers`) · `functions/test/functions/run-report.test.ts` ·
  `functions/test/unit/index.test.ts` · `functions/test/rules/firestore.rules.test.ts` (`staff_state` refused to all)
- **Do NOT touch:** `firestore.rules` (deny all closes it: the test proves it) · `order-timers.ts`
- **Done when:** Emulator tests with a fake Telegram: 4:00 → sent to the owner group with no sound, recorded · 4:01 after it → nothing · fails at 4:00, works at 4:02 →
  one report · 3:59 and 5:00 → nothing · an order made yesterday and delivered today → in today's only · a failed report never stops the timers of the
  orders · questions of 2 days ago deleted, of an hour ago kept · build, lint, the three test commands clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 03 — Review, merge, deploy, try

- **Layer:** wiring
- **Goal:** the user reads a real report in the owner group.
- **Touch:** none (Build's progress files only)
- **Steps:** `@code-reviewer` opus on the whole branch: the money, each order once, no name or text in a log · PR · the user okays the merge on the review and the tests
  → from `develop`: deploy `orderTimers` → the next morning Build compares the report with the sample orders of that day, number by number
- **Done when:** the user said «تمام» on the report · the logs have no error
- **Model:** Opus
- **Owner:** Shared
- **Status:** todo

---

**Order:** 01 → 03. **For E9:** the points and the balance used, if the owner wants them in the report.
