# Checkout and payment / 03 — Transfer backend

_Status: **approved** · 2026-12-20 · P1 = 2 days, P2 = (a) · assumptions R1-R20 confirmed (user).
Changed 2026-12-20 with plan 08: task 07 keeps `uploadFile` after a change to the other transfer method._

- **Goal:** everything that can happen to an order that waits for its transfer: the receipt is uploaded and sent, the method
  changes, the customer cancels, or the hold ends. A cancelled order always gives the code and the balance back.
- **Branch:** `feat/transfer-backend` (from `develop`)
- **API (`onCall`, region and instance cap from the global options):** `startReceiptUpload` · `submitReceipt` · `changePayment` ·
  `cancelWaitingOrder` (all new) · scheduled job `endHolds`, every minute · Storage `receipts/{uid}/{orderId}/{file}`
- **Out of scope:** any Flutter code (05, 08) · Telegram messages (04) · accepting or rejecting a receipt, attempts 2 and 3,
  cancelling a cash order (E8) · wallet history (E9) · anything on prod
- **Decision points for the user:** resolved (P1, P2)
- **Starts after:** 02 is merged

## Decisions (user, 2026-12-20: P1 = 2 days, P2 = (a))

- **P1 How long a receipt picture is kept.** It holds a name, a number and an amount, and nobody has set a limit.
  **Decided (user, 2026-12-20): 2 days** (first 30, changed the same day: a problem shows on the day of the order). Storage
  deletes every picture by itself 2 days after its upload, sent or not. The copy
  in the Telegram group is not touched by this
- **P2 The hold ends with a picture uploaded but «إرسال الإيصال» not tapped.** This customer has probably paid.
  (a) the order is cancelled as agreed (breakdown A15), and the Telegram message says that a picture is there, so the staff
  call the customer · (b) the server sends the picture itself: no order is lost, but it may be a wrong picture and the sender number is
  missing. **My pick: (a)**

## Assumptions (user confirmed, 2026-12-20)

**Uploading**
- R1 `startReceiptUpload` is called before every upload, a retry or another picture too. The server gives the file its name, and
  Storage takes that name only
- R2 Storage takes a picture only from the owner of the order, while the order waits for its receipt: JPEG or PNG, 5 MB at most.
  The app sends much less (it makes the picture smaller)
- R3 Nobody reads the pictures from the app: page 18 shows the one on the phone. E8 opens reading for the rejected receipt
- R4 Changing the picture leaves the old file in Storage, unseen. It goes with P1

**The hold**
- R5 An upload that starts in the last 10 minutes of the hold adds 10 minutes to it, once. Held until 10:05, upload at 10:01 → 10:15.
  An earlier upload adds nothing. 10 is fixed in the code
- R6 An upload cannot start after the end of the hold
- R7 The job ends a hold up to a minute late. Until it does, sending the receipt, changing the method and cancelling still work: a
  tap in the last second is never refused because the network was slow
- R8 The extra 10 minutes may pass the closing or the last moment of the set time by as much

**Sending the receipt**
- R9 Only the last picture that was started can be sent, and it has to be in Storage
- R10 Vodafone Cash: the number the money came from is required, with the rules of the account phone. InstaPay: a name or an address, optional,
  cleaned like the other texts, 60 characters at most
- R11 The order becomes `underReview` with attempt 1. Its expected time is not touched: the count starts when the payment is
  accepted (E8)

**Changing the method**
- R12 To the other transfer method: it must be on in `config/payments`, the new account is copied into the order, the number and
  the end of the hold stay
- R13 To cash: the order becomes `received`. The expected time is counted again from this moment with the same minutes: ordered 9:00 for
  9:45, changed to cash at 9:50 → 10:35. A set time stays
- R14 Nothing else is checked again: no price, no opening hours, no maintenance. The order was accepted before

**Cancelling**
- R15 One cancel step for the customer and for the job (and for E8): status, who cancelled, balance back, code usable again. All in one
  transaction, so two calls at once give the balance back once
- R16 An order whose account was deleted is still cancelled, with no balance to give back
- R17 One bad order doc never stops the job for the others. It is logged

**All four calls**
- R18 The same call again gives the same answer and writes nothing, so a lost answer is safe to retry
- R19 An order of another account and an order that is not there get the same answer
- R20 Logs hold the uid, the order id and an error code. Never the sender, the account or the file

## Request and response (final)

```
startReceiptUpload({ orderId })                                      → { file: string }
   the app uploads to receipts/{uid}/{orderId}/{file}
submitReceipt({ orderId, file, sender: string | null })              → {}
changePayment({ orderId, method: 'cash' | 'vodafoneCash' | 'instapay' }) → {}
cancelWaitingOrder({ orderId })                                      → {}
```

The app reads every result (status, hold, account) from the live order, not from the answer.

| Error | When | `details` |
|---|---|---|
| `unauthenticated` | no signed-in user | — |
| `invalid-argument` | wrong type, unknown or missing key, bad id · Vodafone Cash with no sender or a bad number · sender over 60 | — |
| `failed-precondition` | a refusal, first match in this order | `{ reason }`: `orderMissing` · `notWaiting` (sent, cancelled or cash already) · `holdOver` (`startReceiptUpload`) · `methodOff` (`changePayment`) · `pictureMissing` (`submitReceipt`) |
| `internal` | bad order doc, bad config, anything else | — |

**The same call again (R18):** `submitReceipt` with the file that was sent → `{}` · `changePayment` to the method the order has → `{}` ·
`cancelWaitingOrder` on a cancelled order → `{}`. `startReceiptUpload` gives a new name each time.

## Firestore and Storage

```
orders/{id}  (02) + these fields
  payment, transfer only:
    uploadFile string            the last name given, absent before the first upload
    holdExtended true            absent = not extended. `holdUntil` itself moves
    receipt { file, sender | null, sentAt, attempt: 1 }     absent until sent
  payment, after a change to cash: { method: 'cash' }, nothing else is kept
  cancel { by: 'customer' | 'hold', at }                    E8 adds the restaurant and its reason
users/{uid}.balance                     + bill.balance
promo_redemptions/{uid}_{CODE}          deleted
index: orders (status ASC, payment.holdUntil ASC)
receipts/{uid}/{orderId}/{file}         create by the owner, no read
```

This changes the breakdown draft: `receipt { }` in place of `sender`, `receiptPath` and `attempt`. 05 reads absent fields as «not yet».

Checked on 2026-12-20 on a separate Emulator (firebase-tools 15.11.0): a Storage rule that reads the order with `firestore.get` allows
the right upload, and refuses another name, a cancelled or missing order, another user, a PDF and 6 MB.

New files: `functions/src/orders/{order-doc,transfer-request,cancel-order,waiting-order,start-receipt-upload,submit-receipt,
change-payment,cancel-waiting-order,end-holds}.ts` · `functions/seed/setup-storage.ts` (P1).

---

## 01 — Read a stored order

- **Layer:** backend (pure TS)
- **Goal:** the parts of `orders/{id}` that 03 needs, typed and strict.
- **Touch:** create `functions/src/orders/order-doc.ts` (`readOrder(data) → { uid, status, createdAt, time, balanceUsed, code,
  payment }`) · `functions/src/core/errors.ts` (`order` in `ConfigDocName`) · `functions/test/unit/orders/order-doc.test.ts`
- **Do NOT touch:** `build-order.ts`
- **Done when:** tests: every order made by `buildOrder` in its tests reads back · the new fields absent and present · unknown status, negative
  balance, transfer with no `holdUntil` → `ConfigError('order')` · build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `readOrder` with `StoredOrder`. Absent `uploadFile` / `receipt` read as null, absent `holdExtended` as false; a written null is a bad doc, so 04-07 leave them out.
  The nine statuses are those of plans 02 and 05. `payment.to` is not read here (04 adds it)

## 02 — Requests

- **Layer:** backend (pure TS)
- **Goal:** the four payloads become typed requests, or are refused as a whole.
- **Touch:** create `functions/src/orders/transfer-request.ts` (4 parsers · `checkSender(method, raw)`, used once the method of the order is known) ·
  `functions/test/unit/orders/transfer-request.test.ts`
- **Do NOT touch:** `orders/request.ts`
- **Done when:** tests: each key missing, wrong, unknown · Vodafone Cash: `null`, 10 digits, not `01`, right number · InstaPay: `null`,
  blank → `null`, cleaned, 60 ok, 61 refused
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** four parsers and `checkSender`. The file is one path segment, `[A-Za-z0-9._-]` up to 100, no dot at the start. A Vodafone Cash number is not cleaned, as the
  account phone: 05 sends plain digits. The list of the three methods is written here again (`orders/request.ts` was not to change)

## 03 — Cancel step

- **Layer:** backend
- **Goal:** one place that cancels an order and gives everything back (R15, R16).
- **Touch:** create `functions/src/orders/cancel-order.ts` (`cancelOrder(tx, { ref, order, userExists, by, now })`, writes only) ·
  `functions/test/functions/cancel-order.test.ts`
- **Do NOT touch:** `place-order.ts`
- **Done when:** Emulator tests: balance 17 used → back, whole number · no balance used → `users` not written · code → its redemption is deleted and
  `previewCart` applies it again · no code · no user doc → cancelled, no user made · lines and bill of the order stay
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `cancelOrder` writes only. The status check in the caller's transaction is what gives the balance back once. A deleted account still loses its redemption doc

## 04 — `startReceiptUpload`

- **Layer:** backend (callable)
- **Goal:** name the next file and extend the hold when it is about to end (R1, R5, R6).
- **Touch:** create `functions/src/orders/waiting-order.ts` (`readOwnOrder(tx, uid, orderId)`: the read and the refusals that the four calls share) ·
  `functions/src/orders/start-receipt-upload.ts` · `functions/src/index.ts` · `functions/test/functions/start-receipt-upload.test.ts` ·
  `functions/test/unit/index.test.ts`
- **Do NOT touch:** the statuses of 02
- **Done when:** Emulator tests: the name is in the order and in the answer, a second call changes it · 10:01 for 10:05 → 10:15 with
  `holdExtended` · 10:12 again → still 10:15 · exactly 10 minutes left → not extended, one second less → extended · at 10:05:00 → `holdOver` · missing order, another's order,
  cash, cancelled, sent → their reason · region and instance cap
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `readOwnOrder` and `waitingPaymentOf` are apart, so 06-08 answer a repeated call before `notWaiting`. The name is a random UUID with no extension.
  06 and 07 add their reason to the `Refusal` type of `waiting-order.ts`, a file their Touch does not list

## 05 — Storage rules

- **Layer:** backend (Rules)
- **Goal:** only the picture the server asked for can be uploaded (R2, R3).
- **Touch:** `storage.rules` (`receipts/{uid}/{orderId}/{file}`: `create` only, the order read with `firestore.get`) ·
  `functions/test/rules/storage.rules.test.ts`
- **Do NOT touch:** `firestore.rules` · the deny-all of every other path
- **Done when:** tests: own waiting order with the given name ✓, JPEG and PNG · another name ✗ · another user ✗, also in their own folder with the order of
  someone else ✗ · guest ✗ · missing order ✗ · sent, cancelled, cash ✗ · PDF, no type ✗ · 5 MB ✓, one byte more ✗ · read, list, delete by the owner ✗
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** an overwrite is refused by `resource == null`: the Emulator treats sending a file again as a create. A lost answer after a full upload needs a new name (R1), for 08.
  `clearStorage()` of the rules library deletes only files at the root of the bucket, the test clears the folders itself

## 06 — `submitReceipt`

- **Layer:** backend (callable)
- **Goal:** the order goes under review with its receipt (R7, R9-R11).
- **Touch:** create `functions/src/orders/submit-receipt.ts` (the file is looked up in Storage before the transaction) · `functions/src/index.ts` ·
  `functions/package.json` (`storage` added to the emulators of `test:functions`) · `functions/test/functions/test-env.ts` (test bucket, `clearStorage`) ·
  `functions/test/functions/submit-receipt.test.ts` · `functions/test/unit/index.test.ts`
- **Do NOT touch:** the expected time of the order
- **Done when:** Emulator tests: Vodafone Cash and InstaPay, with and without a sender · order as in the schema · old name, or a name
  with no file → `pictureMissing` · the same call again → `{}`, `sentAt` unchanged · after the hold, before the job → accepted ·
  after the job → `notWaiting` · every other refusal · the old Emulator tests still pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** the picture is looked up once, before the transaction; a failure of Storage is `internal`, never `pictureMissing`. The same file again with another sender
  keeps the first sender. The Emulator does not check that the function may read the bucket: one real call in task 12

## 07 — `changePayment`

- **Layer:** backend (callable)
- **Goal:** the other transfer method, or cash (R12-R14).
- **Touch:** create `functions/src/orders/change-payment.ts` · `functions/src/index.ts` · `functions/test/functions/change-payment.test.ts` ·
  `functions/test/unit/index.test.ts`
- **Do NOT touch:** `checkout/payments.ts`
- **Done when:** Emulator tests: Vodafone Cash → InstaPay and back: new account, same number, same `holdUntil`, `holdExtended` and `uploadFile` kept, and
  `submitReceipt` takes that picture · method
  off → `methodOff` · to cash: `received`, `payment` has the method only, 9:00 for 9:45 changed at 9:50 → 10:35, pickup the same way, a set time stays ·
  cash with a broken `config/payments` still works · balance and code stay used · the same method again → nothing written · sent or cancelled →
  `notWaiting`
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** to cash replaces `payment` whole and writes `time.expectedAt` of an as soon as possible order only. The method the order already has answers `{}` whatever the status is (R18)

## 08 — `cancelWaitingOrder`

- **Layer:** backend (callable)
- **Goal:** the customer drops the waiting order (breakdown A19).
- **Touch:** create `functions/src/orders/cancel-waiting-order.ts` · `functions/src/index.ts` ·
  `functions/test/functions/cancel-waiting-order.test.ts` · `functions/test/unit/index.test.ts`
- **Do NOT touch:** `cancel-order.ts`, except for a fix
- **Done when:** Emulator tests: cancelled by `customer`, code and balance back · a second call → `{}`, balance back once · a cash order and
  a sent receipt → `notWaiting` · after it `placeOrder` takes a new transfer order
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** an order the job cancelled first answers `{}` too. The user doc is read only once the order is known to be waiting

## 09 — `endHolds`

- **Layer:** backend (scheduled job)
- **Goal:** every minute, cancel the orders whose hold is over (R7, R17).
- **Touch:** create `functions/src/orders/end-holds.ts` (`endHolds(db, now) → number`, one transaction per order that reads it again) ·
  `functions/src/index.ts` (`onSchedule` every minute, logs the count only when it is not 0) · `firestore.indexes.json` ·
  `functions/test/functions/end-holds.test.ts` · `functions/test/unit/index.test.ts`
- **Do NOT touch:** `resetSoldOut`
- **Done when:** Emulator tests: over → cancelled by `hold`, code and balance back · exactly at the end → cancelled · one second left,
  extended, sent, cash → not touched · a bad doc between two good ones → both cancelled, one log · nothing to end → 0, no write · schedule and region
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** each order is read again in its own transaction. A bad doc is logged every minute until it is fixed; one whose `holdUntil` is not a time never matches the query.
  The Emulator does not check the index: task 12 waits for it before the functions

## 10 — Calls at the same time

- **Layer:** backend (tests, and fixes in 04-09 if one fails)
- **Goal:** prove what cannot be seen by eye.
- **Touch:** `functions/test/functions/transfer-guards.test.ts` · the files of 04-09 only for a fix
- **Do NOT touch:** the contract
- **Done when:** tests: receipt and job at once → either under review or cancelled, never both · customer cancel and job at once → balance back once ·
  change to cash and cancel at once → one wins, and the balance matches it · two runs of the job at once → balance back once · two uploads started at once → one extension ·
  logs hold no sender, account or file name
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** no bug found, no source change. The loser never answered `internal` in 48 races; the tests still accept it as in 02 (user's (a)). On the Emulator the cancel always beat
  the change to cash: the other side was checked once by hand

## 11 — Old pictures are deleted

- **Layer:** backend (setup script, P1)
- **Goal:** Storage deletes `receipts/` pictures after 2 days by itself.
- **Touch:** create `functions/seed/setup-storage.ts` (a lifecycle rule on the bucket: delete, age 2, prefix `receipts/`; the same `--dev` guard
  as the other seeds) · `functions/package.json` (`setup:storage`) · `functions/test/unit/seed/setup-storage.test.ts`
- **Do NOT touch:** the other seeds
- **Done when:** tests: the rule is added once, a second run changes nothing, another rule on the bucket stays · prints what it did
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `npm run setup:storage -- --dev`. Reads the rules of the bucket and writes only when ours is missing or has another age; with no bucket it stops, and never makes one.
  No Emulator run: it has no bucket settings. The first run in task 12 shows the kept rules, the second must change nothing.
  After the review: it turns soft delete off too (user's (a), 2026-12-21), or deleted pictures stay 7 more days

## 12 — Review, samples, deploy

- **Layer:** wiring
- **Goal:** the user sees the life of a transfer order before the merge, then `hika-dev` gets it.
- **Touch:** none (Build's progress files only)
- **User first:** Storage switched on in the Firebase console of `hika-dev`, region `europe-west1`. The region cannot be changed later.
  Checked 2026-12-20: not on yet, `hika-dev` and prod have no Storage bucket (only the two that Functions made)
- **Steps:** `@code-reviewer` opus on the whole branch, money and Rules first · PR · for the user, from the Emulator, the same order (403 ج.م, code
  and 17 ج.م of balance) after each ending: receipt sent, changed to cash, cancelled, hold over, with the balance and the code before and after ·
  → «تمام» → merge → from `develop`: Firestore index (wait until it is ready), Storage rules (the CLI asks once to let Storage read Firestore: yes), then the 4 callables,
  `endHolds` and `placeOrder`, then `setup:storage --dev`
- **Done when:** the user okayed the samples · on `hika-dev`: `endHolds` runs with no error in the logs for 5 minutes (the Emulator does not check
  the index), and one test order is uploaded, sent and one is left to end by itself
- **Model:** Opus
- **Owner:** Shared
- **Status:** done
- **Result:** PR #90 merged. On `hika-dev` from `develop` (2026-12-21): index, Storage rules with their permission (the CLI skips that question outside a terminal: `--interactive --force`),
  `setup:storage`, 5 functions, then `endHolds`. Live test with a made-up account: one order ended by itself, one uploaded and sent, wrong name / PDF / overwrite / read
  refused. The test data and the temporary role are gone, `counters/orders` stays at 1002

---

**Order:** 01 → 12. 12 tasks (breakdown said 11).

**For 04:** new messages come from the order itself: created waiting, `receipt`, changed to cash, `cancel.by` · P2 (a): on `cancel`, look for
`uploadFile` in Storage and say so in the message, for the customer's own cancel too.
**For 05:** `uploadFile`, `holdExtended`, `receipt`, `cancel` are optional in the order · the upload needs a content type (`image/jpeg` or `image/png`) ·
`holdUntil` can move by 10 minutes while the page is open.
**For 08:** call `startReceiptUpload` again for every retry · a picture that was uploaded stays valid after a change to the other transfer
method: decide there whether the page keeps it · the `expired` page has no word for a customer who did pay: settle it there.
**For E8:** `cancelOrder` is ready for the restaurant and for cash orders · owner read on `receipts/` · attempts 2 and 3 open `startReceiptUpload`
and `submitReceipt` to `receiptRejected` · the expected time starts again when the payment is accepted.
**For E10:** deleting an account: its waiting order first, then its pictures.
**For the release (E11):** on prod: Storage on, index, Storage rules with their permission, `setup:storage`.
