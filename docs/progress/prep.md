# Prep lane

_Folder `F:\work\hika\hika_prep` · branch `docs/prep` · rules in `docs/agent/pipeline.md`. Max 100 lines._

## Now

- Steps 1-4 (design pull, pre-E5 fixes, E5 review and breakdown): `docs/progress/archive.md` § Prep steps 1-4
- Steps 5-10: plans E5/01-06 ✓ approved → `docs/plan/cart/01-06` (cart_pricing, cart_preview, cart_screen, cart_discounts, edit_from_cart, cross_sell)
- Steps 11-18 (E6 review, breakdown, plans address/01-05, cart/07): `docs/progress/archive.md` § Prep steps 11-18
- Step 19: E7 design review: research ✓, every point decided ✓, prompt written → `docs/plan/checkout_payment/00-design-review.md`
- Step 20: E7 re-pull ✓ checked and okayed, review closed, no new prompt needed (artifact `1797720211-3c60`)
- Step 21: plans address/02 (new tasks 06a backend, 06b app) and address/03 (task 02 dropped) without the minimum order ✓
  approved · contract in address/01, E6 breakdown, overview and roadmap follow
- Step 22: E7 breakdown ✓ approved (D1-D4 = (a), A1-A24, 9 sub-features ≈ 103 tasks) → `docs/plan/checkout_payment/00-breakdown.md`
- Step 23: plan E7/01 `checkout_options` ✓ approved (P1, P2 = (a), V1-V15) → `docs/plan/checkout_payment/01-checkout_options.md`
- Step 24: plan E7/02 `place_order` ✓ approved (P1, P2 = (a), W1-W21) → `docs/plan/checkout_payment/02-place_order.md`
- Step 25: plan E7/03 `transfer_backend` ✓ approved (P1 = 2 days, P2 = (a), R1-R20) → `docs/plan/checkout_payment/03-transfer_backend.md`
- Step 26: the bot talk ✓ (8 points, S1-S8) → `docs/plan/orders/00-staff-bot.md` · plan E7/04 `staff_telegram` ✓ approved
  (P1, P2 = (a), Y1-Y18) → `docs/plan/checkout_payment/04-staff_telegram.md`
- Step 27: plan E7/05 `checkout_data` ✓ approved (P1-P3 = (a), U1-U24) → `docs/plan/checkout_payment/05-checkout_data.md`
- Step 28: plan E7/06 `checkout_screen` ✓ approved (P1-P3 = (a), P4 texts, P5 = read once, Q1-Q33) → `docs/plan/checkout_payment/06-checkout_screen.md`
- Step 29: plan E7/07 `confirm_order` ✓ approved (P1-P3 = (a), P4 texts, Z1-Z30) → `docs/plan/checkout_payment/07-confirm_order.md`
- Step 30: Home card of a waiting transfer (E7 D1) ✓ C1-C4 okayed, drawn, re-pulled and checked (artifact `1797730545-88e3`)
- Step 31: InstaPay link ✓ tried on an iPhone: opens the transfer to that address, the customer types the amount · Android in the phone run of 08
- Step 32: plan E7/08 `transfer_screen` ✓ approved (P1-P3 = (a), P4 texts, X1-X34), plans 03 and 05 follow → `docs/plan/checkout_payment/08-transfer_screen.md`
- Step 33: plan E7/09 `order_permission` ✓ approved (P1 = (b), P2 = (a), P3 texts, F1-F15) → `docs/plan/checkout_payment/09-order_permission.md` · every E7 plan is done
- Step 34: E8 orders design review ✓ research, 22 points decided, prompt written → `docs/plan/orders/00-design-review.md` (Build is on E7/02)
- Step 35: E8 re-pull ✓ checked (artifact `1797904111-a697`), review closed
- Step 36: E8 breakdown ✓ approved (D1-D6 = (a), A1-A24, 12 sub-features ≈ 130 tasks) → `docs/plan/orders/00-breakdown.md`
- Step 37: plan E8/01 `staff_buttons` ✓ approved (P1-P3 = (a), P4 texts, T1-T24) → `docs/plan/orders/01-staff_buttons.md`
- Step 38: plan E8/02 `order_push` ✓ approved (P1, P2 = (a), P3 texts, G1-G13; tokens in `push_tokens/{token}`) → `docs/plan/orders/02-order_push.md`
- Step 39: plan E8/03 `order_timers` ✓ approved (P1, P2 = (a), P3 texts, L1-L22; the summary inside `orderTimers`) → `docs/plan/orders/03-order_timers.md`
- Step 40: plan E8/04 `order_actions` ✓ approved (P1, P2 = (a), P3 texts, H1-H24) → `docs/plan/orders/04-order_actions.md`
- Step 41: plan E8/05 `orders_data` ✓ approved (P1, P2 = (a), K1-K24) → `docs/plan/orders/05-orders_data.md`
- Step 42: plan E8/06 `order_page` ✓ approved (P1-P3 = (a), P3 texts, J1-J26; new `config/app.whatsappPhone`) → `docs/plan/orders/06-order_page.md`
- Step 43: plan E8/07 `order_end` ✓ approved (P1-P3 = (a), P4 texts, R1-R24; «إعادة الطلب» on the page moves to 10) → `docs/plan/orders/07-order_end.md`
- Step 44: plan E8/08 `receipt_rejected` ✓ approved (P1-P3 = (a), P4 = (b), P5 = (a), P6 texts, N1-N24; P5 changes 04 H16) → `docs/plan/orders/08-receipt_rejected.md`
- Step 45: plan E8/09 `orders_list` ✓ approved (P1-P5 = (a), P6 texts, M1-M24) → `docs/plan/orders/09-orders_list.md`
- Step 46: plan E8/10 `reorder` ✓ approved (P1-P4 = (a), P5 texts, V1-V22; «طلبك السابق» on Home moves from 11 to 10) → `docs/plan/orders/10-reorder.md`
- Step 47: plan E8/11 `home_orders` ✓ approved (P1-P4 = (a), P5 texts, H1-H24; page 19 keeps its one read) → `docs/plan/orders/11-home_orders.md`
- Step 48: plan E8/12 `push_app` ✓ approved (P1 = (a), P2 texts, U1-U22; 10 tasks) → `docs/plan/orders/12-push_app.md` · every E8 plan is done
- Step 49 (next): E9 wallet design review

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
- orders/01 staff_buttons ✓ merged (PR #101), after checkout_payment/04 · backend only
- orders/02 order_push ✓ merged (PR #102), after orders/01 · backend only, the pushes are seen on the phone in orders/12
- orders/03 order_timers ✓ merged (PR #103), after orders/02 · backend only, the messages are checked in the test group
- orders/04 order_actions ✓ merged (PR #104), after orders/03 · backend only, the messages are checked in the test group
- orders/05 orders_data ✓ merged (PR #105), after all of E7 and orders/04 · no screen, no phone run
- orders/06 order_page ✓ merged (PR #106), after orders/05 · phone run needs orders/01-04 on `hika-dev` and a test WhatsApp number
- orders/07 order_end ✓ merged (PR #107), after orders/06 · no backend change · «إعادة الطلب» on the page is in 10 (P1)
- orders/08 receipt_rejected ✓ merged (PR #108), after orders/07 and checkout_payment/08 · no backend change here, P5 is one line in orders/04 task 06
- orders/09 orders_list ✓ merged (PR #109), after orders/08 · no backend change · «إعادة الطلب» on the cards is in 10, the tab dot in 11
- orders/10 reorder ✓ merged (PR #110), after orders/09 · no backend change · «طلبك السابق» on Home is built here, 11 adds the order cards above it
- orders/11 home_orders ✓ merged (PR #111), after orders/10 · no backend change · the waiting transfer moves to the running stream, page 19 keeps its read (P4)
- orders/12 push_app ✓ merged (PR #112), after orders/11 · no backend change · the real pushes on the phone need orders/01-04 on `hika-dev`

## Open decisions

- Every plan from here on counts its server calls and Firestore reads: stay in the free limits as much as possible. Whole app: read
  once, ask again only when something changed or the server is really needed (user, 2026-12-20). Example: «Server calls»
  in `docs/plan/checkout_payment/06-checkout_screen.md`
- To offer after plan E7/06: a look at what the built parts read today (menu, offers, areas, config, favorites, the profile at every start) against the same rule
- Every step that only the user can do (bot, Storage, InstaPay link, real data): the lane guides it in the chat, one step at a time, and checks
  it before the next (user, 2026-12-20)
- checkout_payment/03 task 12, «User first» is done: Storage is on in `hika-dev` (2026-12-20, checked: `hika-dev-3fb2e.firebasestorage.app`,
  `europe-west1`, rules closed). Prod: with the release (E11), in `europe-west1` too (user, 2026-12-20)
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
