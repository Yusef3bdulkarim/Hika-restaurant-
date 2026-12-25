# Checkout and payment / 08 — Transfer screen

_Status: **approved** · 2026-12-20 · P1-P3 = (a), P4 texts as listed · assumptions X1-X34 confirmed (user)._

- **Goal:** the customer pays by Vodafone Cash or InstaPay: copies the account, uploads the picture of the receipt and sends it inside the hold.
  Leaving the page, or the app, loses nothing: the upload goes on and Home has the way back.
- **Branch:** `feat/transfer-screen` (from `develop`)
- **API:** callables `placeOrder` (transfers now), `startReceiptUpload`, `submitReceipt`, `changePayment`, `cancelWaitingOrder`, `checkoutOptions`, all in
  the app since 05 · Firestore `orders/{id}` (own order, live) · Storage `receipts/{uid}/{orderId}/{file}` (new in the app)
- **Design:** `M5-18-*` (17) · `M5-16-TransferWaiting` · `M5-19-Transfer` · `M3-08-OrderHold` `-OrderHoldSoon` `-OrderHoldUploading` `-OrderHoldReady` ·
  «تم النسخ» from `M1-Payment`
- **Out of scope:** receipt rejected, attempts 2 and 3, tracking, the other Home order cards, the dot on «طلباتي» (E8) · notifications sheet (09) ·
  any `functions/` or Rules change
- **New packages (approved, breakdown A23):** `firebase_storage` 14.2.0 · `image_picker` 1.2.4 (both the latest on pub.dev, checked 2026-12-20)
- **Decision points for the user:** resolved (P1-P4)
- **Starts after:** 07 is merged, 03 and 04 are on `hika-dev`

## Decisions (user, 2026-12-20: P1-P3 = (a), P4 texts as listed)

- **P1 The hold is over, but the customer did pay.** The `expired` page only says that the order was cancelled.
  (a) both `expired` pages get one more line, «إذا تم التحويل بالفعل اتصل بالمطعم», with the text button «الاتصال بالمطعم». Always there: somebody may have paid
  and never uploaded anything. When the hold ends while the customer is somewhere else, the message has «عرض التفاصيل», which opens this page ·
  (b) as drawn: the staff call, but only when a picture was uploaded (04 P2). **My pick: (a)**. It is a small addition to the drawing, made of
  parts the app already has, so no Claude Design round unless the user wants one
- **P2 A picture was uploaded, then the customer changes to the other transfer method.**
  (a) the picture stays, the sender field is emptied (a number for one, a name for the other) · (b) the picture goes too. **My pick: (a)**: the
  likely reason for this change is that the money was sent the other way, so the picture is the right one. «تغيير الصورة» is there for the rest
- **P3 How the app knows that an order waits for its transfer** (Home card).
  (a) the phone remembers the order it made and follows that one only. Nobody else costs a read · (b) the app asks the server at every start, as
  plan 05 says: one read for every customer at every start, also for those who never pay by transfer (500 starts a day = 1 % of the free
  reads). **My pick: (a)**. What it loses: the customer changes the phone, or removes the app, inside the hour → no card. A second order by
  transfer still finds the first one
- **P4 Texts the design does not have.** **My pick:**

  | Case | Text |
  |---|---|
  | P1, line · button | «إذا تم التحويل بالفعل اتصل بالمطعم» · «الاتصال بالمطعم» |
  | the hold ended away from the page: the items are back · the cart has other items, both + «عرض التفاصيل» | «انتهت مدة الحجز وأعيدت الأصناف إلى السلة» · «انتهت مدة الحجز وألغي الطلب» |
  | the items could not be put back, on the page + «إضافة الأصناف إلى السلة» | «ألغي الطلب لعدم وصول صورة الإيصال» |
  | back sheet when the picture is uploading or uploaded | «يمكن إرسال الإيصال لاحقا من الرئيسية» |
  | the receipt was not sent, snackbar + «إعادة المحاولة» | «تعذر إرسال الإيصال» |
  | the method was not changed · the restaurant switched the new one off | «تعذر تغيير طريقة الدفع» · «الدفع عبر InstaPay غير متاح الآن» |
  | the earlier order was cancelled · could not be cancelled | «ألغي الطلب السابق» · «تعذر إلغاء الطلب السابق» |
  | InstaPay, the camera, the gallery did not open | «تعذر فتح InstaPay» · «تعذر فتح الكاميرا» · «تعذر فتح المعرض» |
  | the order did not load, box + «إعادة المحاولة» | «تعذر تحميل الطلب» |

## Server calls

| Moment | Calls | Firestore |
|---|---|---|
| the app starts, no order waits (nearly everybody) | 0 | 0 |
| an order waits: page 18 and the Home card together | 0 | 1 read, and 1 for each change of the order |
| one upload, or one retry | 1 `startReceiptUpload` | 2 reads (one is the Storage rule), 1 write |
| «إرسال الإيصال» | 1 `submitReceipt` | 1 read, 1 write |
| the method sheet opens | 1 `checkoutOptions`, 0 within 30 minutes | 3 reads at most |
| the method is changed | 1 `changePayment` | about 2 reads, 1 write |
| «متابعة إلى التحويل» while an order waits | 0, the app knows it | 0 |
| the earlier order is cancelled | 1 `cancelWaitingOrder`, 1 `previewCart` | a few reads and writes, and one pricing |

A normal transfer costs 2 calls and about 7 reads more than a cash order (estimate from plan 03).

**Storage:** the free part is only for buckets in three US regions ([Firebase pricing](https://firebase.google.com/pricing), read
2026-12-20). Ours stays in `europe-west1`, prod too (user,
2026-12-20). It costs about $0.02 for 1 GB a month and $0.005 for 1,000 uploads. Pictures are deleted after 2 days (03 P1), so 50 transfers a day, about
0.5 MB each (a guess, measured in the phone run), keep about 0.1 GB: about 1 cent a month, nearly all of it for the uploads.

## Assumptions (user confirmed, 2026-12-20)

**The waiting order**
- X1 The order itself decides what the page shows. The app never ends a hold by its own clock (breakdown A17)
- X2 The last 10 minutes show the countdown, by the clock of the phone. At 00:00 it stops there, up to a minute, until the server ends the hold. Until
  then everything can still be tapped
- X3 One order is followed at a time, the newest one
- X4 (orders/08 N18, 2026-12-23: the picture of a send is kept apart in `sent_receipt_{uid}`, for page 21)
  The phone keeps, per account: the order id, where the picture is, whether it was uploaded, and the sender. All of it goes when the order does not
  wait any more
- X5 Signed out or session lost: the upload stops, the page stays under the existing sheet. The same account → it goes on. Another one → home (as 06 Q6)
- X6 An order that was sent and found later (07) is followed too, so a transfer gets its card

**Step 1, the transfer**
- X7 «نسخ» copies what the bank app needs: `403`, the number with no spaces, the address. The button says «تم النسخ» for 2 seconds
- X8 «فتح InstaPay» opens the link of the order, outside the app. No link → no button

**Step 2, the picture**
- X9 The picture is made smaller on the phone before the upload: 1440 wide and 3200 high at most, quality 80. The numbers are in the code and checked in the
  phone run with a long screenshot
- X10 The upload starts as soon as a picture is chosen. Only JPEG and PNG, and 5 MB at most after it was made smaller: anything else is «تعذر فتح هذه الصورة»
- X11 Closing the gallery or the camera without a picture changes nothing
- X12 The page shows the real picture in the small frame, not the gray drawing
- X13 A new picture takes the place of the old one only once it was chosen. A bad one, or a camera that is not allowed, leaves an uploaded picture in
  place, with a snackbar
- X14 The app stops trying an upload after about a minute without a connection → «لم يكتمل الرفع». Connection back, or the app opened again → it starts
  again by itself. «إعادة المحاولة» does it at once
- X15 The phone may clear the kept picture when it needs space. Then the box is empty again and the customer chooses it once more, with no error
- X16 Android closed the app while the gallery was open (a phone with little memory) → the next start takes the chosen picture and uploads it
- X17 «فتح الإعدادات» is for iOS: on Android the camera asks for no permission (breakdown A24)
- X18 The strip of `holdextended` shows while the picture uploads in a hold that was extended. After it, the new time and its countdown

**Sending**
- X19 «إرسال الإيصال» is off with «يرجى رفع صورة الإيصال أولا» until the picture is uploaded
- X20 Vodafone Cash: empty → «اكتب الرقم المحول منه», not a mobile number → «اكتب رقم موبايل صحيح». The error goes while typing. InstaPay: 60 characters at most
- X21 «استخدام رقمي» puts the account phone in the field, read from the phone's copy. Not known → no button
- X22 While it is being sent the page is locked and back does nothing
- X23 Sent → page 19 «تم استلام الإيصال» in place of this one. A lost answer is safe: the same tap again gives the same result (03 R18)

**Changing the method, leaving**
- X24 The sheet shows the other methods that are on. The other transfer is a gray bar until the answer comes, cash is there at once. Could not ask → cash only
- X25 To the other transfer → the same page with the new account. To cash → page 19 for cash, and a running upload stops
- X26 Back always opens its sheet while the order waits, also when the page was opened from Home. «العودة إلى الرئيسية» goes home, never to the checkout

**Hold over**
- X27 Cart empty → the items and the code come back by themselves, once. The prices are those of the order, and the cart prices them again as always
- X28 Cart with items → not touched. «إضافة الأصناف إلى السلة» joins them to the cart (same item → quantities together, 20 at most) and opens the cart. The
  code stays as the cart has it
- X29 This changes breakdown A18 a little: the message has «عرض التفاصيل» instead of the add button (P1)

**Second transfer**
- X30 «متابعة الدفع» opens the first order in place of the checkout. The new cart stays full
- X31 «إلغاء الطلب السابق» → cancelled, the sheet closes, the bill is priced again since the balance and the code are back, and the customer taps once
  more. Nothing is sent by itself

**Home card and page 19**
- X32 The title and the button follow the picture, the colour and the countdown follow the time. So the last 10 minutes are amber with a ready picture too
  (the design draws the empty one only)
- X33 A failed upload shows the card «بانتظار صورة الإيصال»
- X34 Page 19 for a transfer: blue stamp, the minutes of the order (10 today), «بعد تأكيد الدفع» for as soon as possible and the booked time for a set one

## Texts (ARB, `app_ar.arb` + `app_en.arb` + `flutter gen-l10n` in the task that uses them)

**Page:** `transferTitle` «الدفع عبر Vodafone Cash» · `transferOrder` «طلب #1024» · `transferHeldUntil` «محجوز حتى 10:05 م» · `transferLeftLabel` «باقي 4 دقائق و12 ثانية»
(screen readers, with its plurals) · `transferExtended` جار رفع الإيصال ويبقى الطلب محجوزا حتى ينتهي الرفع
**Step 1:** `transferStep` التحويل · `transferAmount` المبلغ المطلوب تحويله · `transferWallet` رقم المحفظة · `transferInstapay` عنوان InstaPay · `transferOwner` «باسم [الاسم]» · `copy` نسخ ·
`copied` تم النسخ · `transferCopyAmountLabel` نسخ المبلغ · `transferCopyWalletLabel` نسخ رقم المحفظة · `transferCopyInstapayLabel` نسخ عنوان InstaPay · `transferSameAmount` التحويل بالمبلغ نفسه
يسرع المراجعة · `transferOpenInstapay` فتح InstaPay
**Step 2:** `receiptStep` صورة الإيصال · `receiptUpload` رفع صورة الإيصال · `receiptGallery` من المعرض · `receiptCamera` الكاميرا · `receiptHint` صورة الشاشة التي تظهر المبلغ ورقم
العملية والتاريخ · `receiptUploading` جار الرفع · `receiptUploaded` تم رفع الصورة · `receiptChange` تغيير الصورة · `receiptFailed` لم يكتمل الرفع وقد يكون الاتصال ضعيفا · `receiptBad` تعذر
فتح هذه الصورة · `receiptOther` اختيار صورة أخرى · `receiptDenied` الوصول إلى الكاميرا غير مسموح · `receiptDeniedHint` يمكن تفعيل الإذن من إعدادات الهاتف أو اختيار الصورة من المعرض ·
`openSettings` فتح الإعدادات
**Sender, button:** `senderNumber` الرقم المحول منه · `senderUseMine` استخدام رقمي · `senderMissing` اكتب الرقم المحول منه · `senderName` اسم المحول أو عنوانه · `senderOptional` اختياري ·
`receiptSend` إرسال الإيصال · `receiptSending` جار إرسال الإيصال · `receiptFirst` يرجى رفع صورة الإيصال أولا
**Sheets:** `transferBackTitle` «الطلب محجوز حتى 10:05 م» · `transferBackLater` يمكن رفع الإيصال لاحقا من الرئيسية · `transferContinue` متابعة الدفع · `transferChangeMethod` تغيير
طريقة الدفع · `transferChangeHint` رقم الطلب ووقت الحجز لن يتغيرا · `transferChangeConfirm` تأكيد التغيير · `transferWaitingTitle` يوجد طلب في انتظار التحويل · `transferWaitingHint` يمكن
إرسال طلب واحد بالتحويل في المرة الواحدة · `transferCancelOld` إلغاء الطلب السابق
**Hold over:** `holdOverTitle` انتهت مدة الحجز · `holdOverReturned` ألغي الطلب لعدم وصول صورة الإيصال وأعيدت الأصناف إلى السلة · `holdOverCart` ألغي الطلب لعدم وصول صورة الإيصال
والسلة فيها أصناف أخرى · `holdOverAdd` إضافة الأصناف إلى السلة
**Home card:** `homeHoldTitle` بانتظار صورة الإيصال · `homeHoldUploading` جار رفع صورة الإيصال · `homeHoldReady` الصورة جاهزة للإرسال · `homeHoldOrder` «طلب 1024» · `homeHoldUpload` رفع
الإيصال · the line is `transferBackTitle`
**Page 19:** `placedReceipt` تم استلام الإيصال · `placedReview` «نراجع الدفع خلال 10 دقائق عادة وسيصلك إشعار عند التأكيد» · `placedAfterPayment` بعد تأكيد الدفع · `placedUnderReview` قيد المراجعة
**P4** texts as listed.
Reused: `payVodafone`, `payInstapay`, `payCash`, `payCashCourier`, `payCashBranch`, `payTransferHint`, `checkoutBackToCart`, `checkoutPhoneInvalid`, `placedHome`, `offlineTitle`, `retry`,
`callOpenFailed`.

## Shape

```
lib/features/orders/domain
ReceiptPicture         path · type: jpeg | png            ReceiptSource   gallery | camera
KeptTransfer (stored)  orderId · picture? · file? (set only once it was uploaded) · sender
sealed UploadStep      UploadProgress(fraction) · UploadDone(file)
checkSender(method, raw) → ok(value?) | missing | invalid | tooLong

WaitingTransferBloc (orders, lives as long as the app)
  TransferAccountChanged(uid) · TransferOnlineChanged(online) · TransferFollowed(orderId) · TransferAnswered (a call of the page succeeded)
  TransferPageShown(isShown) · TransferPictureAsked(source) · TransferUploadRetried · TransferPictureMissing · TransferSenderChanged(text)
  TransferItemsHandled(orderId, result)
WaitingTransferState   uid? · orderId? · order? · load: loading | ready | offline | failed · receipt · sender · end? · isPageShown · notice?
sealed ReceiptState    ReceiptEmpty(problem?: badFile | cameraDenied) · ReceiptUploading(picture, fraction) · ReceiptUploaded(picture, file)
                       ReceiptFailed(picture)
sealed TransferEnd     TransferSettled(orderId) (sent, or cash now) · TransferDropped(orderId) (cancelled by the customer)
                       TransferHoldOver(order, items: pending | returned | cartBusy | failed)
TransferActionBloc (orders, one for the page or the sheet)
  submit · change · cancel      state: idle | working(kind) | done(kind, seq) | refused(kind, reason, seq)
  reason: offline | failed | methodOff | pictureMissing | senderMissing | senderInvalid
CartEvent   + CartOrderReturned(orderId, lines, promoCode?, onlyIfEmpty)
CartNotice  + CartReturnedNotice(seq, orderId, result: returned | cartBusy | failed)
OrderSendArrived   + isTransfer: bool?       (null = found by a check after a restart)
```

On the phone: `waiting_transfer_{uid}` = `{ orderId, picture, file, sender }`.
The blocs know no other bloc. `WaitingTransferListener`, next to `SentOrderListener`, connects them: cart loaded for an account →
`TransferAccountChanged` · an order arrived that is a transfer, or may be one → `TransferFollowed` · `TransferHoldOver` with `pending` →
`CartOrderReturned`, and its notice → `TransferItemsHandled`.

**Changed in plans that are not built yet** (2026-12-20, with the approval of this one):
- 05: `watchWaitingOrder` and its use case go, with U20 (P3) · `Order` gets `promoCode`, to return it (X27)
- 03 task 07: `uploadFile` stays in the order after a change to the other transfer method, with a test (P2)

---

## 01 — Packages

- **Layer:** wiring
- **Goal:** the two packages, and Storage on the local Emulator like the rest.
- **Touch:** `pubspec.yaml`, `pubspec.lock` · create `lib/core/firebase/storage_provider.dart` (the pattern of `functions_provider.dart`, port 9199, upload
  retry time of 60 seconds) · `lib/core/di/injection.dart` · `ios/Runner/Info.plist` (`NSPhotoLibraryUsageDescription`, `NSCameraUsageDescription`, in Arabic) ·
  `test/core/di/injection_test.dart`
- **Do NOT touch:** `AndroidManifest.xml`: with a `CAMERA` permission in it Android would start to ask
- **Done when:** `flutter build apk --flavor dev -t lib/main_dev.dart` works, and the merged manifest has no `CAMERA` · analyze clean · all tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `firebase_storage` 14.2.0 and `image_picker` 1.2.4, still the latest on 2026-12-23 · `StorageProvider` as `FirebaseAuthProvider` (the emulator call is a Future), both flavors have a bucket · the two iOS texts are ours, the plan had none: «لاختيار صورة إيصال التحويل من المعرض وإرسالها مع الطلب» · «لتصوير إيصال التحويل وإرساله مع الطلب» · APK built, no `CAMERA` in the merged manifest · the test only checks the registration (the core mocks have no bucket)

## 02 — Receipt entities and the sender

- **Layer:** domain
- **Goal:** the picture, what the phone keeps, and the rules of the sender (X4, X20).
- **Touch:** create under `lib/features/orders/domain/`: `entities/receipt.dart` (`ReceiptPicture`, `ReceiptSource`, `UploadStep`) · `entities/kept_transfer.dart` ·
  `utils/check_sender.dart` · their tests
- **Do NOT touch:** `core/utils/phone_rules.dart` (used as it is)
- **Done when:** tests: equality · `toString` holds no sender and no path · Vodafone Cash: empty, blank, 10 digits, not `01`, Arabic digits and spaces → clean ·
  InstaPay: blank → ok with `null`, 60 ok, 61 too long, counted as the server does (`String.length`) · analyze clean · tests pass · no `package:flutter` import
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `checkSender` matches the server: Vodafone Cash through `normalizePhone` + `isValidPhone`, InstaPay through `cleanAddressText` of address (as checkout does), cash throws `ArgumentError` · `KeptTransfer.sender` is the raw text · a pasted number with a bidi mark (U+200E) is refused, as on the server

## 03 — Contracts and use cases

- **Layer:** domain
- **Goal:** pick, upload and keep, as the bloc calls them.
- **Touch:**
  - create under `lib/features/orders/domain/repositories/`: `receipt_repository.dart` (`Future<ApiResult<ReceiptPicture?>> pick(ReceiptSource source)` ·
    `Future<ApiResult<ReceiptPicture?>> recoverLost()` · `Future<bool> isStillThere(ReceiptPicture picture)` ·
    `Stream<ApiResult<double>> upload({uid, orderId, file, picture})`) · `kept_transfer_repository.dart` (`load(uid)`, `save(uid, kept)`, `remove(uid)`)
  - create under `lib/features/orders/domain/usecases/`: `pick_receipt.dart` · `recover_receipt.dart` · `upload_receipt.dart` (asks `startUpload` for a name,
    then uploads: `Stream<ApiResult<UploadStep>>`) · `load_kept_transfer.dart` (a picture that is gone and was not uploaded is left out) ·
    `save_kept_transfer.dart` · `forget_kept_transfer.dart` · one test file each
- **Do NOT touch:** `transfer_repository.dart`
- **Done when:** tests: name first, then the upload under that name, `UploadDone` last · no name → its failure, nothing uploaded · a failed upload → one failure,
  then the end · stopped in the middle → the upload is stopped · every call asks for a new name · kept: picture there, gone, gone but uploaded · failures
  pass through · analyze clean · tests pass · no `package:flutter` import
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `UploadReceipt` with `asyncExpand`, not `async*`, so a cancel stops a stalled upload · uploaded but the picture is gone → kept as it is (the frame shows the gray drawing, 13) · gone and not uploaded → `picture: null`, not saved back until the next save

## 04 — The waiting order on the phone

- **Layer:** data
- **Goal:** keep it per account (X4).
- **Touch:** create under `lib/features/orders/data/`: `models/kept_transfer_model.dart` · `data_sources/kept_transfer_local_data_source.dart` (`LocalStorage`) ·
  `repositories/kept_transfer_repository_impl.dart` · tests mirrored
- **Do NOT touch:** `local_storage.dart`
- **Done when:** tests: round trip, with and without each optional part · nothing stored → `null` · a bad value → `null` and removed · read, write and remove
  failure → `CacheFailure` · two accounts do not mix · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** a copy of the sent order storage (`SentOrderRepositoryImpl`) · an empty `orderId`, `path` or `file` is a bad value, removed · text that is not JSON at all → `CacheFailure` and not removed, as the cart and the sent order (`local_storage.dart` not touched)

## 05 — Choosing a picture

- **Layer:** data
- **Goal:** a picture that the server will take, or a clear reason (X9-X11, X13, X16).
- **Touch:** create `lib/features/orders/data/data_sources/receipt_picker_data_source.dart` (`image_picker`: 1440 × 3200, quality 80,
  `requestFullMetadata: false`, `retrieveLostData` on Android) · `repositories/receipt_repository_impl.dart` (`pick`, `recoverLost`, `isStillThere`; the class says
  `implements` in 06) · their tests
- **Rules:** the type comes from the first bytes of the file, never from its name: for a picture it cannot open, `image_picker` on Android gives the original
  file back · the picture is opened once to be sure that it is whole · bad, another type, over 5 MB → `ValidationFailure({'picture': 'bad'})` · `camera_access_denied` →
  `({'camera': 'denied'})` · any other error of the picker → `LaunchFailure` · `already_active` → `null`
- **Do NOT touch:** the native folders
- **Done when:** tests, with real small files: JPEG, PNG, a PNG named `.jpg`, HEIC, a text file, a cut JPEG, an empty file · 5 MB, one byte more · closed without
  choosing → `null` · each error · lost data: one, none, an error; iOS → not asked · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** no new package: the type from the first bytes, a whole file checked by its structure (JPEG markers to `FFD9`, PNG chunks with their CRC), the engine decoder opened cut files · 5 MB as `storage.rules` · a file that cannot be read → bad picture · for E11 on an iPhone: `multiple_request`, `camera_access_restricted`, `photo_access_denied` give `LaunchFailure`, as the plan says

## 06 — Uploading

- **Layer:** data
- **Goal:** the picture in its place in Storage, with progress (X14).
- **Touch:** create `lib/features/orders/data/data_sources/receipt_remote_data_source.dart` (`putFile` with its content type) · `receipt_repository_impl.dart`
  (`upload`) · their tests
- **Do NOT touch:** `storage.rules`
- **Done when:** tests: the exact path and content type · fractions between 0 and 1, never going back, an unknown size → 0 · the end only after Storage said so ·
  no connection, retry time over → `NetworkFailure` · refused by the rule, anything else → `ServerFailure` · the stream is cancelled → the task is cancelled, no
  error · the file is gone → `ValidationFailure({'picture': 'bad'})` · no path, uid or order id in a log · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `StreamController`, a cancel calls `task.cancel()` · `retry-limit-exceeded` → `NetworkFailure`; on iOS no connection comes as `unknown` (SDK source), so `unknown` on iOS → `NetworkFailure` as `mapCallableException` does, a real server error there retries too · the file is checked before `putFile`

## 07 — Items go back to the cart

- **Layer:** domain + presentation (cart)
- **Goal:** return the items of a cancelled order (X27, X28).
- **Touch:** create `lib/features/cart/domain/usecases/return_lines.dart` (`Cart.add` for each line, one save) ·
  `lib/features/cart/presentation/bloc/cart_{bloc,event,state}.dart` (`CartOrderReturned`, `CartReturnedNotice`) · `lib/core/di/injection.dart` ·
  `lib/core/router/shell_page.dart` (no message for this notice) · their tests
- **Rules:** `onlyIfEmpty` with items in the cart → nothing changes, `cartBusy` · the code comes back only into an empty cart that has none · not saved, or the
  cart could not be read → `failed`, the cart stays
- **Do NOT touch:** `RestoreCart`, the undo
- **Done when:** tests: empty, with items, forced: new lines, the same line 15 + 8 → 20 · order and notes kept · code returned, not returned · each failure · no
  account → nothing · an add right before it → `cartBusy` · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `Order.lines` is already `List<CartLine>`, no mapping · `CartOrderReturned` with named fields (a bool) · cart not loaded → read again first · `CartBloc` takes `ReturnLines`: one more argument in `app_router_test`, `add_to_cart_test`, `use_promo_code_test` (outside Touch, nothing else changed there)

## 08 — `WaitingTransferBloc`: the order

- **Layer:** presentation (bloc)
- **Goal:** follow the one waiting order, and say how it ended (X1, X3-X6).
- **Touch:** create `lib/features/orders/presentation/bloc/waiting_transfer_{bloc,event,state}.dart` (`LoadKeptTransfer`, `SaveKeptTransfer`,
  `ForgetKeptTransfer`, `WatchOrder`) · create its test
- **Rules:** account → the kept order is followed; nothing kept → no read at all · followed → kept on the phone first · the same id again → the same listener · not
  waiting any more → its `TransferEnd`, the listener stops, the kept data goes. For a hold over it goes only after `TransferItemsHandled` · `failed` items can be
  handled again · a cancelled order that was not cancelled by the hold → `TransferDropped` · `NotFoundFailure` → forgotten · `TransferAnswered` and the order has not
  changed in 5 seconds → one new listener · another account or none → everything in memory goes, the kept data stays
- **Do NOT touch:** the domain and data of orders
- **Done when:** tests: each rule · the hold moves by 10 minutes → the new time · offline first, then the order · the hold ended while the app was closed →
  `TransferHoldOver` at start, once · a second order followed → the first listener is closed · a failed save → still followed · an answer of the old account is
  ignored · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** a manual subscription and two counters drop the answers of an old account or listener · `cancelledBy == hold` → hold over, any other cancel → dropped · `NotFoundFailure` → forgotten, `failed` · the retry of the page = `TransferFollowed` with the same id while `failed` · a follow during the start read waits for it (review fix) · online, picture and sender left to 09

## 09 — `WaitingTransferBloc`: the picture

- **Layer:** presentation (bloc)
- **Goal:** an upload that outlives the page and the app (X10-X16).
- **Touch:** the three files of 08 (`PickReceipt`, `RecoverReceipt`, `UploadReceipt`) · the bloc test
- **Rules:** chosen → kept, then uploaded · uploaded → `file` is kept · start of the app with a picture that was not uploaded, or a recovered one → uploads by itself once
  the order is seen waiting · failed, then the connection is back → one new try by itself · a new picture stops the old upload · the order ended → the upload stops ·
  a problem while a picture is uploaded → that picture stays, with a notice · `TransferPictureMissing` → failed, can be tried again · the sender is kept half a second
  after the last letter · the method changed to the other transfer → the picture stays, the sender goes (P2)
- **Do NOT touch:** the behavior of 08 (its tests pass unchanged)
- **Done when:** tests: each rule · progress · closed without choosing → no change · bad file and denied on an empty box, on an uploaded one · two taps → one picker ·
  retry → a new name · known offline → failed at once, no call · hold over on upload → failed, and the order decides · signed out while uploading → stopped, the same
  account → again · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** a file gone during the upload → empty box, no problem (X15) · a bad file or denied camera keeps any picture in the box, with a notice · `TransferPictureMissing` acts on an uploaded picture only · P2 is seen between two snapshots: a change made while the app was closed keeps the old sender · `_online` starts `true`, 21 sends the connection

## 10 — `TransferActionBloc`

- **Layer:** presentation (bloc)
- **Goal:** send, change, cancel: one at a time, each with a clear end (X20, X22, X23, X25, X31).
- **Touch:** create `lib/features/orders/presentation/bloc/transfer_action_{bloc,event,state}.dart` (`checkSender`, `SubmitReceipt`, `ChangePayment`,
  `CancelWaitingOrder`, `droppable`) · create its test
- **Rules:** known offline → `offline`, no call · the sender is checked before the call · `notWaiting` → `done`: the order itself says what happened · `methodOff`,
  `pictureMissing` → their reason · any other failure → `offline` or `failed`
- **Do NOT touch:** the use cases
- **Done when:** tests: each call with its arguments, InstaPay with no name → `null` · each reason · two taps → one call · a tap on another action while one runs →
  dropped · the same refusal twice → two states · closed while a call runs → no error · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** the three taps share one `droppable` handler, so a tap of another kind is dropped too · the sender is checked before the offline check, so its error shows offline too · `senderTooLong` is its own reason (the field stops at 60) · the connection comes by `TransferActionOnlineChanged`, sent by the page

## 11 — Countdown and the strip

- **Layer:** presentation (orders)
- **Goal:** the time of the hold, in page 18 and the Home card (X2, X18).
- **Touch:** create under `lib/features/orders/presentation/widgets/`: `hold_timer.dart` (`HoldTimer`: builds with the time left, every second only in the last 10
  minutes, injected clock) · `hold_strip.dart` · `lib/core/utils/formatters.dart` (`countdown(Duration)`) · ARB · their tests
- **Do NOT touch:** `MinuteTicker`
- **Done when:** tests: 10:01 left → no seconds, one timer until 10:00 · 04:12 · 00:00 and after it → stays · a return to the app → right at once · a new end while it
  runs · timer gone with the widget · strip: blue, amber, extended · read as «باقي 4 دقائق و12 ثانية», not announced every second · 130 % font at 360 wide, no
  overflow · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `HoldCountdown` added in `hold_timer.dart` for the Home card (18), not in the plan · `transferOrder` added here with the strip · `app_en.arb` has only `@@locale`, not touched · at 00:00 the reader says «باقي 0 ثانية» (ours) · the extended strip stays blue in the last 10 minutes, as drawn

## 12 — Step 1

- **Layer:** presentation (orders)
- **Goal:** the amount and the account, with copy (X7, X8).
- **Touch:** create `lib/features/orders/presentation/widgets/transfer_account_part.dart` · `copy_button.dart` next to it · ARB · their tests
- **Do NOT touch:** `HikaButton`, `HikaLinkButton`
- **Done when:** tests: Vodafone Cash, InstaPay with and without a link · copied text: `403`, `01012345678`, the address · «تم النسخ» for 2 seconds, announced; two taps →
  2 seconds from the last one · number left to right, in groups · a long address wraps · a tap on «فتح InstaPay» → its callback once · 130 % font at 360 wide, no
  overflow · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `CopyButton` and `TransferAccountPart` added, with `TransferStepTitle` public for Step 2 · the number is grouped 0101 234 5678 with `phoneGroups`, as M1-Payment draws it (M5-18 draws 010 1234 5678) · «فتح InstaPay» has the external link icon of M5-18: `HikaIcons.external` added after the task (user, 2026-12-23)

## 13 — Step 2

- **Layer:** presentation (orders)
- **Goal:** the box of the picture in every state (`empty`, `uploading`, `uploaded`, `failed`, `badfile`, `denied`; X12).
- **Touch:** create `lib/features/orders/presentation/widgets/receipt_part.dart` · ARB · its test
- **Do NOT touch:** `dashed_border_painter.dart`
- **Done when:** tests: each state with its buttons, each tap → its callback once · the picture is decoded small, a file that is gone → the gray drawing · progress
  read as a percentage · states announced, not every percent · locked while the receipt is being sent · 130 % font at 360 wide, no overflow · analyze clean ·
  tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `ReceiptPart` with one `onChooseAgain` for «تغيير الصورة» and «اختيار صورة أخرى» (where it opens is asked for 17) · the progress bar is read as Material's, 0 to 100, and only the state text is announced · `receiptPercent` «{percent}%» added, not in the plan

## 14 — Sender and button

- **Layer:** presentation (orders)
- **Goal:** the last field and the fixed button (`sendermissing`, `sending`; X19-X21).
- **Touch:** create under `lib/features/orders/presentation/widgets/`: `sender_field.dart` · `transfer_footer.dart` · ARB · their tests
- **Do NOT touch:** `HikaTextField`, `HikaButton`
- **Done when:** tests: number and name fields, «اختياري» · «استخدام رقمي» fills it, hidden when the phone is not known · each error, gone while typing · Arabic digits
  accepted · 60 characters, emoji counted as the server does · button: off with its line, on, spinner with «جار إرسال الإيصال» and no price · 130 % font at 360 wide,
  no overflow · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `SenderField.number` / `.name`: the page owns the controller, the focus node and `SenderError` (cleared in `onChanged`), «استخدام رقمي» fills the controller · the name stops at 60 UTF-16 units after `cleanAddressText`, as the server counts · the title is drawn over the field and the label also floats in it (M1), the number is not grouped, `senderTooLong` has no text (unreachable)

## 15 — Sheets

- **Layer:** presentation (orders)
- **Goal:** `back`, `method` and `transferwaiting` (X24, X26, X30, X31).
- **Touch:** create under `lib/features/orders/presentation/widgets/`: `transfer_back_sheet.dart` · `change_method_sheet.dart` (`GetCheckoutOptions` for pickup,
  which needs no area: only its `transfers` are used) · `waiting_transfer_sheet.dart` · ARB · their tests
- **Do NOT touch:** `hika_bottom_sheet.dart`, `HikaRadioCard`
- **Done when:** tests: back: both lines, each button, closed by a swipe → stays on the page · method: the two others from each side, loading, not on, could not ask →
  cash only; line of cash for delivery and for pickup; the button is off until one is chosen; spinner; a refused method goes, with its message; failed → the sheet stays ·
  waiting: continue, cancel with its spinner, failed → the sheet stays · cannot be closed while a call runs · 360 × 640 at 130 % font, no overflow · analyze
  clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** the three sheets share `TransferSheetFrame` (locked while a call runs; a drag on the 12 px handle strip of `hika_bottom_sheet.dart` still closes it) · the method sheet loads its options with a small private bloc in its own file (`GetCheckoutOptions` for pickup, kept answer, not in DI) · refusals show as an `InlineAlert` in the sheet (user to confirm), `transferMethodOff` takes `{method}`, «ألغي الطلب السابق» is left to 20

## 16 — Hold over

- **Layer:** presentation (orders)
- **Goal:** `expired`, `expiredcart` and the way to call (P1, X27, X28).
- **Touch:** create `lib/features/orders/presentation/widgets/hold_over_view.dart` · ARB · its test
- **Do NOT touch:** `state_views.dart`
- **Done when:** tests: items on their way back → a spinner on the button · returned, other items in the cart, failed · the line of P1 in all of them, no restaurant
  phone → the line with no button · each tap → its callback once · announced · 360 × 640 at 130 % font: scrolls, no overflow · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `HoldOverView` (body only): the line and buttons follow `HoldOverItems`, `pending` = the `failed` layout with a spinner on «إضافة الأصناف إلى السلة» · `holdOverFailed` and `holdOverPaid` added for the P4 texts, `maintenanceCall` reused for the call · the clock drawn in code from the theme colours, the P1 line under the buttons, no button with no phone

## 17 — The page

- **Layer:** presentation (orders)
- **Goal:** page 18 (X1, X5, X13, X22-X26).
- **Touch:** create `lib/features/orders/presentation/pages/transfer_page.dart` · `lib/core/launcher/url_launcher_service.dart` (`openAppSettings`, iOS only:
  `app-settings:`) · ARB · their tests
- **Rules:** opened for an order that is not followed → `TransferFollowed` · `TransferSettled` → the callback to page 19 · `TransferDropped` → home · `pictureMissing` →
  `TransferPictureMissing` · `methodOff` and the others → their message · a sheet that is open closes when the order ends
- **Do NOT touch:** the blocs and widgets of 08-16 (a bug found → its own commit, say so in `Result:`)
- **Done when:** tests: every variant of the design list at its scroll · loading, offline, failed with its retry · sent → the callback once, after the order changed · button
  with no sender → the error is on the screen and the field has the focus · back in each state: sheet, locked while sending, no sheet when the hold is over · the hold
  ends while a sheet or the keyboard is open · method changed → the new account, the picture stays, the field is empty · InstaPay, settings, call that fail →
  snackbars · offline snackbar, its retry after the page is closed does nothing · keyboard open at 360 × 640: field and button reachable · 130 % font, no
  overflow · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `TransferPage` from the 11-16 parts and the two blocs, callbacks for page 19, home and the cart; «إضافة الأصناف إلى السلة» sends `CartOrderReturned(onlyIfEmpty: false)` and opens the cart once it says `returned` · back sheet, the picture source sheet (user), any sheet or keyboard closed when the order ends; loading = spinner, failed = `InlineErrorBlock`, offline = `InlineAlert` with no retry (user, 2026-12-24: it loads by itself) · `openAppSettings` (iOS only) and 6 texts, «الدفع عبر {method}» and «تعذر تحميل الطلب» not in P4; `senderTooLong` focuses the field with no text

## 18 — Home card

- **Layer:** presentation (orders, home)
- **Goal:** the four cards, between the alert strip and the banners (X32, X33).
- **Touch:** create `lib/features/orders/presentation/widgets/waiting_transfer_card.dart` · `lib/features/home/presentation/pages/home_page.dart` (one block after
  `HomeAlert`) · ARB · their tests
- **Do NOT touch:** `HomeBloc`, the other blocks
- **Done when:** tests: each card · ready and uploading in the last 10 minutes → amber with the countdown · failed upload → the first card · no waiting order, or it ended →
  no block, no gap · the button → page 18, once · the rest of Home does not rebuild every second · 130 % font at 360 wide, no overflow · old Home tests
  unchanged · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `WaitingTransferCard` reads the bloc itself, so only the card rebuilds every second · Home builds it only when `HomePage(onOpenTransfer:)` is given (a new optional parameter), so old tests need no bloc and 21 passes the route · amber uses the clock icon for every picture state, uploading has the outlined «متابعة الدفع», the card has no extended strip (check in the phone run)

## 19 — Confirmation under review

- **Layer:** presentation (core, orders)
- **Goal:** `M5-19-Transfer` (X34).
- **Touch:** `lib/core/widgets/hika_stamp.dart` (`HikaStamp.placed`: optional blue tone) · `lib/core/dev/design_gallery/media_sections.dart` ·
  `lib/features/orders/presentation/order_placed_text.dart` · `widgets/order_placed_card.dart` · `pages/order_placed_page.dart` · ARB · their tests
- **Rules:** an order that still waits for its receipt is not a confirmation: the page calls back, and 21 opens page 18 in its place. The stamp does not start before
  that is known
- **Do NOT touch:** the other variants and their tests
- **Done when:** tests: title, line with the minutes of the order, rows and stamp for delivery and pickup, as soon as possible and a set time · «قيد المراجعة» as its own
  text · an order changed to cash → the cash page · still waiting → the callback, no stamp, no vibration · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `HikaStamp.placed(waiting:)` in `infoFg` blue; a transfer gets «تم استلام الإيصال», the review minutes (with plurals), «بعد تأكيد الدفع» and «قيد المراجعة» in blue, by the payment type, not the status · `OrderPlacedPage(onStillWaiting:)`: when given, the stamp waits for the order, and one still waiting for its receipt calls back once, no stamp, no vibration · 21 gives it only on the route page 18 opens, not on the cash route of `SentOrderListener`

## 20 — The checkout sends transfers

- **Layer:** presentation (checkout)
- **Goal:** «متابعة إلى التحويل» makes the order (X30, X31; 07 Z6 ends here).
- **Touch:** `lib/features/checkout/presentation/bloc/order_send_{bloc,state}.dart` (`isTransfer`) · `checkout_{bloc,event}.dart` (`CheckoutBillOutdated`: the pickup
  bill is priced again) · `pages/checkout_page.dart` · their tests
- **Rules:** a waiting order is known → its sheet, no call · `TransferWaiting(orderId)` → `TransferFollowed`, then the sheet · arrived and watched, a transfer → page 18 in
  place of the checkout · cancelled → `CartBillOutdated` and `CartPageRetried`, or `CheckoutBillOutdated` on pickup, then the message. The customer taps again
- **Do NOT touch:** cash, the alerts of 07 and their tests
- **Done when:** tests: each rule · a lost transfer found at confirm (07 task 09) now with a real answer · the sheet closed → nothing is sent · balance back → the new total
  is on the button before the next tap · the order is found by the check → page 18 too · two taps → one order · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `OrderSendArrived.isTransfer` from the payment the order was sent with (null only for one kept by an earlier run → page 18, which sends cash on to 19); a transfer opens page 18 through `CheckoutPage(transfer:)` · the waiting sheet opens with no call when the order is known, or after `TransferWaiting` → `TransferFollowed`; cancel prices again and says «ألغي الطلب السابق» (`transferCancelOldDone`, plain snackbar) · with no `transfer` the temporary page stays: 21 removes it in `checkout_page.dart` too

## 21 — Wiring

- **Layer:** wiring
- **Goal:** the whole way with the real router (X5, X6, X26-X31).
- **Touch:** create `lib/features/orders/presentation/waiting_transfer_listener.dart` · `lib/app.dart` (the bloc, its listener, the connection) ·
  `lib/core/di/injection.dart` (data sources, repositories, use cases, `WaitingTransferBloc` lazy singleton, `TransferActionBloc` factory) ·
  `lib/core/router/app_{router,routes}.dart` (`/transfer/:id`; `/checkout/confirm` goes) · `lib/core/router/shell_page.dart` (the two messages of the hold that ended,
  only when page 18 is not shown) · their tests, `app_router_test.dart`, `injection_test.dart`
- **Do NOT touch:** the blocs, the other routes
- **Done when:** tests with the real router: checkout → page 18 → sent → page 19 → home, never back to 18 or the checkout · to cash → page 19 for cash · back → sheet →
  home → card → page 18 · app start: nothing kept → no read; kept and waiting → card; uploading again by itself; ended → items back and the message, «عرض التفاصيل» → the
  page; the cart has items → not touched · an order found at start by 07 that is a transfer → the card · «عرض الطلب» of a waiting one → page 18 · the cart could not be
  read → nothing returned, nothing forgotten · signed out and back → goes on · another account → no card · one order listener in all · analyze clean · all tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** listener, DI and routes: checkout → 18 → 19 (`?after=transfer`, `onStillWaiting` only there), Home card → 18, shell «عرض الطلب» of a transfer and «عرض التفاصيل» → 18 · `/checkout/confirm` and `onConfirmed` gone, `transfer` required (`checkout_page.dart` added to Touch, user 2026-12-24); two tests outside Touch only provide the new bloc · the account goes to the bloc even when its cart read fails; a failed return away from page 18 says «انتهت مدة الحجز وألغي الطلب» + «عرض التفاصيل» too (user, fix after the task); a message said twice after the shell is built again is in `known-issues.md`

## 22 — Phone run

- **Layer:** check
- **Goal:** a real transfer order on `hika-dev`, with every way out of it.
- **Before it:** Claude checks on `hika-dev`: both methods in `config/payments`, the Storage rules, `endHolds`, the bot · **User:** the InstaPay link in
  `config/payments`, typed in the Firebase console with Claude guiding step by step. It is never written in a file or in the chat
- **Steps (check list for the user):**
  - Vodafone Cash → page 18 · copy all of it and paste it somewhere · a screenshot from the gallery → sent → the blue stamp, the picture and the number in the test group
  - InstaPay → «فتح InstaPay»: **first try of the link on Android** · the camera
  - no number, a wrong number, «استخدام رقمي» · a long screenshot: is it still readable in the group
  - back while it uploads → the Home card and its states → back in · close the app during the upload → open it: it goes on by itself
  - airplane mode during the upload → «لم يكتمل الرفع» → connection back
  - change to InstaPay with a picture uploaded · change to cash
  - a second order by transfer → the sheet: continue, then cancel → the balance is back in the total · a second order in cash goes through
  - Claude makes the hold short on `hika-dev`: the countdown on the page and on Home · an upload in the last minutes → 10 more minutes · hold over on the page, at Home, and
    with the app closed; empty cart, then a cart with items · «الاتصال بالمطعم»
  - biggest font · TalkBack on the two steps and on the countdown
  - Claude writes the size of the pictures in `Result:`, and puts all of `hika-dev` back as it was
- **Do NOT touch:** prod
- **Done when:** the user says «تمام»
- **Model:** Opus
- **Owner:** Shared
- **Status:** done
- **Result:** Claude's run on RMX2001 (2026-12-24, before the user's): picture sizes in Storage, all `image/jpeg`: screenshot 1080 × 2000 62 KB · camera 201 KB · a 25 MB JPEG
  962 KB · a 1080 × 9000 screenshot 135 KB at 384 × 3200 · `hika-dev` back as it was (`holdMinutes` 60)
  User okayed the phone run on 2026-12-25, with the fixes `ff01a57` and `718ab15` · open cases for E8: `build.md` «For Prep»

---

**Order:** 01 → … → 21 → `@code-reviewer` opus → PR → 22 (phone run) → «تمام» → merge. No `hika-dev` deploy (no backend change). 22 tasks (breakdown said 17: the
data of the picture, the calls and the parts of the page got their own tasks).

**For 09:** `onDone` of the blue stamp starts the wait before the sheet too.
**For E8:** the picture, its upload and the sheets serve the rejected receipt · a waiting transfer next to a running cash order on Home: which card comes first · the order
list shows waiting orders made on another phone.
**For E10:** deleting the account also removes `waiting_transfer_{uid}`.
**For E11:** the iOS texts for the camera and the photos, and `M5-18-Denied`, on a real iPhone · real accounts and the InstaPay link on prod.
