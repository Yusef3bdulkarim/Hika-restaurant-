# Checkout and payment / 06 — Checkout screen

_Status: **approved** · 2026-12-20 · P1-P3 = (a), P4 texts, P5 = read once while nothing changes · assumptions Q1-Q33 confirmed (user)._

- **Goal:** the real checkout page up to its button: delivery or pickup, address, time, phone, payment and the bill, with a clear way
  forward for everything that stops the order.
- **Branch:** `feat/checkout-screen` (from `develop`)
- **API:** callables `checkoutOptions` and `previewCart` · Firestore `users/{uid}` (own phone), all in the app since 05 · no new call
- **Design:** `M5-16-Checkout` `-Full` `-FirstTime` `-AreaOnly` `-Missing` `-PhoneSheet` `-PhoneError` `-Pickup` `-Transfer` `-TransferOff`
  `-OutRange` `-OutRangePay` `-OutRangeClosed` `-Closed` · `M5-17-*` (10) · the alerts of `M5-16-CArea` `-CInstant` `-CSlot` `-CAllOut`, because
  they can also be true before the button is tapped (07 uses the same widgets)
- **Out of scope:** sending the order, `M5-16-Offline` `-Sending` `-SendError`, changes found at confirm and the order that got no answer (07) · transfer
  page, waiting transfer sheet (08) · any `functions/` or Rules change · new packages (none needed)
- **Decision points for the user:** resolved (P1-P5)
- **Starts after:** 05 and `address/05` are merged, 01 is on `hika-dev`

## Decisions (user, 2026-12-20: P1-P3 = (a), P4 texts as listed, P5 = the user's own rule)

- **P1 «3 أصناف» when it is opened.** The design draws the row closed only, with an arrow, never what is inside.
  (a) one row per item: quantity, name, the choices under it in gray, the price at the end, no photos and no buttons · (b) no arrow, the row is
  plain text and «تعديل السلة» is the way to see the items. **My pick: (a)**: the customer checks the order without leaving the page
- **P2 Saved addresses, but none of them is chosen** (the chosen one was deleted, or only an area was picked in the cart). The design
  sends every customer with no address to the form.
  (a) the card opens «التوصيل إلى» with the saved addresses, and its title is «اختيار عنوان التوصيل». The form opens only when there is no saved
  address · (b) always the form, the customer types a place that may be saved already. **My pick: (a)**.
  In both, «اختيار المنطقة فقط» is hidden in the sheet opened from here: an order needs a full address
- **P3 The time sheet while it asks for fresh times.**
  (a) the known times show at once, and are refreshed behind when they are older than 30 minutes (Q31). If the picked one goes, «لم تعد هذه الفترة متاحة» shows, as drawn. The gray `M5-17-Loading`
  page is then not needed · (b) gray boxes for about a second every time it opens. **My pick: (a)**
- **P4 Texts the design does not have.** **My pick:**

  | Case | Text |
  |---|---|
  | the times could not be loaded, box in the time part + «إعادة المحاولة» | «تعذر تحميل الأوقات المتاحة» |
  | the same with no connection | «لا يوجد اتصال بالإنترنت» |
  | time sheet after midnight, tonight is over | «انتهت فترات الليلة وتتوفر فترات اليوم» + «عرض فترات اليوم» |
  | time sheet, closed by hand | «مغلق الآن وتتوفر فترات غدا» + «عرض فترات الغد» · after midnight «مغلق الآن وتتوفر فترات اليوم» |
  | time sheet, a second day with no times at all (should not happen) | «لا توجد فترات متاحة» |
  | the account phone could not be read | «أضف رقم التواصل» + «إضافة» |
  | the maps app did not open, snackbar | «تعذر فتح الخرائط» |
  | no address and no area yet, fee row of the bill | «تحدد بعد إضافة العنوان» |

- **P5 One read is enough while nothing changes** (the user's rule, for the whole app). The server is asked once, and again only when the customer changes something or the app really needs it. A price
  changed by the restaurant is rare and is not a reason to ask again: the confirm finds it.
  Here: the cart no longer asks for its price on every visit (built in cart/03: about 10 reads each time, one more for each item, 2 for a code, and every choice of a meal).
  What follows, told to the user: an item that sells out, or a code that ends, after the cart was priced, is seen at the confirm, or in the cart after its next change

## Server calls

Free limits of the project ([Firebase pricing](https://firebase.google.com/pricing), read 2026-12-20): functions 2M calls a month, Firestore 50,000 reads and 20,000 writes **a day**. The
daily reads are the tight one, and `previewCart` is the heavy call (P5).

| Moment | `checkoutOptions` (3 reads at most) | `previewCart` |
|---|---|---|
| the cart opens again, nothing changed | 0 | 0 |
| the page opens from the cart | 1, or 0 within 30 minutes | 0, the bill of the cart is used |
| another address in the same area · time, phone, payment | 0 | 0 |
| another area | 1 the first time | 1, the same one the cart needs |
| pickup | 1 the first time | 1 the first time in this visit |
| back to delivery, or pickup again | 0 | 0 |
| the time sheet opens, the app comes back | 0 within 30 minutes | 0 |

A normal visit is one light call. 1,000 visits a day are about 3,000 of the 50,000 reads, and the phone number costs nothing: the app already
reads `users/{uid}` at every start (does this account have a profile), and that copy stays on the phone.

## Assumptions (user confirmed, 2026-12-20)

**Fewer calls**
- Q31 The times are the one answer that gets old by itself: they change with the clock. They are kept 30 minutes (the length of one slot) per method and area, in memory only, also after the page is closed. A
  time that went in between is found by the confirm, with its alert. The pickup bill is kept as long as the page is open and the cart did not change. Nothing old can be ordered: `placeOrder` checks everything again
- Q32 On delivery the page has no pricing of its own: it shows the bill the cart already has, and the cart prices once when the area changes. Only pickup is priced here
- Q33 Nothing is asked on a timer, and nothing is asked ahead «in case» the customer goes there

**Opening**
- Q1 The page opens on the bill of the cart: no new pricing, no wait
- Q2 A total never changes silently. The fee of the area changes while the page is open → the new total with the snackbar of the cart «تغيرت رسوم التوصيل إلى 35 ج.م», an area that closes → its
  alert. Any other change by the restaurant is found by the confirm, which says it (07)
- Q3 While the times load, only the time part and the two transfer cards are gray bars. Address, phone, cash and the bill are there at once
- Q4 The times are looked at again when the method or the area changes, the time sheet opens, and the app comes back (05): asked only when older than 30 minutes (Q31). With the same method and
  area this is quiet: no bars, what is shown stays until the answer, and a failure changes nothing
- Q5 An empty cart or no account → the page does not open, the app goes home
- Q6 Session lost: the page stays with everything on it, under the existing sheet. Sign in to the same account → it goes on. The button asks for the account
  first. Another account, or signed out by the customer → home

**Address**
- Q7 The card has the name, the area and the description, with no fee, as drawn. The address list is not here yet → area name only
- Q8 A saved address or an area whose delivery is stopped, or an area that was removed → the alert of `carea` over the card, also without a tap on the button. A
  removed area has no name any more: «التوصيل إلى هذه المنطقة غير متاح الآن» (text of address/04)
- Q9 Only an area is chosen → the form opens with that area filled in (review L2)
- Q10 «أضف عنوان التوصيل» comes after a tap on the button, or on «وقت محدد» with no area (01 P2). The page scrolls to the card. It goes once a place is
  chosen or pickup is picked. With only an area the same line shows under its card
- Q11 Choosing an address here changes the place of the cart too: one place in the whole app

**Pickup**
- Q12 The address stays kept when the customer goes to pickup and back. The time and the payment stay when they are still possible
- Q13 Branch name, address and map link come from the config, the hours from the opening hours, the phone is the restaurant phone. Whatever is missing is not
  shown, its button too. No branch in the config → «فرع هيكا» with what is left

**Time**
- Q14 The customer loses a choice (as soon as possible ended, closed, slot gone) → nothing is chosen, with the alert over the card. Closed while the page was open says
  the same as ended: «انتهى استقبال الطلبات الفورية اليوم»
- Q15 A tap on «وقت محدد» opens the sheet, and the choice moves only after «تأكيد الوقت». Closing the sheet changes nothing
- Q16 The sheet opens on the day of the chosen time, else on the first day. The picked time in the sheet is red, the list scrolls to it
- Q17 Under the tab: the date («الخميس 22 أكتوبر»), and after midnight «حتى 3:00 ص» and «من 12:00 م». A day with no times left has no second line then
- Q18 Midnight is written «12:00 ص» in the times, as drawn. The rest of the app writes «12 ص»

**Phone**
- Q19 The number shows in groups «0112 345 6789» on the page, and plain in the field: up to 11 digits, Arabic digits accepted
- Q20 «استخدام رقم الحساب» puts the account number back and closes the sheet. It is hidden when the account number is not known
- Q21 An account with no phone on the server (rare) → the tap opens the existing phone step, then comes back here. Any other failure → the small sheet, for this
  order only

**Payment**
- Q22 A method the restaurant switched off is not shown. Not enough time, or an area with its fee by phone → the cards are gray with the reason under them, and cash is
  chosen by itself (05 U12)

**Bill and button**
- Q23 «3 أصناف» counts the lines that are billed, not the pieces. A line that is sold out is not in the list and not counted: it is not sent
- Q24 While the bill or the times are on their way the button has its spinner and takes no tap: an order never goes out with a total that was not on the screen
- Q25 No connection → the last known bill, no banner. The tap tries again, then snackbar «لا يوجد اتصال بالإنترنت». Back online → the page asks by itself for
  what is missing
- Q26 The server could not price → «تعذر تحديث الأسعار» with «إعادة المحاولة» over the summary
- Q27 The tap does the first thing that is missing: address → its card · area closed → «التوصيل إلى» · no time → the time sheet · no phone → its sheet (breakdown D2)
- Q28 Every item sold out → the alert takes the place of the summary and the button is «العودة إلى السلة», as drawn in `callout`
- Q29 Until 07 is built the last step opens a temporary page «تأكيد الطلب»: nothing is sent
- Q30 Small differences from the drawing, as the app is built: sheets have the core close button, the phone label floats in its field, 16 at the start of every row
  (design review, re-pull note)

## Texts (ARB, `app_ar.arb` + `app_en.arb` + `flutter gen-l10n` in the task that uses them)

**Page:** `checkoutMethod` طريقة الاستلام · `checkoutDelivery` توصيل · `checkoutConfirm` تأكيد الطلب · `checkoutToTransfer` متابعة إلى التحويل · `checkoutBackToCart` العودة إلى
السلة · `checkoutEditCart` تعديل السلة
**Address:** `checkoutAddress` العنوان · `checkoutAddressAdd` إضافة عنوان التوصيل · `checkoutAddressAddHint` لتوصيل الطلب إلى المكان الصحيح · `checkoutAddressChoose` (P2) ·
`checkoutAddressMissing` أضف عنوان التوصيل · `checkoutAddressComplete` إكمال العنوان · `checkoutAddressChangeLabel` تغيير عنوان التوصيل · `checkoutAddressChange` تغيير العنوان
**Branch:** `checkoutBranch` الفرع · `checkoutBranchName` فرع هيكا · `checkoutBranchHours` «يوميا من 11:00 ص حتى 3:00 ص» · `checkoutBranchMap` فتح في الخرائط ·
`checkoutBranchCall` الاتصال بالفرع · `mapsOpenFailed` (P4)
**Time:** `checkoutTimeDelivery` وقت التوصيل · `checkoutTimePickup` وقت الاستلام · `checkoutAsap` في أقرب وقت · `checkoutSlot` وقت محدد · `checkoutClosedUntil` «مغلق الآن ونفتح
الساعة 11:00 ص» · `checkoutTimeByPhone` يحدد المطعم وقت الوصول عند التواصل · `checkoutByPhoneClosed` يمكن إرسال الطلب إلى هذه المنطقة بعد الفتح · `checkoutAsapEnded` انتهى استقبال الطلبات
الفورية اليوم · `checkoutPickSlot` اختيار وقت محدد · `checkoutSlotGone` لم يعد الوقت المختار متاحا · `checkoutPickOther` اختيار وقت آخر · `checkoutTimeChangeLabel` «تغيير وقت
التوصيل», and for pickup · `checkoutTimesLoading` جار تحميل الأوقات · `checkoutTimesFailed` (P4)
**Sheet 17:** `slotTonight` الليلة · `slotToday` اليوم · `slotTomorrow` غدا · `slotDayDate` «الخميس 22 أكتوبر» · `slotUntil` «حتى 3:00 ص» · `slotFrom` «من 12:00 م» · `slotNoon` الظهر ·
`slotEvening` المساء · `slotAfterMidnight` بعد منتصف الليل · `slotConfirm` تأكيد الوقت · `slotPassed` لم تعد هذه الفترة متاحة وتوجد فترات أقرب بالأسفل · `slotsTodayOver` انتهت فترات اليوم
وتتوفر فترات غدا · `slotsShowTomorrow` عرض فترات الغد · the rest of P4
**Phone:** `checkoutPhone` رقم التواصل · `checkoutPhoneChangeLabel` تغيير رقم التواصل · `checkoutPhoneCourier` يتصل المندوب بهذا الرقم عند الحاجة · `checkoutPhoneBranch` يتصل المطعم بهذا
الرقم عند الحاجة · `checkoutPhoneTitle` رقم التواصل لهذا الطلب · `checkoutPhoneKept` رقم الحساب لن يتغير · `checkoutPhoneInvalid` اكتب رقم موبايل صحيح · `checkoutPhoneSave` حفظ ·
`checkoutPhoneAccount` استخدام رقم الحساب · `checkoutPhoneAdd`, `checkoutPhoneAddAction` (P4)
**Payment:** `checkoutPayment` طريقة الدفع · `payCash` الدفع نقدا · `payCashCourier` للمندوب عند الاستلام · `payCashBranch` في الفرع عند الاستلام · `payVodafone` Vodafone Cash ·
`payInstapay` InstaPay · `payTransferHint` التحويل ثم رفع صورة الإيصال · `payCashOnlyTime` الدفع نقدا فقط لضيق الوقت · `payCashOnlyArea` الدفع نقدا فقط لهذه المنطقة
**Summary:** `checkoutSummary` ملخص الطلب · `checkoutItems` «3 أصناف» (plural: صنف واحد, صنفان, 3-10 «أصناف», 11+ «صنفا», 100+ «صنف») · `checkoutPointsPickup` «ستكسب 260 نقطة بقيمة 13 ج.م
بعد الاستلام» (plurals as `cartPoints`) · `checkoutAllOut` نفدت كل الأصناف في طلبك اليوم · `checkoutFeeLater` (P4)
Reused: `cartCheckout`, `areaPickup`, `cartPlaceChange`, `cartPlaceFee`, `cartPlaceFeeByPhone`, `cartAreaClosed`, `addressAreaClosed`, `addressAreaByPhone`, `addressMinutes`, `menuClosedTitle`,
`cartPoints`, `cartPriceErrorTitle`, the rows of the bill, `phoneLabel`, `callOpenFailed`, `offlineTitle`, `retry`.

## Shape

```
CheckoutState      cart · draft: CheckoutDraft · options: CheckoutOptions? · times: CheckoutLoad · bill: CartBill? · pricing: CheckoutLoad
                   accountPhone: AccountPhone · isAddressMissing · outcome: ({CheckoutOutcome kind, int seq})?
                   getters: block (confirmBlockOf) · transferBlock · isBusy (bill or times on their way) · billedLines
CartBillView        cart · useBalance · bill: CartBill? · load: CheckoutLoad        (what CartPageBloc says)
enum CheckoutLoad      loading · ready · offline · failed
sealed AccountPhone    AccountPhonePending · AccountPhoneKnown(phone) · AccountPhoneNone (no profile) · AccountPhoneUnknown
enum CheckoutOutcome   addressMissing · choosePlace · chooseTime · addPhone · retryCartBill · offline · failed · confirmed
CheckoutEvent      CheckoutStarted(uid, place, area, method, cartBill, online) · CheckoutCartBillChanged(cartBill) · CheckoutPlaceChanged(place, area)
                   CheckoutMethodChosen(method) · CheckoutTimeChosen(choice) · CheckoutPhoneChosen(phone) · CheckoutPaymentChosen(method)
                   CheckoutTimesAsked (sheet opened, app back) · CheckoutRetried · CheckoutOnlineChanged(online) · CheckoutPhoneAsked
                   CheckoutSlotWithoutPlace · CheckoutConfirmTapped
```

The choices change the state at once. Two private events, one for the times and one for the pickup bill, each with its own `restartable` handler: an older answer
never reaches the state, and one of them never stops the other. The bloc never imports `DeliveryPlaceBloc`, `CartBloc` or `CartPageBloc`: the page gives it what they say.

---

## 01 — Radio card and alert

- **Layer:** presentation (core)
- **Goal:** a payment card that is off, and an alert with two ways out.
- **Touch:** `lib/core/widgets/hika_radio_card.dart` (`onTap` may be `null`: gray text and icon, pale radio, as `transferoff`) · `inline_alert.dart` (optional second
  action next to the first, wraps under it) · `lib/core/dev/design_gallery/` (the two new looks) · their tests
- **Do NOT touch:** the look of today, the callers and their tests
- **Done when:** tests: card off → no tap, read as disabled and not selected · alert with two actions → each calls its own once, both at least 48 high, wrap at 360 wide and
  130 % font · a second action without a first is refused · the old tests pass unchanged · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `onTap` null = off (`textDisabled`, pale ring of `HikaRadioMark(enabled: false)`), `InlineAlert.secondaryActionLabel` in a `Wrap`, both in the gallery (7 tests). The `surfaceMuted` fill of the off radio in `transferoff` was not done: `hika_radio_mark.dart` is not in the task

## 02 — Day tabs and slot chip

- **Layer:** presentation (core)
- **Goal:** the two parts of page 17 that the core does not have yet.
- **Touch:** `lib/core/widgets/hika_tabs.dart` (`HikaTabs.page`: optional `sublabels`, 60 high then) · `hika_choice_chip.dart` (`HikaChoiceChip.slot`: 52 high, the small text of the
  design, so a time stays on one line) · `lib/core/dev/design_gallery/` · their tests
- **Do NOT touch:** the look of today, the callers and their tests
- **Done when:** tests: second line shown and read with its tab, a `null` one keeps the height · no `sublabels` → 48 as today · three chips in a row at 360 wide: «10:00 – 10:30 م» on one
  line, «11:30 م – 12:00 ص» on two at most · 130 % font, no overflow · old tests unchanged · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `HikaTabs.page(sublabels:)` 60 high, `HikaChoiceChip.slot` 52 high with `micro` text, both in the gallery (10 tests). At 130 % «11:30 م – 12:00 ص» takes 3 lines in a row of three (no overflow): the caller may keep «11:30 م» together with a no-break space

## 03 — Formats

- **Layer:** core
- **Goal:** times, days and phones written as drawn (Q17-Q19).
- **Touch:** `lib/core/utils/formatters.dart` (`slotRange(from, to)` · `weekdayAndDate(date)` · `phoneGroups(phone)`) · ARB · its test
- **Do NOT touch:** `formatClock`, `time`, `minuteOfDay`, `dayMonth`
- **Done when:** tests: «10:00 – 10:30 م» · «11:30 م – 12:00 ص» (`to` 0) · «12:00 – 12:30 ص» · «11:30 ص – 12:00 م» · the order of the numbers is right in RTL text · «الخميس 22 أكتوبر» ·
  `0112 345 6789`, read left to right, another length → as it is · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `HikaFormatters.slotRange` (midnight `to` = 0 only, out of 0-1439 throws), `weekdayAndDate` (ARB `weekdayDayAndMonth`), top-level `phoneGroups` (11 digits in an LRI isolate, else as it is) (15 tests)

## 04 — Shared cart parts

- **Layer:** presentation (cart, core; refactor)
- **Goal:** the title and the rows of the bill serve checkout too, one copy.
- **Touch:** move `lib/features/cart/presentation/widgets/cart_section_title.dart` → `lib/core/widgets/section_title.dart` (`SectionTitle`) with its test, and its 3 users ·
  `lib/features/cart/presentation/widgets/cart_bill_card.dart`: create the public `CartBillRows` (the rows and the total, without the card; `showFee`, default `true`; optional
  `feeLaterText`), used by `CartBillCard` · `test/features/cart/presentation/widgets/cart_bill_card_test.dart`
- **Do NOT touch:** the look of the cart, the numbers; other tests change in imports only
- **Done when:** tests: `showFee: false` → no fee row in a full bill, a free one and a `LocalBill` · another `feeLaterText` shows · the bill tests of today pass · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `SectionTitle` in core, `CartBillRows(showFee, feeLaterText)` inside `CartBillFrame` (8 tests). `feeLaterText` stands in for «تحدد بعد اختيار المنطقة» only: priced, free, by phone and offline values stay

## 04b — The cart is priced once

- **Layer:** presentation (cart)
- **Goal:** no pricing while nothing changed (P5). Closes the known issue «leaving the cart with changed prices prices it once more for nothing» (cart 03 fix round).
- **Touch:** `lib/features/cart/presentation/bloc/cart_page_bloc.dart` · `cart_page_bloc_test.dart`, and the counts «one preview per visit» in `app_router_test.dart`
- **Rules:** `CartPageOpened` with the same account, cart, area and balance, and `ready` → no call · only the prices of the cart changed, to the ones in its full bill → no call, the bill stays, the price alerts go
- **Do NOT touch:** what the customer changes, the live fee of the area, and the connection: they price as today · the first pricing of an app run · the pricing after a failure
- **Done when:** tests: opened again → no call, the same bill and statuses · accepted prices → no call, no alert on the next visit · a price that is not the one in the bill, another quantity → one call · another
  account, area, code or balance → one · after offline or failed → one · a checkout tap with a kept bill → `open` · with the real router: cart, another tab, cart → one preview in all · analyze clean · all tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `CartPageOpened` covered when `ready` for the same account, cart and connection; accepted prices → the same bill, alerts dropped, no call (12 tests, 4 router expectations). Outside the list: `cart_page.dart` tells the fee change after the first frame too, as a kept bill emits nothing (1 test). Known issue «cart 03 fix round» trimmed to its offline clause

## 04c — Kept answers

- **Layer:** data (checkout, auth)
- **Goal:** the times are read once, the account phone never (P5, Q31).
- **Touch:** `lib/features/checkout/domain/repositories/checkout_repository.dart` and `usecases/get_checkout_options.dart` (`bool fresh = false`: 07 needs a new answer after `changed`) ·
  `data/repositories/checkout_repository_impl.dart` (the last answer per method and area for 30 minutes, injected clock) · `lib/features/auth/data/data_sources/profile_remote_data_source.dart` (`accountPhone`: the copy on the phone
  first, kept there by the read at app start; the server only when there is no copy, or it says «no profile») · their tests
- **Do NOT touch:** the other data sources and the models, `profileExists`
- **Done when:** tests: same method and area at 29:59 → no call, at 30:00 → one · another area, pickup → its own answer, the first one is still kept · `fresh` → one call, and it replaces the kept one · a failure is never kept, and
  does not remove a kept answer · phone: a copy with a phone → no server read · no copy, or a copy that says «no profile» (just saved in the phone step) → one server read · no copy and
  offline → `NetworkFailure` · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** options kept 30 minutes per `(method, areaId)` with an injected clock, `fresh` skips and replaces, a failure is never kept · `readProfile` reads `Source.cache` first, the server on a miss or «no profile» (17 tests). `fresh` is a required field of the use case record (records have no defaults), the default is on the repository

## 05 — Address form and sheet for checkout

- **Layer:** presentation (address)
- **Goal:** the form opens with an area filled in, the sheet can hide «اختيار المنطقة فقط» (P2, Q9).
- **Touch:** `lib/features/address/presentation/bloc/address_form_{bloc,event}.dart` (`AddressFormStarted.areaId`) · `lib/core/router/app_router.dart` (`/address`: `extra` is an `Address` to
  edit or an `AreaPlace` to start from) · `presentation/widgets/place_sheet.dart` (`offersAreaOnly`, default `true`) · their tests, `app_router_test.dart`
- **Do NOT touch:** the cart, my addresses
- **Done when:** tests: new form with an area → filled, not dirty, no «اخترنا أقرب منطقة», the location does not move it (address/04 M15) · a closed area → its closed text; removed → empty · other
  `extra` as today · `offersAreaOnly: false` → one button, also at the limit · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `AddressFormStarted.areaId` fills a new form (not dirty, no nearest note, the location never moves it; a removed area follows the location as today), `/address` takes an `AreaPlace` as `extra`, `showPlaceSheet(offersAreaOnly:)` (13 tests)

## 06 — `CheckoutBloc`: times and choices

- **Layer:** presentation (bloc)
- **Goal:** what can be chosen and what is chosen (Q3, Q4, Q12, Q14, Q22, Q31).
- **Touch:** create `lib/features/checkout/presentation/bloc/checkout_{bloc,event,state}.dart`: `CheckoutStarted`, the choices, `CheckoutPlaceChanged`, `CheckoutTimesAsked`, `CheckoutOnlineChanged`,
  `CheckoutRetried`, every answer through `settleDraft` · create its test
- **Do NOT touch:** `draft_rules.dart` and the entities of 05
- **Done when:** tests: start delivery and pickup → the right request, loading, then settled · another method or area → loading at once, the old times go, one call; back → the first times again
  · same area, another address → not asked · asked again with the same area → no loading, the old times stay until the answer, a failure changes nothing · the open state, fee type or minutes of the live
  area changed → one call · two quick changes → only the last answer counts · a lost choice → its reason, kept until the
  customer chooses · transfer → cash by itself · first load offline, failed → its state; retry; back online → asks by itself, only when something is missing · known offline → no
  call · closed while a call runs → no error · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `CheckoutBloc` with the Shape's state, `GetCheckoutOptions` through a private `restartable` load, every answer and choice through `settleDraft` (39 tests). `area` in the events is a `DeliveryArea?` (the page maps it) · a changed live area asks with `fresh: true`, also on the way back from pickup · the events of 07 and 08 are not defined yet

## 07 — `CheckoutBloc`: the bill

- **Layer:** presentation (bloc)
- **Goal:** the bill of this method, with no call that the cart already made (Q1, Q25, Q26, Q31, Q32).
- **Touch:** the three bloc files (`PreviewCart`, `LoadLastBill` for pickup only) · the bloc test
- **Rules:** delivery → the `CartBillView` as it comes, never a call · pickup → priced with no area once, and kept for the same cart and balance · no answer → `LoadLastBill` · a `CartBillView` that comes while on pickup is
  kept for the way back
- **Do NOT touch:** the behavior of 06 (its tests pass unchanged) · the cart's blocs
- **Done when:** tests: delivery: ready, loading, offline, failed follow the cart, `PreviewCart` is never called · to pickup → loading, one call; back → the cart's bill at once; pickup again → no call ·
  cart or balance changed → the kept pickup bill is not used · method changed twice → the last answer only · pickup: `NetworkFailure` → `offline` with the last bill, other failure → `failed` · the times answer first, the bill
  first · `billedLines` leaves out sold out, part out, removed · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `CheckoutCartBillChanged`, a second private `restartable` load for the pickup bill (kept per cart and balance), `LoadLastBill` on no answer, `billedLines` as `buildOrderRequest` (20 tests). Assumed: an empty cart on pickup is not priced · `CheckoutRetried` also retries a pickup bill · while pickup prices the first time no saved bill shows

## 08 — `CheckoutBloc`: phone and the button

- **Layer:** presentation (bloc)
- **Goal:** the phone of the order, and what a tap on the button does (Q10, Q20, Q21, Q24, Q25, Q27).
- **Touch:** the three bloc files (`GetAccountPhone`, `CheckoutPhoneAsked`, `CheckoutPhoneChosen`, `CheckoutSlotWithoutPlace`, `CheckoutConfirmTapped` `droppable`) · the bloc test
- **Do NOT touch:** the behavior of 06 and 07 (their tests pass unchanged)
- **Done when:** tests: account phone → the default · a phone chosen before it arrives stays · `NotFoundFailure` → `AccountPhoneNone`, other failure → unknown; asked again after the phone step → known ·
  tap: each block → its outcome, the first one wins, nothing for «every item out» and «by phone and closed» (the button is not there or off) · all good → `confirmed` · busy → nothing · bill or times missing → asks
  again (a delivery bill through the page: `retryCartBill` outcome): still offline → `offline`, other failure → `failed`, arrived → **no** `confirmed` by itself · a `LocalBill` never gives `confirmed` · missing mark set by the tap and by the slot, cleared by a place and by
  pickup · same outcome twice → two states · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `GetAccountPhone` through a private `restartable` load, `CheckoutPhoneChosen`, `CheckoutPhoneAsked`, `CheckoutSlotWithoutPlace`, `CheckoutConfirmTapped` `droppable` with the outcomes (26 tests). Assumed: options null → the tap asks the times first, the blocks come on the next tap · an `AreaPlace` keeps the missing mark · back online does not re-ask the phone

## 09 — Address part

- **Layer:** presentation
- **Goal:** `full`, `firsttime`, `areaonly`, `missing`, `outrange`, `carea` (P2, Q7-Q10).
- **Touch:** create `lib/features/checkout/presentation/widgets/checkout_address_part.dart` (takes `DeliveryPlaceState`, the `place` of the options, `hasSavedAddresses`, `isMissing`, callbacks) · ARB · its test
- **Do NOT touch:** `AddressCard`, core widgets, `DeliveryPlaceBloc`
- **Done when:** tests: each variant, home, work and a typed name with their icons · description cut on one line, read whole · the address is not here yet → area name only · P2 title with and without saved
  addresses · area only: fee, by phone; its button · by phone → the note with the area name (`InlineAlert` neutral) · closed, removed → the alert with its two actions, the card stays · missing → red border
  and line, announced, under both cards · each tap → its callback once · 130 % font at 360 wide, no overflow · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `CheckoutAddressPart(state, placeState, hasSavedAddresses, isMissing, onChange, onAdd, onComplete, onPickup)` with its own title and margins (39 tests). The by phone note shows under a saved address only, an area alone says it in its fee line · `AreaPending` → gray bars · `_Circle`, `_PendingBar` mirror private helpers of `AddressCard` and `CartPlaceRow` (a core extraction is a follow-up)

## 10 — Branch part

- **Layer:** presentation
- **Goal:** where the order is picked up (`pickup`, Q13).
- **Touch:** create `lib/features/checkout/presentation/widgets/checkout_branch_part.dart` · ARB · its test
- **Do NOT touch:** `AppConfig`, `UrlLauncherService`
- **Done when:** tests: name, address, hours, two buttons · hours that end at midnight · no branch → «فرع هيكا», no address, no map · no phone → no call button · no hours → no line · one button fills the width ·
  each tap → its callback once · 130 % font at 360 wide, no overflow · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `CheckoutBranchPart(branch, hours, phone, onOpenMap, onCall)`, 5 ARB keys (14 tests). The map button uses `HikaIcons.pin` (no map glyph in the icons) · a private clock helper writes «12:00 ص» as `_slotClock` does in core (a core exposure is a follow-up)

## 11 — Time part

- **Layer:** presentation
- **Goal:** the time of the order in every state (Q3, Q14; `closed`, `outrange`, `outrangeclosed`, `cinstant`, `cslot`).
- **Touch:** create `lib/features/checkout/presentation/widgets/checkout_time_part.dart` · `checkout_time_skeleton.dart` · ARB · tests mirrored
- **Do NOT touch:** `HikaRadioMark`, `InlineAlert`
- **Done when:** tests: as soon as possible with 45, 20 and no minutes · closed with and without an opening time → off · ended → off, with its alert · slot chosen → day and time as two texts and
  «تغيير», for tonight, today and tomorrow · slot gone → its alert, nothing chosen · by phone: open → one line, no choices; closed → the block with «استلام من الفرع» · loading, failed, offline · title and
  labels for pickup · a tap on a row, on «تغيير» and on an alert → its callback once; on a row that is off → nothing · one radio group for screen readers · 130 % font at 360 wide, no overflow ·
  analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `CheckoutTimePart(method, options, times, choice, onAsap, onSlot, onRetry, onPickup)`, `CheckoutTimeSkeleton`, 18 ARB keys (41 tests). Rows are `HikaRadioMark` in one card, not `HikaRadioCard` · failed and offline use `InlineErrorBlock` · the lost row gets the warning tint

## 12 — Time sheet

- **Layer:** presentation
- **Goal:** page 17 (P3, Q15-Q18).
- **Touch:** create `lib/features/checkout/presentation/widgets/time_sheet.dart` (`Future<TimeSlot?> showTimeSheet(BuildContext context, {required CheckoutBloc bloc})`: full height sheet, the tabs in its
  `header`, the parts by `dayPartOf`, live from the bloc, the pick is local until the button) · ARB · its test
- **Do NOT touch:** the bloc, `hika_bottom_sheet.dart`
- **Done when:** tests: `today`, `selected`, `pickup`, `tomorrow` with 30 slots, `midnight`, `passed`, `none` and each text of P4 · 11:30 ص is the first of «الظهر», an empty part has no title · opens on the day of
  the chosen time, scrolled to it · the button is off until a pick, then returns it, one pop · close, swipe, tap outside, back → `null` · new times while open: pick still there → stays, gone →
  `passed` and the button is off · the area closed while open (no days) → the sheet closes · «عرض فترات الغد» → the second tab · another tab keeps the pick · 360 × 640 at 130 % font: list scrolls, button on the screen · analyze
  clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `showTimeSheet(context, bloc:)` live from the bloc, tabs with sublabels in the header, slot chips by `dayPartOf`, the pick local until «تأكيد الوقت», 14 ARB keys (23 tests). Closed by hand = `AsapClosed(opensAt: null)` with an empty first day · `slotDayDate` not needed (`weekdayAndDate`)

## 13 — Phone part and sheet

- **Layer:** presentation
- **Goal:** the phone of this order (`phonesheet`, `phoneerror`, Q19-Q21).
- **Touch:** create under `lib/features/checkout/presentation/widgets/`: `checkout_phone_part.dart` · `phone_sheet.dart` (`Future<String?> showPhoneSheet(BuildContext context, {String? phone, String?
  accountPhone})`) · ARB · tests mirrored
- **Do NOT touch:** `phone_rules.dart`, the phone step of auth
- **Done when:** tests: number in groups, line for delivery and for pickup · loading → a bar · not known → P4 text and «إضافة» · sheet: filled with the current number, the field has the focus · short,
  «02…», empty → the error, no pop; it goes while typing · Arabic digits → returned as ASCII · «استخدام رقم الحساب» → the account number; hidden without one · keyboard open at 360 × 640: field and «حفظ» on the
  screen · 130 % font, no overflow · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `CheckoutPhonePart(method, accountPhone, phone, onChange, onAdd)`, `showPhoneSheet(context, phone:, accountPhone:)` returns the normalized number, 11 ARB keys (29 tests). The part shows the chosen phone, else the known account phone · the «تغيير» link is a third private copy (address, time, phone): a core extraction is a follow-up

## 14 — Payment part

- **Layer:** presentation
- **Goal:** the open cards of `transfer`, `transferoff`, `outrangepay` (Q3, Q22).
- **Touch:** create `lib/features/checkout/presentation/widgets/checkout_payment_part.dart` · ARB · its test
- **Do NOT touch:** `HikaRadioCard`
- **Done when:** tests: cash, Vodafone Cash, InstaPay in this order, each chosen · only the methods that are on · none → cash alone, no line · line under cash for delivery and pickup · no time, by phone area →
  both off with its reason · loading → two gray cards · times not here (failed, offline) → cash alone · a tap → its callback once; off → nothing · one radio group · 130 % font at 360 wide, no overflow · analyze clean · tests
  pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `CheckoutPaymentPart(method, options, times, payment, transferBlock, onChosen)`, 9 ARB keys (21 tests). Icons `cash`, `mobileWallet`, `transfer` · `methodOff` as the block → no reason line, the shown cards stay on

## 15 — Summary and button

- **Layer:** presentation
- **Goal:** what is paid for, and the fixed button (P1, Q23, Q24, Q26, Q28).
- **Touch:** create under `lib/features/checkout/presentation/widgets/`: `checkout_summary.dart` (items row that opens, `CartBillRows`, points, «تعديل السلة») · `checkout_footer.dart` · ARB · tests mirrored
- **Do NOT touch:** `CartBillRows`, `HikaButton`, `lineDetails`, `lineChoicesText`
- **Done when:** tests: numbers of the design: delivery 403, pickup 378 with no fee row, by phone 378 · points after delivery and after pickup, none → no line · count 1, 2, 3, 11 · closed → open → closed, with its state
  for screen readers, reduced motion · rows: quantity, name, choices, unit price × quantity at the billed price, a meal, menu not here yet → no choices · sold out line not listed, not counted · loading
  → bars · `LocalBill` · failed → the box with its retry · every item out → the alert alone, the button goes back to the cart · button: cash, transfer, spinner, off · 130 % font at 360 wide, no overflow ·
  analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `CheckoutSummary(lines, bill, pricing, method, hasPlace, menu, isAllOut, onRetry, onEditCart)`, `CheckoutFooter(kind, total, isBusy, isEnabled, onTap)`, 9 ARB keys (38 tests). The button carries the total as drawn · reduced motion shows the lines with no `AnimatedSize` · loading reuses `CartBillSkeleton` · `checkoutItems` is the same text as `menuItemsCount`

## 16 — The page

- **Layer:** presentation
- **Goal:** the parts as one page, with its sheets and scrolls (Q8-Q11, Q15, Q27).
- **Touch:** create `lib/features/checkout/presentation/pages/checkout_page.dart` (`HikaAppBar`, method switch, the parts, the footer · listens to `DeliveryPlaceBloc`, `CartPageBloc`, `ConnectivityBloc` and sends what they say · fee snackbar of the cart, then `CartFeeChangeSeen` · a retry of the delivery bill →
  `CartPageRetried` ·
  app back (`onShow`) → `CheckoutTimesAsked` · opens `showPlaceSheet`, `/address`, `showTimeSheet`, `showPhoneSheet`, map, call · outcomes: scroll to the card, open, snackbar) · ARB · its test
- **Do NOT touch:** the blocs and the widgets of 06-15 (a bug found → its own commit, say so in `Result:`)
- **Done when:** tests: every variant of the design list, at its scroll · switch to pickup and back → the address is there · place sheet: pick → `DeliveryPlaceChosen`, add → `/address`; only an area → `/address` with it; saved
  addresses and no place → the sheet · saved in the form → the card, new times, new bill · «وقت محدد» with no area → the mark, on the screen · time sheet → chosen; closed → unchanged; opening it sends `CheckoutTimesAsked` once · another area → one `previewCart` for the cart and the page together · fee changed → one snackbar, not again in the cart · each
  outcome · «تعديل السلة» → the cart · map and call that fail → snackbars · page closed with a sheet open → no error · offline snackbar, its retry after the page is closed does nothing · 360 × 640 at 130 % font, no overflow ·
  analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `CheckoutPage(launcher, onConfirmed, onPhoneStep)` reads `CheckoutBloc` and `CartMenuBloc` from the route and the global blocs from the context, `cartBillViewOf` and `liveAreaOf` for the start values, 3 ARB keys (73 tests). `AccountPhoneNone` → `onPhoneStep` then `CheckoutPhoneAsked`, else the sheet · «تعديل السلة» pops · a `failed` outcome says `checkoutTimesFailed` when the times failed, else `cartPriceErrorTitle`

## 17 — Account and wiring

- **Layer:** wiring
- **Goal:** the real page at `/checkout`, safe when the account changes (Q1, Q5, Q6, Q21, Q29).
- **Touch:** `lib/core/router/app_router.dart`, `app_routes.dart` (`/checkout` with `?method=pickup`, its own `CartMenuBloc` for names, start values from `CartPageBloc`, `DeliveryPlaceBloc`; empty cart or not signed in → home ·
  temporary `/checkout/confirm`, `PlaceholderTabPage`) · `lib/core/di/injection.dart` (`CheckoutBloc`, `registerFactory`) · `lib/features/auth/presentation/account_gate.dart` (`openPhoneStep`, behind the same double tap guard) ·
  `checkout_page.dart` (account rules) · `cart_page.dart` (a second tap in the same frame opens one page: known issue cart 03 nit 3) · their tests, `app_router_test.dart`, `injection_test.dart`
- **Rules:** while there is no account, or another one, nothing reaches the bloc · same account back → `CartPageOpened` for its bill, then place and times again · going home waits until the page is the top one: nothing may `go()` over Auth or Phone (known
  issue, auth 08 #2)
- **Do NOT touch:** `AuthBloc`, `ShellPage`, the other routes
- **Done when:** tests with the real router: cart → checkout with the bill at once: one `checkoutOptions`, no `previewCart` · pickup, back, pickup → one more of each · closed and opened again → none,
  as the table of calls · from «استلام من الفرع» → pickup · empty cart, guest → home · session lost → the page and its choices stay; same account → goes on;
  another one → home after Auth closes; sheet dismissed, then the button → Auth · no profile → the phone step, saved → the number; back (signs out) → home · confirm → the temporary page, back → checkout · two taps in the cart →
  one page · leaving the cart accepts its prices → the bill stays · analyze clean · all tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `/checkout` with `?method=pickup` and its `CartMenuBloc` + `CheckoutBloc`, `/checkout/confirm` placeholder, `CheckoutBloc` in `get_it`, `openPhoneStep` in the account gate, the account rules in the page (`own | away | gone`, home only when the page is current), one checkout page per cart tap (35 tests). Known issue cart 03 nit 3 closed · taps while the session is lost still change the draft, only the other blocs and the button are gated

## 18 — Phone run

- **Layer:** check
- **Goal:** the page on a real phone against `hika-dev`. No order is sent.
- **Before it:** Claude checks that `config/app` on `hika-dev` has the branch, the pickup time and both transfer methods (made-up values are enough)
- **Steps (check list for the user):**
  - cart → «إتمام الطلب» → the page opens with the same total at once · «3 أصناف» → the items
  - «تغيير» address → another one → its minutes and fee · «إضافة عنوان جديد» → back with it chosen
  - an area only in the cart → «إكمال العنوان» → the form has the area · delete every address → «تأكيد الطلب» → the red card · «وقت محدد» with no area
  - time sheet: today, tomorrow, confirm, «تغيير», close without choosing · a time too close for a transfer → the gray cards
  - pickup → 20 minutes, no fee, map, call → back to delivery → the address is still there
  - phone → a wrong number, another number, the account number
  - قرية د → the note, no time, cash only · Vodafone Cash → the button says «متابعة إلى التحويل»
  - airplane mode: change the method → the button → snackbar → back online by itself
  - Claude closes the restaurant by hand on `hika-dev` → tomorrow only, قرية د cannot be sent · closes an area → its alert · marks every item of the cart sold out → «العودة إلى السلة»; then puts all of it back
  - leave the app 5 minutes with the time sheet open and come back · biggest font · TalkBack on the time and payment parts
  - if it is easy: the app between 2:15 ص and 2:30 ص, and after midnight («الليلة» and «اليوم»)
- **Do NOT touch:** prod
- **Done when:** the user says «تمام»
- **Model:** Opus
- **Owner:** Shared
- **Status:** done
- **Result:** user's «تمام» (2026-12-22, RMX2001, `hika-dev`): every step passed. Not run: TalkBack (user skipped), a slot too close for a transfer (the
  restaurant was closed, every slot far), after midnight. New user decision for Prep: take by phone orders while closed (`build.md`)

---

**Review (2026-12-22):** `@code-reviewer` opus: 1 major, 5 minor, 3 nits → fix round: the offline delivery tap says it, the snackbar retry asks for the account, a pickup tap with no server bill says `failed`, an outcome for an old request is dropped (6 tests). Minor 5-6 and the nits → `known-issues.md`

**Order:** 01 → 02 → … → 17 → `@code-reviewer` opus → PR → 18 (phone run) → «تمام» → merge. No `hika-dev` deploy (no backend change). 20 tasks (breakdown said 15: the core
widgets, the shared cart parts, the kept answers and the form with an area got their own tasks).

**For 07:** `confirmed` becomes the sending, `/checkout/confirm` goes · the alerts of 09, 11 and 15 serve `carea`, `cinstant`, `cslot` and `callout`, 07 adds the yellow row behind the changed line and the rest of `C*` · after `changed`
the new bill goes into the bloc with no pricing call, the times are asked again with `fresh` (02) · a full bill that was kept from before can be confirmed once the connection is back: the server compares it.
**For 08:** the method is in the draft, the button label is done · `openPhoneStep` and `AccountPhone` for «استخدام رقمي».
**For E10:** changing the account phone must also refresh the copy on the phone (04c).
**For E11:** the real branch address, phone and map link on prod.
