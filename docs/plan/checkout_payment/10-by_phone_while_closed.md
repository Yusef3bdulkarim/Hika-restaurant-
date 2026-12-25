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

## Open

- P3 The restaurant closes or opens while the page is open
- P4 The staff card: the waiting mark, the sound at night, the reminder at the opening
- P5 The order of the calls after the opening
