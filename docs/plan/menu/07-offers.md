# Menu / 07 — Offers

_Status: **approved** · 2026-12-15 · O1-O3 decided (user) · assumptions 1-18 approved with the plan (user, 2026-12-15)._

## Context

The customer needs one place that shows every running offer: public promo codes and discounted items. This
sub-feature builds the Offers page per `M4-14` (ticket wallet, review S1-S10 + redesign, `00-design-review.md`).
Meals are not on this page. The code is only stored in the cart here; checking it is E5 (callable).

- **Goal:** Offers page per `M4-14`: code and item tickets, filter chips, «ينتهي قريبا» first, use a code in the cart, order a discounted item
- **Branch:** `feat/menu-offers` (from `develop`, after PR #34 is merged)
- **API:** Firestore read `promo_codes` (new) · `config/app.freeDelivery` (new field) · `WatchMenu` (01)
- **Out of scope:** code validation, removing a code, price summary (E5) · Home offers block and «عرض الكل» (08) · offer notifications row and button (E11) · meals · admin editing
- **Decision points for the user:** resolved (O1-O3)

## Decisions (user, 2026-12-15)

- **O1** Entry until Home (08): a temporary «العروض» button in the Home placeholder, **dev flavor only**, removed in 08
- **O2** One source fails (codes or menu) and the other has offers → show those offers + `InlineErrorBlock`
  «تعذر تحميل باقي العروض» with retry on top. A full error page only when there is nothing to show
- **O3** The empty page keeps the design line «تظهر العروض الجديدة هنا ويصلك إشعار بها» now, before E11. The button
  «تفعيل إشعارات العروض» stays hidden until E11 (S8)

## Assumptions (approved 2026-12-15)

**Data**
1. Schema `promo_codes/{CODE}` (the doc id is the code): `public` bool · `active` bool · `type` `percent | amount` ·
   `value` int (percent 1-99, amount ≥ 1) · `maxDiscount?` int (percent only) · `minOrder?` int · `endsAt` Timestamp
   (required, as for item discounts). Anything secret (usage counts, per-user limits) goes to another collection in E5
2. Rules: a client reads a code only when `public == true`; no client write. The app query = `public == true` and `active == true`
3. A bad code doc is left out, the rest shows (E2 of plan 01)
4. Codes sync starts at app start next to the menu (D5): the page opens with no skeleton in the usual case, and
   «use code» works offline even if the page was never opened before. Cost: one small listener (a few docs per launch)
5. Offline with no saved codes = a failure (same rule as the menu), so O2 applies
6. `config/app.freeDelivery { enabled bool, minOrder int ≥ 1 }` · missing or `enabled: false` → no strip, and
   `minOrder` is not read (user, 2026-12-17) · any other bad shape fails the whole config, like `openingHours`. Read once at app start, so an admin change shows on the next launch

**Order and dates**
7. Days left = calendar days on the phone clock. An offer that ends exactly at 00:00 belongs to the day before
8. «ينتهي قريبا» = 0-3 days: «ينتهي اليوم» · «ينتهي غدا» · «ينتهي خلال يومين» · «ينتهي خلال 3 أيام». More days → «حتى 5 نوفمبر», no year
9. Each group sorted by end date; same end → codes first, then menu order. Sold-out items go last in «كل العروض»
   whatever their end date
10. Ended offers are not shown. The list is worked out again on new data and on a chip tap, not by a timer

**Tickets**
11. Cap line «خصم حتى 50 ج.م» only for percent codes that have a cap; «للطلبات من 200 ج.م» only when there is a min order
12. Item button: sizes or flavors → «اطلبه» opens the item page · simple item → «إضافة» adds, then the stepper (same line as the Menu `+`) ·
    a tap on the rest of an item ticket opens the item page, sold out too (as the Menu row)
13. The status «سيطبق في السلة» shows when the cart code is exactly this code. No tap on it, no remove here (E5)
14. Use a code → account gate → saved in the cart. Another code was there → «تم استبدال الكود السابق». A first code
    shows no snackbar, the status is the feedback. A guest who signs in continues and the code is set

**Page**
15. Strip «توصيل مجاني للطلبات من 300 ج.م» only on «الكل», and not on the empty page (design)
16. Chips are hidden on the empty, error and offline pages (design). Filter empty: «لا توجد أصناف بخصم الآن» (design) ·
    **new text** «لا توجد أكواد خصم الآن» for «أكواد» + «عرض كل العروض». If that source failed → the O2 block instead, never «لا توجد»
17. Offline with nothing saved: `OfflineFullScreen` with **new text** «ستظهر العروض عند عودة الاتصال» (Menu pattern, the design has no offline page)
18. New feature folder `lib/features/offers/` (uses `menu` and `cart`) · no new package

## Reused code

- `menuSections` / `MenuItemDisplay` (`discountAt`, `priceAt`, `isSoldOut`, `opensDetails`) → `lib/features/menu/domain/utils/menu_item_display.dart`
- `QuickAddButton`, `quickLine` → `lib/features/menu/presentation/widgets/quick_add_button.dart`, `lib/features/cart/domain/utils/quick_line.dart`
- `CartPromoCodeSet` + `SetPromoCode` (ready since 02), `addToCart` as the pattern for the gate → `lib/features/cart/presentation/`
- `MenuRepositoryImpl` (shared live value), `json_readers.dart` (strict readers) → `lib/features/menu/data/`
- `InlineErrorBlock`, `EmptyState` + `HikaIllustrations.noOffers`, `ErrorFullScreen`, `OfflineFullScreen`, `Skeleton`, `HikaPressable`, `HikaNetworkImage`
- `_DashedBorderPainter` in `hika_choice_chip.dart` («moves to `core/` on a 2nd use»)
- `l10n.money` → `lib/core/utils/formatters.dart` · root pushed route with `MaterialPage` like `/search`

---

## 01 — Promo code entity, contract, use cases
- **Layer:** domain
- **Goal:** the public code and how to follow the live list
- **Touch:** `lib/features/offers/domain/entities/promo_code.dart` · `domain/repositories/promo_codes_repository.dart` · `domain/usecases/{start_promo_codes_sync,watch_promo_codes}.dart` · tests mirrored
- **Do NOT touch:** `Cart`, `SetPromoCode`
- **Done when:** `PromoCode {code, value, minOrder?, endsAt}` with sealed `PromoValue` = `PercentOff(percent, maxDiscount?)` | `AmountOff(amount)` · `startSync()` / `watchCodes() → Stream<ApiResult<List<PromoCode>>>` · use cases in the `StartMenuSync` / `WatchMenu` shape · tests: equality, each use case calls the repository
- **Model:** Sonnet
- **Owner:** Claude
- **Status:** done

## 02 — Build the offers list
- **Layer:** domain
- **Goal:** pure rules: active, grouped, sorted, filtered (assumptions 7-10)
- **Touch:** `lib/features/offers/domain/entities/offers.dart` · `domain/utils/{days_left,build_offers}.dart` · tests mirrored
- **Do NOT touch:** menu domain utils
- **Done when:** sealed `Offer` = `CodeOffer` | `ItemOffer` (each with `daysLeft`, last day shown) · `OfferFilter {all, codes, items}` · `Offers {endingSoon, all, isEmpty}` · `buildOffers({codes, items, now, filter})` · `daysLeft` compares dates, not 24 h spans (Egypt has daylight saving) · tests: ended at exactly `now` is out, 0 / 3 / 4 days, end at 00:00, month change, daylight saving day, tie order, sold-out tail even when ending today, each filter
- **Model:** Opus
- **Owner:** Claude
- **Status:** done

## 03 — Shared live value in core
- **Layer:** core + data
- **Goal:** one tested class for «one listener, latest value, retry», used by the menu and the codes
- **Touch:** `lib/core/result/shared_live_result.dart` · `lib/features/menu/data/repositories/menu_repository_impl.dart` · tests mirrored
- **Do NOT touch:** `MenuRepository` contract, `menu_repository_impl_test.dart` (it must pass as is)
- **Done when:** `start` (no-op while listening, replays a failure) · `watch` (latest then live, no gap) · an error ends the listener so the next `start` restarts · an equal success is not repeated · `MenuRepositoryImpl` uses it with no behavior change
- **Model:** Opus
- **Owner:** Claude
- **Status:** done

## 04 — Promo codes data
- **Layer:** data
- **Goal:** live public codes from Firestore (assumptions 1-3, 5)
- **Touch:** `lib/features/offers/data/{models/promo_code_model,data_sources/promo_codes_remote_data_source,repositories/promo_codes_repository_impl}.dart` · `readInt` moves from `menu/data/models/json_readers.dart` to `lib/core/utils/json_readers.dart` (2nd user), the two menu models import it from there · tests mirrored
- **Do NOT touch:** `firestore.rules`
- **Done when:** query `public == true` + `active == true` with metadata changes · `Timestamp` → `DateTime` in the data source · unknown `type`, percent outside 1-99, amount < 1, negative or fractional numbers, missing `endsAt` → that doc is left out · empty + from cache → `NetworkFailure` · Firebase errors mapped · tests for each
- **Model:** Sonnet
- **Owner:** Claude
- **Status:** done

## 05 — Free delivery in `AppConfig`
- **Layer:** domain (`app_config`)
- **Goal:** read the free delivery switch (assumption 6)
- **Touch:** `lib/features/app_config/domain/entities/app_config.dart` · `functions/seed/seed-config.ts` · `app_config_test.dart`
- **Do NOT touch:** `AppConfigBloc`, splash
- **Done when:** `int? freeDeliveryMinOrder` (null = off) · tests: missing map, off, on, bad `minOrder` fails, `enabled` missing fails
- **Model:** Sonnet
- **Owner:** Claude
- **Status:** done

## 06 — Rules + seed
- **Layer:** backend
- **Goal:** open public codes for reading and have test data
- **Touch:** `firestore.rules` · `functions/test/rules/firestore.rules.test.ts` · `functions/seed/{offers-data,seed-offers}.ts` · `functions/seed/menu-data.ts` · `functions/package.json` (`seed:offers`)
- **Do NOT touch:** `functions/src`
- **Done when:** rules tests for guest and signed in: list with the app query ✓ · get a public code ✓ · get a private code ✗ · list without the `public` filter ✗ · get a missing code ✗ · create / update / delete ✗ · `seed:offers` (Emulator, or `--dev` with the same guard as `seed:menu`): `HIKA20` (20 %, cap 50, min 200, ends tomorrow), `FETEER15` (15 ج.م, min 150, 20 days), one private code · menu seed: discounts on فطير ميكس جبن (15 %), بيتزا جمبري (15 %, already sold out) and one simple fixed-price item ending in 2 days
- **Model:** Opus
- **Owner:** Claude
- **Status:** done

## 07 — `OffersBloc` + wiring
- **Layer:** presentation + wiring
- **Goal:** one page state from the menu and the codes
- **Touch:** `lib/features/offers/presentation/bloc/offers_{bloc,event,state}.dart` · `lib/core/di/injection.dart` · `lib/bootstrap.dart` · tests mirrored
- **Do NOT touch:** `MenuBloc`
- **Done when:** events `OffersStarted`, `OffersFilterChanged`, `OffersRetried` (`droppable`, restarts both syncs) · `OffersState {status, offers, filter, builtAt, codesFailed, itemsFailed, failure}` · the clock is injected · waits for a first answer from both sources, so the list does not jump · each source keeps its last good value after a later failure · nothing to show: both fine → `empty`, only `NetworkFailure` → `offlineEmpty`, else `error` · the empty check uses the unfiltered list · a filter survives a live update · `StartPromoCodesSync` called in the bootstrap, not awaited · `bloc_test` for each row of this table
- **Model:** Opus
- **Owner:** Claude
- **Status:** done

## 08 — Use a code in the cart
- **Layer:** presentation (`cart`)
- **Goal:** gate, set the code, say when it replaced another one (assumption 14)
- **Touch:** `lib/features/cart/presentation/bloc/cart_{bloc,state}.dart` (`CartPromoReplacedNotice`) · `lib/features/cart/presentation/use_promo_code.dart` · `lib/core/router/shell_page.dart` · ARB · tests mirrored
- **Do NOT touch:** `Cart`, `SetPromoCode`, the save path
- **Done when:** the notice only when a different non-empty code was there and the save worked · same code again or clearing → no notice · a guest who signs into an account with an old code gets the notice · cancelled gate sends nothing · success snackbar «تم استبدال الكود السابق» · tests
- **Model:** Opus
- **Owner:** Claude
- **Status:** done

## 09 — Ticket shell
- **Layer:** presentation
- **Goal:** the shape shared by both tickets
- **Touch:** `lib/core/widgets/dashed_border_painter.dart` + `hika_choice_chip.dart` (uses it) · `lib/features/offers/presentation/widgets/{offer_ticket,offer_pill_button}.dart` · tests mirrored
- **Do NOT touch:** the look of `HikaChoiceChip`
- **Done when:** card min 124 high, radius 16, border · 88 wide stub on the end side in `primary`, value 30 Baloo + small line · dashed perforation · two 18 px notches · stub hidden from screen readers (the body says the same) · pill 36 high in a 48 touch target · stub value fits at 130 % font · RTL test
- **Model:** Opus
- **Owner:** Claude
- **Status:** done

## 10 — Code ticket
- **Layer:** presentation
- **Goal:** `CodeTicket` with its «استخدام» / «سيطبق في السلة» states
- **Touch:** `lib/features/offers/presentation/widgets/{code_ticket,offer_end_label}.dart` · `lib/core/utils/formatters.dart` (`dayMonth`) · `offer_ticket.dart` (green border of a code in the cart, per `M4-14`, added 2026-12-16 by the user) · ARB · tests mirrored
- **Do NOT touch:** `CartBloc`
- **Done when:** «على كل الطلب» · lines per assumption 11 · LTR code in a dashed box · end label: date, or orange with the clock · status in green with a check, read out when it appears · `BlocSelector` on this code only · «5 نوفمبر» with Western digits on any device locale · no overflow at 130 % font with a long code · the ticket's semantic label says the code and the discount «كود HIKA20 خصم 20%» (user, 2026-12-16) · tests
- **Model:** Sonnet
- **Owner:** Claude
- **Status:** done

## 11 — Item ticket
- **Layer:** presentation
- **Goal:** `ItemTicket` (assumption 12)
- **Touch:** `lib/features/offers/presentation/widgets/item_ticket.dart` · `lib/features/menu/presentation/widgets/quick_add_button.dart` (optional look for the add button) · ARB · tests mirrored
- **Do NOT touch:** the Menu and Search look of `QuickAddButton`, `ItemAddButton`
- **Done when:** 64 px thumb, name, price + struck old price, end label · «اطلبه» labelled «اختيار حجم X» / «اختيار نكهات X» · «إضافة» → gate → stepper · sold out: faded, «نفد اليوم», no button, no end date · whole-ticket tap · tests
- **Model:** Sonnet
- **Owner:** Claude
- **Status:** done

## 12 — Route, page and list
- **Layer:** presentation + wiring
- **Goal:** the page in its normal state, and a way in for now (O1)
- **Touch:** `lib/core/router/app_routes.dart` + `app_router.dart` (`/offers`, root, `MaterialPage`) · `lib/core/router/placeholder_tab_page.dart` (optional action) · `lib/features/offers/presentation/pages/offers_page.dart` · `presentation/widgets/{offer_filter_chips,free_delivery_strip}.dart` · ARB · tests mirrored
- **Do NOT touch:** shell tabs, `HikaToggleChip` (the design chip is a different look: dark fill, no check)
- **Done when:** back + «العروض» · 3 chips as one radio group, fixed under the header · strip per assumption 15 · two groups with titles, an empty group hidden · lazy list · the dev button on Home, absent in prod · tests, with both flavors for the button
- **Model:** Sonnet
- **Owner:** Claude
- **Status:** done

## 13 — Page states
- **Layer:** presentation
- **Goal:** every state that is not the normal list
- **Touch:** `lib/features/offers/presentation/pages/offers_page.dart` · `presentation/widgets/{offers_skeleton,offers_filter_empty}.dart` · ARB · tests mirrored
- **Do NOT touch:** `lib/core/widgets/state_views.dart`
- **Done when:** skeleton (chips + 3 tickets) · filter empty + «عرض كل العروض» → «الكل» · partial failure block (O2), shown on «الكل» and on the failed source's chip only · empty (O3) + «تصفح القائمة» → Menu tab · error «تعذر تحميل العروض» · offline · retry on each · tests per state
- **Model:** Sonnet
- **Owner:** Claude
- **Status:** done

## 14 — Ops dev
- **Layer:** wiring
- **Goal:** rules and data on `hika-dev`
- **Touch:** none in the repo
- **Do NOT touch:** prod
- **Done when:** rules deployed with `-P dev` · `seed:menu --dev` + `seed:offers --dev` · `freeDelivery { enabled: true, minOrder: 300 }` added to the dev `config/app`, other fields unchanged · the app on dev shows the offers
- **Model:** Sonnet
- **Owner:** Shared (the user does the Google login)
- **Status:** done

## 15 — Device run
- **Layer:** wiring
- **Goal:** check the flow on a real phone
- **Touch:** none (fixes become new tasks)
- **Do NOT touch:** —
- **Done when:** ticket look against the design · chips · use, replace, guest sign-in then code set · «إضافة» + stepper, badge · item page and back · code kept after restart · offline with saved data, and airplane mode after clearing the app data · 130 % font · screen reader on one ticket of each kind
- **Model:** Opus
- **Owner:** Shared
- **Status:** done

## 16 — Review fix round
- **Layer:** —
- **Goal:** placeholder for `@code-reviewer` findings on `git diff develop...HEAD`
- **Touch:** `lib/features/app_config/domain/entities/app_config.dart` + its test (finding 1, the only one picked)
- **Do NOT touch:** —
- **Done when:** picked findings fixed
- **Model:** Opus
- **Owner:** Claude
- **Status:** done

## Verification

Per task: `dart analyze` clean · `flutter test` all pass · `/flutter-code-review`. Task 06 also: `npm run test:rules` + lint.
Sub-feature: `@code-reviewer` **opus** on `git diff develop...HEAD` (the roadmap asks for opus on every rules change;
the breakdown said sonnet) · task 15 by the user · PR `feat/menu-offers` → `develop`.
