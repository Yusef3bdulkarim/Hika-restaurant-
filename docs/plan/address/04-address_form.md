# Address / 04 — Address form

_Status: **approved** · 2026-12-19 · P1, P2 = (a), P3 texts · assumptions M1-M22 and `geolocator` confirmed (user)._

- **Goal:** a signed-in customer adds an address or edits a saved one: area, description, name, and the phone's location
  when they want to share it. The saved address becomes the delivery place of the cart.
- **Branch:** `feat/address-form` (from `develop`)
- **API:** callable `saveAddress` through `SaveAddress` (02) · live `delivery_areas` and `users/{uid}/addresses` (02) · no new call
- **Design:** `M2-07C-Address*` (19 variants)
- **New package:** `geolocator` ^14.2.0 (baseflow.com, latest stable on 2026-12-19, Dart ≥ 3.12, Flutter ≥ 3.44, compileSdk 36
  and AGP ≥ 8.9.1: the project has 3.13.5, 3.47, 36 and 9.1.0). In the architecture since discovery. Approved
  with this plan (user)
- **Out of scope:** «التوصيل إلى» sheet, my addresses, delete, «تراجع», the real ways into this page (05) · the address in checkout
  (E7) · a map · any `functions/` or Rules change
- **Decision points for the user:** resolved (P1-P3)
- **Starts after:** `address/02` and `address/03` are merged

## Decisions (user, 2026-12-19: P1, P2 = (a), P3 texts as listed)

- **P1 How the form opens until 05 is built.** Its two real ways in, «التوصيل إلى» and my addresses, come in 05, but the
  location needs a try on a real phone now.
  (a) two temporary buttons in the account tab, dev build only: new address, edit the last saved one. 05 removes them ·
  (b) no phone run here, 04 and 05 are tried together after 05. **My pick: (a)**: the location is the risky part, and a
  problem found now is cheaper
- **P2 The color of «الوصف يحتاج إلى تفاصيل أكثر ليصل المندوب».** The design draws it in orange, as the far warning. But it stops
  the save, and the far warning does not.
  (a) red like the other errors: red = fix it to save, orange = only a warning · (b) orange, as drawn. **My pick: (a)**
- **P3 Texts the design does not have.** **My pick:**

  | Case | Text |
  |---|---|
  | «آخر» chosen, no name typed | «اكتب اسم العنوان» |
  | the area of the address is closed (text of page 27) | «التوصيل إلى هذه المنطقة غير متاح الآن» |
  | the server says there are already 5 (text of page 27), snackbar | «الحد الأقصى 5 عناوين ويمكن حذف عنوان قديم لإضافة جديد» |
  | the phone settings did not open, snackbar | «تعذر فتح الإعدادات» |
  | screen readers: «تحديث» · «إزالة» | «تحديث الموقع» · «إزالة الموقع» |
  | reason in the iOS permission alert | «يساعد المندوب على الوصول إليك ويحفظ الموقع مع العنوان فقط» |

## Assumptions (user confirmed, 2026-12-19)

**Form**
- M1 The app's fields as built (cart/04 P4): the label is inside the field and floats, the example shows once the field has the
  focus, the description shows its counter up to 200. The design draws the labels above
- M2 «البيت» and «العمل» are hidden when another address has them (review A2). When only «آخر» is left, it is chosen by itself
  and its field is open. The text typed in «آخر» stays when the customer goes to another name and back
- M3 Nothing is checked while typing. Errors come on save, each one goes when its field changes, and the page scrolls to
  the first
- M4 While the keyboard is open it covers the save button, as in the cart. A tap outside or a scroll closes the keyboard
- M5 While saving, the form is locked and back does nothing, as on the phone number page
- M6 No message after a good save: the page closes, and the cart row (later the list too) shows the address
- M7 Back asks «الخروج بدون حفظ» only when something differs from how the form opened. Back while the question is open = stay

**Area**
- M8 An edited address in a closed area keeps it and can be saved (A10): the closed text takes the place of the fee and time. An
  area removed by the admin → the field is empty and needs a new one
- M9 A by phone area shows its note, no fee and no time. Note and far warning can show together
- M10 «منطقتي غير موجودة» from here offers the call and «الرجوع إلى المناطق» only (D3)

**Location**
- M11 The first tap opens the system alert. Refused, but it can be asked again → the button stays, with no message. Refused for
  good → the note with «تفعيل الموقع من الإعدادات»
- M12 Location service off: Android shows its own «turn on» window over the app, one tap. Refused, or on iOS → our note with
  «تشغيل الموقع», which opens the settings
- M13 «تفعيل الموقع الدقيق», «تشغيل الموقع» and «تفعيل الموقع من الإعدادات» open the phone settings (A12). Coming back reads the
  location by itself, never with a new alert. Still not allowed → the note stays
- M14 The app waits for a point within 100 m, 15 seconds at most (A11), not the first rough one. With the Android window of M12
  the limit is 60 seconds
- M15 The nearest area is filled only when no area is chosen (A5). An area filled by the app follows «تحديث»; one chosen by the
  customer never moves
- M16 «إزالة» removes the location only. The area stays, its line «اخترنا أقرب منطقة» goes
- M17 A failed «تحديث» never loses the old location: the card stays and the note shows under it
- M18 Save while the location is being read waits for it (needed for «إضافة الموقع» then save at once). Found → saved with it. Not
  found → nothing is saved, the note shows, and a second tap saves without it

**Save**
- M19 One id per form (H11): «إعادة المحاولة» never makes a second address
- M20 A new address always becomes the delivery place (F2). An edited one only when it already was
- M21 Areas not loaded yet → the save ends with the offline or the error snackbar, it never says «اختر المنطقة» for an area that is
  chosen
- M22 Only a signed-in customer opens the page. Its callers ask for the account first; opened any other way → home

## Texts (ARB, `app_ar.arb` + `app_en.arb` + `flutter gen-l10n` in the task that uses them)

`addressNew` عنوان جديد · `addressEdit` تعديل العنوان · `addressSave` حفظ العنوان · `addressSaveEdit` حفظ التعديل · `addressSaving` جار
الحفظ · `addressLocate` أنا في هذا العنوان الآن · `addressLocating` جار تحديد الموقع · `addressLocateReason` يساعد المندوب على الوصول إليك ·
`addressLocatePrivacy` يحفظ الموقع مع العنوان فقط · `addressLocated` تم تحديد الموقع · `addressLocationUpdate` تحديث ·
`addressLocationRemove` إزالة · `addressLocationUpdateLabel`, `addressLocationRemoveLabel` (P3) · `addressDenied` إذن الموقع غير مفعل ·
`addressDeniedMessage` الوصف وحده كاف · `addressDeniedAction` تفعيل الموقع من الإعدادات · `addressApprox` الموقع تقريبي ولا يكفي ليصل المندوب ·
`addressApproxAction` تفعيل الموقع الدقيق · `addressGpsOff` خدمة الموقع مغلقة على الهاتف · `addressGpsOffAction` تشغيل الموقع ·
`addressLocateFailed` تعذر تحديد الموقع · `addressLocateFailedMessage` الوصف كاف وسيتصل المندوب عند الحاجة · `settingsOpenFailed` (P3) ·
`addressArea` المنطقة · `addressMinutes` «حوالي 45 دقيقة» (plural: «حوالي دقيقة», «حوالي دقيقتين», 3-10 «دقائق») · `addressAreaFilled` اخترنا أقرب
منطقة لموقعك ويمكن تغييرها · `addressAreaByPhone` «رسوم التوصيل إلى [قرية د] يحددها المطعم عند التواصل والدفع نقدا فقط» ·
`addressAreaClosed` (P3) · `addressFar` «الموقع بعيد عن [منطقة أ]» · `addressFarMessage` تأكد من المنطقة أو الموقع · `addressAreaMissing` اختر
المنطقة · `addressDescription` وصف المكان · `addressDescriptionExample` بجوار مسجد النور والبوابة الخضراء · `addressDescriptionHint` اكتب
علامة مميزة قريبة وأي ملاحظة للمندوب · `addressDescriptionMissing` اكتب وصف المكان · `addressDescriptionShort` الوصف يحتاج إلى تفاصيل أكثر
ليصل المندوب · `addressName` اسم العنوان · `addressOther` آخر · `addressNameExample` بيت العائلة · `addressNameMissing` اختر اسم العنوان ·
`addressNameEmpty` (P3) · `addressNameTaken` هذا الاسم مستخدم لعنوان آخر · `addressSaveFailed` تعذر حفظ العنوان · `addressLimit` (P3, with the
number, plural) · `addressLeaveTitle` الخروج بدون حفظ · `addressLeaveMessage` لن تحفظ البيانات المكتوبة · `addressLeaveStay` متابعة الكتابة ·
`addressLeaveExit` خروج
Reused: `addressHome`, `addressWork`, `cartPlaceFee`, `offlineTitle`, `retry`, `callOpenFailed`.

## Shape

```
domain
sealed LocationReading    LocationFound(location) · LocationApproximate · LocationServiceOff · LocationDenied
                          LocationDeniedForever                (no point in time, or any error → ApiFailure)
enum LocationSettingsPage app · service
LocationRepository        locate({required bool ask}) → ApiResult<LocationReading>
                          openSettings(LocationSettingsPage) → ApiResult<void>

presentation
enum AddressLabelChoice   home · work · other
enum LocationNote         denied · approximate · serviceOff · failed
AddressFormState          isEdit · location? · isLocating · note? · areaId? · isAreaFilled · areas (null = not here yet)
                          addresses · description · labelChoice? · otherName · errors: AddressErrors · isSaving
                          outcome: ({AddressFormOutcome kind, int seq})?
                          getters: area · isFar · offeredLabels · label · isDirty
enum AddressFormOutcome   invalid (scroll to the first error) · notLocated (scroll to the note) · offline · failed
                          limit · settingsFailed · saved
```

Only the data source of task 02 imports `geolocator`.

---

## 01 — Location contract

- **Layer:** domain
- **Goal:** what the form can ask about the phone's location.
- **Touch:** create under `lib/features/address/domain/`: `entities/location_reading.dart` (`LocationReading`,
  `LocationSettingsPage`) · `repositories/location_repository.dart` · `usecases/read_location.dart` ·
  `usecases/open_location_settings.dart` · tests mirrored
- **Do NOT touch:** the files of 02
- **Done when:** tests: equality per type · each use case passes its argument, the result and the failure through · no
  `package:flutter` import · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** no deviations. `ReadLocation` takes a record: `readLocation((ask: true))`. 13 new tests.

## 02 — Phone location

- **Layer:** data + platform config
- **Goal:** read one good point, with a typed answer for every other case (M11-M14).
- **Touch:**
  - `pubspec.yaml`, `pubspec.lock` (`geolocator`) · `android/app/src/main/AndroidManifest.xml` (`ACCESS_FINE_LOCATION`,
    `ACCESS_COARSE_LOCATION`, nothing for the background) · `ios/Runner/Info.plist` (`NSLocationWhenInUseUsageDescription`, P3)
  - create under `lib/features/address/data/`: `data_sources/location_data_source.dart` (takes `GeolocatorPlatform` and
    `TargetPlatform`) · `repositories/location_repository_impl.dart` · tests mirrored
- **How it reads:**
  1. iOS with the service off → `LocationServiceOff`. Android goes on: the package shows the system window by itself (phones
     without Google services have no window and answer «service off»)
  2. `checkPermission`; denied → with `ask`: `requestPermission`, else `LocationDenied`. `checkPermission` on Android never says
     «for good», only `requestPermission` does
  3. `getLocationAccuracy` is `reduced` → `LocationApproximate`
  4. `getPositionStream` (best accuracy, every second on Android) → the first point with `accuracy` ≤ 100, then the
     stream is cancelled. Limit 15 s, or 60 s when the Android service was off at the start
  5. `LocationServiceDisabledException` → the service is checked again: off → `LocationServiceOff`, on → failure (the customer
     refused Google's «better accuracy» window, so «خدمة الموقع مغلقة» would be wrong)
  - `requestPermission` may never answer on Android when the alert is cut off (read in the package source): 2 minutes, then
    one `checkPermission`
  - iOS may give an old saved point first: one older than a minute is skipped. Not on Android, where a wrong phone clock
    would refuse every point. Check in the package and Google docs that Android 12 and older cannot give an old point
    here; if they can, say so in `Result:` with the fix
- **Do NOT touch:** Gradle files, the domain. No location, accuracy or error text in a log
- **Done when:** tests with a mocked `GeolocatorPlatform`: every line above · 500 m then 40 m → found with the second · only
  rough points → failure at 15 s, stream cancelled (`fake_async`) · `isLocationServiceEnabled` throws → handled as off ·
  permission taken away in the middle → `LocationDenied` · each settings page opens its own, `false` or an exception →
  `LaunchFailure` · the merged Android manifest has no background and no foreground service permission · the dev build
  compiles · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** the Android and iOS packages of `geolocator` in place of the whole one (user: no Linux part, it clashes with `connectivity_plus`). No old point on Android 11 and newer (package, Play Services and AOSP source), the 1 s interval is needed for it. iOS gives one exception for everything taken away while reading: service and permission are checked again. For 12: an Android alert closed with no answer may read as «for good». 43 new tests.

## 03 — Small core additions

- **Layer:** presentation (core)
- **Goal:** the four things the form needs from the shared widgets.
- **Touch:** `lib/core/widgets/`: `hika_multiline_field.dart` (`hintText`, as in `HikaTextField`) · `hika_toggle_chip.dart`
  (`exclusive`, default `false`: read as a pick-one option, same look) · `hika_button.dart` (`loadingLabel` on primary and
  secondary: spinner with a text next to it; without it as today) · `hika_dialog.dart` (`backResult`, default `false`: what
  system back returns) · their tests
- **Do NOT touch:** the look and the existing tests, the callers
- **Done when:** tests: the hint shows only with the focus on an empty field · exclusive chip is a radio for screen readers ·
  `loadingLabel` is shown and read, taps ignored, 130 % font no overflow · back returns `backResult`, the two buttons as
  today · the old tests pass unchanged · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** no deviations. The spinner next to a text is 20 (drawn 20 in `saving`, 22 in `locating`), its track keeps the opacity of the app. While loading `onPressed` stays set, or the button takes the disabled colors. The hint is one line. 16 new tests.

## 04 — `AddressFormBloc`: the fields

- **Layer:** presentation (bloc)
- **Goal:** what the customer chose and typed, with the live areas and addresses (M2, M3, M7, M8).
- **Touch:** create `lib/features/address/presentation/bloc/address_form_{bloc,event,state}.dart`: `AddressFormStarted({uid,
  address?})` (id of the address, or one `NewAddressId`; watches the areas and the addresses) ·
  `AddressAreaPicked(areaId)` · `AddressDescriptionChanged(text)` · `AddressLabelChosen(choice)` ·
  `AddressOtherNameChanged(text)` · create its test
- **Do NOT touch:** `AreasBloc`, `DeliveryPlaceBloc`, the domain of 02
- **Done when:** tests: new → empty, not dirty · edit → filled for each label, not dirty · each field changed → dirty, back to
  the old value → not dirty · home saved → not offered; editing the home address → offered · both saved → «آخر» chosen by
  itself, not dirty · a chosen name stays offered when the list comes later with the same one · typed name kept across a
  switch · a field change clears its own error only · live change of the area → new fee · area closed in an edit → kept ·
  area removed → `area` is null · list failures → the form still works · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** two more state fields: `addressId` (the one id of the form) and `opened` (what `isDirty` compares with). A name is offered by the rule of the save, so a typed «البيت» hides the fixed one too. «آخر» chosen by itself stays if a later list frees another name. 42 new tests.

## 05 — `AddressFormBloc`: the location

- **Layer:** presentation (bloc)
- **Goal:** every answer of the phone, the nearest area and the far warning (M11, M13, M15-M17).
- **Touch:** the three bloc files: `AddressLocateTapped` · `AddressLocationRemoved` · `AddressSettingsTapped` (the page comes from
  the note) · `AddressResumed` (reads with `ask: false`, only when the note is denied, approximate or service off, never
  while locating) · one droppable handler for tap and resume · the bloc test
- **Do NOT touch:** the behavior of 04 (its tests pass unchanged)
- **Done when:** tests: tap → locating → found, no note · denied once → idle, no note · each other answer → its note · retry clears
  the note · found with no area → nearest filled; nearest closed or too far → empty; areas come later → filled then · area
  chosen before → kept · filled, then «تحديث» elsewhere → follows; then picked by hand → kept · «إزالة» → no location, area
  stays, its line goes · far and not far, also right after an edit opens, and after another area is picked · failed
  «تحديث» → old location and note · resume: allowed → locating → found; still denied → same note; no note, or failed → no
  call · two taps → one read · settings failure → outcome · closed while reading → no error · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** «إزالة» while «تحديث» runs ends the reading · an area the app filled stays after «إزالة» and no longer moves · a new point with no near open area empties an area the app filled · a resume whose answer is «can ask again» keeps the note only when it was the denied one. The data source no longer opens the Android «turn on» window on a resume (M13, its own commit). 55 new tests.

## 06 — `AddressFormBloc`: save

- **Layer:** presentation (bloc)
- **Goal:** check, wait for the location, save, and say what happened (M18, M19, M21).
- **Touch:** the three bloc files: `AddressSaveTapped` (`droppable`) · the bloc test
- **Rules:** `checkAddress` first; any error → shown, outcome `invalid`, no call. While locating: the errors of the description and
  the name show at once; «no area» waits, since the reading may fill it; then the check runs again. `ValidationFailure`:
  `description` → short · `name` invalid → empty, taken → taken · `area` missing / closed → the area error ·
  `addresses: limit` → `limit` · `NetworkFailure` → `offline` · anything else, `profile` too → `failed`
- **Do NOT touch:** the behavior of 04 and 05 (their tests pass unchanged)
- **Done when:** tests: empty form → three errors · short · taken · exact draft for home, work, other, with and without a
  location, new and edit · every failure above · same id on every retry · same failure twice → two outcomes · changes are
  ignored while saving · saved while locating: found → in the draft, area filled by it → saved; not found → `notLocated`,
  no call, the second tap saves without it · refresh not found while saving → `notLocated`, the old one kept · areas not
  here: offline → `offline`, other failure → `failed`, no call · two taps → one call · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** the bloc also takes `StartAreasSync`: a save with no areas starts their listener again, or the retry could never work · an edit that stays in its closed area is sent also before the saved addresses are here, the server decides (M8) · no areas and no reason yet → `failed` · refused once while saving → `notLocated` with no note. 73 new tests.

## 07 — Location block

- **Layer:** presentation
- **Goal:** part 1 of the form: `empty`, `locating`, found, `denied`, `approx`, `gpsoff`, `failed`.
- **Touch:** create `lib/features/address/presentation/widgets/address_location_block.dart` (button with its two lines · found card ·
  `InlineAlert` neutral per note) · ARB · its test
- **Do NOT touch:** core widgets
- **Done when:** tests: each variant with its texts and action · note in place of the button; with a location, under the card (M17) ·
  each tap calls its own callback once · «تحديث» and «إزالة» read with «الموقع» · the note is announced · 360 wide at 130 %, no
  overflow · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** design answers of the user: `pin_off` icon added to core as drawn, the approximate note orange, the button icon as the app draws it. While «تحديث» runs the busy button takes the place of the card (not drawn). Alert text and the privacy line use the tokens of the app. 41 new tests.

## 08 — Area field

- **Layer:** presentation
- **Goal:** part 2: the field with what the area means (M8, M9).
- **Touch:** create under `lib/features/address/presentation/widgets/`: `address_area_field.dart` (`HikaDropdownField`, then fee and
  time, or the by phone note, or the closed text; then the «nearest» line or the far warning) · `field_note_line.dart` (16
  icon and text, info or warning) · ARB · tests mirrored
- **Do NOT touch:** `HikaDropdownField`, `HikaFieldFrame`
- **Done when:** tests: `empty`, `filled`, `outrange`, `far`, `missing` · fee and time are two texts · minutes 1, 2, 5, 45 · by phone and far
  together · closed → no fee · far takes the place of the «nearest» line · error → red field, the lines go · far is announced ·
  long area name, 360 wide at 130 %, no overflow · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** a removed area reads «اختر المنطقة». Not drawn, for the phone run: a closed area is one orange line as in `AreaRow`; while the areas are not here the field of an edit looks empty with no error. The label floats inside the field (M1), so «اختيار المنطقة» is not shown. 32 new tests.

## 09 — Name field

- **Layer:** presentation
- **Goal:** part 4: the three names and the field of «آخر» (M2).
- **Touch:** create `lib/features/address/presentation/widgets/address_name_field.dart` (title, `HikaToggleChip` exclusive in a `Wrap`,
  `HikaTextField` up to 20 characters, error under the chips or under the field) · ARB · its test
- **Do NOT touch:** core widgets
- **Done when:** tests: `empty`, `filled`, `othername`, `nametaken`, `missing` · only the offered names show · «آخر» opens the field, another name
  closes it · «not chosen», and «taken» for home or work, under the chips; «empty» and «taken» of a typed name under the field ·
  20 characters at most · title is the group's name for screen readers · 360 wide at 130 %, no overflow · analyze clean ·
  tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** the page owns the controller of the typed name. 20 is counted in UTF-16 units as on the server (formatter in the widget). The error under the names uses `HikaFieldFrame`. Chips as the app draws them (check mark, padding 14). «اسم العنوان» shows twice with «آخر»: title and floating label (M1), for the phone run. 39 new tests.

## 10 — The page

- **Layer:** presentation
- **Goal:** the whole form, new and edit (P2, M1, M3-M7, M10, M20).
- **Touch:** create `lib/features/address/presentation/pages/address_form_page.dart` (`HikaAppBar`, the four parts in one scroll, the fixed
  save button · `AppLifecycleListener` → `AddressResumed` · `PopScope` and the leave dialog: «متابعة الكتابة» is the main button,
  `backResult: true` · `showAreaPicker(offersPickup: false)`, call → `dialPhone` · outcomes: scroll, snackbars, saved →
  `DeliveryPlaceChosen(AddressPlace(id, areaId))` per M20, then pops `true`) · ARB · its test
- **Do NOT touch:** the bloc and the widgets of 03-09 (a bug found → its own commit, say so in `Result:`)
- **Done when:** tests: every variant of the design · title and button for new and edit · save on an empty form at 360 × 640 → the
  first error is on the screen; not found → the note is on the screen · offline and error → snackbar with «إعادة المحاولة», the
  form keeps its text; the retry saves; a retry after the page closed does nothing · limit text with the config number,
  no number in the config → «تعذر حفظ العنوان» · new → place chosen; edited current → chosen; edited other → not · back: clean →
  closes; dirty → asks; stay, exit, back on the question → stays; saving → nothing · system back and the arrow act the same
  · resume → one event · picker returns an area, call, nothing · page closed with the picker open → no error · keyboard open:
  the field being typed in is visible · screen reader order: location, area, description, name, save · 130 % font at 360
  wide, no overflow · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** no deviations. The page takes its `uid` and checks it with `AuthBloc` before it sends the place. The limit message has no retry (same end). A sheet over the page closes with it after a save. While the keyboard opens the whole description stays visible. Differences from the drawing are of core (dialog text at the start, snackbar 8 over the bar). For 12: closing the Android alert is also a resume, the note may blink once. 86 new tests.

## 11 — Wiring

- **Layer:** wiring
- **Goal:** the form opens with everything it needs (P1, M22).
- **Touch:** `lib/core/router/app_routes.dart`, `app_router.dart` (`/address`, pushed over the shell; `extra` is the `Address` to edit,
  none = new; the two blocs `AddressFormBloc`, `AreasBloc`; not signed in → home) · `lib/core/di/injection.dart` (data source,
  repository, use cases lazy; the bloc `registerFactory`) · P1: create `lib/core/dev/address_form_entry.dart`, shown by the
  account route in dev only · `injection_test.dart`, `app_router_test.dart`
- **Do NOT touch:** the cart, the other routes
- **Done when:** tests: everything resolves, a new form bloc each time · new and edit open over the bottom nav · signed out → home ·
  another type in `extra` → a new address, no crash · the dev buttons exist in dev, not in prod, and ask for the account
  first · with the real router: save → back on the page below, with the new place in `DeliveryPlaceBloc` · analyze clean · all tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** no deviations. Signed out → home by the page of the route, not a `redirect` (a redirected `push` would put a second home over the tab). The uid is read once, so the form stays when the account is lost. The dev texts are plain English. 25 new tests, dev APK builds.

## 12 — Phone run

- **Layer:** check
- **Goal:** the form and the location on a real Android phone against `hika-dev`.
- **Before it:** the user sends a public point near them (a square or a mosque, not a house). Claude runs
  `npm run seed:areas -- --center="<lat>,<lng>" --dev` with it, writes it in no file, and seeds again with no `--center` after the
  run
- **Steps (check list for the user), account tab → the dev buttons:**
  - new address → «حفظ العنوان» on the empty form → three errors · «عند البنك» → the description error
  - «أنا في هذا العنوان الآن» → refuse → the button stays · again → refuse → the note → settings → allow → back → found by itself
  - the nearest area is filled → change it to a far one → the warning → save works · «إزالة» · «تحديث»
  - allow the approximate location only → its note → the settings → precise → back → found
  - location off from the phone → the tap shows the system window · refuse → the note
  - inside the house, away from a window: found, or the failed note within 15 seconds
  - قرية د → the by phone note · «منطقتي غير موجودة» → call and back, no pickup
  - «آخر» with «بيت العائلة» → saved → the cart row says it, with its fee · a second «بيت العائلة» → the name error
  - save home and work → a third address shows «آخر» only
  - edit the last one → title, button, data · change something → back → the question · change nothing → back closes
  - airplane mode → save → snackbar → back online → «إعادة المحاولة» → one address, not two · biggest font · TalkBack on the form
- **iOS:** not run (no Mac), known and accepted (A13)
- **Do NOT touch:** prod
- **Done when:** the user says «تمام»
- **Model:** Opus
- **Owner:** Shared
- **Status:** done
- **Result:** the user okayed the phone run (Android 11, 2026-12-20). One change asked: the example of the description is «بجوار البنك الزراعي». Not tried: approximate location (Android 12 and newer), iOS.

---

**Order:** 01 → 02 → … → 11 → `@code-reviewer` opus → PR → 12 (phone run) → «تمام» → merge. No `hika-dev` deploy (no backend
change). 12 tasks (breakdown said 14).

**Needed from the user before 12:** a public point near them.

**For 05:** open with `requireAccount`, then `push('/address')`, with the `Address` in `extra` to edit · pops `true` after a save ·
«إضافة الموقع» opens the same edit page · remove `address_form_entry.dart` · at the limit the entry is disabled there, the form
only has the server's answer.
**For E7:** `M5-16-FirstTime` uses the parts of 07-09 and the same bloc.
**For E11:** location in the Play data safety form and the App Store privacy answers (precise location, saved with the account) ·
iOS run of every location state.
