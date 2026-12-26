# Hika — Roadmap

_Status: **approved** · 2026-11-27_
Based on `00-project-overview.md` + `00-architecture.md` (both approved).
Each epic ships **app + its backend slice** (Firestore schema, Rules + tests, Functions + tests, seed data).
Each epic gets its own breakdown: `docs/plan/{epic}/00-breakdown.md`.

## Epics in order

| # | Epic | Contents | Depends on |
|---|---|---|---|
| E0 | `foundation` | Flavors dev/prod, Firebase config for `hika-dev` + `Hika`, `functions/` TS scaffold + Emulator, `ApiResult` / `Failure` / `UseCase`, get_it, go_router skeleton, l10n (ARB), shared_preferences wrapper, analysis options | — |
| E1 | `design_system` | Tokens → `core/theme` (light only), fonts, SVG icons / illustrations / logo pulled from the Design artifact, generic `core/widgets` primitives + state widgets, `HikaStamp`, `DesignGalleryPage` (dev only). _Revised 2026-11-28: feature parts (item/cart cards, loyalty card, track line, receipt upload…) are built in the epic that first uses them — see `design_system/00-breakdown.md` decision 1_ | E0 |
| E2 | `app_shell` | `cloud_firestore` + dev app→Emulator switch, `AppConfig` (Firestore `config/app` + seed + `AppConfigBloc`), `ConnectivityBloc`, 5-tab shell (`StatefulShellRoute`), splash + routing logic, welcome (direction ج, text 1), force update / maintenance gates | E1 |
| E3 | `auth` | Google + Apple only (no email / password, changed 2026-12-09, see `auth/00-breakdown.md` v2); `AuthBloc` + session, guest browsing, Auth screen (subtitle by reason), Phone screen (profile via callable `completeProfile`, back = sign out), account gate `requireAccount` (guest → Auth → back to origin), session-lost handling. Apple waits for the Apple Developer account | E2 |
| E4 | `menu` | Menu schema + seed (test data from brief module 4), sold-out reset, **cart core** (`CartBloc` global, persisted, piece badge, add), menu tabs, item details (sizes / addons / flavors / notes / qty, live price, favorite), meals, search (local, recent + best sellers), offers (codes + discounted items), **Home v1** (banners, categories, best sellers, meals, offers) · breakdown `menu/00-breakdown.md` | E2, E3 (`requireAccount`) |
| E5 | `cart` | Server price preview (callable `previewCart`, pricing module shared with E7), cart screen, edit from cart, cross-sell row, promo code (inside the preview), use balance toggle (`users.balance`, `config/loyalty`), points line, free delivery strip (`CartBloc` core comes from E4) · breakdown `cart/00-breakdown.md`; area and fee → E6 | E4, E3 |
| E6 | `address` | Delivery areas (`delivery_areas`, fixed fee per area or by phone), areas sheet, address form with optional GPS via `geolocator`, my addresses (max 5, callables `saveAddress` / `deleteAddress`), «التوصيل إلى» sheet · breakdown `address/00-breakdown.md` · **cart:** area row, delivery fee in `previewCart`, area variants (`M5-15-Location` `-OutRange` `-OutRangeSum` `-FeeChanged` `-AreaClosed`) | E3, E2, E5 |
| E7 | `checkout_payment` | Checkout (delivery/pickup, time slots today/tomorrow, payment method), `placeOrder` callable (server pricing + points preview), cash flow, transfer flow (hold 1h, receipt upload to Storage, 3 attempts, hold extension), confirmation + stamp, **Telegram**: new order, receipt uploaded, hold expired · checks maintenance and minimum version again at checkout (menu 08 K2) · breakdown `checkout_payment/00-breakdown.md` | E5, E6 |
| E8 | `orders` | Staff bot in four groups (webhook, stages, receipts, cancel, fee, delay, refund, kitchen, alerts, shift panel, daily report), order push (tokens, 10 pushes, deep link), timers job (`dueAt`: not started, late, review long, reminders, rating push), customer cancel + `rateOrder`, one order page (range, stages, cancel, cancelled cards, rating, problem sheet), receipt rejected (attempts 2-3), my orders (one list, 10 per read), reorder (incl. partial), **Home v2**: order cards for every stage, previous order, the dot · breakdown `orders/00-breakdown.md` | E7 |
| E9 | `wallet` | Points on delivery (round down to whole pound), tiers (lifetime, never drop), the whole balance ends 30 days after the last delivered order + alert 5 days before, welcome gift, system paused, wallet screen + history, **Home v3**: the points card opens the wallet (`docs/plan/wallet/00-breakdown.md`) | E8 |
| E10 | `account` | Account tab, edit profile (the Home greeting then uses the saved name, menu 08 K1), settings (notification switches), delete account (3 steps, callable), favorites screen, help (call / WhatsApp / FAQ), about (hours, social, delivery areas sheet) | E3, E6, E4 |
| E11 | `notifications_release` | Notifications list (by day, guest/empty), deep links from push, global states polish (unexpected error, global offline), full states audit, Play Store build + internal testing → production | all |
| E12 | `admin_app` | After the release: a small app for the owner, one account, edits the menu, prices, codes, banners, areas, hours, sends notifications (`docs/plan/admin_app/00-decisions.md`) | E11 |

## Milestones
| Milestone | After | What you can do |
|---|---|---|
| **M1 — Skeleton** | E2 | App opens on `hika-dev`, design gallery, splash → welcome → tabs |
| **M2 — Browse** | E5 | Guest/customer browses the menu, builds a cart, applies a code |
| **M3 — First order** | E7 | Real end-to-end order (cash + transfer) on `hika-dev`; staff get Telegram |
| **M4 — Full lifecycle** | E9 | Track, cancel, rate, earn points, wallet |
| **M5 — Release** | E11 | Play Store production (Android). iOS after (Mac / cloud CI) |

## Notes
- The owner edits the menu from a small admin app built after the release (E12, user, 2026-12-26), never from the Firebase console. The Telegram bot marks sold out, busy and closed.
  Seed scripts (`functions/seed/`, Admin SDK) are for dev.
- Real restaurant data replaces seed data before M5 (open question in overview).
- Design screens for each epic are pulled from the Design artifact into `docs/brief/design/` at breakdown time.
- `@code-reviewer` with `opus` is mandatory for E3 (auth), E5/E7 (money), and every Rules change.
