# Checkout and payment / 04 — Staff messages on Telegram

_Status: **done** · merged PR #92, deployed to `hika-dev` 2026-12-22 · approved 2026-12-20 · P1, P2 = (a) · assumptions Y1-Y18 and the texts confirmed (user)._

- **Goal:** every order reaches the staff group on Telegram, with everything the kitchen and the courier need, and the group always
  shows where a transfer stands. Telegram being down never stops or slows an order.
- **Branch:** `feat/staff-telegram` (from `develop`)
- **API:** no callable. Firestore trigger `staffMessages` on `orders/{id}` · calls to the Telegram Bot API: `sendMessage`,
  `editMessageText`, `sendPhoto`, `sendDocument`
- **Out of scope:** every button and every answer from the group (first sub-feature of E8, `docs/plan/orders/00-staff-bot.md`) · reminders, late
  orders, daily summary, sold out, rating (E8) · any Flutter code · anything on prod
- **Decision points for the user:** resolved (P1, P2)
- **Starts after:** 03 is merged

## Decisions (user, 2026-12-20: both (a))

- **P1 An order that changes: the same message or a new one.** Telegram makes no sound when a message is edited.
  (a) one message per order that always shows the last state, and a short reply to it when somebody has to act or know · (b) a
  full new message for every change: the group fills up, and an old message of the same order still says the old state. **My pick: (a)**
- **P2 An order is cancelled (hold over, or by the customer) with a picture uploaded but not sent.** 03 P2 says that the staff are told
  and call the customer.
  (a) the message carries the picture itself and the phone number · (b) words and the phone number only, the picture is opened in the Firebase
  console. **My pick: (a)**: they see at once whether money was sent

## Assumptions (user confirmed, 2026-12-20)

**What the group gets**
- Y1 Cash order: the full message, with sound, at once, for a set time too (the slot is on its second line). The reminder before the slot is E8
- Y2 Transfer order: the full message at once and **without sound**, marked «لا تبدأ التحضير». Sound comes with the receipt
- Y3 Receipt sent: its picture as a reply, with sound: the amount, our account, the number or name it came from, the attempt
- Y4 Changed to cash: a short reply with sound, since the kitchen can start now. Changed to the other transfer method: only the message
  is edited
- Y5 Hold over or cancelled by the customer: a short reply without sound. With a picture (P2): with sound
- Y6 Area with its fee by phone: the message says «اتصل بالعميل لتحديد الرسوم» on its second line, and the total says «من غير التوصيل»
- Y7 An order too long for one message (4096 characters): the items go in messages of their own under it. Nothing is ever cut
- Y8 The words follow the app: no tashkeel, no punctuation, except `·` between two things on one line. The texts are below
- Y9 The phone is written as `+201…`: Telegram lists that form as a phone number, so a tap should offer the call. Tried in task 10

**When something goes wrong**
- Y10 The order is saved first, the message follows. If Telegram does not answer, the server tries again for 24 hours, at most 10 minutes
  apart, and then sends the state the order has at that moment, not the old one
- Y11 If the server stops exactly between sending and writing it down, the group can get a message twice. Never zero times
- Y12 Orders are handled one after the other, a message or two each. Telegram takes 20 messages a minute in one group
- Y13 Somebody deleted the message of an order: the next change sends it again
- Y14 Telegram moves the group to a new id (it does that when a group is upgraded): messages go on to the new id, and a log line asks for
  the secret to be changed
- Y15 An order doc that cannot be read is logged and not tried again
- Y16 Nobody is told by itself that Telegram is down: the logs show it. An email alert is set up with the release (E11)

**Security**
- Y17 The token and the group id are Functions secrets. The token is never in a log, and it is part of every Telegram address, so no
  address and no raw error is logged either. Logs hold the order id, the step and the error number
- Y18 The picture is sent to Telegram by our server. No public link to it is ever made. Our own copy goes after 2 days (03 P1), the one
  in the group stays

## Texts (final)

Full message, the design example. A line without a value is left out.

```
طلب 1024 · توصيل
الوصول 9:40 م
الدفع نقدا

1× بيتزا ميكس لحوم · متوسط
   بطاطس بالجبن
   ملاحظة · بدون بصل
1× صاروخ فراخ
2× صوص رانش

المجموع 445 ج.م
كود HIKA50 · خصم 50 ج.م
التوصيل 25 ج.م
الرصيد المستخدم 17 ج.م
الإجمالي 403 ج.م

أحمد
+201123456789
منطقة ج
بجوار مسجد النور
الموقع على الخريطة
```

| Part | Texts |
|---|---|
| First line | «طلب {number} · توصيل» · «طلب {number} · استلام من الفرع» |
| Second line | delivery «الوصول 9:40 م» · pickup «الاستلام 9:20 م» · set time «الخميس 22 أكتوبر · 6:00 م إلى 6:30 م» · by phone «اتصل بالعميل لتحديد الرسوم» |
| Payment | «الدفع نقدا» · «الدفع Vodafone Cash» · «الدفع InstaPay» |
| State, third line, nothing for `received` | «في انتظار التحويل · لا تبدأ التحضير» · «الإيصال قيد المراجعة · لا تبدأ التحضير» · «ملغي · انتهى وقت التحويل» · «ملغي · ألغاه العميل» |
| Items | flavor taken more than once «{name} 2×» · meal: one line for each part, with its size |
| Fee | «التوصيل {fee} ج.م» · «التوصيل مجاني» · by phone «التوصيل يحدد بالتليفون» and «الإجمالي من غير التوصيل {total} ج.م» · pickup: no line |
| Receipt | «إيصال طلب 1024» / «403 ج.م على Vodafone Cash» / «حسابنا 01000000000» / «محول من 01123456789» or «لم يكتب العميل اسم المحول» / «المحاولة 1» |
| Changed to cash | «طلب 1024 أصبح نقدا · يمكن بدء التحضير» |
| Hold over | «طلب 1024 ملغي · انتهى وقت التحويل» |
| Cancelled by the customer | «طلب 1024 ملغي · ألغاه العميل» |
| The last two, with a picture | + «رفع العميل صورة ولم يرسلها · اتصل به قبل أي شيء» / «{phone}» |
| Items in their own message | «أصناف طلب 1024» |

## How it works

```
orders/{id} written ──▶ staffMessages: one at a time, retried
   read the order as it is now + staff_messages/{id}
   ──▶ what is missing in the group? (pure) ──▶ send one step, write it down, next step
```

The run never looks at what the event says, only at the order now. So events that come twice or in the wrong order end in the same
place, and an order that changed while Telegram was down sends its last state once.

```
staff_messages/{orderId}     server only, closed by today's rules
  cardId int · cardKey string            the message, and the state it shows
  firstStatus string                     the status in the first message
  itemsSent int                          how many messages of items were sent (Y7)
  receiptAttempt int (0)                 the last receipt that was sent
  notices string[]                       'cash' | 'cancelled'
secrets: TELEGRAM_BOT_TOKEN · TELEGRAM_GROUP_ID
```

Nothing is written into the order: its owner reads it, and a write there would start the trigger again.

| Step | When |
|---|---|
| card | no `cardId` · or an edit was refused (Y13) |
| edit | `cardKey` differs from the state of the order |
| receipt | `payment.receipt.attempt` is higher than `receiptAttempt` |
| notice `cash` | `firstStatus` is `awaitingReceipt` and the order is cash now |
| notice `cancelled` | the order is cancelled by `hold` or `customer`, and the group saw it before or a picture is there |

| Telegram answers | Then |
|---|---|
| 429, 5xx, no answer in 20 seconds | fail, tried again later |
| 400 on an edit, «not modified» | done |
| 400 on an edit, anything else | a new card |
| 400 on `sendPhoto` (a very long screenshot) | the same picture with `sendDocument` |
| `migrate_to_chat_id` | again at once to the new id, and a log (Y14) |
| 400 on anything else, 401, 403, 404 | logged as an error, tried again later: the group or the token can be fixed meanwhile |

Facts read on 2026-12-20: Bot API 10.5: text 4096, caption 1024, photo 10 MB by upload with width + height up to 10,000 · Firebase: a
trigger can come twice and out of order, `retry: true` goes on for 24 hours with 10 to 600 seconds between tries · Secret
Manager: 6 active versions free.

New files: `functions/src/staff/{format,order-card,notices,telegram,steps,sync-order}.ts` · `functions/seed/telegram-groups.ts`.
No new package: Node's own `fetch` and `FormData`.

---

## 01 — Read the whole order

- **Layer:** backend (pure TS)
- **Goal:** everything the message needs from `orders/{id}`, typed and strict.
- **Touch:** `functions/src/orders/order-doc.ts` (`readFullOrder(data)`: what `readOrder` gives + number, type, address, contact, lines, bill,
  `payment.to`, `uploadFile`, `receipt`, `cancel`) · `functions/test/unit/orders/order-doc.test.ts`
- **Do NOT touch:** `readOrder` and who uses it · `build-order.ts`
- **Done when:** tests: every order made by `buildOrder` in its tests reads back: cash, transfer, pickup, set time, by phone, meal, flavors,
  no name · each part missing or wrong → `ConfigError('order')` · build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `FullOrder extends StoredOrder` (+ `FullPayment`, `FullTransfer`, `OrderCancel`, `OrderContact`), 93 tests. Strict beyond the plan: type and address agree,
  status and `cancel` agree, at least one line, `cancel.by` only `customer | hold` (E8 restaurant cancel extends it). Account readers copied from
  `checkout/payments.ts` (private there) · `points` not read · `contact.phone` stays `01…`, the `+20` form is task 02

## 02 — Words and numbers

- **Layer:** backend (pure TS)
- **Goal:** one place for how a time, a day, an amount, a phone and a customer's text look in the group.
- **Touch:** create `functions/src/staff/format.ts` (`clockText`, `dayText`, `money`, `phoneText`, `escapeHtml`, `sizeText`), on `cairoClock` of 01
  · `functions/test/unit/staff/format.test.ts`
- **Do NOT touch:** `core/cairo-time.ts`
- **Done when:** tests: 9:40 م, 12:00 م, 12:30 ص, summer and winter · «الخميس 22 أكتوبر» · a slot after midnight has the date of the clock ·
  25,000 · `01123456789` → `+201123456789` · `<b>`, `&` and a link tag in a name or a note come out as plain words
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `money` adds `ج.م` itself and a U+00A0 before the unit, like the app · midnight is «12 ص» as the app writes it · weekday and month names are in the file, not from ICU · `phoneText` refuses what `isPhone` refuses (24 tests)

## 03 — The message of an order

- **Layer:** backend (pure TS)
- **Goal:** an order → the text of the table above, in one message or more (Y7).
- **Touch:** create `functions/src/staff/order-card.ts` (`orderCard(order) → { card, items: string[] }`, `cardKey(order)`) ·
  `functions/test/unit/staff/order-card.test.ts`
- **Do NOT touch:** the order
- **Done when:** tests, each the whole text: the design example (403 ج.م) · transfer waiting, under review, cancelled both ways · pickup · set time · by
  phone (378 ج.م) · free delivery · no code, no balance, no name, no location · meal, flavor twice · 50 lines with notes of 500 → more than one
  message, each 4096 at most, every line there, none split · the later statuses of the schema (02) have a name too
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `cardKey` = 16 hex of sha256 over the card and the item messages · the state line is literally the third line (header, time, state, payment): to check at the phone run · later statuses from the design pages (`receiptRejected` «الإيصال اترفض» with no «لا تبدأ التحضير», for the user) · by phone wins over a time on line 2 (Y6) · length by `String.length` (35 tests)

## 04 — Receipt and short replies

- **Layer:** backend (pure TS)
- **Goal:** the words under the picture and the replies.
- **Touch:** create `functions/src/staff/notices.ts` (`receiptCaption`, `cashNotice`, `cancelNotice(order, hasPicture)`) ·
  `functions/test/unit/staff/notices.test.ts`
- **Do NOT touch:** `order-card.ts`
- **Done when:** tests: Vodafone Cash with its number · InstaPay with and without a name, a name of 60 · changed to cash · hold over and customer, each
  with and without a picture · a caption is never over 1024
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** the Vodafone Cash sender is shown as stored («محول من 01…»), not as `+20` · `cashNotice` refuses a transfer order · the cancel words are a copy of the private ones in `order-card.ts` (16 tests)

## 05 — Telegram client

- **Layer:** backend
- **Goal:** the four calls, with every refusal turned into a typed result.
- **Touch:** create `functions/src/staff/telegram.ts` (`telegram({ token, chatId, fetch })` → `sendText`, `editText`, `sendPicture`; HTML, link previews off,
  reply also when the first message is gone, silent or not, 20 seconds) · `functions/test/unit/staff/telegram.test.ts`
- **Do NOT touch:** anything outside `staff/`
- **Done when:** tests with a fake `fetch`, never the real Telegram: the body of each call · every row of the answers table · an answer that is not JSON ·
  a network error · no thrown error and no log holds the token, the address or the text
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `onMigrated(newId)` callback in place of a field on the result (fires also when the repeated call fails) · `sent` carries only `messageId` · the client never logs, never throws, never returns the description · 4096 and 1024 are the text builders job (71 tests)

## 06 — What is missing in the group

- **Layer:** backend (pure TS)
- **Goal:** order + record → the steps, in order.
- **Touch:** create `functions/src/staff/steps.ts` (`stepsFor(order, record, hasPicture)`) · `functions/test/unit/staff/steps.test.ts`
- **Do NOT touch:** the texts
- **Done when:** tests: new cash, with sound · new transfer, silent · receipt → edit, then picture · to cash → edit, then reply · to the other method → edit
  only · hold over and customer, with and without a picture · only `uploadFile` or `holdUntil` changed → nothing · all done → nothing ·
  first seen already cancelled, no picture → the card only · first seen already under review → card, then picture · a stop after each step → the
  rest only
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `stepsFor(order, record, { hasPicture, cardGone })`: `cardGone` is a flag, not a null record, so old receipts and notices are not sent again · first card silent for `awaitingReceipt | underReview`, a card sent again always silent · the cash notice still goes after a cancel (a cash order cannot be cancelled by the customer today, E8 decides) · the receipt goes also on a cancelled order (27 tests)

## 07 — Sync one order

- **Layer:** backend
- **Goal:** read, send, write down, until nothing is missing.
- **Touch:** create `functions/src/staff/sync-order.ts` (`syncOrder({ db, bucket, telegram, orderId })`) ·
  `functions/test/functions/sync-order.test.ts`
- **Do NOT touch:** `orders/{id}`: the test proves nothing is written there
- **Done when:** Emulator tests with a fake Telegram: the life of a transfer order up to each ending, and the record after it · the same event twice →
  one message · events in the wrong order → the last state · Telegram down, then up → every step once · down between the edit and the
  picture → only the picture is sent · receipt with no file in Storage → its words without a picture, logged · missing order → nothing · bad order → a log, no
  retry
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** file at `receipts/{uid}/{orderId}/{file}`, content type from the Storage metadata, not jpeg or png → words alone like a missing file · `hasPicture` = cancelled transfer with `uploadFile` not sent as a receipt · the record is written whole with `set` · `retry` throws `TelegramFailed` unlogged, `error` logs `{ orderId, step, status, code }` then throws · the test checks `updateTime` of the order too (21 Emulator tests)

## 08 — Trigger and secrets

- **Layer:** backend (trigger)
- **Goal:** `staffMessages` runs on every write of an order (Y10, Y12, Y17).
- **Touch:** `functions/src/index.ts` (`onDocumentWritten` on `orders/{id}`: `retry: true`, `maxInstances: 1`, `concurrency: 1`, 120 seconds, both secrets) ·
  `.gitignore` (`functions/.secret.local`, `functions/.env*`: not ignored today) · `functions/test/unit/index.test.ts` ·
  `functions/test/rules/firestore.rules.test.ts` (`staff_messages` refused for a guest and for the owner of the order)
- **Do NOT touch:** `firestore.rules` · the options of the other functions
- **Done when:** tests: path, region, retry, one at a time, both secrets bound to this function only · no secret in the repo (`git grep`) · build, lint and the three test
  commands clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `onDocumentWritten` from `firebase-functions/firestore`, no `cpu` needed for `concurrency: 1` · `onMigrated` logs the order id only, never the new group id · `firestore.rules` already closes `staff_messages` (deny all), only tests added · root `.gitignore` ignores `functions/.secret.local` and `functions/.env*` (7 + 5 tests)

## 09 — Find the group

- **Layer:** backend (setup script)
- **Goal:** the id of the group, without the user looking for it.
- **Touch:** create `functions/seed/telegram-groups.ts` (reads the token from the secret of `hika-dev` through the Firebase CLI, asks `getUpdates`, prints the name
  and the id of each group the bot is in, never the token) · `functions/package.json` (`telegram:groups`) ·
  `functions/test/unit/seed/telegram-groups.test.ts`
- **Do NOT touch:** the other seeds
- **Done when:** tests on sample answers: bot added to a group · a message in it · the same group twice → once · none → says what to do
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** the token comes from `firebase functions:secrets:access` through the shell (the CLI is a `.cmd` on Windows), checked against the bot token shape, never printed · left or kicked removes the group, a move is read from both sides · the empty hint says remove and add the bot again (privacy mode hides plain messages) · no `--dev` flag (25 tests)

## 10 — Review, test group, deploy

- **Layer:** wiring
- **Goal:** the user sees the messages in a real group before the merge, then `hika-dev` sends them by itself.
- **Touch:** none (Build's progress files only)
- **User first, with Build helping at every step (user, 2026-12-20):** one step at a time in the chat, in Egyptian Arabic: what to open, what to write,
  what should appear. Build waits for «تم», checks the step itself where it can (the secret exists, the bot answers, the group is found), and only then
  gives the next one. Build does everything that does not need the user's own account or the token
  1. In Telegram, `@BotFather` → `/newbot` → a name and a username. It gives the token. Never paste it in a chat or a file
  2. In a terminal in `F:\work\hika\hika_app`: `firebase functions:secrets:set TELEGRAM_BOT_TOKEN --project hika-dev-3fb2e`,
     then paste the token there
  3. A new private group «هيكا تجربة», and add the bot to it
- **Steps:** `telegram:groups` → the id is set as `TELEGRAM_GROUP_ID` · `@code-reviewer` opus on the whole branch: lost and double messages, token and customer data
  in logs first · PR · from the Emulator, orders are sent to the test group: cash, pickup, set time, by phone, a transfer to each of its endings, with and
  without a picture · the user reads them on the phone: lines in the right direction, a tap on the number, on the map, and which ones make
  a sound · → «تمام» → merge → from `develop`: deploy `staffMessages` only. The first trigger of a project can be refused while Google
  gives its permissions: wait some minutes and deploy once more
- **Done when:** the user okayed the messages · on `hika-dev` a real `placeOrder` call reaches the group, and no error is in the logs
- **Model:** Opus
- **Owner:** Shared
- **Status:** done
- **Result:** the user okayed the 9 sample orders from the Emulator and (a), (b) as built · the first deploy was refused by Eventarc, the second passed · the live test is a direct
  `orders/staff-test-9001` write on `hika-dev` (a real `placeOrder` needs `iam.serviceAccountTokenCreator` or Email/Password on dev for a test account: not changed) → card sent, record written, no error
  · secrets are set with `--data-file`, the CLI prompt mangled two pastes

---

**Order:** 01 → 10. 10 tasks (breakdown said 7).

**For E8 (buttons, `docs/plan/orders/00-staff-bot.md`):** `cardId` is the message that gets them · a new status, the fee and the buttons go into `cardKey` ·
the second and third attempt need only `receiptAttempt` · a cancel by the restaurant and of a cash order need their words.
**For E10:** the privacy text names Telegram · deleting an account does not delete messages in the group.
**For the release (E11):** its own bot and group on prod, both secrets there · an email alert on the errors of `staffMessages` (Y16).
