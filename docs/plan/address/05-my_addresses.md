# Address / 05 — My addresses

_Status: **approved** · 2026-12-19 · P1 = (b), P2 = (a), P3 texts · assumptions N1-N22 confirmed (user)._

- **Goal:** the customer sees the saved addresses, picks where the order goes from the cart or from the account tab, and
  edits, deletes and brings back an address. Last part of E6.
- **Branch:** `feat/my-addresses` (from `develop`)
- **API:** live `users/{uid}/addresses` and `delivery_areas` · callables `deleteAddress`, and `saveAddress` for «تراجع»
  (all in the app since 02) · no new call
- **Design:** `M7-27-*` (9 variants) · `M5-15-Place*` (4) · the row of `M7-26-Account`
- **Out of scope:** the form (04) · the rest of the account tab, deleting the account (E10) · the address in checkout (E7) ·
  any `functions/` or Rules change · new packages (none needed)
- **Decision points for the user:** resolved (P1-P3)
- **Starts after:** `address/04` is merged

## Decisions (user, 2026-12-19: P1 = (b), P2 = (a), P3 texts as listed)

- **P1 While an address is being deleted.** The server needs a second or two, sometimes more. The design goes from the menu
  straight to «تم حذف العنوان».
  (a) the card stays, locked, with a small spinner in place of its menu button, and goes when the server answers ·
  (b) ✓ the card goes at once, and comes back by itself when the delete fails, with the failure message. The user's choice,
  not my pick. It is the one exception to «the screen always shows what is really saved» (breakdown D4)
- **P2 «تراجع» for the current address, when another place was chosen in those 6 seconds.**
  (a) the address comes back to the list, and the new choice stays · (b) it comes back as the current one, as L4 says.
  **My pick: (a)**: the last thing the customer chose wins. With no new choice it comes back as the current one, as agreed
- **P3 Texts the design does not have.** **My pick:**

  | Case | Text |
  |---|---|
  | the delete failed (not the connection), snackbar + «إعادة المحاولة» | «تعذر حذف العنوان» |
  | «تراجع» failed (not the connection), snackbar + «إعادة المحاولة» | «تعذر استرجاع العنوان» |
  | no connection and nothing saved on the phone, under «لا يوجد اتصال بالإنترنت» | «ستظهر العناوين عند عودة الاتصال» |
  | an address is chosen but cannot be saved on the phone (today the text says «المنطقة») | «تم اختيار العنوان لكن تعذر حفظه على الهاتف» |

## Assumptions (user confirmed, 2026-12-19)

**Card (both places)**
- N1 Order = oldest first (02 H6). Choosing or editing never moves a card
- N2 The fee and the time are live from the area. By phone → «رسوم التوصيل يحددها المطعم عند التواصل», no time
- N3 A closed area → faded card, the closed line in place of the fee, it cannot be chosen. An area removed by the admin looks
  the same (A2). When it is the current one, it keeps «الحالي» and the red border, and the cart has its own alert
- N4 Areas not here yet → gray bars in place of the area name and the fee. The card can still be chosen (as K14): the cart
  checks the area anyway
- N5 An area only is the current place → no card has «الحالي» (A1)

**My addresses (27)**
- N6 A tap on a card: the badge moves, no message, the page stays. A tap on the current one does nothing
- N7 «إضافة الموقع» shows on every card with no location, closed ones too. It opens the edit form, nothing starts by itself
- N8 The menu opens next to its button, without the light shade over the page that the design draws: the Flutter menu has none
- N9 «حذف» has no question before it: «تراجع» is the way back
- N10 An address added from here becomes the current one (F2), and it is the last card
- N11 Error and «no connection» use the app's full screen views, as the other pages. The design draws a gray circle
- N12 «إضافة عنوان» does not show while loading, with the error or with no connection, as drawn
- N13 The session ends while the page is open → the empty view. Its button asks for the account first

**Delete and «تراجع»**
- N14 The card goes at the tap (P1), «تم حذف العنوان» comes after the server's answer. It stays 6 seconds, also on another page, and a new message replaces it
- N15 «تراجع» brings back the same address: text, location, old place in the list, also when its area is closed (01 P1). It takes a
  second or two, with no spinner
- N16 A failed «تراجع» offers «إعادة المحاولة». If the customer lets that message go, the address stays deleted
- N17 «تراجع» refused because there are 5 again, or its name is used again → the two texts of the form, with no retry
- N18 Deleting the current address → the cart goes back to «اختيار منطقة التوصيل» (L4) when the server has deleted it, not at the tap.
  A delete that fails leaves the cart as it was, and the card comes back with «الحالي»

**«التوصيل إلى» (cart)**
- N19 The row and «تغيير المنطقة» open it only when the list has an address. No address, or the list is not here yet → the areas (7A)
- N20 A tap on a card closes the sheet and chooses it. A tap on the current one only closes it
- N21 «إضافة عنوان جديد» and «اختيار المنطقة فقط» close the sheet first. Closing the form or the areas with no choice goes back to the
  cart, not to the sheet
- N22 The core sheet as built: a close button, and a line over the two fixed buttons. The design draws neither

## Texts (ARB, `app_ar.arb` + `app_en.arb` + `flutter gen-l10n` in the task that uses them)

`addressesTitle` عناويني (also the account row) · `addressCurrent` الحالي · `addressAddLocation` إضافة الموقع · `addressAddLocationLabel`
«إضافة الموقع إلى العمل» · `addressOptions` «خيارات البيت» · `addressMenuEdit` تعديل · `addressMenuDelete` حذف · `addressAdd` إضافة عنوان · `addressesEmpty` لا توجد عناوين محفوظة · `addressesEmptyMessage` العناوين المحفوظة تجعل الطلب أسرع ·
`addressesLoading` جار تحميل العناوين · `addressesLoadFailed` تعذر تحميل العناوين · `addressesOfflineMessage` (P3) · `addressDeleted` تم
حذف العنوان · `addressDeleteFailed`, `addressRestoreFailed` (P3) · `placeTitle` التوصيل إلى · `placeAddNew` إضافة عنوان جديد ·
`placeAreaOnly` اختيار المنطقة فقط · `placeLimit` «الحد الأقصى 5 عناوين» (the number from the config, plural) · `placeAddressSaveFailed` (P3)
Reused: `addressHome`, `addressWork`, `cartPlaceFee`, `cartPlaceFeeByPhone`, `addressMinutes`, `addressAreaClosed`, `addressLimit`,
`addressNameTaken`, `areasLoadFailedMessage`, `offlineTitle`, `retry`, `snackbarUndo`.

## Shape

```
AddressesBloc             global, lazy singleton: «تراجع» must work after the page is closed
AddressesState            uid? · status: ViewStatus · addresses: List<SavedAddress> (without the ones being deleted) · notice?
SavedAddress              address · area: PlaceArea                             (PlaceArea of 02: pending · found · missing)
DeletedAddress            uid · address · wasCurrent
events                    AddressesUserChanged(uid?) · AddressesRetried
                          AddressDeleteRequested(id, wasCurrent) · AddressRestoreRequested(DeletedAddress)
sealed AddressesNotice    AddressDeletedNotice(deleted) · AddressDeleteFailedNotice(id, wasCurrent, isOffline)
  (each with a seq)       AddressRestoredNotice(deleted) · AddressRestoreFailedNotice(deleted, reason)
enum RestoreFailure       offline · limit · nameTaken · other
sealed PlaceSheetResult   PlaceAddressPicked(place) · PlaceAddNew · PlaceAreaOnly        (null = closed)
```

«الحالي» is never stored in this bloc: the widgets compare with `DeliveryPlaceBloc`. `DeliveryPlaceBloc` does not change.

---

## 01 — `AddressesBloc`: the list

- **Layer:** presentation (bloc)
- **Goal:** the saved addresses of the account, each with its live area (N1-N4, N13).
- **Touch:** create `lib/features/address/presentation/bloc/addresses_{bloc,event,state}.dart`: `AddressesUserChanged` (cancels the old
  streams, starts the new ones) · `AddressesRetried` (loading, then listens again, and `StartAreasSync`) · private events for the two live
  lists · create its test
- **Do NOT touch:** `DeliveryPlaceBloc`, the repositories
- **Done when:** tests: before the account is known → `initial` · guest → `empty` · signed in → `loading`, then `success` with the areas ·
  empty list → `empty` · areas later than the addresses → pending, then found · area price, closed, removed live → new state · areas
  failed → pending, the list stays · `NetworkFailure` with nothing → `offlineEmpty`, and the list by itself when the server answers ·
  other failure with nothing → `error`; after good data → the data stays · retry → `loading`, then the answer; the same failure
  again is a new state · another account → the old list goes at once, its late answers are ignored · close cancels both · analyze
  clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** no deviations. A retry listens to both lists again. Areas that fail after they were found go back to pending, as in `DeliveryPlaceBloc`. An empty list stays empty when the connection goes. 36 new tests.

## 02 — `AddressesBloc`: delete and bring back

- **Layer:** presentation (bloc)
- **Goal:** hide, delete on the server, then «تراجع» (P1, N9, N14-N18).
- **Touch:** the three bloc files: `AddressDeleteRequested`, `AddressRestoreRequested` (`SaveAddress` with the old id and
  `restoreCreatedAt`) · the bloc test
- **Rules:** at the tap the address leaves the state, before the call. The bloc keeps its hidden ids: a failure shows the address
  again in its place, a «yes» keeps it hidden until the live list drops it, so it never comes back for a moment · one delete
  at a time per address, two addresses can be deleted together · a restored address is no longer hidden, and shows when the
  live list has it
- **Do NOT touch:** the behavior of 01 (its tests pass unchanged)
- **Done when:** tests: delete → gone before the answer, no notice yet; the answer → the notice · the live list drops it before the answer → one notice ·
  a new live list that still has it, before or after the answer → still hidden · offline, other failure → back in its old place,
  with its notice · failed, then deleted again → works · same address twice → one call · unknown id → nothing · two addresses → two calls, two
  notices · last address deleted → `empty` at once; failed → `success` with it · restore → exact draft for home, work, other, with and without a location, with
  the old `createdAt` · restored → shown again when the live list has it · each failure: offline, limit, name taken, other · same
  failure twice → two notices · account changed: a running delete gives no notice, and a restore of the old account is **never
  sent** · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** no deviations. Two cases the plan did not name: a delete whose answer was lost, while the server's list dropped the address, says «تم حذف العنوان» · a retry of a failed delete is sent also when the list dropped the address since. For 05: two restores of one address before an answer are two calls; the failed delete notice has no uid, its retry does nothing on another account. 58 new tests.

## 03 — Address card

- **Layer:** presentation
- **Goal:** one card for 27 and the sheet (N2-N5, N7).
- **Touch:** create under `lib/features/address/presentation/widgets/`: `address_card.dart` (`SavedAddress`, `isCurrent`, `onTap`, optional
  `onAddLocation`, optional `trailing` for the menu button) · `addresses_skeleton.dart` (3 cards) · ARB · tests mirrored
- **Do NOT touch:** `HikaRadioCard`, `HikaBadge`, `HikaPressable`
- **Done when:** tests: home, work and typed name, each with its icon · current → badge, red border, tinted icon · fee and time as two
  texts, on one line at 360 wide · by phone → no time · closed and missing → faded, closed line, no fee, a tap does nothing ·
  closed and current → badge stays · pending → bars, a tap works · no location with `onAddLocation` → the button; without it
  (sheet) or with a location → not · the three taps (card, location, trailing) never mix · long description cut on one line, read whole ·
  one radio for screen readers with selected and disabled, the two buttons outside it, with the name · 130 % font at 360 wide,
  no overflow · skeleton read as «جار تحميل العناوين» · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** no change of behavior. The location button is 48 high (drawn 40), the card height stays as drawn · a closed current card keeps its badge, faded with the name · a removed area has no area line · at 130 % the fee and the time take two lines. `addressLabelText` is in `address_card.dart`; the same text is still private in `cart_place_row.dart` (outside the plan). 50 new tests.

## 04 — Card menu

- **Layer:** presentation
- **Goal:** «تعديل» and «حذف» next to the card's button (N8).
- **Touch:** create `lib/features/address/presentation/widgets/address_menu_button.dart` (`HikaIconButton.bare` with the `more` icon, Flutter's
  `showMenu` with the app's colors and radius) · ARB · its test
- **Do NOT touch:** core widgets
- **Done when:** tests: opens under the button, inside the screen for the first and the last card · «تعديل», «حذف» → its callback once ·
  tap outside, back → nothing · the card goes while the menu is open → no error, nothing called ·
  each row at least 48 high · reduced motion · 130 % font at 360 wide, no overflow · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** no deviations. The shadow is Flutter's elevation, the nearest to the drawn one (`showMenu` takes no box shadow) · near the bottom edge the menu moves up and can cover its button · a card that goes leaves its menu open, a tap then closes it and calls nothing. For 06: each card needs a key of its address id. `tool/test_all.dart` now runs the files that load a font last (own commit): the font of the test of 03 changed the widths of later files. 26 new tests.

## 05 — Account, messages, and the place

- **Layer:** wiring
- **Goal:** the bloc follows the account, and its messages show on any page (P2, P3, N14-N18).
- **Touch:** `lib/core/di/injection.dart` (`AddressesBloc`, lazy singleton) · `lib/app.dart` (provider) ·
  `lib/features/address/presentation/place_account_listener.dart` (the same uid goes to `AddressesBloc` too) · create
  `lib/features/address/presentation/addresses_notice.dart` (`showAddressesNotice`; restored and it was current →
  `DeliveryPlaceChosen`, only when there is no place or it is still this address) · `lib/core/router/shell_page.dart` (listener for it;
  the notice of 03 says the address text when the place is an address) · ARB · tests mirrored, `injection_test.dart`,
  `shell_page_test.dart`
- **Do NOT touch:** `DeliveryPlaceBloc`, `CartAreaListener`, the cart notices
- **Done when:** tests: each notice → its text and its action · «تراجع» → one restore · «إعادة المحاولة» → the same delete or restore
  again · limit with the config number, no number → «تعذر استرجاع العنوان» · with the real `DeliveryPlaceBloc`: current deleted →
  `NoPlace`; «تراجع» → current again, also when tapped before the live list drops it, and it stays current after both lists;
  another place chosen first → that one stays; not current → the place does not move · a message shown over a pushed page works,
  and after that page is closed · place notice: area text for an area, address text for an address · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** one choice of the restored address is not enough when «تراجع» ends before the live list dropped it: the late list clears the place. So `AddressesNoticeListener` (in `addresses_notice.dart`, used by the shell) chooses it once more, `DeliveryPlaceBloc` is as it was; the cart can show no area for a moment in between. A retried delete counts as current also when the card was chosen before the retry. The failures stay 4 s, «تم حذف العنوان» 6 s. Setup only, outside `Touch`: `app_test`, `app_router_test`, `not_found_page_test`, `cart_area_listener_test`. 52 new tests.

## 06 — My addresses page

- **Layer:** presentation
- **Goal:** 27: `list`, `menu`, `limit`, `deleted`, `deletedcurrent`, `empty`, `loading`, `offline`, `error` (N6-N13).
- **Touch:** create `lib/features/address/presentation/pages/addresses_page.dart` (`HikaAppBar`, the list, «إضافة عنوان» in
  `bottomNavigationBar` so a snackbar sits above it, with `addressLimit` over it at the limit · add and edit through `requireAccount`, then
  `push('/address')`, edit with the `Address` in `extra`) · ARB · its test
- **Do NOT touch:** the blocs and the widgets of 01-04 (a bug found → its own commit, say so in `Result:`)
- **Done when:** tests: every variant · tap → `DeliveryPlaceChosen` with its area, the page stays; current → nothing; the badge
  follows the bloc · menu edit, «إضافة الموقع» → the form with this address · add → the form with no address · 5 of 5 → text and
  disabled button; one deleted → enabled; no number in the config → never disabled · delete → the card goes at once, the
  others still work; failed → the card is back, with its badge when it is the current one · delete of the current one sends `wasCurrent` · retry from error and from offline · last card deleted → empty
  view with the snackbar still there · signed out → empty view, its button asks for the account · 5 cards scroll, the last one
  is not under the button · 130 % font at 360 wide, no overflow · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** the empty view is the app's `EmptyState`, as on the other pages (centered, 48 high button); drawn 96 from the top with a 52 high one: for the phone run. The form gets the address as it is after `requireAccount`; gone by then → nothing opens. A guest who signs in from here to an account with 5 addresses hears the limit on save. «Is it the current place» is now private in 3 files (`addresses_notice`, `address_form_page`, `addresses_page`). 50 new tests.

## 07 — Route and account row

- **Layer:** wiring
- **Goal:** the page opens from the account tab (breakdown D2), and the dev buttons of 04 go.
- **Touch:** `lib/core/router/app_routes.dart`, `app_router.dart` (`/addresses`, pushed over the shell with `MaterialPage`; not signed in →
  home, as `/address`) · create `lib/core/router/account_tab_page.dart` (temporary until E10: title «حسابي» and one white card with the
  row «عناويني», pin and chevron, as `M7-26-Account`; tap → `requireAccount`, then push) · delete
  `lib/core/dev/address_form_entry.dart` and its test · `app_router_test.dart` + the new page's test
- **Do NOT touch:** the other placeholder tabs, `/address`
- **Done when:** tests: the row in dev and prod, the dev buttons nowhere · tap → the page over the bottom nav, back → the account tab ·
  signed out → home · with the real router: add → back on the list, with the new card current · edit → back on the list with the new text ·
  delete, then back to the account tab → «تراجع» still works there · analyze clean · all tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** no deviations. The dev buttons and their test are gone (11 tests out, 23 new). The chevron is `HikaIcons.seeAll`, the path of the design. A session that ends while the page is open keeps it, on its empty view (N13). `_AddressesRoute` repeats the «not signed in → home» of `_AddressRoute`, which was not to be touched.

## 08 — «التوصيل إلى» sheet

- **Layer:** presentation (core + address)
- **Goal:** `base`, `closed`, `limit`, `byphone` (N19-N22).
- **Touch:** `lib/core/widgets/hika_bottom_sheet.dart` (the fixed bar takes the height of its content, 72 at least; look first at how the two
  buttons of cart/07's details sheet were done: already possible → no core change, say so in `Result:`) and its test · create
  `lib/features/address/presentation/widgets/place_sheet.dart` (`Future<PlaceSheetResult?> showPlaceSheet(BuildContext context)`,
  live from the two global blocs, the limit from `AppConfigBloc`) · ARB · its test
- **Do NOT touch:** the look of the other sheets, their tests pass unchanged · the card of 03
- **Done when:** tests: bar with one button → as today; with two and a text → it grows · each variant · no menu and no «إضافة الموقع» on the
  cards · pick → `PlaceAddressPicked` with its area, one pop · the current one, close, swipe, tap outside, back → `null` · the two buttons →
  their result · limit → text with the number and a disabled button, «اختيار المنطقة فقط» still works · live: an area closes → faded; an
  address goes → its card goes · 5 cards at 360 × 640 and 130 % font: the list
  scrolls, both buttons on the screen · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** the core bar had to change: cart/07 puts its two buttons side by side in the fixed 72. It is now 72 at least and grows with its content, every other sheet looks the same. The last address goes, or the session ends, while the sheet is open (not in the plan): it stays open with its two buttons. «Is it the current place» is private here too, the 4th file. 45 new tests.

## 09 — In the cart

- **Layer:** presentation
- **Goal:** the row and the closed alert open the sheet when there are addresses (N19-N21).
- **Touch:** `lib/features/cart/presentation/pages/cart_page.dart` (one function for the row and the alert: has addresses → sheet, else the picker ·
  address → `DeliveryPlaceChosen` · add → `requireAccount`, then `push('/address')` · area only → the picker of 03) · `cart_page_test.dart`,
  `app_router_test.dart`
- **Do NOT touch:** `CartPageBloc`, the widgets of 03, the picker, the sheet of 08 (a bug found → its own commit, say so in `Result:`)
- **Done when:** tests: addresses → sheet; none, loading, offline with nothing, error → the areas, from the row and from the alert · pick →
  row at once, skeleton, then the new bill with its area · pick another address in the same area → the row changes, no pricing ·
  current → nothing · area only → the areas, pick → the area on the row, no address · add → the form; saved → the cart with the new
  address; closed → the cart unchanged · the cart page left with the sheet open → no error · the tests of 03 pass unchanged,
  with an empty `AddressesBloc` in their setup only · analyze clean · all tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** as the plan, `pickArea` of 03 unchanged (now private, called by `pickPlace`). The one-sheet guard also clears when the page shows again: a `go` over the form leaves its push waiting for ever (go_router 18.1.4). «اختيار المنطقة فقط», then the area of the current address → the address stays the place (rule of 03, user 2026-12-20). 42 new tests.

## 10 — Phone run

- **Layer:** check
- **Goal:** the whole E6 on a real phone against `hika-dev`.
- **Steps (check list for the user):**
  - account tab → «عناويني» with no address → the empty view → add home, work, then «بيت العائلة» → the new one is the current one each time
  - tap another card → the badge moves → the cart has its area and fee
  - ••• → «تعديل» → change the description → saved · «إضافة الموقع» on an address with no location
  - ••• → «حذف» on another address → «تراجع» → back in its place · delete the current one → the cart has no area → «تراجع» → back in the cart too ·
    delete, go back to the account tab, then «تراجع» · delete the current one, choose another card, then «تراجع» (P2)
  - airplane mode: the list still shows, choosing works, «حذف» → «لا يوجد اتصال بالإنترنت» → back online → «إعادة المحاولة»
  - five addresses → the text and the disabled button, here and in the cart sheet
  - cart → the row → the sheet → another address → the fee changes · «اختيار المنطقة فقط» · «إضافة عنوان جديد», then close the form
  - Claude closes an area on `hika-dev` → its card fades, here and in the open sheet, and the cart has the alert → «تغيير المنطقة» opens the sheet ·
    an address in قرية د → «يحددها المطعم عند التواصل» · then Claude puts all of it back
  - close the app and open it → the same address · biggest font · TalkBack on the list and the menu
- **Do NOT touch:** prod
- **Done when:** the user says «تمام»
- **Model:** Opus
- **Owner:** Shared
- **Status:** done
- **Result:** the user okayed it (2026-12-21) after the steps up to the cart sheet (list, choose, edit, the add location button, the four «تراجع» cases, airplane mode, the limit, the sheet). Not run, by the user's choice: a closed area on `hika-dev`, an area by phone, the app started again, the biggest font, TalkBack. `hika-dev` was not changed.

---

**Order:** 01 → 02 → … → 09 → `@code-reviewer` opus → PR → 10 (phone run) → «تمام» → merge. No `hika-dev` deploy (no backend
change). 10 tasks (breakdown said 9). E6 ends here.

**For E7:** the card of 03 and `AddressesBloc` serve the address block of checkout · a customer with no saved address adds the first one in
checkout (`M5-16-FirstTime`) or from «عناويني»: from the cart only the areas open (design review F1).
**For E10:** `account_tab_page.dart` is replaced by the real tab, the row «عناويني» and its tap stay · deleting the account also removes
`place_{uid}`.
