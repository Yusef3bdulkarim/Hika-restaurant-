# Known issues (open)

_Owner: Build. One entry per issue; delete it when fixed. Moved from the old progress file on 2026-12-18._

- menu 04 review F5: favorites rules do not bound `itemId` nor cap the doc count (owner-only, tiny docs, low impact) · the phone step is checked client side only, same as `users/{uid}`
- go_router 18 detects the app type with `material_ui`'s `MaterialApp`, not `flutter/material`'s → every `builder:` route is a `NoTransitionPage` (no motion, theme builder unused). Today: shell tabs, `NotFoundPage`, dev gallery. **E4+: every pushed detail route must use `pageBuilder: MaterialPage(key: state.pageKey, …)`** (like `/home/detail`, 08-05) or it opens with no motion
- auth 03 review I7 (revisit in 07): `completeProfile` has no `token.email_verified` check (always true for Google / Apple today; check Apple private relay first) · a signed-in caller can probe registered phones via `already-exists {fields: ['phone']}` (stops at the first free phone) + no App Check → consider `enforceAppCheck` when the app calls it
- auth 02 re-review R2: `firebase.json` functions `ignore` misses `seed` (harmless upload) · `functions/lib/` not cleaned before `tsc` (stale files would deploy)
- auth 02 re-review R3: `PROVIDERS[...]` / `AUTH_FIELD_ERRORS[...]` lookups see prototype keys (not exploitable today) → `Object.hasOwn` or `Map` when touched
- `npm run test:rules` fails with "port 8080 taken" while a dev emulator (`emulators:start`) is running — stop it first (02-02)
- Commits 04-04 … 04-07 do not compile alone (splash state + welcome files landed in the 04-08 commit) — fine after merge, but `git bisect` skips them
- Empty photo url (`''`) shows the failed tile with a useless retry — map `''` → `null` in the E3 menu DTO (review 07)
- No text scale clamp: `HikaBottomNav` overflows at ≥ 150 % font — decide a clamp in E2 (review 07)
- `go_router` pages opened with `context.go` have no route below → `HikaAppBar` shows no back; use `push` or a shell-aware back in E2 (review 07)
- iOS schemes / flavors need a Mac — `pbxproj` has `com.hika.app` for all build configs; the dev scheme (`com.hika.app.dev`, matches the dev Firebase iOS app) waits for Xcode. No `GoogleService-Info.plist` (options come from Dart)
- Emulators need Java 21+ — JDK 25 (Temurin) installed, first on PATH; Flutter still uses Android Studio JBR 21
- Lower-case drive path (`f:\`, how VS Code opens the folder) breaks tools: Vitest (fixed by `functions/scripts/vitest.mjs`) and `flutter pub get` sometimes deletes `lib/core/l10n/generated/*` → run `flutter gen-l10n`. Better: open the folder as `F:\work\hika\hika_app`
- `functions/package.json` `overrides` pins `@grpc/grpc-js ^1.14.7` under `@firebase/firestore` — remove when `firebase` ships a fixed version
- Kotlin incremental compile disabled (`android/gradle.properties`) — cross-drive cache bug (project F:, pub cache C:)
- Plain `flutter run` fails (no `lib/main.dart`) — always `--flavor dev -t lib/main_dev.dart`
- `NotFoundPage` has no way back home — add a "go home" action in E2 (splash/shell) or E11 (deep links)
- Auth stream errors reach `AuthBloc` as raw `FirebaseAuthException` — map to `AuthFailure` in the repository in auth 04 (review F5)
- Splash waits for the session with no timeout — if `AuthBloc` stays `AuthUnknown`, the splash shows the slow hint forever (S1, low risk). Revisit if it shows up (review F6). Since 05 a signed-in user's splash also waits on the server profile read (up to ~10 s offline before `unavailable`), and a slow read delays later auth events (`asyncMap`, no cancel) → fix in 07 (review 05 R2)
- Profile read failure → «has profile» (D3, fail-open) with no re-read and no report — client `hasProfile` is a UX gate only; every profile-needing callable must check `users/{uid}` on the server · no client re-read (plan 08 D2) → E7 maps the order call's «no profile» refusal → `/phone` · report non-network failures once crash reporting exists (E11) (review 05 R1)
- iOS dev build runs as `com.hika.app` while the dev Firebase iOS app is `com.hika.app.dev` → Firebase warnings, auth rejected if the key is bundle-restricted. Needs the Mac scheme; also restrict both iOS API keys to their bundle IDs in GCP (review F7)
- `docs/brief/*.md.crdownload` — files have the Chrome partial-download extension
- `GoogleSignInProvider.ensureInitialized` clears the cache inside `_initialize` — if `initialize` ever throws synchronously, the failed Future stays cached (no retry until restart). Not reachable in `google_sign_in` 7.2.0 (`async`); recheck on a package bump (review 06 F2)
- Account gate guard (`_open` in `account_gate.dart`) clears only when Auth / Phone pops — a `go()` over them (deep link, redirect) leaves it set and every later `requireAccount` hangs until restart; since menu 09 the `_adding` guard in `add_to_cart.dart` also stays set, so every later `addToCart` returns `false` at once (signed in too). Not reachable today; nothing may `go()` over Auth / Phone. Fix: clear on route removal (review 08 #2)
- Session lost while the gate's Phone page is open → the sheet shows above Phone and «تسجيل الدخول» returns the open gate Future (nothing happens), Save then fails. Rare (accepted by A9) (review 08 #4)
- Session lost UI (snackbar at startup / sheet later) never seen on a real device — 08-06 step 4 closed without it (see 08-06 note). Recheck when a test account gets disabled in a later device check
- Android predictive back: `HikaPageTransitionsBuilder` replaces Flutter's default Android builder, so the system back gesture pops without the live predictive animation (back still works). Recheck on Android 14+ in E4 with the push slide (page transitions review #1). Still open after the 04-16 and 06-11 device runs (Android 11 phone)
- A lost guest stays on the cart / orders / account tab (placeholders today) — E7 / E10 build a guest state for these tabs or switch to home on loss (review 08 #5)
- Google sign-in on Android knows only the debug keystore SHA — add the release keystore and Play App Signing SHA-1 / SHA-256 to both Firebase Android apps and re-download `google-services.json` before store release (06-01)
- menu 09 review nit: no test for the item / meal removed (`ViewStatus.empty`) while the gate is open — today safe because the content unmounts (`context.mounted` false); add one test per page if the removed view ever keeps the content mounted
- cart 01 review nit 2-3: `preview-cart.test.ts` spies only on `getAll` (nothing proves «no `menu_items` scan») and has no handler test for a missing `config/app` (`config-app` log branch) → spy on `Query.prototype.get` + add that test
- cart 01 review nit 5: private codes can be probed through `previewCart` (3-20 characters, no rate limit; `expired` returns `endsAt`) → App Check / rate limit on `previewCart` in E11 (with auth 03 I7)
- cart 01 review nit 6: `previewCart` reads the whole `menu_categories` collection on every call (user choice (a), 6 docs today) → revisit if the category count grows
- cart 02 task 06: on iOS a callable with no network throws `unknown` (plugin doc + Swift source; Android gives `unavailable`), and `mapFirebaseException` maps it to `ServerFailure` → an offline iPhone gets the server error message from `completeProfile`. Not run on a device. `previewCart` fixed in the first commit of cart 03 (user, 2026-12-18); `completeProfile` stays as it is, open
- cart 02 review nit 2: two overlapping `preview` calls can store the older answer last → offline shows a `LocalBill` instead of the `FullBill` (never a wrong total). Keep in mind in cart 03 (restartable preview)
- cart 02 review nit 3-4: `CartPreview.footerStrip` trusts the server for `minOrder` ≥ 1 · `cart_bill.dart` uses `package:` imports, its neighbours relative ones
- cart 02 review note: `pricing_{uid}` (cart + balance) stays on the device after sign-out, like `cart_{uid}` → E10 account deletion cleans both
- cart 03 review nit 1: a checkout tap made while the bill is priced survives leaving the cart tab → coming back later can open `/checkout` with no new tap. Fix: clear `checkoutPending` on `CartPageOpened` (`cart_page_bloc.dart`)
- cart 03 review nit 2: «which price changes count» is in `cart_page.dart` (`_changedPrices`), and `CartPriceAlert` counts without that filter (no visible difference today) → one domain helper for both, when next touched
- cart 03 review nit 3: two checkout taps in the same frame could push `/checkout` twice (the pushed page covers the button, so not seen) → guard it in E7
- cart 03 review nit 5: every «إزالة» under a cart line is spoken without the line's name → `semanticLabel` with the name (`cart_line_alert.dart`)
- cart 03 fix round, review nits: leaving the cart with changed prices prices it once more for nothing · each visit of the cart still checks with the server (the bill stays on the screen, on purpose: an offer can end) · before the first visit of the cart the bloc does not know it is offline, so a change makes one failed call
- cart 04 review nit 3: «تطبيق», then leaving the cart while the code is checked: a refused answer that comes after that is not dropped → the next visit opens on the red field, and leaving it drops the code (as a dead code from Offers, P2)
- cart 04 review nit 5: with a hardware keyboard, or one that never opened, the checkout footer stays hidden while the code field has the focus (it comes back on «تطبيق» or when the focus goes)
- cart 04 review nit 6: moving the balance switch while a checkout tap waits for the price drops the tap with no message, as a cart change does
- cart 04 fix round, review nits (`cart_page.dart`): `_retryPricing` also runs while the pricing is `idle` (account just changed) → a stray offline snackbar is possible · a failed quantity save while «تطبيق» is queued drops the offline message of that tap
- address 01 task 05: `isDocId` (`functions/src/core/payload.ts`) accepts ids like `__x__`, reserved by Firestore → such a call should end as `internal`, not `invalid-argument` (not tested; only a script can send it)
- address 01 review nit 1: `mayUseClosedArea` (`functions/src/address/check-address.ts`) checks `restoreCreatedAt` before `exists` → an edit that also sends it can move a stored address to a closed area (only a script or an app bug; the cart checks the area again). Fix: `if (!exists) return request.restoreCreatedAt !== null;` + one test
- address 01 review nit 2: `cleanText` (`functions/src/address/request.ts`) keeps U+FE0F, U+034F, U+3164 and U+2800 → an address name can look blank, or look like «البيت» and not count as taken. Only the customer's own list; normal typing does not make them
- address 01 review nit 3: `readPositiveInt` (`functions/src/core/delivery-area.ts`) and `readAmount` (`functions/src/cart/promo.ts`) are the same helper → one in `core/doc-fields.ts` when next touched
- cart 05 review nit 1: `_openSlot` (`meal_details_page.dart`) returns without `MealSlotOpened` when something is already open over the page → `openSlot` stays set (nothing reads it again today). Fix: send the event before the `isCurrentOf` guard
- cart 05 review nit 2: session lost on the edit page, then a sign-in to another account whose cart holds a line with the same key → that line is replaced by the edited one (very rare)
- cart 05 review nit 3: `cart_page.dart` computes `lineFix` for billed lines too (always null, cheap)
- cart 05 review nit 4: the sheet that opens by itself on the meal page has no spoken cue of its own → check with TalkBack
- cart 07 review nit 1: `_sent` (`cart_code_section.dart`) stays after an «تطبيق» that never reached the cart (offline, or a failed save) → the same code coming later from Offers shows the spinner until the answer, not the neutral box. Fix: clear it when the text is edited or the page is left, keep it for the offline retry
- cart 07 review nit 2: the price on top of the details sheet is the live menu price, the line shows the server's (or its own before an answer) → the two can differ for a moment after a price change (`cart_line_sheet.dart`)
- cart 07 review nit 3: the offer of the empty cart is picked at the last menu or codes event → one that ends while the page stays open keeps its ticket until the next event (as on the Offers page)
- cart 07 task 04: the squared balance switch shows no ring when it has the keyboard focus
- cart 07: `HikaSwitchRow.positive`, `hintText` and `errorDetail` of `HikaTextField` are used only by the design gallery, `HikaIcons.points` and `discountTag` by nothing → remove when next touched, if still unused
- cart 06 review nit 2: the row of the last visit may show for about one frame when the cart opens again (`cart_menu_bloc.dart` picks after that frame; from reading the code, not seen)
- cart 06: a + during a running fling lets the row move down by one line, on purpose (`keep_below_in_place.dart`)
- address 02 task 08: a stored cart that is not JSON makes `CartRepositoryImpl.load` return `CacheFailure` and is not removed (a parsed but bad one is) → the cart fails to load at every start until something is saved over it. Very rare, from reading the code. Fix: treat `CacheException` with a `FormatException` cause as a bad value, as `DeliveryPlaceRepositoryImpl` does
- address 02 review 1 (minor): the current address is edited to another area and the live list still gives the old doc once after that → the place, and the cart price, go back to the old area until the next list corrects them (`_followAddress` in `delivery_place_bloc.dart`). Short and heals itself, no test for it → look for it in the address/04 phone run
- address 02 review nit 2: a malformed doc of the current address is hidden from the list, so it counts as deleted → no place (as H7 and H15 say; the server never writes one)
- address 02 review nit 3: `address.dart`, `delivery_area.dart`, `address_rules.dart` and `area_distance.dart` use `package:` imports, the rest of `address/` relative ones (as cart 02 review nit 3-4)
- address 03 review nit 3: `_changeAccount` (`cart_page_bloc.dart`) forgets the area of the account that leaves → if the same account came back before the cart saw the sign-out, the cart would stay on the skeleton. Forced by hand only, no way to it found in the app. Fix: drop that line, `_area` has its uid
- address 03 review nit 4: a fee that changes while the areas sheet is open, then «الاتصال بالمطعم» → «تغيرت رسوم التوصيل» waits for the next pricing (`pickArea` in `cart_page.dart`); the bill has the new fee already
- address 03 task 12: a checkout tap that waits for the bill can open `/checkout` over the areas or details sheet → decide in E7
- address 04 task 10: `HikaMultilineField` counts visible characters, the server counts UTF-16 units → a description near 200 with many emoji is refused and reads «الوصف يحتاج إلى تفاصيل أكثر ليصل المندوب». Very rare. Fix: a formatter that counts as the server does, as `_NameLimitFormatter` (`address_name_field.dart`); the item note counts runes, so it needs its own choice
- address 04 review nit 4: leaving the form while it looks for the location does not stop the phone: the GPS goes on until a good point or the limit (15 s, or 60 s when the service was off). The answer is not used. Fix: a cancel in `LocationRepository.locate`
- address 04 review nit 7, for E11: `geolocator_apple` is built without `BYPASS_PERMISSION_LOCATION_ALWAYS`, so its code for «always» is in the iOS binary (Apple may ask) · the Android manifest has `GeolocatorLocationService`, never started, with no foreground permission
- address 05 task 02, rare, from reading the code (`addresses_bloc.dart`): «تراجع» confirmed before the live list showed the delete → the card can blink once (gone, then back) · the answer of «تراجع» is lost and the list never showed the gap → the card stays hidden until «إعادة المحاولة», an account change or an app start
- address 05 task 07, for E10 and deep links: the double tap guards of `account_tab_page.dart` and `addresses_page.dart` clear when the pushed page pops → a `go()` over it leaves the row or the button dead until the shell or the page is built again. Today only a session that ends between the account check and the form can do it
- address 05 review nit 1: the retry of a failed delete keeps `wasCurrent` of the first tap (`addresses_notice.dart`, `wasCurrent || _isPlace`) → current A fails, B chosen, B goes (no place), retry on A, «تراجع» → A is current again though it was not at the retry. Fix: `wasCurrent: _isPlace(id, placeBloc.state)` at the retry
- address 05 review nit 2, rare: `_restored` (`addresses_notice.dart`) can stay set when no list without the address ever comes → if A is then deleted elsewhere and `DeliveryPlaceBloc` sees it before `AddressesBloc`, A is chosen again and stays the place of a gone address. Fix: choose again only after `AddressesBloc` was seen without A, then with it
- checkout_payment 01 review minor 1: `'delivery_areas'` is written in `checkout-options.ts`, `preview-cart.ts` and `save-address.ts` → one export in `core/delivery-area.ts`
- checkout_payment 01 review minor 2: `readLink` (`checkout/payments.ts`) takes an https link with a user and password in it (owner only writes it) → refuse `username` / `password`
- checkout_payment 01 review minor 3, for 02: slots run to the closing, past the last order (plan test) → `placeOrder` checks a chosen slot with the same `slotDays`
- checkout_payment 01 review nit 1: the bad payments `warn` is logged on every call while `config/payments` is bad (field names only)
- checkout_payment 01 review nit 2: no direct test that `asap.transfer` is `true` for `place` closed and missing (`checkout-options.test.ts`)
- checkout_payment/02 review minor 2: `orders/build-order.ts` writes the V12 last transfer moment and the 30 minute slot again (`checkout/times.ts` exports
  neither). Same today; if the rule in `times.ts` changes, `compare.ts` allows a transfer while the stored `holdUntil` follows the old rule → export one
  helper and `SLOT_MINUTES` from `times.ts` and use them in both
- checkout_payment/02 review nits: `readOrderCart` (`place-order.ts`) turns every `failed-precondition` of `readCart` into `profile` (the only one
  today) · a waiting order with a bad `payment.holdUntil` gives `internal` on every transfer of that user, log code `undefined` · the bad payments
  warning repeats on each transaction retry · in maintenance or for an old app the whole cart is still read before the refusal (~10 reads, the splash
  blocks both cases)
- checkout_payment/03: the log test of 02 (`place-order-guards.test.ts`) reads the logs with `JSON.stringify`, which drops the message of an error: a raw
  error in a log would pass → use `inspect`, as `transfer-guards.test.ts`
- checkout_payment/03: a bad order doc whose hold is over is logged by `endHolds` every minute until someone fixes it
- checkout_payment/03 review minor 2, for E8 or E11: no limit on the uploads of one waiting order: a script with one order can fill Storage (5 MB a file)
  → a counter in `payment` with a wide limit, and a budget alert
- checkout_payment/03 review nit 3: `storage.rules` takes an empty picture (0 bytes) → `request.resource.size > 0` and one rules test
- checkout_payment/03 review nit 4, for 08 and E8: one account can have two transfer orders for up to a minute (the hold of A is over, B is placed, the
  receipt of A is sent before the job): no money is wrong, but «one waiting transfer» is not a strict server rule
- checkout_payment/04 review minor 3: `maxInstances: 1` + `concurrency: 1` on `staffMessages` is a capacity limit, not a lock: during a deploy or a burst two runs on the same new order can both send a card (Y11 accepted the double, never zero). Real fix: a transaction lease on `staff_messages/{id}`, if it ever shows up
- checkout_payment/04 fix round note: after a `gone` edit the new card is split, but if the run stops before the items go out, the next run starts with `split = false` (`itemsSent` 0) and can put the items into the card while old item messages stay in the group. Keeping the flag across runs needs a new record field (plan change)
- checkout_payment/04 review nit 7: a slow Telegram (20 s per call) on a long order can hit the 120 s timeout between a send and its record write → one message twice (Y11), never a loop
- checkout_payment/04 fix round: `readIntFrom` is exported from `orders/order-doc.ts` and reused by `staff/sync-order.ts`; CLAUDE.md puts shared code in `core/doc-fields.ts` → move it when next touched (with address 01 nit 3)
