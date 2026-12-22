# Prep lane

_Folder `F:\work\hika\hika_prep` · branch `docs/prep` · rules in `docs/agent/pipeline.md`. Max 100 lines._

## Waiting for user

- **What:** run the E8 prompt in Claude Design: `docs/plan/orders/00-design-review.md` § «Claude Design prompt · E8»
- **Why:** every point of the E8 review is decided, the pages must follow before the breakdown
- **Steps:** copy the block between the ``` lines → paste it in the Hika project of Claude Design → wait until it ends → tell Prep «خلص»
- **After:** Prep re-pulls the changed pages, checks them against the decisions, then starts the E8 breakdown

## Now

- Step 1: E5-E11 design pull ✓ (231 pages, artifact version `1797545463-d6cd`) → list in
  `docs/brief/design/pull-e5-e11.md` → merged (PR #38)
- Step 2: fix plan `docs/plan/menu/09-pre_e5_fixes.md` ✓ approved (P1-P3 = (a)) → merged (PR #39)
- Step 3: E5 cart design review ✓ (research round + 25 points, `docs/plan/cart/00-design-review.md`) → Claude Design
  redesign → re-pulled and checked (artifact `1797565994-01e7`, points fix included)
- Step 4: E5 breakdown ✓ approved (D1-D4 = (a), A1-A6, 6 sub-features ≈ 52 tasks) → `docs/plan/cart/00-breakdown.md`
- Step 5: plan E5/01 `cart_pricing` (backend) ✓ approved (P1-P3 = (a), B1-B14) → `docs/plan/cart/01-cart_pricing.md`
- Step 6: plan E5/02 `cart_preview` (app data) ✓ approved (P1-P3 = (a), C1-C12) → `docs/plan/cart/02-cart_preview.md`
- Step 7: plan E5/03 `cart_screen` ✓ approved (P1-P5 = (a), S1-S16) → `docs/plan/cart/03-cart_screen.md`
- Step 8: plan E5/04 `cart_discounts` ✓ approved (P1-P4 = (a), T1-T14) → `docs/plan/cart/04-cart_discounts.md`
- Step 9: plan E5/05 `edit_from_cart` ✓ approved (P1-P3 = (a), E1-E13) → `docs/plan/cart/05-edit_from_cart.md`
- Step 10: plan E5/06 `cross_sell` ✓ approved (P1-P3 = (a), X1-X12) → `docs/plan/cart/06-cross_sell.md`
- Step 11: E6 address design review ✓ (22 points, `docs/plan/address/00-design-review.md`) → Claude Design redesign →
  re-pulled and checked (artifact `1797635600-e24d`)
- Step 12: E6 breakdown ✓ approved (D1-D4 = (a), A1-A14, 5 sub-features ≈ 56 tasks) → `docs/plan/address/00-breakdown.md`
- Step 13: plan E6/01 `address_backend` ✓ approved (P1 = (a), G1-G15) → `docs/plan/address/01-address_backend.md`
- Step 14: plan E6/02 `address_data` ✓ approved (H1-H20, H18 = (b)) → `docs/plan/address/02-address_data.md`
- Step 15: cart design rounds 2 and 3 ✓ (artifact `1797697192-6606`) → plan cart/07 `cart_redesign` ✓ approved (P1 = (a), J1-J14)
- Step 16: plan E6/03 `cart_delivery` ✓ approved (P1, P2 = (a), P3 texts, K1-K22) → `docs/plan/address/03-cart_delivery.md`
- Step 17: plan E6/04 `address_form` ✓ approved (P1, P2 = (a), P3 texts, M1-M22, new package `geolocator`) → `docs/plan/address/04-address_form.md`
- Step 18: plan E6/05 `my_addresses` ✓ approved (P1 = (b), P2 = (a), P3 texts, N1-N22) → `docs/plan/address/05-my_addresses.md`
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
- Step 35 (next): re-pull E8 after the user runs the prompt, check it, then the E8 breakdown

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

## Open decisions

- Every plan from here on counts its server calls and Firestore reads: stay in the free limits as much as possible. Whole app: read
  once, ask again only when something changed or the server is really needed (user, 2026-12-20). Example: «Server calls»
  in `docs/plan/checkout_payment/06-checkout_screen.md`
- To offer after plan E7/06: a look at what the built parts read today (menu, offers, areas, config, favorites, the profile at every start) against the same rule
- Every step that only the user can do (bot, Storage, InstaPay link, real data): the lane guides it in the chat, one step at a time, and checks
  it before the next (user, 2026-12-20)
- For the E8 breakdown: the points left open in `docs/plan/orders/00-staff-bot.md` (refund button, fee on the tracking page)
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
