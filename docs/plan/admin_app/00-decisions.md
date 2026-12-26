# Admin app: what was agreed

_Status: **in discussion** · 2026-12-26 (user). Epic E12, after the release (E11). No plan and no task yet._

## Decisions (user)

| # | Point | Decided |
|---|---|---|
| D1 | What | A small app of its own for the owner, in place of editing the menu from the Telegram bot. Orders, alerts, the kitchen, the shift panel and the daily report stay in Telegram (`docs/plan/orders/00-staff-bot.md`) |
| D2 | Look | Simple and practical, no Claude Design round |
| D3 | Sign-in | One account, one email and one password, made by us and given to the owner. No sign-up |
| D4 | What it edits | Everything of the menu and the app: items, prices, discounts, add-ons, sections, meals, banners, codes, areas, hours · and sends notifications |
| D5 | When | After the customer app is released |
| D6 | Until then | The owner calls the user, who changes prices and the rest with Claude. Nothing is built for it in the bot |

## Rules agreed when this was planned for the bot (they hold here, the screens are new)

- **Prices:** old ← new before saving · «زود القسم كله» in pounds only, minus lowers, no percent · an order already sent keeps its price
- **Discounts:** on one item, several or a whole section · ends after the closing of its last day (3:00 ص), not at midnight · a new one replaces the old one,
  said before saving
- **New item:** section, name, what is in it, one price or 3 sizes, the add-ons of the section ticked already, photo now or later · a review before publishing ·
  «جديد» on by itself · an item with flavors is added by us
- **Photos (changed 2026-12-26, user):** the owner takes or picks one photo, fits it in a square and sees it as the customer will. The app makes the two sizes on
  the phone (small 468, big as the item page, `docs/plan/app_shell/00-weak-connection.md` W3), uploads both, and the item is published with its photo at once. No
  placeholder to wait for, nothing done by us or by the server. The photo keeps its real background. `tool/hika_photo` is only for our photos before the release
- **Add-ons:** edited once for a whole section, the same add-on in another section keeps its price · an item can drop one
- **Hide, order, sections:** proposed, not answered: hide only, no delete

## Open

- What «sends notifications» covers: taken as an offer written by the owner and sent to every customer who left «العروض الجديدة وأكواد الخصم» on (`M7-29-Settings`), said to
  the user, not refused. The customer app must be able to receive it **before** the release (E10 switch, E11) · Android only or iPhone too
