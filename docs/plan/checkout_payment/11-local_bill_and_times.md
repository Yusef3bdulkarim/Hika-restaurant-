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
- P3 A code the phone does not know (private, or already used): open
- P4 The server answers with another total: open
- P5 The pickup bill and the confirm button: open
- P6 The times on the phone, and a wrong phone clock: open
- P7 Transfers: a method that is off, a by phone area, a hold that ends after the closing: open
