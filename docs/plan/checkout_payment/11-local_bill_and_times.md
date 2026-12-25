# Checkout and payment / 11 — The bill and the times on the phone

_Status: **draft** · 2026-12-25 · decisions taken one by one with the user._

- **Goal:** the cart opens with its total at once, and the checkout works out its times on the phone: no `checkoutOptions` call.
- **Starts after:** `checkout_payment/10` is merged

## Decisions (user)

- **P1 When the cart asks the server** ✓ (a) (user, 2026-12-25): once when the cart opens, only if something changed since the last answer, and
  once for a typed code the phone does not know. Everything else is worked out on the phone (live menu, public codes, areas, `config/app`):
  adding from outside, a quantity, a removed line, the area. `placeOrder` stays the last check. Accepted: a balance that changed on another
  phone while the cart is open is told at the confirm
- **P2 Points and balance before the server answers** ✓ (a) (user, 2026-12-25): the phone keeps the balance, the minimum and the points rate of
  the last answer (`previewCart` also sends the rate). Both lines show at once, follow the quantity, and the answer corrects them. The first
  time ever: the gray bar in place of the points until the answer. No extra read, `config/loyalty` stays server only
- **P3 The promo code** ✓ (a) (user, 2026-12-25): the discount shows only after the server said the code is good, for a public code too (it can be
  already used). Until then the total has no discount, with the loading mark of today at the code. Every new code is asked once, typed or from
  Offers (a small change of P1). After that the phone keeps the rule of the code (percent or amount, most discount, least order, end; `previewCart`
  sends it) and works the discount out by itself, on the next visits too
- **P4 The server answers with another total** ✓ nothing is built for it (user, 2026-12-25: too rare, the restaurant does not change prices in the
  middle of the orders, and the confirm checks again). The answer takes the place of the phone's bill, no new message, no task. The alerts that exist
  (a price, an item that is out, the fee, the code) stay as they are
- **P5 The server does not answer, weak connection** ✓ (a) (user, 2026-12-25: the connection there is very weak, few errors wanted). The phone's full
  bill stays, fee too, with no alert: «تعذر تحديث الأسعار» and «تحدد عند عودة الاتصال» go. From the cart to the confirm button nothing waits for the
  server except a new code:
  - «إتمام الطلب» opens the checkout at once, also while the cart is being checked. «تعذر تحميل الأوقات المتاحة» goes with `checkoutOptions`
  - a new code waits 10 seconds at most (today 60, the default of the plugin), then «تعذر التحقق من الكود» with a retry. It does not stop the
    customer: the confirm checks the code, a good one answers `changed` with the discount, and the customer taps again
  - a check that failed runs again by itself when the connection is back, silent
  - the confirm stays as built in 07 (asks after 10 seconds whether the order arrived, never makes it twice)
- **P6 The pickup bill and the confirm button** ✓ follows from P1 and P5: the pickup bill is the phone's too (no fee), with no `previewCart`, and the
  confirm does not wait for a check that runs
- **P7 The times on the phone** ✓ (a) (user, 2026-12-25): the app works in Cairo time by itself, summer time included (last Friday of April to the last
  Thursday of October), from the real instant of the phone and never from its time zone, so the label the customer picks is the instant the
  restaurant gets. No package. A slot that is gone is still refused by `placeOrder`. A change of the summer time law needs an app update
- **P8 The hold of a transfer near the closing** ✓ (a) (user, 2026-12-25), not Claude's pick: always the full `holdMinutes`, also past the closing or
  the start of the slot. The end of W16 and the 15 minutes of V12 go. A transfer that comes after the closing: the restaurant calls the customer,
  gives the money back or keeps the order for the next day. A by phone area stays cash only: its total is not known yet, and the phone knows the area
- P9 A transfer method the owner switched off: open
