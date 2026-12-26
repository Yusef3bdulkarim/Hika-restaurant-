# Orders / 12 — Push in the app

_Status: **approved** · 2026-12-24 · P1 = (a), P2 texts as listed · assumptions U1-U22 confirmed (user)._

- **Goal:** the phone gets the pushes of orders/02: registration turns on once the notifications are allowed (E7 09), the token is
  saved to `push_tokens/{token}` only when it or the account changed, it is deleted before a sign-out, Android shows them in the
  channel «الطلبات» with the drawn icon, and a tap opens the order page from the background and from a cold start. Nothing is
  shown while the app is open (D6: the notice of 11 is there). The real pushes are checked on the phone.
- **Branch:** `feat/push-app` (from `develop`)
- **API:** `firebase_messaging` (E7 09, already in): `setAutoInitEnabled`, `getToken`, `onTokenRefresh`, `getInitialMessage`,
  `onMessageOpenedApp` · Firestore `push_tokens/{token}` through the repository of 05 (rules of 02) · the order page `/track/:id`
  (06) · the permission of E7 09 (`NotificationPermissionRepository.status()`)
- **Design:** `M2-01-AppIcon` «أيقونة الإشعارات · Android»: one colour on a clear ground, a ring with an H inside, 24dp, the red
  `#8E1B25` behind it in the shade · the push words are orders/02 «Texts» (server side, nothing new here)
- **Out of scope:** the push words and who sends them (02, built) · the notice in the foreground (11) · iOS: APNs key, push
  entitlement, the iOS token (E11) · the notification switches and «closed from the phone» in the settings (E10) · account deletion
  removing the tokens (E10) · the in-app notifications list (E11) · any `functions/` or Rules change · new packages (none needed)
- **Decision points for the user:** resolved (P1, P2)
- **Starts after:** orders/11 is merged in `develop` (06 brings `/track/:id` that opens with an id only, 05 the push token repository
  and its use cases, E7 09 the package with its registration off and the permission) · orders/01-04 on `hika-dev` for the phone run

## Decisions (user, 2026-12-24: P1 = (a), P2 texts as listed)

- **P1 Sign-out with no internet.** The token doc must be deleted before the sign-out (the rule asks the owner, 05 K22), and a
  Firestore delete offline waits until the internet comes back.
  Example: Ahmed is in a place with no signal and signs out (E10 account page, or «رجوع» on the phone step today). At 9:25 م the
  staff tap «خرج للتوصيل» on his order from yesterday's account.
  (a) the delete is tried for 5 seconds, then the sign-out goes on anyway: «طلبك في الطريق» can still reach this phone until someone
  signs in on it (the sign-in takes the doc over, 02 P1); a tap on it opens Home as a guest, nothing else (U14) · (b) no sign-out
  while offline: the snackbar «تعذر تسجيل الخروج بدون إنترنت» and the account stays. **My pick: (a)**: a sign-out that cannot
  happen is worse than a push that lands on the right person's phone, and the next sign-in fixes it
- **P2 Texts the design does not have** (Android settings → the app → notifications). **My pick:**

  | Case | Text |
  |---|---|
  | the channel name | «الطلبات» (breakdown A23) |
  | the channel description | «حالة طلباتك خطوة بخطوة» |

## Assumptions (user confirmed, 2026-12-24)

**Registration (E7 09 F13, breakdown A23)**
- U1 Registration turns on only when the notifications are allowed (`granted`): `setAutoInitEnabled(true)` (the package keeps it
  across starts), then `getToken`. Before that the app never asks for a token: `getToken` would register the phone by itself
- U2 The check runs at the app start, when the account becomes signed in with a profile (`AuthSignedIn`), when the app comes back to
  the front (`onShow`: the customer may have turned them on in the phone settings, E7 09 F14), and right after the E7 09 sheet closes
  (a system dialog is no `onShow`). Android 12 and older are allowed from the start (E7 09 F6): the token is saved at the first
  sign-in, with no sheet
- U3 No token for a guest or an account that needs its phone (`AuthNeedsPhone`: no orders yet). iOS: nothing until E11 (no APNs key,
  `getToken` would fail), no error (05 K21)
- U4 Saved only when it changed (05 «For 12»): the phone keeps `push_token_saved` = `{ uid, token }`; the same uid and token → no
  write; another token (refresh) or another account → one write (05 K21, the doc taken over by 02 P1) and the kept record updated
  after the write succeeded. A failed write keeps the old record, so the next check tries again
- U5 `onTokenRefresh` while signed in → the same check with the new token. While a guest → nothing (the next sign-in saves it)
- U6 The notifications turned off later in the phone settings: the token and the doc stay (pushes are sent and Android drops them,
  1 read a push on the server). E10 settles the switches. No delete here
- U7 The token is never logged, shown or put in a `toString`, also not the kept record (05 K23)

**Sign-out (P1)**
- U8 `SignOut` (auth, used by the phone step today and the account page in E10) runs `RemovePushToken` first: the doc of the kept
  token is deleted, 5 seconds at most (P1 (a)), and the kept record is cleared whatever happened. Its failure never fails the
  sign-out and shows nothing
- U9 `RemovePushToken` uses the kept token, never `getToken`: no kept record → nothing, no FCM call (05 task 16 asked the token;
  that changes here)
- U10 A session that Firebase dropped by itself (`sessionLost`) cannot delete (not the owner any more): the record stays, the next
  sign-in on this phone takes the doc over (02 P1)

**Android (breakdown A23, design `M2-01-AppIcon`)**
- U11 One channel, id `orders` (orders/02 G6), name and description of P2 from `res/values/strings.xml`, importance high (a banner and
  the sound), made in `MainActivity.kt` `onCreate` on Android 8 and up (a few lines, it does nothing when it is there already)
- U12 The small icon is the drawn one: a vector drawable `ic_notification` from the 24dp shape of `M2-01-AppIcon` (the ring r 9.5 and
  the H, stroke 2, white), the colour `#8E1B25`, both as the FCM default in `AndroidManifest.xml` with the default channel `orders`:
  every push shows the H, never a white square
- U13 Two pushes of the same order replace each other (02 P2, the server's `tag`): nothing in the app

**The tap (F1: every push opens the order page)**
- U14 A tap opens `/track/:id` with the `orderId` of the push data, on top of the page that was open (back returns to it):
  - from the background: `onMessageOpenedApp`
  - from a cold start: `getInitialMessage`, kept until the splash has sent the app to Home, then opened over Home
  - signed in with a profile only; a guest or an account that needs its phone → nothing opens (the order cannot be read)
  - the splash sends the app to the welcome, force update or maintenance page → the tap is dropped
  - the same order page is already on top → nothing new opens
- U15 The data is checked: `orderId` a string of 1 to 64 characters with no `/`, else the tap is dropped and nothing is logged with it.
  `type` is not used (every push opens the same page)
- U16 One message opens once (its `messageId`): a cold start message that the package gives again after the activity is made again
  opens nothing the second time
- U17 The order page reads the order as 06 does: from the running stream (0 reads), else once (06 J20). A rating push opens the
  delivered order, where the stars are (07)
- U18 Nothing is shown while the app is in the front (D6, Android shows no notification message then): no `onMessage` listener, the
  notice of 11 shows instead

**Other**
- U19 Pure rules in the domain (`pushTokenSaveOf`: save or not, `pushOpenOrderIdOf`: the data check), the blocs and listeners only
  pass them on (CLAUDE.md A1, A3)
- U20 0 reads and 1 write at the first save, 0 at every later start (table below)
- U21 New texts only in `strings.xml` (P2): the push words are the server's. No ARB change
- U22 New packages: none

## How it works

```
AuthBloc ── PushAccountListener ──▶ PushTokenBloc: PushTokenAccountChanged(uid?)
app onShow · E7 09 sheet closed ──▶ PushTokenBloc: PushTokenChecked
onTokenRefresh (WatchPushToken, 05) ──▶ PushTokenBloc: PushTokenRefreshed
        │
        └─▶ SavePushToken(uid): permission granted? ──▶ enableRegistration ──▶ token ──▶ kept { uid, token } the same? ──▶ save + keep

SignOut ──▶ RemovePushToken: kept token? ──▶ delete push_tokens/{token} (5 s) ──▶ clear kept ──▶ sign out

getInitialMessage · onMessageOpenedApp ──▶ PushOpenRepository ──▶ pushOpenOrderIdOf(data) ──▶ PushOpenBloc: pending orderId
PushOpenListener (router + AuthBloc): signed in, past the splash, not on that page ──▶ context.push('/track/:id') ──▶ PushOpenHandled
```

## Shape

```
lib/features/notifications/domain
  entities/push_token_record.dart      PushTokenRecord { uid, token }   no toString of the token
  repositories/push_token_repository.dart   (05) + enableRegistration() · savedRecord() · keepRecord(record) · clearRecord()
  repositories/push_open_repository.dart    launchData() → ApiResult<PushOpenData?> · opens() → Stream<PushOpenData>
  entities/push_open_data.dart         PushOpenData { messageId?, data }
  utils/push_token_save.dart           pushTokenSaveOf(record?, uid, token) → bool
  utils/push_open.dart                 pushOpenOrderIdOf(data) → String?
  usecases/save_push_token.dart        (05) grows: U1-U4 · remove_push_token.dart (05) grows: U8, U9
  usecases/get_launch_push.dart · watch_push_opens.dart
lib/features/auth/domain/usecases/sign_out.dart     RemovePushToken first (U8)
lib/features/notifications/data
  data_sources/push_token_local_data_source.dart    push_token_saved on the phone (LocalStorage)
  data_sources/push_token_remote_data_source.dart   (05) + setAutoInitEnabled · delete with 5 s
  data_sources/push_open_data_source.dart           getInitialMessage · onMessageOpenedApp
  repositories/push_token_repository_impl.dart (05) · push_open_repository_impl.dart
lib/features/notifications/presentation
  bloc/push_token_{bloc,event,state}.dart     app lifetime
  bloc/push_open_{bloc,event,state}.dart      app lifetime · PushOpenIdle · PushOpenPending(orderId)
  push_account_listener.dart · push_open_listener.dart
android/app/src/main
  kotlin/com/hika/app/MainActivity.kt  the channel · res/values/strings.xml · res/drawable/ic_notification.xml · AndroidManifest.xml
```

## Server calls

Free limits: Firestore 50,000 reads and 20,000 writes a day. FCM costs nothing. No callable here.

| Moment | Reads | Writes | Notes |
|---|---|---|---|
| first start signed in with the notifications allowed | 0 | 1 | the token doc |
| every later start, `onShow`, the sheet closed | 0 | 0 | the kept record says it is saved |
| a token refresh, another account on this phone | 0 | 1 | rare |
| sign-out | 0 | 1 delete | 0 when nothing was kept |
| a tap on a push, running order | 0 | 0 | the stream of 06 |
| a tap on a push, ended order after a cold start | 1 | 0 | `GetOrder` (06 J20) |

The pushes themselves are counted in orders/02 (1 read of the tokens a push).

---

## 01 — When the token is saved

- **Layer:** domain
- **Goal:** the save rule of U1-U5 in one use case, with the kept record.
- **Touch:** create `lib/features/notifications/domain/entities/push_token_record.dart` ·
  `lib/features/notifications/domain/utils/push_token_save.dart` (`pushTokenSaveOf`) ·
  `lib/features/notifications/domain/repositories/push_token_repository.dart` (+ `enableRegistration`, `savedRecord`, `keepRecord`,
  `clearRecord`) · `lib/features/notifications/domain/usecases/save_push_token.dart` (permission status first, then the rest) · their
  tests
- **Do NOT touch:** the permission use cases of E7 09, `WatchPushToken`
- **Done when:** tests: not `granted` (notAsked, refused, blocked) → no `enableRegistration`, no `token`, no write · granted → enable,
  token, save, keep · no token → nothing, success · the same uid and token kept → no write · another token → write · another uid →
  write · the write fails → the failure up, the record not kept · the status fails → the failure up, nothing else · no `toString` with
  the token · analyze clean · no `package:flutter` import
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 02 — Sign-out removes it

- **Layer:** domain
- **Goal:** the kept token's doc goes before the sign-out, which never fails because of it (U8-U10, P1).
- **Touch:** `lib/features/notifications/domain/usecases/remove_push_token.dart` (the kept token, never `token()`; the record cleared
  whatever happened) · `lib/features/auth/domain/usecases/sign_out.dart` (`RemovePushToken` first) · their tests
- **Do NOT touch:** `AuthRepository`, `PhoneBloc`
- **Done when:** tests: kept → delete of that token, then the record cleared · nothing kept → no delete, no `token()` · the delete fails
  (offline, refused) → the record cleared, success · sign-out: remove then sign out, in that order · the remove fails → the sign-out
  still runs and its own answer is returned · the sign-out fails → its failure · the `PhoneBloc` tests pass · analyze clean · no
  `package:flutter` import
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 03 — The token, data

- **Layer:** data
- **Goal:** registration on, the kept record on the phone, the delete bounded (U1, U3, U4, U8).
- **Touch:** create `lib/features/notifications/data/data_sources/push_token_local_data_source.dart` (`push_token_saved` through
  `LocalStorage`) · `lib/features/notifications/data/data_sources/push_token_remote_data_source.dart` (`setAutoInitEnabled(true)`;
  iOS → no token until E11; the delete with a 5 seconds limit → `NetworkFailure`) ·
  `lib/features/notifications/data/repositories/push_token_repository_impl.dart` · `lib/core/di/injection.dart` (the local source) ·
  tests mirrored, `injection_test.dart`
- **Do NOT touch:** the permission data source of E7 09, the Firestore paths and fields of 05
- **Done when:** mocked tests: enable calls `setAutoInitEnabled(true)` once · iOS → `token` null, no `getToken` · the record saved,
  read back, cleared · a broken record on the phone → none, no error · the delete that never answers → `NetworkFailure` after 5 s
  (fake clock) · errors mapped · no token in a log or a `toString` · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 04 — The tap, domain

- **Layer:** domain
- **Goal:** which order a push tap opens (U14-U16).
- **Touch:** create `lib/features/notifications/domain/entities/push_open_data.dart` ·
  `lib/features/notifications/domain/utils/push_open.dart` (`pushOpenOrderIdOf`) ·
  `lib/features/notifications/domain/repositories/push_open_repository.dart` · `usecases/get_launch_push.dart` ·
  `usecases/watch_push_opens.dart` · their tests
- **Do NOT touch:** the token files
- **Done when:** tests: `{ type, orderId }` → the id · no `orderId`, empty, not a string, over 64, with `/` → null · `type` missing → the
  id · the use cases pass the repository's answers and failures · analyze clean · no `package:flutter` import
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 05 — The tap, data

- **Layer:** data
- **Goal:** the cold start message and the background taps from the package, each once (U14, U16).
- **Touch:** create `lib/features/notifications/data/data_sources/push_open_data_source.dart` (`getInitialMessage`,
  `onMessageOpenedApp`) · `lib/features/notifications/data/repositories/push_open_repository_impl.dart` (the `messageId`s seen) ·
  tests mirrored
- **Do NOT touch:** the token data source
- **Done when:** mocked tests: the initial message → its data once, asked again → none · no initial message → none · each opened
  message → one item · the same `messageId` twice → one · an error → mapped, the stream goes on · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 06 — `PushTokenBloc`

- **Layer:** presentation (bloc + listener)
- **Goal:** the check at every moment of U2 and U5, for the current account only.
- **Touch:** create `lib/features/notifications/presentation/bloc/push_token_{bloc,event,state}.dart` (`PushTokenAccountChanged(uid?)`,
  `PushTokenChecked`, `PushTokenRefreshed`; `droppable` so two checks never run together) ·
  `lib/features/notifications/presentation/push_account_listener.dart` (`AuthBloc`: `AuthSignedIn` → its uid, anything else → null) ·
  their tests
- **Do NOT touch:** `AuthBloc`, the E7 09 sheet
- **Done when:** bloc tests: signed in → `SavePushToken(uid)` · guest, needs phone → nothing · checked while signed in → once · while a
  guest → nothing · refreshed → once with the current uid · two checks at once → one · a failure → nothing shown, the next check tries ·
  the listener: each auth state → its event · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 07 — `PushOpenBloc` and the page

- **Layer:** presentation (bloc + listener)
- **Goal:** the tap opens the order page at the right moment, or not at all (U14, U17).
- **Touch:** create `lib/features/notifications/presentation/bloc/push_open_{bloc,event,state}.dart` (`PushOpenStarted`: the launch push
  then the taps; `PushOpenHandled`) · `lib/features/notifications/presentation/push_open_listener.dart` (the router's location +
  `AuthBloc`: pending, signed in, past the splash and the gate pages → `context.push` of `/track/:id` → handled; a guest, needs phone,
  welcome, force update, maintenance → handled with nothing) · their tests
- **Do NOT touch:** the routes, the splash, the order page
- **Done when:** tests with a test router: a tap on the menu page → the order page over it, back → the menu · a cold start push →
  splash → Home → the order page over Home · splash → welcome or maintenance → nothing opens · a guest → nothing · that order's page on
  top → nothing new · two taps → the last · a broken payload → nothing · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 08 — Android: channel and icon

- **Layer:** wiring (native)
- **Goal:** «الطلبات» with the drawn H (U11, U12, P2).
- **Touch:** `android/app/src/main/kotlin/com/hika/app/MainActivity.kt` (`onCreate`: the channel `orders`, importance high, Android 8
  and up) · create `android/app/src/main/res/values/strings.xml` (the two texts of P2) · create
  `android/app/src/main/res/drawable/ic_notification.xml` (the 24dp shape of `M2-01-AppIcon`, white) · `android/app/src/main/AndroidManifest.xml`
  (`com.google.firebase.messaging.default_notification_icon`, `default_notification_color` `#8E1B25` in `res/values/colors.xml` or
  inline, `default_notification_channel_id` `orders`; `firebase_messaging_auto_init_enabled` stays `false`, U1)
- **Do NOT touch:** `ios/`, the launcher icons, the splash files
- **Done when:** `flutter build apk --flavor dev -t lib/main_dev.dart --debug` builds · the texts have no tashkeel and no punctuation ·
  analyze clean · all tests pass · the look is checked in 10
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 09 — Wiring

- **Layer:** wiring
- **Goal:** all of it with the real router, blocs and account.
- **Touch:** `lib/core/di/injection.dart` (the two blocs as `registerLazySingleton`, the new sources, repositories and use cases,
  `SignOut` with `RemovePushToken`) · `lib/app.dart` (`PushAccountListener`, `PushOpenListener` under the router, `PushTokenChecked` on
  `onShow`, `PushOpenStarted` at the start) · the E7 09 sheet host (`PushPromptDone` → `PushTokenChecked`) · their tests,
  `injection_test.dart`, `app_router_test.dart`
- **Do NOT touch:** the blocs' rules, the routes, the order page
- **Done when:** tests with the real router and fakes: signed in, allowed → one save, a restart → none · the sheet's «تفعيل الإشعارات»
  granted → saved · another account → one save · sign-out → the delete, then the guest · a cold start push → Home → the order page · a
  tap while on the cart → the order page, back → the cart · every type resolves · analyze clean · all tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 10 — Phone run: the pushes

- **Layer:** check
- **Goal:** every push of orders/02 on a real Android phone, closed, in the background and open.
- **Before:** orders/01-04 and 13 deployed on `hika-dev` (02 sends) · the four test groups · the test account and a second Google
  account · the dev build on the phone · the Cloud Messaging API on in `hika-dev` (the user checks it in the console, guided)
- **Steps (check list for the user):**
  - first sign-in, the sheet, «تفعيل الإشعارات» → allowed → a cash order → «بدء التحضير» in the orders group with the app closed → «جار تحضير
    طلبك» with the H and the range → tap → the order page
  - app in the background → «خرج للتوصيل» → «طلبك في الطريق» takes the place of the first one (one line in the list) → tap → the page
  - app open on the menu → «بدء التحضير» on another order → no system banner, the notice of 11 · «تم التوصيل» → no push (F1)
  - a transfer: «قبول بس» → «تم تأكيد الدفع» · another: «قبول وبدء التحضير» → one push for both · another: «رفض» with «المبلغ ناقص» → its words → tap → the order page with the alert ·
    attempt 3 → «تعذر تأكيد الدفع»
  - a pickup → «خلص» in the kitchen group → «طلبك جاهز» · «لم يستلم» → its words · «تأخير 15» → «تم تحديث وقت الوصول» with the new range · a by phone area → the fee →
    «تم تحديد رسوم التوصيل» · «إلغاء» in the orders group → «ألغى المطعم طلبك» with the reason · 20 minutes after a delivery → «ما رأيك في
    طلبك» → tap → the stars · if time allows: a transfer left to its hold end → «انتهى وقت التحويل»
  - Android settings → the app → notifications: the channel «الطلبات» and its line (P2)
  - sign out → a tap in the group → no push · sign in with the second account → a push of the first account's order → none
- **Done when:** the user says «تمام» or names a difference (a new task)
- **Model:** Opus
- **Owner:** Shared
- **Status:** todo

---

**Order:** 01 → … → 09 → `@code-reviewer` opus → PR → 10 (phone run) → «تمام» → merge. No `hika-dev` deploy (no backend change).
10 tasks (breakdown said 8: the tap and the sign-out got their own tasks). After the merge E8 is done.

**For E10:** the account page's sign-out uses `SignOut` as it is (the token goes first) · account deletion clears `push_token_saved`
on the phone after the server deletes the tokens · the switches read `NotificationPermissionRepository.status()` and may delete the
doc when off (U6). **For E11:** iOS: APNs key, push entitlement, `getToken` on iOS in the remote data source (U3), the foreground
options left off (D6).
