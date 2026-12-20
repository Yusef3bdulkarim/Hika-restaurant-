# Staff bot — what was agreed

_Status: **decided** · 2026-12-20 (user, one point at a time). Input for `checkout_payment/04-staff_telegram.md` (messages) and for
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

## To settle in E8

- A paid order that was cancelled: the page says «تم استلام المبلغ من الفرع يوم {date}», so somebody has to record it. Proposal: a
  button «تم رد المبلغ», admins only
- Design: `M6-20-OutRange` and `M6-23-OutRange` say «يحددها المطعم» for good. With S6 they need a state with the fee and the new total
- A typed answer (S4, S5, S6) must belong to the person who tapped, and «رجوع» must close the question
- Messages of E8: scheduled order 45 minutes before its slot · receipt that waits too long · late order · bad rating · sold out
  item · daily summary (overview §6)

## Telegram facts (Bot API 10.5, read 2026-12-20)

- A tap calls our own address (webhook). `secret_token` comes back in the header `X-Telegram-Bot-Api-Secret-Token`: refuse a call without it
- Button data: 64 bytes at most · every tap needs `answerCallbackQuery` · a tap carries the id and name of the person
- Checking another member with `getChatMember` is only guaranteed when the bot is an admin of the group. `getChatAdministrators` states no such condition
- A typed answer works with `ForceReply`, with privacy mode on
- `getUpdates` and a webhook do not work together: the script of 04 that finds the group stops working after E8
- A message with inline buttons can be edited, no time limit is stated
