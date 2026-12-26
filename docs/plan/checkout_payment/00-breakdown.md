# E7 — Checkout and payment · Breakdown

_Status: **approved** · 2026-12-20 · D1-D4 = (a) · A1-A24 confirmed (user) · D5 = (a), settled in the bot talk.
Built on the design review `00-design-review.md` (artifact version `1797720211-3c60`), the E5 cart and the E6 address plans._

Goal: a signed-in customer turns the cart into a real order: delivery or pickup, as soon as possible or at a set time,
cash or transfer. The server prices and checks everything again, the transfer is held until its receipt arrives, and the
staff get every order on Telegram. Milestone **M3, first order**.

## Flow

```
Cart «إتمام الطلب» ──▶ 16 checkout ── time ──▶ 17 time sheet
                         │ ├─ no address / area only ──▶ 7C (E6) · «تغيير» ──▶ «التوصيل إلى» (E6)
                         │ └─ phone «تغيير» ──▶ phone sheet (this order only)
                         ▼ placeOrder
   something changed ──▶ nothing is sent, scroll to the alert, new total ──▶ second tap
   no answer ──▶ «جار التأكد» ──▶ the order is there ──▶ go on  ·  not there ──▶ «لم يصل الطلب» ──▶ try again, never twice
   cash ─────────────────────────────────▶ 19 confirmation
   transfer ──▶ 18 transfer (held) ── receipt sent ──▶ 19 confirmation, under review
                  │                └─ method changed to cash ──▶ 19 confirmation
                  ├─ back ──▶ home, the hold goes on (D1)
                  └─ hold over ──▶ order cancelled, code and balance given back, items return to the cart
```

## Design sources (`docs/brief/design/project/`)

| Part | Pages | In E7 |
|---|---|---|
| Checkout, base states | `M5-16-Checkout` `-Full` `-FirstTime` `-AreaOnly` `-Missing` `-PhoneSheet` `-PhoneError` `-Pickup` `-Transfer` `-TransferOff` `-OutRange` `-OutRangePay` `-OutRangeClosed` `-Closed` | 06 |
| Time sheet | `M5-17-*` (10) | 06 |
| Sending and changes at confirm | `M5-16-Offline` `-Sending` `-SendError` `-C*` (11) | 07 |
| Confirmation | `M5-19-Confirm` `-Cash` `-Scheduled` `-Pickup` `-OutRange` `-Story` `-Reduced` | 07 |
| Transfer | `M5-18-*` (17) · `M5-16-TransferWaiting` · `M5-19-Transfer` | 08 |
| Notifications sheet | `M5-19-PermCash` `-PermTransfer` `-PermStory` | 09 |
| Receipt rejected, waiting for the receipt in tracking | `M6-21-*` `M6-20-Hold` | **E8** |

## Sub-features (in order)

| # | Sub-feature | Branch | Contents | Depends on | ~Tasks |
|---|---|---|---|---|---|
| 01 | `checkout_options` (backend) | `feat/checkout-options` | Pure times module in Cairo time: as soon as possible or not, first and last slot, today / tomorrow, the last moment of a transfer (S1, T1, L8) · strict readers: opening hours, pickup time, `config/payments` · callable `checkoutOptions`: times, payment methods on or off with the reason · config seed | E6 01 | 8 |
| 02 | `place_order` (backend) | `feat/place-order` | `orders/{id}` schema · the pricing of `previewCart` becomes one function that also runs inside a transaction · callable `placeOrder`: same request id → same order, compares with what the customer saw, answers `placed` or `changed` with the new bill, checks area, time, method, phone, waiting transfer, maintenance and version · order number, code used, balance taken, all in one transaction · rules: own orders read only · emulator tests, two calls at once included | 01 | 13 |
| 03 | `transfer_backend` | `feat/transfer-backend` | Storage rules for `receipts/{uid}/{orderId}/` (own waiting order, image, max size) · callables `startReceiptUpload`, `submitReceipt`, `changePayment`, `cancelWaitingOrder` · job every minute that ends the holds · one shared cancel step that gives the code and the balance back | 02 | 11 |
| 04 | `staff_telegram` (backend) | `feat/staff-telegram` | Bot token and group id as Functions secrets · messages: new order, receipt with its picture, changed to cash, hold over, cancelled by the customer (D5) · sent after the order is saved, retried, never blocks the order · messages only, the buttons are E8 (`docs/plan/orders/00-staff-bot.md`) | 02, 03 | 10 |
| 05 | `checkout_data` (app data) | `feat/checkout-data` | New features `lib/features/orders/` (order entity and statuses, live order, waiting transfer; E8 grows it) and `lib/features/checkout/` (options, draft, what changed between two bills as a sealed list, phone for this order) · repositories, use cases, failures mapped, request id kept until a sure answer | 02, 03 | 13 |
| 06 | `checkout_screen` | `feat/checkout-screen` | Page 16 up to the button: method switch, address block with the E6 card and sheets, time block, time sheet 17, phone sheet, 3 payment cards, bill · closed, by phone area, pickup with maps and call, first time, area only, transfer off | 05, E6 05 | 15 |
| 07 | `confirm_order` | `feat/confirm-order` | Sending, offline, error, the 11 cases at confirm, stacked alerts and scroll · cart emptied after the order · page 19 with the stamp: cash, set time, pickup, by phone area · **first real order on the phone** | 06 | 14 |
| 08 | `transfer_screen` | `feat/transfer-screen` | Page 18: copy, InstaPay link, gallery / camera, smaller picture, upload that outlives the page and starts again with the app, sender, countdown, method sheet, back sheet, hold over with an empty or a full cart · «يوجد طلب في انتظار التحويل» sheet · way back to a waiting transfer (D1) · page 19 under review | 07, 04 | 17 |
| 09 | `order_permission` | `feat/order-permission` | Notifications sheet after the stamp, its motion and the reduced one, twice at most (O4) · system permission (D4) | 08 | 5 |
| 10 | `by_phone_while_closed` | `feat/by-phone-while-closed` | Added 2026-12-25 (user), changes L8: a by phone area takes orders while closed, the order waits for the opening, silent staff card, new texts · the message at the opening is in orders/03 | 09 | 9 |
| 11 | `local_bill_and_times` | `feat/local-bill-and-times` | Added 2026-12-25 (user), changes 01, 02, 05, 06, 08 and E5: the bill of the cart and the times of the checkout are worked out on the phone, `previewCart` only when the cart opens after a change or for a new code, `checkoutOptions` deleted, a transfer at any time with a full hold | 10 | 15 |
| 12 | `payment_logos` | `feat/payment-logos` | Added 2026-12-26 (user): the real Vodafone Cash and InstaPay logos and a new cash mark in the checkout, the change method sheet and the transfer page | 11 | 4 |

**Total ≈ 119 tasks.** 01-04 are backend only, merged and deployed to `hika-dev` before 06 runs on the phone.
01-04 touch `functions/` and rules only, so they are also the work of a separate Backend lane if the user opens one when
Build gets here (pipeline §1): they do not wait for E6 02-05.

## Backend shape (draft: the final one is in plans 01-03)

```
config/app        + pickupMinutes · branch { name, address, phone, mapsUrl }            public read
config/payments   vodafone { number, name } | null · instapay { address, name, link | null } | null
                  holdMinutes 60 · reviewMinutes 10                                      server only
orders/{requestId}  owner read · written by the server only
  uid · number · status · createdAt · type: delivery | pickup · area, address (copy) · contact { name, phone }
  time { kind: asap | slot, from, to } | null (by phone area)
  waitsForOpening { opensAt | null } | null   (plan 10: a by phone order sent while closed)
  payment { method, to (copy), holdUntil, sender, receiptPath, attempt }
  lines[] (names, choices, prices, copy) · cart (as sent, to return it) · bill · code · balanceUsed · points
counters/orders     server only
receipts/{uid}/{orderId}/{file}   Storage

(checkoutOptions was deleted by plan 11, 2026-12-25)
placeOrder({ requestId, cart, type, place, time, phone, method, seen, appVersion })
                                                              → placed { orderId } | changed { bill, reasons }
startReceiptUpload({ orderId }) · submitReceipt({ orderId, file, sender? })
changePayment({ orderId, method }) · cancelWaitingOrder({ orderId })
```

## Decisions (user, 2026-12-20: D1-D4 = (a))

- **D1 Way back to a waiting transfer before E8.** The back sheet promises «يمكن رفع الإيصال لاحقا من الرئيسية», the Home
  order card is E8, and no page draws it for an order that waits for its receipt (only `M6-20-Hold` in tracking does).
  (a) one small Claude Design variant now, the Home order card with «بانتظار صورة الإيصال», the hold time and «رفع الإيصال» ·
  08 builds the card for this case only, E8 adds the other stages · (b) no card until E8: the only way back is a second
  order by transfer and its sheet, so a customer who leaves usually loses the order. **My pick: (a)**
- **D2 Second tap after `cinstant` and `carea`** (left open by the design review). No time is chosen, or the area is closed,
  and the button is active.
  (a) the tap does what the first button of the alert does: opens the time sheet · opens «التوصيل إلى» · (b) the tap only
  scrolls back to the alert. **My pick: (a)**, same for `cslot`
- **D3 Closed by hand** (`closedNow`, no known time to open again).
  (a) as soon as possible is off with «مغلق الآن» alone, today's slots are hidden, tomorrow's can be booked · a by phone area
  waits until it opens · (b) no order at all, not even for tomorrow. **My pick: (a)**: the cart and Home already say «يمكن
  الطلب لوقت لاحق». For a holiday of some days the owner uses the maintenance switch.
  **Changed by plan 10 (2026-12-25):** a by phone area does not wait any more, its order is taken and called after the opening
- **D4 Notifications sheet (19), while push itself is E8.**
  (a) the sheet and the system permission now, with `firebase_messaging` (in the architecture since discovery), E8 adds the
  token and the messages · (b) all of it moves to E8. **My pick: (a)**: nothing is released in between and E8 is already the
  biggest epic
- **The bot changes the order status** (user, 2026-12-20), not the Firebase console only. Talked through the same day, every point is in
  `docs/plan/orders/00-staff-bot.md`: E7 sends the messages, all the buttons are the first sub-feature of E8
- **D5 What a Telegram message holds.** ✓ (a) the full order (user, 2026-12-20): number, name, phone, area, description, map link, items with
  their choices, notes, total, payment, time · the group is private and the privacy text (E10) says it

## Assumptions (user confirmed, 2026-12-20)

**Times**
- A1 The server gives the times, the app only shows them: one place for the rules, always Cairo time, a wrong phone clock
  changes nothing. This is why `M5-17-Loading` exists
- A2 As soon as possible ends at the earlier of: closing − the area time (S1) and `lastOrder` in the config (2:30 ص today),
  since Home and the menu already count as closed after it. A by phone area stops at `lastOrder` too: this is earlier than
  «until closing» in L8. **Changed by plan 10 (2026-12-25):** a by phone area never stops, after `lastOrder` its order is taken
  and waits for the opening (`waitsForOpening`)
- A3 Restaurant closed on opening the page: the first slot is chosen by itself, as drawn. After a change at confirm nothing
  is chosen by itself
- A4 «Kitchen busy» changes no time, as today: the config has no number for it
- A5 After midnight «today» is still the day that opened: «الليلة» until closing, then «اليوم» from the opening

**Order**
- A6 Order numbers go up by one and start at 1001, never reset. The staff and the customer use the same number
- A7 One order per request id: a second tap, a retry or a lost answer never makes a second order. The id changes only after
  a sure answer
- A8 The whole cart is emptied after the order, sold out lines included, for a transfer too. Its lines are kept in the order
  to return them when the hold ends
- A9 The code counts as used and the balance is taken when the order is made, and both come back with a cancelled hold.
  Points are only written in the order, they are added on delivery (E9). The wallet history starts in E9
- A10 The order keeps a copy of names, prices, address and phone: a later change in the menu or in the address does not
  touch it. Kitchen notes (140 characters) go with their line: `previewCart` does not take them, `placeOrder` does
- A11 Maintenance or an old version at confirm: the order is refused and the existing page opens (menu 08 K2)
- A12 No profile → the phone step, then back to checkout. Session lost → the existing sheet, checkout stays open and goes on
  after a sign-in to the same account
- A13 No limit on the number of cash orders of one account. A phone number is not verified, so fake orders are possible: the
  staff call before they prepare, App Check comes in E11

**Transfer**
- A14 A method with nothing in `config/payments` is not shown. Both missing → cash only
- A15 A hold is extended once, by 10 minutes at most, and only when an upload started before its end. «إرسال الإيصال» has to
  be tapped inside it
- A16 The 3 attempts count receipts that were sent. Changing the picture before sending and a failed upload do not count, so
  E7 always sends the first one
- A17 The hold ends on the server, up to a minute late. The app waits for the order itself to change, never for its own clock
- A18 The hold ended while the app was closed: on the next open the items go back to an empty cart with a snackbar in the
  words of the `expired` page. A cart with items is not touched and the snackbar offers «إضافة الأصناف إلى السلة»
  (changed in plan 08: «عرض التفاصيل», which opens the page with that button and a way to call)
- A19 «إلغاء الطلب السابق» cancels at once, with no second question, and gives the code and the balance back. Its items do
  not return: the cart has the new order
- A20 Method sheet on pickup: the line under cash is «في الفرع عند الاستلام» (only the delivery one is drawn)
- A21 Staff hear about a transfer order when it is made («في انتظار التحويل»), then when the receipt comes or the hold ends,
  as the approved Telegram list says

**Pages and packages**
- A22 «تتبع الطلب» opens a temporary page until E8, like the other tabs had before their epics
- A23 New packages, all in the architecture since discovery, all by flutter.dev or firebase.google.com: `firebase_storage`
  14.2.0, `image_picker` 1.2.4, `firebase_messaging` 17.2.0 (with D4 (a)). They fit our Dart, Flutter and `firebase_core`. No
  image compression package: `image_picker` makes the picture smaller itself
- A24 On Android the camera opens through the system and asks for no permission, so `M5-18-Denied` is mostly an iOS case: built
  now, checked on a device when the iOS build starts

## Needed from the user

| What | Before |
|---|---|
| D1 (a): run one small prompt in Claude Design (written after the approval) | plan 08 |
| Telegram: a bot from @BotFather and a private test group. The token goes into the Functions secrets by the user's own hand, never in a chat or a file | 04 |
| Storage switched on in the Firebase console of `hika-dev`, if it is not yet | 03 deploy |
| Vodafone Cash number and InstaPay address, with their names (test values until then) | 08 phone run |
| The InstaPay payment link, tried on a real phone | plan 08 |
| Branch address, phone, map link, pickup time (test values until then) | 06 phone run |

## Moved out of E7

- **E8:** the buttons of the staff bot (first sub-feature) · tracking and its waiting state, orders tab, rejected receipt and attempts 2 and 3, cancel by the customer after a
  cash order, push, late and reminder jobs, the other Home order cards
- **E9:** points added on delivery, wallet history
- **E10:** privacy text with Telegram and receipts, account deletion removes receipts and orders data
- **E11:** App Check and rate limits on the callables, `config/payments` and secrets on prod

## Doc updates on approval (✓ done 2026-12-20)

- `00-project-overview.md`: staff change the order status from the Telegram bot (details after the bot talk) · checkout (no courier notes), payment (sender number, shorter hold, one waiting transfer)
- `00-roadmap.md`: E7 row · `00-architecture.md` §5 and §6: `orders`, `config/payments`, the callables, no compression package

## Review

`@code-reviewer` **opus** for every sub-feature (money in all of them, rules in 02 and 03). Phone run after 06, 07, 08 and
09. For 01-03 the user okays sample answers from the Emulator, for 04 the messages in the test group.
