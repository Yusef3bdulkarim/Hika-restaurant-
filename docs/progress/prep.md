# Prep lane

_Folder `F:\work\hika\hika_prep` · branch `docs/prep` · rules in `docs/agent/pipeline.md`. Max 100 lines._

## Now

- Steps 1-4 (design pull, pre-E5 fixes, E5 review and breakdown): `docs/progress/archive.md` § Prep steps 1-4
- Steps 5-10: plans E5/01-06 ✓ approved → `docs/plan/cart/01-06` (cart_pricing, cart_preview, cart_screen, cart_discounts, edit_from_cart, cross_sell)
- Steps 11-18 (E6 review, breakdown, plans address/01-05, cart/07): `docs/progress/archive.md` § Prep steps 11-18
- Steps 19-33 (E7 review, breakdown, plans checkout_payment/01-09): `docs/progress/archive.md` § Prep steps 19-33
- Steps 34-48 (E8 review, breakdown, plans orders/01-12): `docs/progress/archive.md` § Prep steps 34-48
- Steps 49-54b (E9 review, A25 fix, plans checkout_payment/10, 11 and menu/10, the staff bot): `docs/progress/archive.md` § Prep steps 49-54b
- Step 54c: ✓ approved, the plans follow T1-T28 (orders/01-04, new 13 kitchen_and_alerts, 14 daily_report, 15 shift_panel, lines in 05-12) · Build order: 01 → 13 → 02 → 03 → 04 → 14 → 15 → 05
- Step 55: «Transfer end cases» ✓ checked, (a) and (b) covered, (c) a hold that ended while the app was closed added to orders/11 (H18)
- Step 55b: «Payment logos» ✓ L1-L6 → `docs/plan/checkout_payment/00-payment-logos.md` · plan `checkout_payment/12-payment_logos` ✓ approved · orders/06 task 12 changed
- Step 56: «weak connection in the whole app» ✓ reviewed, W1-W7 → `docs/plan/app_shell/00-weak-connection.md` · the owner's app makes the photo sizes itself (`admin_app/00-decisions.md`)
- Step 56b: plan `app_shell/05-weak_connection` ✓ approved (W1-W6, P1, P2 = (a), E1-E20, 17 tasks) · orders/05-09 and 11 changed for W4, W5, W7, orders/08 P7 = (a): 20 upload tries
- D3, A2 and the `orders` schema of `checkout_payment/00-breakdown.md` ✓ follow plan 10 (`build.md` «For Prep»)
- Step 57: overview L42 ✓ updated · E9 breakdown ✓ approved → `docs/plan/wallet/00-breakdown.md` (D1-D4 = (a), A1-A24, the balance 30 days, the alert 5 days before)
- Step 58: plan `wallet/01-loyalty_backend` ✓ approved (P1 = (a) a plain hash marks the gift, M1-M14, 15 tasks)
- Step 59: plan `wallet/02-balance_expiry` ✓ approved (P1 = (a) a channel of its own «رصيد النقاط», made in wallet/05, B1-B14, 8 tasks)
- Step 60: plan `wallet/03-wallet_data` ✓ approved (C1-C24, 12 tasks; the history waits 10 seconds, not 30)
- Step 61 (next): plan `wallet/04-wallet_screen`

## Ready for Build

- menu/09 pre_e5_fixes ✓ merged (PR #39)
- cart/01 cart_pricing ✓ merged (PR #44)
- cart/02 cart_preview ✓ merged (PR #46)
- cart/03 cart_screen ✓ merged (PR #47)
- cart/04 cart_discounts ✓ merged (PR #48)
- cart/05 edit_from_cart ✓ merged (PR #49), no plan change: the hold is lifted (user, 2026-12-19), its changes are in cart/07
- cart/07 cart_redesign ✓ merged (PR #58), runs after cart/05 and before cart/06
- cart/06 cross_sell ✓ merged (PR #50)
- address/01 address_backend ✓ merged (PR #55), built (PR #57)
- address/02 address_data ✓ merged (PR #59), changed (PR #68): 06a and 06b before 09 · the hold is lifted (2026-12-20)
- address/03 cart_delivery ✓ merged (PR #60), changed (PR #68): no task 02 · after address/02
- address/04 address_form ✓ merged (PR #61), after address/03
- address/05 my_addresses ✓ merged (PR #62), after address/04
- checkout_payment/01 checkout_options ✓ merged (PR #70), after address/02 task 06a
- checkout_payment/02 place_order ✓ merged (PR #71), after checkout_payment/01
- checkout_payment/03 transfer_backend ✓ merged (PR #73), after checkout_payment/02
- checkout_payment/04 staff_telegram ✓ merged (PR #74), after checkout_payment/03
- checkout_payment/05 checkout_data ✓ merged (PR #75), after checkout_payment/03
- checkout_payment/06 checkout_screen ✓ merged (PR #76), after checkout_payment/05 and address/05
- checkout_payment/07 confirm_order ✓ merged (PR #77), after checkout_payment/06
- checkout_payment/08 transfer_screen ✓ merged (PR #80), after checkout_payment/07 · changed 03 (task 07, and task 11: 2 days) and 05 (tasks 02-05)
- checkout_payment/09 order_permission ✓ merged (PR #82), after checkout_payment/08
- checkout_payment/10 by_phone_while_closed ✓ merged (PR #116), after checkout_payment/09 and before orders/01 · the message at the opening is in orders/03
- checkout_payment/11 local_bill_and_times ✓ merged (PR #118), after checkout_payment/10 and before orders/01 · deletes `checkoutOptions`, `previewCart` is deployed before the new app is used on `hika-dev`
- checkout_payment/12 payment_logos ✓ merged (PR #126), after checkout_payment/11 and **before menu/10** · app only, no deploy
- menu/10 fewer_start_reads ✓ merged (PR #119), after checkout_payment/12 and before orders/01 · on `hika-dev`: `seed:catalog`, the functions, the new app, the rules last
- app_shell/05 weak_connection ✓ merged (PR #128), after menu/10 and before orders/01 · on `hika-dev`: `placeOrder` · the phone run needs a slow proxy, Build makes it (task 17)
- **orders backend, changed for the four groups (PR #122, the hold is lifted). Build order: 01 → 13 → 02 → 03 → 04 → 14 → 15 → 05**
- orders/01 staff_buttons ✓ merged (PR #101), changed (PR #122), after menu/10 · backend only · user: the four test groups (task 17)
- orders/13 kitchen_and_alerts ✓ merged (PR #122), after orders/01 · backend only
- orders/02 order_push ✓ merged (PR #102), changed (PR #122), after orders/13 · backend only, the pushes are seen on the phone in orders/12
- orders/03 order_timers ✓ merged (PR #103), changed (PR #122), after orders/02 · backend only
- orders/04 order_actions ✓ merged (PR #104), changed (PR #122), after orders/03 · backend only
- orders/14 daily_report ✓ merged (PR #122), after orders/04 · orders/15 shift_panel ✓ merged (PR #122), after orders/14 · backend only
- orders/05 orders_data ✓ merged (PR #105), changed (PR #128), after all of E7 and orders/04 · no screen, no phone run
- orders/06 order_page ✓ merged (PR #106), changed (PR #128), after orders/05 · phone run needs orders/01-04 on `hika-dev` and a test WhatsApp number
- orders/07 order_end ✓ merged (PR #107), changed (PR #128), after orders/06 · no backend change · «إعادة الطلب» on the page is in 10 (P1)
- orders/08 receipt_rejected ✓ merged (PR #108), changed (PR #128), after orders/07 and checkout_payment/08 · no backend change here, P5 is one line in orders/04 task 06
- orders/09 orders_list ✓ merged (PR #109), changed (PR #128), after orders/08 · no backend change · «إعادة الطلب» on the cards is in 10, the tab dot in 11
- orders/10 reorder ✓ merged (PR #110), after orders/09 · no backend change · «طلبك السابق» on Home is built here, 11 adds the order cards above it
- orders/11 home_orders ✓ merged (PR #111), changed (H18, 2026-12-26; PR #128), after orders/10 · no backend change · the waiting transfer moves to the running stream, page 19 keeps its read (P4)
- orders/12 push_app ✓ merged (PR #112), after orders/11 · no backend change · the real pushes on the phone need orders/01-04 on `hika-dev`
- wallet/01 loyalty_backend ✓ merged (PR #130), after orders/12 · backend only · on `hika-dev` in this order: `seed:config`, the rules, all the functions, then `config/loyalty` is deleted
- wallet/02 balance_expiry ✓ merged (PR #131), after wallet/01 is deployed on `hika-dev` · backend only · on `hika-dev`: `orderTimers`, `telegramWebhook`, `endHolds` · the try takes an evening and a night
- wallet/03 wallet_data ✓ merged (PR #132), after wallet/02 is merged and wallet/01 is deployed on `hika-dev` (the app refuses a config with no `loyalty`) · no backend change, no deploy, no phone run (the live balance of the cart is seen in wallet/04)

## Open decisions

- **Loyalty numbers task (user + Claude) before the prod deploy:** a setup the restaurant does not lose on, the owner sets it · every
  number from `config/loyalty` (points per pound, tiers, rates, minimum, expiry days, welcome gift), today's are test values (user, 2026-12-25)

- Every plan from here on counts its server calls and Firestore reads: stay in the free limits as much as possible. Whole app: read
  once, ask again only when something changed or the server is really needed (user, 2026-12-20). Example: «Server calls»
  in `docs/plan/checkout_payment/06-checkout_screen.md`
- Every step that only the user can do (bot, Storage, InstaPay link, real data): the lane guides it in the chat, one step at a time, and checks
  it before the next (user, 2026-12-20)
- checkout_payment/03 task 12, «User first» is done: Storage is on in `hika-dev` (2026-12-20, checked: `hika-dev-3fb2e.firebasestorage.app`,
  `europe-west1`, rules closed). Prod: with the release (E11), in `europe-west1` too (user, 2026-12-20)
- Not free on Blaze (checked 2026-12-25): a `europe-west1` Storage bucket has no free quota (receipts, cents a month) · 3 free Scheduler jobs per billing
  account, 6 with prod ($0.30 a month) · the run time of the functions is not measured yet, for E11
- Before the address/04 phone run (task 12): a public point near the user, for the test areas on `hika-dev` (never written in a file)
- Before the address/03 phone run (task 13): restaurant phone for `config/app` on `hika-dev` (user) · real areas list from the
  restaurant (test areas until then)
- For E7, E8, E10 from the E6 review: fee by area only, no kilometers, «out of range» = an area with its fee by phone
  (`docs/plan/address/00-design-review.md` § For other epics)
- `M2-GS-*` guest sheet pages are obsolete in every epic (cart review K1): skip them in the E8, E9, E10 reviews
- E6 takes the cart area row, fee and area variants
  (cart breakdown D1)

- Discovery: Telegram cost decision + iOS-later confirmation still marked pending in `docs/plan/00-discovery-notes.md`
- 08-28 shorter banners were built before the v1.2 design: when the user runs the v1.2 prompt
  (`docs/plan/menu/00-design-review.md` § v1.2), re-pull and compare; a difference becomes a Build task
