# Hika — Project Overview

_Status: **approved** · 2026-11-27_
Sources: `docs/brief/*`, Claude Design artifacts (links in `00-discovery-notes.md`), `docs/brief/design/project/HO-00-Decisions`.

## 1. Goal
Customer mobile app for **Hika** (pizza & feteer, Egypt, one branch) to browse the menu, order
delivery or pickup, pay cash or by transfer, track orders and earn loyalty points.

## 2. Platform & constraints
- Flutter. **Android first**; iOS later (needs Mac or cloud CI). Store accounts exist.
- Package id `com.hika.app`, flavors `dev` / `prod`.
- **Arabic only, full RTL**, neutral simplified Fusha. All text as l10n keys; `app_en.arb` kept empty for later.
- **Light theme only** (no dark mode in v1). Strict design tokens — no color/spacing/radius outside them.
- Numbers always Western digits; currency `220 ج.م` (non-breaking space); 12h time `9:30 م`.
- Supports font scale 130%, min touch target 48, reduced motion → fade only.
- Offline is part of the design: cached menu, cart persisted locally. **Offline policy (2026-12-10):** no «no connection» / «last saved copy» banner on screens that work from the cache (no global offline bar either); «لا يوجد اتصال» only at an action that needs the server now, or on a screen with no cache at all (offline empty). Adding to the cart works offline.
- No deadline.

## 3. Users & roles
| Role | Can |
|---|---|
| Guest | Browse home + menu, offers, search. Any account action (cart add, favorite, checkout, orders, account tab, loyalty) → full Auth screen |
| Customer | Everything: order, pay, track, rate, wallet, addresses, favorites, notifications, settings |
| Restaurant owner / staff (outside app) | Review receipts, refunds, edit the menu from a **small admin app** built after the release (E12), never from the Firebase console (user, 2026-12-26), sold out, busy and closed from the Telegram bot. Gets **Telegram alerts** for new orders and receipts, and changes the order status from the bot (2026-12-20, `docs/plan/orders/00-staff-bot.md`, built in E8) |

## 4. Features (v1)
- **Onboarding:** splash with routing (first launch / guest / session / deep link), welcome — direction **ج · تايبوجرافي**, text option **1** (M2-02-Directions).
- **Auth:** **Google Sign-In** (Android + iOS) + **Sign in with Apple** (iOS only). One full Auth screen (`M2-07-Auth`), no guest sheet. After the first sign-in → phone screen (`M2-08-Phone`): Egyptian mobile (`01` + 9 digits), no OTP, unique per account, the driver calls it. Back on the phone screen = sign out → guest. Name comes from the provider; if missing (Apple), it is saved without a name and added later in the account settings. One account per email. No email / password. Logout and delete account (3 steps) in account settings. Guests have no cart (account first, `requireAccount` before any add); one cart per account on the device (2026-12-11, menu 02 C1).
- **Menu:** categories, item details (sizes, addons, flavors with counters — same flavor allowed twice, max per item), notes, quantity; combos with swappable slots (price diff); sold-out items ("نفد اليوم، ويعود غداً") + 3 similar items.
- **Home:** active order card (closest to delivery, "+1 more", stays 1h after delivery with rate CTA), points line in the header, banners (max 5, swipe by hand), previous order, category tiles, best sellers, meals, offers. One operational alert at a time: closed → last call → kitchen busy.
- **Search:** on the locally cached menu; recent + popular searches; live from 2 chars.
- **Offers:** ticket wallet of promo codes + discounted items (meals live in the Menu only, 2026-12-11). "Use code" works offline; validated in cart.
- **Cart:** lines (addons inline, price inclusive), one promo code (new replaces old), use wallet balance (off by default, min 15 ج.م), clear price summary, no minimum order (2026-12-19), sold-out lines faded and excluded. **Cart badge counts pieces**, not lines.
- **Address:** area + place description (also the driver note) + name + optional GPS; no street / floor / apartment fields; max 5 (admin value); warning if the GPS is farther from the area than its limit (admin, 1 km by default; does not block saving). Current place = one saved address or an area only, kept on the device per account.
- **Delivery fee:** by area only (changed 2026-12-19): every city neighborhood and every village is one area with a fixed fee and time. No distance price, no kilometers in the app; the location never changes the fee. **Fee by phone** (an area the admin marks so, replaces «out of range»): order continues, cash only, no fee shown, restaurant agrees fee by phone. Changing address re-prices fee/code with a snackbar. Free delivery: admin toggle, threshold after promo, off at start.
- **Checkout:** delivery / pickup, address, time (now or scheduled today/tomorrow, 30-min slots), contact (changed for this order only), payment method, summary; no courier notes (the address description is the note). Set time is not offered for areas with their fee by phone; while closed their orders are taken and wait, the restaurant calls after the opening (2026-12-25). Price/availability changes at confirm are highlighted and need a second tap.
- **Payment:** cash, or transfer (Vodafone Cash / InstaPay): order held 1h (admin), always the full time (user, 2026-12-25), one waiting transfer at a time, sender number required for Vodafone Cash, upload one receipt image at a time, 3 attempts, hold extends while uploading, review time `{minutes}` (admin), rejected receipt → new upload. Confirmation screen with stamp animation.
- **Orders:** one order page for the whole life of an order (2026-12-22, E8 review A1): stages (no map), no arrival time on the page (2026-12-25, A25); the arrival as a range (server time ± 10 min, pickup one time) on the confirmation, the Home card and the pushes; auto "late" 15 min after the server time, the staff can delay 15 / 30 min from the bot; "review taking longer" after `reviewMinutes`; fee by phone recorded by the staff after the call; my orders in one list (current on top, then past, 10 per read); reorder (incl. partial, today's prices); rating (stars sent with one tap, tags + comment once, push 20 min after delivery, available 12h; pickup hides courier questions; 1-2 stars → WhatsApp); «مشكلة في الطلب» for 24h after delivery. Push at 10 steps (E8 review F1).
- **Cancellation rules:** cash and fee-by-phone — in app until preparation starts. Transfer — in app only before receipt upload. After receipt upload or after preparation starts → call the restaurant only. Restaurant cancel (the cashier's Telegram group, before preparation starts, 2026-12-26): 3 ready reasons or free text ≤ 150, the customer sees it; «لم يستلم» after the courier left or a pickup is ready ends the order as cancelled. A rejected receipt has no deadline: the staff decide.
- **Refund:** cash from the branch only, any time; the staff record what arrived («كم وصل») and the collection («تم رد المبلغ») from the bot (2026-12-22, E8 review A9).
- **Wallet & loyalty:** points → EGP balance; tiers bronze / silver / gold computed on all paid orders since signup (after code & balance, without delivery), never drops (not written in the app); a higher tier gives a higher rate only (3 / 4 / 5 %), no other perk (E9 review W8); points earned on subtotal before discounts, without delivery, **rounded down to the whole pound** (445 × 3% = 13.35 → 13 ج.م = 260 points); the whole balance expires 30 days after the last delivered order (user, 2026-12-26, was 90), every delivered order renews it (E9 review W5), alert 10 days before; welcome gift 15 ج.م (300 points), once, when the phone is saved (E9 review W10); "system paused" state. All rates/limits from admin.
- **Account:** profile, addresses, favorites (items only, not combos), settings (notification switches), help (call / WhatsApp / FAQ), about (hours, address, social, delivery areas).
- **Notifications:** in-app list grouped by day + FCM push with deep links; permission sheet.
- **Global states:** force update, optional update, maintenance, global offline, unexpected error, session expired sheet titled «تسجيل الدخول مطلوب» (session never expires on its own; cart kept).

## 5. Screens
33 screens in 7 design modules + global states (M2–M8 in the Design artifact). Every screen has a
states table (loading / skeleton / empty / offline-cached / offline-empty / error / refreshing…) that
must be covered. Feature ↔ screen map: `docs/brief/03_features_roadmap.md`.

## 6. Backend & integrations
- **Firebase** project `Hika` (user's account, Blaze plan + budget alert).
  - Auth (Google, Apple), Firestore, Storage (receipt images), FCM, Cloud Functions (**TypeScript, in this repo**).
- **Server-side (trusted) logic in Cloud Functions:** price calculation, promo validation, points & tiers, order creation, order status rules, holds/timeouts, staff Telegram alerts, push notifications.
- **Admin-controlled config** (`AppConfig`, never hard-coded): points rates per tier, point value, tier thresholds, balance expiry (30d after the last delivered order), min balance use (15), welcome gift (15 ج.م), delivery areas (fee or by phone, time, open / closed, map point, distance limit), free delivery, promo codes, opening hours (11:00 ص – 3:00 ص), open/closed, maintenance message, min supported version, transfer hold (1h), review minutes, banners, offers, FAQ, about, max addresses (5), admin text lengths.
- **Telegram bot**, four groups (2026-12-26). **Orders** (cashier): new order · receipt uploaded · customer cancelled · hold expired without receipt.
  **Kitchen**: an order once it is started, no customer data, «خلص». **Alerts** (cashier), each deleted when handled: not started in 5 and 10 min · receipt
  waiting longer than `{minutes}` · rejected receipt with no answer in 30 min · 15 min past ETA before the courier leaves · scheduled order 45 min before its
  slot · order ready, with the courier's words · by phone orders to call at the opening · bad rating · the pinned shift panel (sold out, busy, closed, back by
  themselves at 3:00 ص). **Owner**: report at 4:00 ص (orders, money, cancels, refunds, ratings) · orders closed and open.
  Buttons (E8, `docs/plan/orders/00-staff-bot.md`): 3 stage taps + back a step · accept (with or without starting) / reject a receipt with 4 reasons · cancel with reasons ·
  «لم يستلم» · fee by phone · delay 15 / 30 · refund recorded. No admins: whoever is in a group may tap its buttons.
- Location: GPS only when saving an address; never tracked after.

## 7. Data
- Test/seed data until the restaurant sends real data: menu (from brief, module 4), delivery areas, payment account names/numbers, hours, contacts, social links, FAQ, legal text.

## 8. Out of scope (v1)
Visible map · live courier tracking · English UI · invite friends · admin panel
(separate project later) · dark mode · iOS release (later).

## 9. Open questions
1. **Real data from restaurant** (using test data meanwhile): delivery areas (neighborhoods and villages: fee or by phone, time, map point, limit), branch address/hours/phone/WhatsApp, item descriptions & photos, drink prices, Vodafone Cash / InstaPay names + logo usage, legal text, FAQ, about.
