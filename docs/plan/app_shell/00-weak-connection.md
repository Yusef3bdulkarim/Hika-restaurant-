# Weak connection in the whole app · Review

_Started 2026-12-26 (prep step 56). One point at a time with the user → a Build plan, and changes in the orders plans not built yet._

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
| W3 | Size of the menu photos | an item has one `imageUrl`, used by the small row (96) and the big item page alike. In the photo test the big one was about 108 KB, the small one about 7 KB: 45 items = about 4.9 MB or 0.3 MB | open |
| W3b | A photo that failed | it waits for a tap, also when the connection is back | open |
| W4 | Receipt upload | its name (`startReceiptUpload`) can wait 60 seconds · a failure retries by itself only when the network went away and came back, which a slow phone never sees | open |
| W5 | Buttons that lock the page: send the receipt, change the method, cancel, save an address, save the phone | up to 60 seconds, and back does nothing while the receipt is sent. The same call again is safe for the transfer calls (03 R18), `saveAddress` (01) and `completeProfile` | open |
| W6 | Delete an address and «تراجع» | the card goes at once, the failure can come 60 seconds later, on another page | open |
| W7 | Orders, plans 05-09, not built | one order and the past pages are single reads (10 seconds, or no limit) · cancel and rating: 60 seconds | open |

## Decisions (user)

- **W1 Opening the app again** ✓ (a) (user, 2026-12-26): the splash waits 3 seconds at most for the settings of the restaurant, then opens with the ones on the
  phone. The answer is used when it comes, in the background. A copy that says the account has its phone number is enough, nothing waits for
  that question. Accepted: in maintenance, on a slow connection, the customer may see the menu until the answer comes. `placeOrder` refuses the order
- **W2 The very first opening** ✓ (b) (user, 2026-12-26): «لا يوجد اتصال بالإنترنت» comes at once only when the phone has no network at all. With a network, the
  loading stays and the app goes on trying by itself, and after 30 seconds with no answer the error shows with «إعادة المحاولة», while the tries go on behind it.
  An answer opens the screen by itself, the splash too. The retry shows the loading again and really tries. Splash, Home and menu
