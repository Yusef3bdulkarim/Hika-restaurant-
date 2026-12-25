# Checkout and payment / 09 — Order permission

_Status: **approved** · 2026-12-20 · P1 = (b), P2 = (a), P3 texts as listed · assumptions F1-F15 confirmed (user), F6 and F14 follow P1._

- **Goal:** after the stamp, a sheet shows what the notifications look like and asks to turn them on. Twice at most in the life of the app on a phone, and
  never when they are already on.
- **Branch:** `feat/order-permission` (from `develop`)
- **API:** none. The permission of the phone, through `firebase_messaging`
- **Design:** `M5-19-PermCash` `-PermTransfer` `-PermStory` (variants `permcash`, `permtransfer` of `M5-19-Confirm`)
- **Out of scope:** the notifications themselves, the token, the Android channel, what a tap on one opens (E8) · the switches of the settings page and its
  «closed from the phone» state (E10) · the list of notifications (E11) · any `functions/` or Rules change
- **New package (approved, breakdown A23):** `firebase_messaging` 17.2.0 (the latest on pub.dev, checked 2026-12-20 · Dart ≥ 3.12, Flutter ≥ 3.44, `firebase_core` ^5.1.0,
  Android 7 and up: all fit)
- **Decision points for the user:** resolved (P1-P3)
- **Starts after:** 08 is merged

## Decisions (user, 2026-12-20: P1 = (b), P2 = (a), P3 texts as listed)

- **P1 The customer taps «تفعيل الإشعارات», then refuses in the system dialog.** The review (O4) only settled «ليس الآن».
  (a) the sheet never opens again: the phone was asked and the answer was no. The way back is the settings page (E10, already drawn) ·
  (b) ✓ the sheet opens once more after the second order, and its button opens the system dialog, or the phone settings when the system does not ask any
  more. My pick was (a), the user chose (b)
- **P2 Pickup.** The cash sheet says «خروجه للتوصيل» and «المندوب خرج بالطلب الآن», which is wrong for an order the customer collects. No page draws it.
  (a) the same sheet with the pickup words of P3 and the bag icon, no Claude Design round · (b) as drawn for every order. **My pick: (a)**
- **P3 Texts the design does not have.** **My pick:**

  | Case | Text |
  |---|---|
  | pickup, line under the title | «تصلك الإشعارات عند تأكيد الطلب وتجهيزه» |
  | pickup, front card (bag icon, 9:20 م) | «طلبك جاهز» · «يمكن استلامه من الفرع الآن» |
  | the system dialog or the phone settings could not be opened, snackbar | «تعذر تفعيل الإشعارات» |

## Server calls

None: 0 calls, 0 Firestore reads and writes, at the start of the app too. The package registers the phone for push by itself at every first start, with nobody
using it before E8, so this is switched off here (F13).

## Assumptions

**When it opens**
- F1 One second after the stamp ends, and only once the order is on the page. The order did not load → no sheet, and this time does not count
- F2 «ليس الآن», back, a swipe down and a tap outside are all the same answer: not now
- F3 It opens for two different orders at most. The page of the same order opened again → no sheet
- F4 It counts from the moment it opens, so an app that was closed over it counts too. The count cannot be read or written on the phone → no sheet: better
  never than three times
- F5 The count belongs to the phone, not to the account, as the permission does
- F6 Never when the notifications are on. The first time only when the phone was never asked: off without our sheet means that the customer switched them off in the
  phone settings. The second time also after a refusal (P1). On Android 12 and older they are on from the start, so the sheet never opens there
- F7 The customer left the page inside that second → no sheet, not counted. Nothing opens over another page later. The app went to the background only → the
  sheet is there on the return
- F8 An order that is already delivered, cancelled or has a rejected receipt (the page opened late from a message) → no sheet

**What it shows**
- F9 A transfer under review → the payment sheet, for pickup too. Every other order → the delivery or the pickup one, also with a set time and in an area by phone
- F10 The times on the two cards are part of the drawing (9:02 م, 9:28 م), not the time of the order
- F11 The cards start after the sheet is fully open: the back one 250 ms, then the front one 250 ms. The storyboard starts them with the sheet, where its own slide
  would hide half of the motion. Reduced motion: all at once, with no slide
- F12 The colours of the app where they exist (dimmed page, shadow of the sheet, icons). What is drawn only here stays in this widget: the first red of the
  gradient, corners of 28, 18 and 11, the shadow of the cards

**The permission**
- F13 The registration for push is off in both native files. E8 turns it on, together with the token
- F14 «تفعيل الإشعارات» opens the system dialog over the sheet. Any answer closes the sheet, with no message: the customer has just seen the answer. An error
  closes it with the snackbar of P3, and the second order asks again. When the system does not ask any more (iOS after one refusal, Android after two, or after its
  dialog was closed with no answer) the button opens the settings page of the app and the sheet closes. The app does not check on the return
- F15 iOS: the same code and the same sheet, tried on a device when the iOS build starts

## Texts (ARB, `app_ar.arb` + `app_en.arb` + `flutter gen-l10n` in task 05)

`pushTitle` إشعارات بكل خطوة في طلبك · `pushLine` تصلك الإشعارات عند تأكيد الطلب وخروجه للتوصيل · `pushLinePickup` (P3) · `pushTitleTransfer` إشعار فوري عند تأكيد الدفع ·
`pushLineTransfer` يصلك إشعار لحظة تأكيد الدفع ثم مع كل خطوة في الطلب · `pushAllow` تفعيل الإشعارات · `pushLater` ليس الآن · `pushFailed` (P3)
**Cards:** `pushSampleConfirmed` تم تأكيد طلبك · `pushSampleCooking` المطعم بدأ تحضير الطلب · `pushSampleOnWay` طلبك في الطريق · `pushSampleOnWayLine` المندوب خرج بالطلب الآن ·
`pushSampleReady`, `pushSampleReadyLine` (P3) · `pushSamplePaid` تم تأكيد الدفع · `pushSampleReview` المطعم يراجع الدفع
Reused: `placedReceipt` (08), the time formatter.

## Shape

```
lib/features/notifications/          new: E8, E10 and E11 grow it
NotificationPermission   granted | notAsked | refused (the system asks again) | blocked (only the phone settings)
PushPrompt (stored)      times · lastOrderId
canOpenPushPrompt(prompt?, orderId, permission)     never opened → notAsked · opened once, for another order → notAsked, refused, blocked · else no
NotificationPermissionRepository   status() · request() → ApiResult<NotificationPermission> · openSettings() → ApiResult<void>
PushPromptRepository               load() → ApiResult<PushPrompt?> · save(prompt) → ApiResult<void>
OpenPushPrompt(orderId)            → ApiResult<bool>: the count, then the status, then the new count is saved. true = open the sheet
TurnOnNotifications()              → ApiResult<void>: reads the status first. blocked → openSettings, else request

PushPromptBloc   PushPromptDue(orderId) · PushPromptAccepted
sealed state     PushPromptIdle · PushPromptReady · PushPromptAsking · PushPromptDone · PushPromptFailed
PushPromptKind   delivery | pickup | transfer
```

On the phone: `push_prompt` = `{ times, orderId }`.
Status of the package → ours: `authorized`, `provisional` → granted · `notDetermined` → notAsked · `denied` → refused on Android, blocked on iOS ·
`deniedPermanently` → blocked.
The settings open with `GeolocatorPlatform.openAppSettings()`, in the app since address/04, so no new package: the page of the app, where «الإشعارات» is one more tap.

---

## 01 — Package

- **Layer:** wiring
- **Goal:** the package, with its registration off (F13).
- **Touch:** `pubspec.yaml`, `pubspec.lock` · `android/app/src/main/AndroidManifest.xml` (`firebase_messaging_auto_init_enabled` = `false`) · `ios/Runner/Info.plist`
  (`FirebaseMessagingAutoInitEnabled` = `false`)
- **Do NOT touch:** the permissions in the manifest: the package brings `POST_NOTIFICATIONS` itself · entitlements, `AppDelegate.swift` (E8)
- **Done when:** `flutter build apk --flavor dev -t lib/main_dev.dart` works · the merged manifest has `POST_NOTIFICATIONS` and the switch at `false` · `Result:` lists every
  permission the package added · analyze clean · all tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `POST_NOTIFICATIONS` is the only permission new in the app (from `firebase_messaging`); the package also declares `INTERNET`, `ACCESS_NETWORK_STATE`,
  `WAKE_LOCK` and `c2dm.permission.RECEIVE`, already there. Release merged manifest: switch at `false`. 3 new lock entries, no other version moved.
  iOS: key set, not built (no Mac)

## 02 — The rule

- **Layer:** domain
- **Goal:** open the sheet, or not (F3-F6, P1).
- **Touch:** create under `lib/features/notifications/domain/`: `entities/notification_permission.dart` · `entities/push_prompt.dart` ·
  `repositories/notification_permission_repository.dart` · `repositories/push_prompt_repository.dart` · `usecases/open_push_prompt.dart` ·
  `usecases/turn_on_notifications.dart` · their tests
- **Do NOT touch:** the orders feature
- **Done when:** tests: each count (never, once for another order, once for the same one, twice) with each of the four permissions · `false` → nothing is saved · opened twice →
  the phone is not asked for its status · the new count is saved before `true` · reading, status or saving fails → its failure, never `true` · turn on: not asked and refused →
  the dialog, never the settings after its answer; blocked → the settings, no dialog; granted → neither; each failure · analyze clean · tests pass · no `package:flutter` import
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** as planned. `canOpenPushPrompt` lives in `push_prompt.dart`; its count half is `PushPrompt.canOpenAgainFor`, so `OpenPushPrompt` stops before asking the phone

## 03 — Phone and storage

- **Layer:** data
- **Goal:** the permission and the count (F4, F5).
- **Touch:** create under `lib/features/notifications/data/`: `data_sources/notification_permission_data_source.dart` (takes `FirebaseMessaging`,
  `GeolocatorPlatform` and `TargetPlatform`) · `data_sources/push_prompt_local_data_source.dart` (`LocalStorage`) · `models/push_prompt_model.dart` · `repositories/` (both) · tests mirrored
- **Rules:** `FirebaseException` → `mapFirebaseException`, any other exception of the plugin → `ServerFailure` · settings that answer `false` or
  throw → `LaunchFailure` · a stored value that cannot be read → `CacheFailure`, and it stays:
  it is not «never opened»
- **Do NOT touch:** `local_storage.dart`, `firebase_failure_mapper.dart`
- **Done when:** tests: each status of the package → ours, for both calls and both systems · each failure · round trip · nothing stored → `null` · bad values: not a map, times missing, 0 or
  a text, no order id · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** as planned. From the source of the package: on Android 12 and older an «off» is `denied` → `refused`, but the system never asks there (note for E10 in `build.md`)
  For 07: the package keeps its own «was asked» flag in the shared preferences file `io.flutter.plugins.firebase.messaging.permissions`: remove it too when resetting with `adb`

## 04 — `PushPromptBloc`

- **Layer:** presentation (bloc)
- **Goal:** one question, one answer (F4, F14).
- **Touch:** create `lib/features/notifications/presentation/bloc/push_prompt_{bloc,event,state}.dart` (`OpenPushPrompt`, `TurnOnNotifications`, `droppable`) · create
  its test
- **Rules:** `Due` → `Ready` or stays `Idle`, a failure is `Idle` too · `Accepted` → `Asking`, then `Done` for any answer and for settings that opened, `Failed` for an error
- **Do NOT touch:** the domain and data of 02 and 03
- **Done when:** tests: each rule · two `Due` → one · two taps → one system dialog · `Accepted` before `Ready` → nothing · closed while the dialog is open → no error · analyze
  clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** as planned. The states only move forward: a `Due` after the sheet opened does nothing, one after a «no» asks again. `Failed` carries no failure (one text, P3)

## 05 — The sheet

- **Layer:** presentation (notifications)
- **Goal:** `permcash`, `permtransfer`, the pickup one, and their motion (F2, F9-F12, P2).
- **Touch:** create under `lib/features/notifications/presentation/widgets/`: `push_prompt_sheet.dart` (`showPushPromptSheet(context, {kind, bloc})`: the panel, the texts, the
  buttons) · `push_sample_cards.dart` (the two cards and their motion) · ARB · their tests
- **Rules:** the panel is 220 high and goes to the edges, with three `HikaLogoVariant.rings` behind the cards · the icons are the filled ones of the app: `success`, `delivery`,
  `orderBag`, `receipt` · the sheet closes by itself on `Done` and `Failed`
- **Do NOT touch:** `showHikaBottomSheet` (it has no full panel and no 28 corners; one sheet is no reason to grow it), `HikaButton`, the theme files
- **Done when:** tests: texts, icons and times of each kind · the panel is empty while the sheet slides · back card, then front card, at rest 500 ms after it · reduced motion →
  everything at once · «تفعيل الإشعارات» → one event, spinner, the sheet stays until the answer · «ليس الآن», back, swipe, outside → closed, no event · the cards
  are silent for screen readers, the title is read first · 360 × 640 at 130 % font: scrolls, both buttons reachable, no overflow · timers and controllers gone
  with the sheet · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** matches the drawn pages side by side, except the icons, dimming and shadow of the app (F12). While the system dialog is open nothing closes the sheet, as the transfer sheets do
  Times of the transfer cards as drawn: 9:07 م and 9:12 م. The panel stays, the text and the buttons scroll. `PushPromptKind` is in `push_sample_cards.dart`

## 06 — Page 19 asks

- **Layer:** presentation (orders) + wiring
- **Goal:** the second of waiting, then the sheet (F1, F7, F8, F9, F14).
- **Touch:** `lib/features/orders/presentation/pages/order_placed_page.dart` · `order_placed_text.dart` (the `PushPromptKind?` of an order, `null` = no sheet) ·
  `lib/core/di/injection.dart` (data sources, repositories, use cases, `PushPromptBloc` factory) · `lib/core/router/app_router.dart` (the bloc for the page) · their tests,
  `app_router_test.dart`, `injection_test.dart`
- **Rules:** `onDone` of the stamp and the order, the later one starts the second · the page is not the top one when it ends → nothing, for good · top again checked on `Ready` ·
  `Failed` → the snackbar of P3, after the sheet is closed
- **Do NOT touch:** `HikaStamp`, the variants of the page and their tests, the sheet and the bloc (a bug found → its own commit, say so in `Result:`)
- **Done when:** tests: cash, blue stamp, pickup, reduced motion → the sheet after one second, not before · the order comes after the stamp → one second after it · order failed,
  offline → no sheet, nothing counted; its retry works → the sheet · each status: under review, received, preparing, on the way, ready → sheet; delivered, cancelled, receipt
  rejected → none · «تتبع الطلب» or «العودة إلى الرئيسية» inside the second → no sheet and no timer left · an order that still waits for its receipt → none · with the real router:
  first order → sheet, second → sheet, third → none · the page under the sheet works after it is closed · old tests of 07 and 08 unchanged · analyze clean · all tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** as planned. Helper outside the list: `test/helpers/fake_push_prompt.dart` (shared by the page and router tests); old tests got an idle fake bloc only, no expectation changed
  Another page opened between `Due` and `Ready` (a few ms) → no sheet, but the time is counted (F4 saves first)

## 07 — Phone run

- **Layer:** check
- **Goal:** the sheet and the real system dialog on `hika-dev`.
- **Before it:** Claude reads the Android version of the phone. 12 or older → the sheet cannot open there (F6): the run is on an Android 13+ emulator, and the user looks at it on the
  screen. Claude puts the permission and the count back to «never asked» with `adb` between the steps
- **Steps (check list for the user):**
  - a cash order → the stamp → one second → the sheet and its two cards → «ليس الآن»
  - a second order → the sheet again → swipe it down · a third one → no sheet
  - from the start again: «تفعيل الإشعارات» → the system dialog → allow → the sheet closes · the next order → no sheet
  - from the start again: → refuse → the next order → the sheet again → «تفعيل الإشعارات» → the dialog once more · the third order → no sheet
  - from the start again: → close the dialog with no answer → the next order → «تفعيل الإشعارات» → the phone settings → switch them on → back · the next order → no sheet
  - a transfer → the blue stamp → the payment sheet · pickup → its words
  - «تتبع الطلب» at once after the stamp → no sheet on the other page
  - biggest font · TalkBack · «تقليل الحركة»
  - Claude checks that the app registered nothing for push (F13)
- **Do NOT touch:** prod
- **Done when:** the user says «تمام»
- **Model:** Opus
- **Owner:** Shared
- **Status:** todo

---

**Order:** 01 → … → 06 → `@code-reviewer` opus → PR → 07 (phone run) → «تمام» → merge. No `hika-dev` deploy (no backend change). 7 tasks (breakdown said 5: the data
and the phone run have their own). **E7 is closed after it.**

**For E8:** turns the registration on, after the permission is granted · saves the token · the Android channel · iOS: push entitlement and the APNs key · the real notifications use
the words of the cards.
**For E10:** the settings page reads the same `NotificationPermission`, with the same way to the phone settings.
**For E11:** the permission sheet is done here: `M3-10-Perm` (the same sheet over Home) is not built.
