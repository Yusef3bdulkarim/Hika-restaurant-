# Weak connection in the whole app · Review

_Status: **decided** · 2026-12-26 · W1-W7 one by one (user). Written in the plans: `05-weak_connection.md` (W1-W6), `orders/05-09` and `11` (W4, W5, W7)._

- **Ask (user, 2026-12-25):** the connection in the villages is very weak: few errors, nothing waits 60 seconds
- **Covered already:** cart and checkout (`checkout_payment/11` P5) · reorder waits 10 seconds at most (`orders/10` P2) · sign-out waits 5 (`orders/12` P1)
- **Out of scope:** anything on prod · a new look: a point that needs one goes to Claude Design first

## How the waiting works today (checked 2026-12-26, code and SDK sources)

- **«Offline» is known only with no network at all.** A slow connection counts as online (`connectivity_data_source.dart`)
- **Firestore, no answer:** after 10 seconds, or 1 failed try, the SDK counts itself offline and gives the phone's copy (`OnlineStateTracker.java`)
- **Firestore, slow answer:** once the server sent its first message there is no limit at all
- **Live lists** (menu, areas, addresses) show the phone's copy at once and correct themselves later. Single reads wait for the server first
- **Callables:** 60 seconds, the default of the plugin. Only `placeOrder` sets its own, and `previewCart` gets 10 with plan 11
- **Receipt upload (Android):** the 60 seconds of `StorageProvider` limit the retries of the start request, not the whole upload. A slow upload that moves
  is not cut. Progress moves once per finished chunk of 256 KB, so a small picture stays at 0 until its end. iOS not checked

## Points

| # | Where | Today | Decision |
|---|---|---|---|
| W1 | Opening the app, a customer who used it before | the splash waits for `config/app` and `users/{uid}` from the server: 10 seconds with no answer, no limit when slow, with everything already on the phone | ✓ (a) |
| W2 | The very first opening, nothing on the phone | the splash, then the gray bars with no limit · with no answer «no connection» after 10 seconds, and its retry gives the same failure at once while the SDK goes on trying | ✓ (b) |
| W3 | Size of the menu photos | an item has one `imageUrl`, used by the small row (96) and the big item page alike. In the photo test the big one was about 108 KB, the small one about 7 KB: 45 items = about 4.9 MB or 0.3 MB | ✓ two photos |
| W3b | A photo that failed | it waits for a tap, also when the connection is back | ✓ (a) |
| W4 | Receipt upload | its name (`startReceiptUpload`) can wait 60 seconds · a failure retries by itself only when the network went away and came back, which a slow phone never sees | ✓ (a) |
| W5 | Buttons that lock the page: send the receipt, change the method, cancel, save an address, save the phone | up to 60 seconds, and back does nothing while the receipt is sent. The same call again is safe for the transfer calls (03 R18), `saveAddress` (01) and `completeProfile` | ✓ (a) |
| W6 | Delete an address and «تراجع» | the card goes at once, the failure can come 60 seconds later, on another page | ✓ (a) |
| W7 | Orders, plans 05-09, not built | «طلباتي» keeps its skeleton until the running stream **and** the first past page answered (09 M15), so a running order on the phone waits for the old ones: 10 seconds, or no limit · the copy shows «لا يوجد اتصال» also when the connection is only slow (`isLive` false, 06 J16, 09 M16) · cancel and rating: 60 seconds | ✓ (b) |

## Decisions (user)

- **W1 Opening the app again** ✓ (a) (user, 2026-12-26): the splash waits 3 seconds at most for the settings of the restaurant, then opens with the ones on the
  phone. The answer is used when it comes, in the background. A copy that says the account has its phone number is enough, nothing waits for
  that question. Accepted: in maintenance, on a slow connection, the customer may see the menu until the answer comes. `placeOrder` refuses the order
- **W2 The very first opening** ✓ (b) (user, 2026-12-26): «لا يوجد اتصال بالإنترنت» comes at once only when the phone has no network at all. With a network, the
  loading stays and the app goes on trying by itself, and after 30 seconds with no answer the error shows with «إعادة المحاولة», while the tries go on behind it.
  An answer opens the screen by itself, the splash too. The retry shows the loading again and really tries. Splash, Home and menu
- **W3 Two photos for each item and meal** ✓ (user, 2026-12-26: faster, with no loss of quality; one lighter photo was refused): a small one, 468 pixels, for the menu,
  Home, the cart and the search, and the big one of today for the item page and the wide meal cards. Same compression as today. The item page shows the small
  one at once, the big one takes its place when it comes. An item with no small one uses the big one. `tool/hika_photo` gets the 468 size. Done before the
  real photos are uploaded. Measured on 2 public pizza photos (WebP q85): 468 is 20-30 % of the big one, so about 27 KB for our 108 KB, 45 items about 1.2 MB
  in place of 4.9. After the handover the owner's app makes both sizes itself (`docs/plan/admin_app/00-decisions.md`)
- **W3b A photo that failed** ✓ (a) (user, 2026-12-26): it tries again by itself after 5 seconds, then after 15 more, only while it is on the screen, and looks like loading
  meanwhile. Then the failed look of today, a tap loads it. The connection back after none at all → the photos on the screen load by themselves
- **W4 The receipt upload** ✓ (a) (user, 2026-12-26): the app goes on trying by itself while the hold stands. The name waits 20 seconds at most. The first two
  failures still show «جار الرفع», then «لم يكتمل الرفع» with «إعادة المحاولة» while a new try goes on every 30 seconds behind it. A try that works shows «تم رفع
  الصورة» by itself. «جار الرفع» has no percent until there is a real one above 0. The quality of the picture stays. About 20 calls in the worst case.
  Also page 21 (`orders/08`), which has no hold: its limit is set in the plan
- **W5 The buttons that lock the page** ✓ (a) (user, 2026-12-26): 30 seconds at most, in two tries. No answer in 15 seconds → the same request once more by
  itself, 15 more. Both fail → the page opens again with everything typed still there, «الاتصال ضعيف حاول مرة أخرى» with «إعادة المحاولة». «لا يوجد اتصال بالإنترنت»
  only when the phone has no network at all. Send the receipt, change the method, cancel, save an address, save the phone. Not «تأكيد الطلب»: it keeps
  its own way (`checkout_payment/07` P1)
- **W6 Addresses** ✓ (a) (user, 2026-12-26): no rule of their own. Delete and «تراجع» follow W5, the card still goes at once. A failure brings the address back with
  «تعذر حذف العنوان» and «إعادة المحاولة», which names the action also from another page. The first load follows W2 (30 seconds), and so do offers, search, the item and
  meal pages and the list of areas
- **W7 Orders** ✓ (b), changed the same day (user, 2026-12-26): a good connection must show the real stage at once, never an old one that then changes. So the running
  order waits for the server 3 seconds at most, with the loading look, then the copy of the phone shows and corrects itself when the answer comes (as W1; the 3
  seconds confirmed by the user). Also the order page and the cards of Home. A live list that is already here shows with no wait.
  The past orders load under it by themselves and never hold it back: 10 seconds at most for the server, then the copy, or the retry when there is none.
  Cancel and rating follow W5. No line for a slow connection, so an old stage from the copy is not marked as old (accepted). «لا يوجد اتصال
  بالإنترنت» with «آخر تحديث» only when the phone has no network at all: then the copy shows at once

## For the plan

- **Build plan** `app_shell/05-weak_connection` (proposed name): W1-W6 in the built code, W3 also in the menu docs, `public/catalog` and `tool/hika_photo`.
  Proposed place: after `menu/10`, which changes the same start and menu files, and before `orders/01`
- **Changed plans, not built:** `orders/05` (K8, K14), `06` (J16), `07` (R3, R14, R15), `08` (page 21, W4), `09` (M15, M16), `11` (cards from the copy), only where they say otherwise
- **Later epics** (wallet, account) follow the same rules: 3 seconds at the start · 30 before a first load says an error · two tries of 15 for a tap
- To check on a phone: W2 when the first message came and the rest did not (no limit in the SDK) · the upload on iOS
