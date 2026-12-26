# Orders / 08 — Receipt rejected

_Status: **approved** · 2026-12-23 · P1-P3 = (a), P4 = (b), P5 = (a), P6 texts as listed · assumptions N1-N24 confirmed (user) · changed 2026-12-26: a weak connection, N25 and **P7 (not decided yet)** (W4, W5 of `app_shell/00-weak-connection.md`)._

- **Goal:** when the staff reject a receipt, the customer sees why, sees the picture that was rejected and the attempt, and sends a new
  picture (attempts 2 and 3) with the same steps as page 18. After 3 rejections the page only offers the call.
- **Branch:** `feat/receipt-rejected` (from `develop`)
- **API:** callables `startReceiptUpload` and `submitReceipt` on a `receiptRejected` order (04 H15, H16) through the E7 08 use cases ·
  Storage `receipts/{uid}/{orderId}/{file}` (04 H19) · Firestore `orders/{id}` through `WatchOrder` of E7 08 (until 11)
- **Design:** `M6-21-Reject` variants `unclear` `amount` `notfound` `otherorder` `nopicture` `locked` `uploading` `failed` · `M6-20-Track`
  `rejected` (the button «رفع صورة جديدة») · `M5-18-*` for the parts it reuses (`Method` sender, `InstaPay`, `BadFile`, `Denied`) ·
  `M6-00-States`, `HO-00-Decisions` module 6
- **Out of scope:** the Home rejected card and the dot (11) · the «رفع الإيصال» button in «طلباتي» (09) · the push and its tap (02, 12) ·
  «تغيير طريقة الدفع» and cancel on page 21 (04 H18, 07 R1) · any `functions/src` or Rules change (P5 changes plan 04, not this one) · new
  packages (none needed)
- **Decision points for the user:** P7 (P1-P6 resolved)
- **Starts after:** orders/07 is merged in `develop` · E7 08 is merged (page 18, `WaitingTransferBloc`) · orders/01-04 on `hika-dev` for the
  phone run

## Decisions (user, 2026-12-23: P1-P3 = (a), P4 = (b), P5 = (a), P6 texts as listed)

- **P1 The rejected picture on page 21.** The review decided «from the phone only» (B3), but E7 08 forgets the picture as soon as the
  receipt is sent (X4: «all of it goes when the order does not wait any more»). So the phone has nothing to show.
  Example: Ahmed uploads his screenshot at 9:12 م and sends it. At 9:20 م the admin taps «الصورة غير واضحة». Ahmed opens page 21: the
  design shows his own screenshot under «الإيصال المرفوض», but the app deleted the record of where it is.
  (a) at the send, the phone keeps one more small record per account: the order, the attempt and the path of the picture
  (`sent_receipt_{uid}`), replaced by the next send. Page 21 shows the picture when it is still on the phone and its attempt matches,
  else the fixed icon (`nopicture`). 0 reads · (b) never a picture, always the fixed icon with «رفع 9:12 م»: nothing kept, but the
  customer cannot see what was wrong with the picture. **My pick: (a)**
- **P2 Who runs the new upload.** Page 18 uploads through the app-lifetime `WaitingTransferBloc`: the upload goes on when the customer
  leaves the page or the app (E7 X14, X16). It follows only `awaitingReceipt` orders.
  Example: Ahmed chooses the new picture on page 21 with a weak signal, goes back to the order page and closes the app.
  (a) `WaitingTransferBloc` follows a rejected order too (all attempts; attempt 3 only shows, no upload): the upload outlives the page
  and the app as on page 18, the kept picture and sender work the same, 11 gets the Home card for free · (b) a new bloc for page 21
  only: simpler, but leaving the page stops the upload and the picture is chosen again. **My pick: (a)**. Cost: one read when page 21
  opens and one per change of that order, until 11 moves the bloc to the running stream (as E7 08 today)
- **P3 After the new receipt is sent.** Page 18 opens page 19 «تم استلام الإيصال» with the stamp (E7 X23). Page 21 has no drawing for
  it.
  Example: Ahmed sends the new picture from page 21, which he opened from the order page.
  (a) page 21 closes back to where it came from, with the snackbar «تم إرسال الإيصال». The order page already shows «الدفع قيد
  المراجعة» from the stream · (b) page 19 again, with the stamp: it is the confirmation of a new order, odd for a second picture.
  **My pick: (a)**
- **P4 Step 1 after «الصورة غير واضحة».** The design shows «المبلغ المطلوب تحويله 403 ج.م» with «نسخ» on every reason.
  Example: Ahmed transferred 403 ج.م and sent a photo of his screen taken by another phone. The admin rejects «الصورة غير واضحة». Page 21
  shows a big «403 ج.م» with «نسخ» under the alert, and Ahmed transfers 403 ج.م a second time.
  (a) as drawn, step 1 on every reason · (b) after «الصورة غير واضحة» no step 1: the alert, the rejected receipt, then «صورة الإيصال
  الجديدة» with no number, the sender and the button. The other three reasons keep step 1 (the money did not arrive, or not all of it).
  **My pick: (b)**. It removes a part, it adds nothing new, so no Claude Design round unless you want one
- **P5 What arrived before, after a second rejection** (a change to plan 04 H16, not built yet).
  Example: total 403 ج.م. Attempt 1: 353 arrived, rejected «المبلغ ناقص». Attempt 2: Ahmed sends the 50 with a blurry picture, the group
  sees «وصل قبل كده 353 ج.م · الباقي 50 ج.م», the admin rejects «الصورة غير واضحة». Attempt 3: per H16 the new receipt keeps
  `receivedBefore` only after «المبلغ ناقص», so the caption says 403 again and the admin may reject the 50 as «المبلغ ناقص».
  (a) `receivedBefore` carries on: the sum of the last «المبلغ ناقص» when the last reason was that, else the `receivedBefore` of the
  rejected receipt. One line in 04 task 06 and one test · (b) as approved. **My pick: (a)**
- **P6 Texts the design does not have.** **My pick:**

  | Case | Text |
  |---|---|
  | the new receipt was sent, snackbar (P3) | «تم إرسال الإيصال» |
  | «التحويل غير ظاهر» for an InstaPay order (drawn for Vodafone Cash only) | «لم يظهر التحويل لدينا ويجب أن يكون التحويل إلى العنوان hika@instapay» |
  | order page alert after 3 rejections: title · line · button | «الرفع متوقف بعد 3 محاولات» · «تحتاج المراجعة إلى مكالمة وسيتواصل المطعم معك على رقمك» · «الاتصال بالمطعم» |
  | screen readers, the fixed receipt icon | «صورة الإيصال غير موجودة على الهاتف» |
  | page 21 title for InstaPay | «الدفع عبر InstaPay» (`transferTitle` with the method, as page 18) |

- **P7 How long page 21 goes on trying by itself (2026-12-26, W4).** Page 18 tries until its hold ends (`app_shell/05` E16). A rejected order has no hold, so nothing stops it.
  Example: Ahmed chooses the new picture at 9:30 م in a place with almost no network, puts the phone in his pocket with the app open, and the picture does not go.
  (a) 20 tries behind the failed box, about half an hour, then it waits for a tap on «إعادة المحاولة», for the network to come back after none at all, or for the next start of the app ·
  (b) no end while the order is rejected: it can go on for hours with calls and battery. **My pick: (a)**

## Assumptions (user confirmed, 2026-12-23)

**What page 21 shows (review B1-B3)**
- N1 One route for both pages: `/transfer/:id` opens page 18 for `awaitingReceipt` and page 21 for `receiptRejected`. So every «رفع
  الإيصال» (the order page, the list of 09, the Home card of 11, the push of 12) opens the same route and the order decides
- N2 Parts in the order of the design: back and the title «الدفع عبر Vodafone Cash» · the alert «نحتاج صورة أخرى للإيصال» with the line
  of its reason · the rejected receipt row · step 1 «التحويل» · step 2 «صورة الإيصال الجديدة» · the sender · fixed at the bottom «إرسال
  الإيصال» and «الاتصال بالمطعم» (secondary). No hold time, no countdown, no strip, no «تغيير طريقة الدفع» (B1, 04 H18)
- N3 The reason lines, as drawn: unclear «الصورة غير واضحة ونحتاج لقطة الشاشة نفسها وليس صورة من هاتف آخر» · amountShort «المبلغ
  الواصل 353 ج.م والمطلوب 403 ج.م ويتبقى تحويل 50 ج.م وإرسال إيصالها» · notFound «لم يظهر التحويل لدينا ويجب أن يكون التحويل إلى
  الرقم 010 1234 5678» (InstaPay: P6) · otherOrder «هذا الإيصال مرتبط بطلب آخر». The number and the address come from the order's account
- N4 The rejected receipt row: the picture when P1 finds it, else the fixed icon (`nopicture`); «رفع 9:12 م» from `receipt.sentAt` of the
  server, never from the phone; «المحاولة 1 من 3» from `receipt.attempt`. No full screen viewer (review)
- N5 Step 1, the amount: «المبلغ ناقص» → «المبلغ المتبقي تحويله» = total − `rejected.received` (50) · another reason on a receipt with
  `receivedBefore` → «المبلغ المتبقي تحويله» = total − `receivedBefore` · else «المبلغ المطلوب تحويله» = the total. «نسخ» copies that
  sum (`50`). The admin types all that arrived for the order (01 T12: 1 to total − 1), so what is left is always total − that sum.
  After «الصورة غير واضحة» no step 1 (P4 (b))
- N6 Step 1, the account: Vodafone Cash with the number and the owner, InstaPay with the address and «فتح InstaPay» when the order has a
  link: the E7 08 part as it is (X7, X8). «التحويل بالمبلغ نفسه يسرع المراجعة» stays
- N7 Step 2 and the sender: the E7 08 parts as they are (pick, upload, progress, failed, bad file, camera denied, X9-X17). Title «صورة
  الإيصال الجديدة». Vodafone Cash asks the sender again (04 H16), the field starts empty, «استخدام رقمي» fills it (X21). InstaPay: the name,
  optional
- N25 A weak connection (2026-12-26): the new picture goes on by itself as on page 18 (`app_shell/05` E16-E18), with the end of P7. «إرسال الإيصال» is two tries of 15 seconds, then the page opens again
  with the picture and the sender still there and «الاتصال ضعيف حاول مرة أخرى» (W5). Both come from E7 08 as `app_shell/05` left it, only the end of P7 is new here
- N8 «إرسال الإيصال» is off with «يرجى رفع صورة الإيصال أولا» until the new picture is uploaded (X19). While it sends, the page is locked
  and back does nothing (X22)
- N9 Locked (attempt 3 rejected, B2): the alert «الرفع متوقف بعد 3 محاولات» with «تحتاج المراجعة إلى مكالمة وسيتواصل المطعم معك على
  رقمك ويمكنك الاتصال من هنا», the last receipt with «المحاولة 3 من 3», and the red «الاتصال بالمطعم». No amount, no account, no copy, no
  step 2, no sender
- N10 «الاتصال بالمطعم» uses `restaurantPhone` with `dialPhone` (a missing number → «تعذر فتح الاتصال», as E7)
- N11 Back: no sheet (there is no hold to lose). It closes page 21. Opened from a cold start (push, 12) → Home
- N12 Loading, offline, failed: the E7 08 states of the page as they are (X5 for sign out)

**How it ends**
- N13 Sent by this page → the order turns `underReview`, the page closes, snackbar «تم إرسال الإيصال» (P3 (a)). A lost answer is safe: the
  same tap again gives the same result (E7 03 R18)
- N14 The order leaves `receiptRejected` while page 21 is open and not by this page (accepted by phone, B2 · cancelled by an admin ·
  sent from another phone) → the order page `/track/:id` in place of page 21, it shows what happened. No message of its own
- N15 A rejected order never goes back to the cart and never gets a hold over (B1): only `awaitingReceipt` has a hold (E7). A cancel of a
  rejected order is the E7 `TransferDropped` for the bloc

**The bloc (P1, P2)**
- N16 «Waits for a picture» = `awaitingReceipt`, or `receiptRejected` with attempt 1 or 2. `WaitingTransferBloc` follows those, and a
  rejected attempt 3 too, so the locked page has its order; it takes no picture for attempt 3
- N17 The kept data of E7 08 (`waiting_transfer_{uid}`: order, picture, file, sender) works the same for a rejected order: a new picture
  that was uploading when the app closed goes on at the next start (X16)
- N18 P1 (a): when a followed order leaves for `underReview` and this phone uploaded its picture, the bloc keeps `sent_receipt_{uid}` =
  `{ orderId, attempt, picture }` (the attempt of the new receipt) before it forgets the waiting data. Page 18's first receipt is kept
  the same way, so attempt 1 has its picture on page 21. A picture that the phone cleared (X15) → the icon, no error
- N19 One order is followed at a time (X3). A rejected order and a second transfer waiting at the same time (02 W12 allows it): the page
  opened last is followed, the other one's chosen picture is chosen again. Rare, noted
- N20 Home: the E7 08 hold card shows only for `awaitingReceipt`. A followed rejected order has no Home card until 11 draws it

**Order page (06 J9)**
- N21 The rejected alert gets «رفع صورة جديدة» (drawn) → `/transfer/:id`. Attempt 3 → the locked alert of P6 with «الاتصال بالمطعم», no
  upload button. `alertOf` gives `locked` for it, the other alerts do not change

**Checks**
- N22 Pure rules in the domain: `rejectedViewOf(order)` (reason, attempt, sent time, locked, the amount of N5, step 1 shown or not) and
  `waitsForPicture(order)` (N16). The widgets only draw them
- N23 Every new text in `app_ar.arb` + `app_en.arb`, `flutter gen-l10n` in the task that uses it, no tashkeel, no punctuation
- N24 360 × 640 at 130 % font: no overflow, the page scrolls, the keyboard open leaves the field and the button reachable

## How it works

```
order page (06) ── rejected alert «رفع صورة جديدة» ──▶ /transfer/:id ──▶ TransferPage
                                                         │ awaitingReceipt → page 18 (E7 08, unchanged)
                                                         └ receiptRejected → ReceiptRejectedView (page 21)
WaitingTransferBloc (app, E7 08) ── follows the order while waitsForPicture or locked (N16)
   rejectedViewOf(order) ──▶ alert · rejected receipt (LoadSentPicture → picture | icon) · step 1 (amount of N5) · step 2 · sender
   pick → upload (startReceiptUpload → Storage) ──▶ «إرسال الإيصال» ── TransferActionBloc.submit (submitReceipt)
   the order turns underReview ──▶ KeepSentPicture(orderId, attempt, picture) ──▶ forget the waiting data
   page 21: sent by me → pop + «تم إرسال الإيصال» · any other end → /track/:id
```

## Shape

```
lib/features/orders/domain
  utils/receipt_rejected_view.dart   RejectedView(reason, attempt, sentAt, isLocked, step: TransferStepNone | TransferStepFull(total)
                                     | TransferStepLeft(left, received)) · rejectedViewOf(order) · waitsForPicture(order)
  utils/order_alert_view.dart        OrderAlert + locked
  entities/sent_picture.dart         SentPicture(orderId, attempt, picture)
  repositories/sent_picture_repository.dart   load(uid) · save(uid, sent)
  usecases/keep_sent_picture.dart · load_sent_picture.dart (a picture that is gone → null, through ReceiptRepository.isStillThere)
lib/features/orders/data
  models/sent_picture_model.dart · data_sources/sent_picture_local_data_source.dart · repositories/sent_picture_repository_impl.dart
lib/features/orders/presentation
  bloc/waiting_transfer_{bloc,state}.dart   follows rejected (N16) · keeps the sent picture (N18) · state + sentPicture?
  widgets/receipt_rejected_parts.dart       RejectedNotice (4 reasons, locked) · RejectedReceiptRow (picture or icon)
  widgets/receipt_rejected_view.dart        page 21 body
  widgets/transfer_account_part.dart        + amount label: required | left
  widgets/receipt_part.dart                 + title: first | new
  widgets/transfer_footer.dart              + optional secondary «الاتصال بالمطعم»
  pages/transfer_page.dart                  awaiting → page 18 · rejected → page 21 · the ends of N13, N14
```

On the phone: `sent_receipt_{uid}` = `{ orderId, attempt, picture }`. One per account, replaced by the next send.

## Server calls

Free limits: Firestore 50,000 reads a day, functions 2M calls a month. Storage in `europe-west1` is paid by use (E7 08: about 1 cent a
month), pictures deleted after 2 days (E7 03 P1).

| Moment | Calls | Firestore |
|---|---|---|
| page 21 opens (the order is not followed yet) | 0 | 1 read, then 1 per change of the order (E7 08 listener, 11 removes it) |
| the rejected picture | 0 | 0, on the phone (P1) |
| one upload, or one retry | 1 `startReceiptUpload`, about 23 at most when it does not go (P7) | 2 reads, 1 write each |
| «إرسال الإيصال» | 1 `submitReceipt` | 1 read, 1 write |
| locked page | 0 | 1 read when it opens |

One rejection answered with a new picture: 2 calls and about 6 reads. Far under the limits.

---

## 01 — Rejected view rule

- **Layer:** domain (pure)
- **Goal:** what page 21 says, and which orders wait for a picture (N3-N5, N9, N16, N21, P4).
- **Touch:** create `lib/features/orders/domain/utils/receipt_rejected_view.dart` (`rejectedViewOf(order)`, `waitsForPicture(order)`) ·
  `lib/features/orders/domain/utils/order_alert_view.dart` (`OrderAlert.locked` for attempt 3) · their tests
- **Do NOT touch:** the entities
- **Done when:** tests: each reason, attempts 1, 2 and 3 (locked) · «المبلغ ناقص» 353 of 403 → left 50 · unclear on a receipt with
  `receivedBefore` 353 → no step (P4) · otherOrder with `receivedBefore` 353 → left 50 · none → full 403 · InstaPay and Vodafone Cash ·
  `waitsForPicture`: awaiting yes, rejected 1 and 2 yes, rejected 3 no, `underReview`, cash, ended no · a non rejected order →
  `ArgumentError` · `alertOf` attempt 3 → locked, attempts 1-2 → rejected as before, the other alerts unchanged · analyze clean · no
  `package:flutter` import
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 02 — Sent picture, domain

- **Layer:** domain
- **Goal:** the picture of the last send, kept and found again (P1, N18).
- **Touch:** create `lib/features/orders/domain/entities/sent_picture.dart` · `repositories/sent_picture_repository.dart` ·
  `usecases/keep_sent_picture.dart` · `usecases/load_sent_picture.dart` · their tests
- **Do NOT touch:** `ReceiptRepository` (its `isStillThere` is used as it is), `KeptTransfer`
- **Done when:** tests: equality · `toString` holds no path · load: nothing kept → `null`, kept and there → it, kept and gone → `null`
  with no error · failures pass through · analyze clean · tests pass · no `package:flutter` import
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 03 — Sent picture, data

- **Layer:** data
- **Goal:** `sent_receipt_{uid}` on the phone (P1).
- **Touch:** create `lib/features/orders/data/models/sent_picture_model.dart` · `data_sources/sent_picture_local_data_source.dart`
  (`LocalStorage`) · `repositories/sent_picture_repository_impl.dart` · tests mirrored
- **Do NOT touch:** `local_storage.dart`, the kept transfer files
- **Done when:** tests: round trip · a save replaces the one before · nothing stored → `null` · a bad value → `null` and removed · read
  and write failure → `CacheFailure` · two accounts do not mix · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 04 — `WaitingTransferBloc` follows a rejected order

- **Layer:** presentation (bloc)
- **Goal:** the upload of page 18 serves page 21 too, and the sent picture is kept (P1, P2, N15-N18).
- **Touch:** `lib/features/orders/presentation/bloc/waiting_transfer_{bloc,state}.dart` (`waitsForPicture`, `KeepSentPicture`,
  `LoadSentPicture`; state + `sentPicture?`) · the bloc test
- **Do NOT touch:** the use cases, `TransferActionBloc`
- **Done when:** tests: the tries behind the failed box stop after 20 for a rejected order, a tap or the network back starts the count again, `awaitingReceipt` has no such end (P7) · a rejected order (1, 2) followed → loading → the order, the kept data saved · attempt 3 followed, a picture asked →
  nothing · rejected → a new picture uploads, kept, goes on after a restart · → `underReview` with an uploaded picture → the sent picture
  kept with the new attempt, then the waiting data forgotten (page 18's first send too) · no uploaded picture → nothing kept · its save
  failing → still settles · the sent picture loaded when a rejected order is followed, the attempt not matching → none · a rejected order
  cancelled → `TransferDropped`, never a hold over · accepted by phone → `TransferSettled` · every E7 08 test still passes unchanged ·
  analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 05 — Alert and rejected receipt

- **Layer:** presentation (widgets)
- **Goal:** the top of page 21 (N3, N4, N9, P6).
- **Touch:** create `lib/features/orders/presentation/widgets/receipt_rejected_parts.dart` (`RejectedNotice`, `RejectedReceiptRow`) · ARB ·
  its test
- **Do NOT touch:** `receipt_part.dart`
- **Done when:** tests: the 4 reason lines with the numbers of the order, InstaPay notFound · locked title and line · the row with a picture
  (decoded small), with the icon and its label, «رفع 9:12 م», «المحاولة 1 من 3» and «3 من 3» · the alert is read as one node with
  `liveRegion` · 360 wide at 130 % · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 06 — The E7 parts grow, Home card

- **Layer:** presentation (widgets)
- **Goal:** the small differences of page 21 in the parts of page 18, and no hold card for a rejected order (N5, N7, N10, N20).
- **Touch:** `lib/features/orders/presentation/widgets/transfer_account_part.dart` (the amount label «المبلغ المتبقي تحويله») ·
  `receipt_part.dart` (the title «صورة الإيصال الجديدة») · `transfer_footer.dart` (an optional secondary «الاتصال بالمطعم») ·
  `waiting_transfer_card.dart` (nothing for a rejected order) · ARB · their tests
- **Do NOT touch:** the bloc, page 18's look: with no new argument each part draws as before
- **Done when:** tests: the left label and copy of `50` · the new title · the footer with and without the second button, its tap → its
  callback once, the spinner keeps it off · the Home card for a rejected order → no block, no gap · every E7 08 test of these parts
  unchanged · 360 wide at 130 % · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 07 — Page 21

- **Layer:** presentation (page)
- **Goal:** page 21 on the transfer route, and how it ends (N1, N2, N8, N11-N14, P3).
- **Touch:** create `lib/features/orders/presentation/widgets/receipt_rejected_view.dart` · `pages/transfer_page.dart` (rejected → the view,
  back with no sheet, the two ends) · ARB · their tests
- **Do NOT touch:** the blocs, page 18's body and its tests
- **Done when:** tests with mocked blocs: each variant of the design list (`unclear` with no step 1, `amount`, `notfound`, `otherorder`,
  `nopicture`, `locked`, `uploading`, `failed`) and InstaPay · the button off, on, sending (back does nothing) · sender errors as page 18 ·
  sent by the page → closes once with «تم إرسال الإيصال» · accepted, cancelled, sent elsewhere → `/track/:id` in its place · back → closes,
  no sheet · a call that fails → «تعذر فتح الاتصال» · loading, offline, failed · keyboard open at 360 × 640: field and button reachable ·
  130 % font, no overflow · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 08 — The order page opens page 21

- **Layer:** presentation (orders)
- **Goal:** «رفع صورة جديدة» on the rejected alert and the locked alert (N21, P6).
- **Touch:** `lib/features/orders/presentation/widgets/order_alert.dart` (the button, the locked alert with its call) ·
  `pages/order_page.dart` (the tap → `/transfer/:id`) · ARB · their tests
- **Do NOT touch:** the other alerts, the blocs
- **Done when:** tests: rejected 1 and 2 → the button, a tap → the route once · attempt 3 → the locked texts and «الاتصال بالمطعم», no
  upload button · the other alerts unchanged · 360 wide at 130 % · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 09 — Wiring

- **Layer:** wiring
- **Goal:** the whole way with the real router (P1-P3).
- **Touch:** `lib/core/di/injection.dart` (the sent picture data source, repository, use cases, into `WaitingTransferBloc`) · their tests,
  `app_router_test.dart`, `injection_test.dart`
- **Do NOT touch:** the blocs, the routes
- **Done when:** tests with the real router: a transfer sent from page 18 → rejected «الصورة غير واضحة» → the order page alert → page 21
  with the first picture and «المحاولة 1 من 3» → a new picture → sent → back on the order page with the snackbar, under review · rejected
  again «المبلغ ناقص» → page 21 with the second picture and the sum left · rejected a third time → locked, from the order page and from the
  route · the app restarted while the new picture uploads → it goes on · accepted by phone while page 21 is open → the order page · no
  Home hold card for a rejected order · analyze clean · all tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 10 — Phone run

- **Layer:** check
- **Goal:** the rejections with real taps on `hika-dev`.
- **Before:** orders/01-04 and 13 deployed on `hika-dev` (with the P5 change) · the four test groups
- **Steps (check list for the user):** a Vodafone Cash order with a screenshot → «رفض» «الصورة غير واضحة» under the picture in the orders group → the push or the
  order page → «رفع صورة جديدة» → page 21 with the same screenshot, «المحاولة 1 من 3», no amount → a new picture, airplane mode while it
  uploads → «لم يكتمل الرفع» → back online → it goes on → «استخدام رقمي» → «إرسال الإيصال» → the order page with «تم إرسال الإيصال» and the
  group gets «المحاولة 2» · «رفض» «المبلغ ناقص» 353 → «يتبقى تحويل 50 ج.م» and «نسخ» copies 50 · close the app while a new picture
  uploads, open it → it finishes · a third rejection → locked, «الاتصال بالمطعم» calls · an InstaPay order rejected «التحويل غير ظاهر» →
  its line with the address · a rejected order accepted by phone while page 21 is open → the order page · clear the app's cache → the
  icon in place of the picture · the time of the upload on page 21 is the time of the send
- **Done when:** the user says «تمام» or names a difference (a new task)
- **Model:** Opus
- **Owner:** Shared
- **Status:** todo

---

**Order:** 01 → … → 09 → `@code-reviewer` opus → PR → 10 (phone run) → «تمام» → merge. No `hika-dev` deploy (no backend change in this
plan; the P5 line is deployed with 04). 10 tasks (breakdown said 8: the sent picture got its domain and data tasks, the parts of E7 a task
of their own).

**Changed in plans that are not built yet** (2026-12-23, with the approval of this one):
- orders/04 H16, the shape and task 06: P5, `receivedBefore` carries on, one more test
- checkout_payment/08 X4: the waiting data still goes when the order stops waiting, and the sent picture stays (N18, task 04 here)

**For 09:** the «رفع الإيصال» of a rejected card opens `/transfer/:id` (N1) · a locked card opens the same route, page 21 shows the call.
**For 11:** the rejected Home card reads `rejectedViewOf` and opens `/transfer/:id` · `WaitingTransferBloc` moves to the running stream
with the rejected orders (N16) · the hold card stays for `awaitingReceipt` only (N20).
**For 12:** a rejection push opens the order page like every push (review F1); its alert has «رفع صورة جديدة».
**For E10:** deleting the account also removes `sent_receipt_{uid}`.
