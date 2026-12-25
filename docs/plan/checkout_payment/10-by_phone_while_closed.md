# Checkout and payment / 10 — By phone area while closed

_Status: **draft** · started 2026-12-25 · the decision points are discussed with the user one by one._

- **Goal:** an area with its fee by phone takes orders while the restaurant is closed. The order waits, and the restaurant calls the
  customer when it opens. Replaces the «restaurant closed» half of L8 (`00-design-review.md`).
- **Starts before:** E8 (user, 2026-12-25)

## Decisions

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
  opening. Opened in between (10:50 ص, sent 11:03): it is a normal by phone order. So `placeOrder` never answers `changed` with a
  `time` for a by phone area; the bill, the fee and the transfer are still compared (L5)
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

## Open

- P6 A set time order sent at night from a fixed fee area rings in the group today: silent too?
