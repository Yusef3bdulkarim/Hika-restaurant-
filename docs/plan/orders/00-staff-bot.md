# Staff bot — what was agreed

_Status: **decided** · 2026-12-20, the four groups 2026-12-26 (user, one point at a time). Input for `checkout_payment/04-staff_telegram.md` (messages) and for
the E8 breakdown (buttons)._

## Decisions

| # | Point | Decided |
|---|---|---|
| S1 | Stages | 3 taps, the same stages as the tracking page: «بدء التحضير» → «خرج للتوصيل» (pickup: «جاهز للاستلام») → «تم التوصيل» (pickup: «تم التسليم»). No «accept the order» step, «تم التوصيل» is always a real tap |
| S2 | Who may tap | Stages and the delivery fee (S6): anyone in the group · accept or reject a receipt, cancel an order: **admins of the Telegram group** only. People are added and removed in Telegram itself |
| S3 | Wrong tap | Preparing, on the way and ready: one tap, with «رجوع خطوة» next to it · what cannot be undone (delivered, cancel, accept or reject a receipt) asks «متأكد» first. A push that already reached the customer is not taken back, the tracking page follows at once |
| S4 | Receipt | «قبول» and «رفض» under the picture · reject opens the 4 drawn reasons (`M6-21-*`): not clear, amount short, transfer not found, receipt of another order · for «المبلغ ناقص» the admin types the amount that arrived, the bot shows what is left and asks once more |
| S5 | Cancel by the restaurant | At any stage before delivered, by an admin · ready reasons: «صنف غير متوفر» · «تعذر الاتصال بالعميل» · «بناء على طلب العميل» · «تعذر التوصيل» · or «سبب آخر», typed, 150 characters at most. The customer sees the reason |
| S6 | Fee by phone | After the call the staff type the fee only. The order gets the fee and its real total (378 + 40 = 418 ج.م), and «بدء التحضير» shows after that. **No time is recorded**: such an order has no expected time and no late alert |
| S7 | Message content (D5) | The full order: items with their choices and notes, total, payment, time, name, phone, area, description, map link. The privacy text (E10) says that this is kept on Telegram |
| S8 | When | E7/04: messages only · all the buttons: the first sub-feature of E8, with the status rules and the customer's push |

Older decisions that stay: receipts and refunds belong to the owner · the customer cancels a cash order until preparing starts and a
transfer until the receipt is sent · refund in cash from the branch within 24 hours · 3 receipt attempts.

## Settled in E8 (`00-breakdown.md`, 2026-12-22)

- Refund: «كم وصل» after a paid cancel, then «تم رد المبلغ», admins only (breakdown A4)
- Fee by phone: the order page has a state before and after the fee (`M6-20-ByPhone`, `-ByPhoneFee`), A5
- Typed answers belong to the asker, «رجوع» closes them, 30 minutes at most (A9) · admin check by `getChatMember` on every admin tap (D4)
- Delay buttons «تأخير 15» «تأخير 30» (A6) · the messages of E8 come from the `orderTimers` job and `dailySummary` (A13-A16)

## Telegram facts (Bot API 10.5, read 2026-12-20)

- A tap calls our own address (webhook). `secret_token` comes back in the header `X-Telegram-Bot-Api-Secret-Token`: refuse a call without it
- Button data: 64 bytes at most · every tap needs `answerCallbackQuery` · a tap carries the id and name of the person
- Checking another member with `getChatMember` is only guaranteed when the bot is an admin of the group. `getChatAdministrators` states no such condition
- A typed answer works with `ForceReply`, with privacy mode on
- `getUpdates` and a webhook do not work together: the script of 04 that finds the group stops working after E8
- A message with inline buttons can be edited, no time limit is stated

## Four groups (2026-12-26, user, one point at a time)

Changes S1, S2, S4 and S5 above and A3, A7, A13-A16, D4 of the breakdown. Written into the plans in Prep step 54c: 01 (the orders group), 13 (kitchen,
alerts, «جاهز»), 02 (push), 03 (alerts of time), 04 (bad rating), 14 (report), 15 (panel). The built card (E7/04) changes through 01 and 13.

| # | Point | Decided (user) |
|---|---|---|
| T1 | Groups | Three: cashier, kitchen, owner. One group for everything is out |
| T2 | Cashier | Gets every order first and holds everything about it. Cash: taps «بدء التحضير». Transfer: checks the money, accepts, then «بدء التحضير». Has both accounts (Vodafone Cash and InstaPay) in front of them, so the check is on the account, not on the picture |
| T3 | Kitchen | Gets an order only after «بدء التحضير» |
| T4 | Kitchen taps «خلص» | When the food is done. It is heard at the cashier and in the app, the cashier does not do this step |
| T4b | «خلص» and the customer | Pickup: the customer gets «طلبك جاهز» at once. Delivery (a): the page stays on «قيد التحضير», the cashier gets «طلب 1024 جاهز» with sound and taps «خرج للتوصيل» when the courier really leaves. No change in the app, no fifth stage |
| T5 | No «admins» | The confirmations belong to the cashier, no check of a group admin |
| T6 | Owner | A full report at the end of each day: orders, money, cancelled. Nobody else gets it |
| T7 | Cancel | An order cannot be cancelled once it is being prepared |
| T8 | Not received | «لم يستلم» at the cashier, after «خرج للتوصيل» only (pickup: after it is ready), with «متأكد». The order ends as cancelled by the restaurant, reason «تعذر التوصيل»: not in the revenue, no points, a paid transfer goes to the refund. No new design |
| T9 | Couriers | Not in any group: the restaurant has no couriers of its own, it calls different people (tuk-tuk, motorcycle) by phone |
| T10 | Words for the courier | The cashier's «طلب 1024 جاهز» (T4b) carries what the courier needs: name, phone, area and description, map link, «المطلوب تحصيله 403 ج.م» or «مدفوع · لا يحصل شيء». The cashier copies it to WhatsApp or reads it on the phone. One message, not two |
| T11 | Late | Counted until «خرج للتوصيل» only (changes L1 of orders/03, a pickup already stops at ready). After it nobody at the door taps. Accepted: a courier late on the road gives no alert. «تم التوصيل» is tapped by the cashier when the courier tells them or comes back |
| T12 | Not started | «طلب 1024 مستني بدء التحضير من 5 دقايق» with sound, once more after 10 minutes, then no more. Not for a scheduled order (45 minutes reminder), a receipt in review (its own alert, the 5 minutes start at the accept) or an order sent while closed (the message at the opening) |
| T13 | Alerts group | A second group for the cashier, alerts only, so the orders group stays clean. The groups are four: orders, alerts, kitchen, owner |
| T14 | An alert | Has «افتح الطلب», a link to the card of that order in the orders group, and is deleted by the bot when it is handled: the alerts group shows only what still waits |
| T15 | Orders group | The card of every order with its buttons (a new order with sound) · the receipt picture with accept and reject · the customer cancelled or changed to cash |
| T16 | Alerts group | All with sound: not started (T12) · receipt waiting for review · rejected with no answer · scheduled soon · late · «طلب 1024 جاهز» with the courier's words (T10) · the customers to call at the opening |
| T17 | Kitchen card | Number, delivery or pickup, the time, items with choices and notes, «خلص». No name, phone, address or money. With sound |
| T18 | After «خلص» | The card becomes one line «طلب 1024 خلص 9:20» with «رجوع» for a wrong tap, and is deleted when the cashier taps «خرج للتوصيل» or «تم التسليم». A step back by the cashier: «وقف طلب 1024» with sound, and the card is deleted |
| T19 | Daily report | Owner group only, 4:00 ص, silent, one message, replaces the summary of orders/03. Orders (delivered, cancelled, open, delivery, pickup) · revenue, cash, transfer, the delivery fees in it, discounts and codes · cancels by whom, and each one by the restaurant with its order, sum, reason and name · money given back, each with its order and name · the 3 most ordered · the average rating and each bad one with its words. An empty part is left out |
| T20 | Bad rating | No ratings group. 1 or 2 stars go to the alerts group with the words, the name, the phone, «افتح الطلب» and «تم التواصل», which deletes the alert. The daily report says «تم التواصل · {name}» or «محدش كلمه» next to it |
| T21 | Who edits what | Cashier, the shift: an item or a size sold out or back, kitchen busy, orders closed now and open again. Owner, in the owner group: all of that and prices, discounts, items, photos, meals, banners, codes, areas and fees, hours. The owner group hears «الطلبات اتقفلت 9:15 م · {name}» and when they open again, nothing for sold out and busy |
| T22 | The shift panel | One pinned message on top of the alerts group: open or closed, what is sold out today, «نفد اليوم», «المطبخ مشغول», «اقفل الطلبات» (with «متأكد»). «نفد اليوم»: section → tick the items, or «القسم كله», a size through «الأحجام» → «حفظ». Back: the same screen, the tick taken off; all of it is back at 3:00 ص by itself (`resetSoldOut`, built). The message per sold out item (orders/03 L21, L22) is dropped, the panel shows it. An add-on or a flavor that ran out: nothing is built, the cashier calls |
| T23 | Not in the bot | The owner edits nothing in Telegram: prices, discounts, items, codes and the rest go to a small admin app, built after the release (`docs/plan/admin_app/00-decisions.md`). This changes the owner part of T21. The owner group keeps the daily report and the closed and open news |
| T24 | Accept and start | In place of «متأكد» after «قبول» the card shows «قبول وبدء التحضير» · «قبول بس» · «رجوع»: two taps for a usual transfer. A scheduled order shows «قبول بس» only, «بدء التحضير» comes at its time |
| T25 | At the opening | One alert per waiting order (name, phone, area, «افتح الطلب»), deleted when its fee is typed. The one message with all of them (checkout_payment/10 P4, orders/03 L24) is dropped |
| T26 | Forgotten switches | «اقفل الطلبات» and «المطبخ مشغول» go back by themselves at 3:00 ص, as the sold out items do. A holiday longer than a day: the cashier closes again each day, or calls us |
| T27 | One push for accept and start | «تم تأكيد الدفع وجار تحضير طلبك» with the time line, in place of two pushes in one second |
| T28 | «لم يستلم», a pickup | The customer reads «لم يتم استلام الطلب من الفرع» on the order page and «لعدم استلام الطلب من الفرع» in the push, in place of «تعذر التوصيل إلى عنوانك» |

Rare, nothing is built for it: an item runs out while the order is prepared and the customer does not want the rest → «رجوع خطوة», then cancel, and
the kitchen gets «وقف طلب 1024» (told to the user with T8).

Open: nothing.

To check in the plan: a link to a message of a private group (`t.me/c/...`) needs the orders group to be a supergroup, and its id changes when a group
becomes one · a bot deletes its own messages for 48 hours only. · the name of who gave the money back is not kept today
(orders/01 keeps only `cancelledBy`), T19 needs it.
