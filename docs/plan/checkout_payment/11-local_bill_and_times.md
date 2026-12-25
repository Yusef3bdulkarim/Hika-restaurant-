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
- P5 The server does not answer (no connection, or it fails): open
- P6 The pickup bill and the confirm button: open
- P7 The times on the phone, and a wrong phone clock: open
- P8 Transfers: a method that is off, a by phone area, a hold that ends after the closing: open
