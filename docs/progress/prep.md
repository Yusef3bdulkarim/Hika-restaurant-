# Prep lane

_Folder `F:\work\hika\hika_prep` · branch `docs/prep` · rules in `docs/agent/pipeline.md`. Max 100 lines._

## Waiting for user

Order (Build comes first):

1. **Cart redesign, round 3** (`docs/plan/cart/00-design-review.md` § Round 3): the user installs the restaurant apps and brings
   screenshots of their carts (empty and full) → review one by one → Claude Design prompt → re-pull → plan cart/07 updated.
   The cart/07 draft is on hold until then, not merged
2. **Plan E6/02** `docs/plan/address/02-address_data.md`: draft saved, paused, waits for «موافق» on H1-H20. Build does not need
   it yet (cart 03-06 and address/01 come before it)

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
- Step 14: plan E6/02 `address_data`: draft in `docs/plan/address/02-address_data.md`, paused, waits for the user (H1-H20)
- Step 15: cart design round 2: V2-V5 ✓, re-pulled and checked (artifact `1797641937-8386`) → plan cart/07 draft

## Ready for Build

- menu/09 pre_e5_fixes ✓ merged (PR #39)
- cart/01 cart_pricing ✓ merged (PR #44)
- cart/02 cart_preview ✓ merged (PR #46)
- cart/03 cart_screen ✓ merged (PR #47)
- cart/04 cart_discounts ✓ merged (PR #48)
- cart/05 edit_from_cart ✓ merged (PR #49)
- cart/06 cross_sell ✓ merged (PR #50)
- address/01 address_backend ✓ merged (PR #55), after E5

## Open decisions

- **Empty cart (V1), before the release:** postponed. Waits for one screenshot of an empty cart from a restaurant app the user
  likes, then made the same way in Hika colours. Do not invent options (`docs/plan/cart/00-design-review.md` § Round 2)
- Before address/03: restaurant phone for `config/app` on `hika-dev` (user) · real areas list from the restaurant
- For E7, E8, E10 from the E6 review: fee by area only, no kilometers, «out of range» = an area with its fee by phone
  (`docs/plan/address/00-design-review.md` § For other epics)
- `M2-GS-*` guest sheet pages are obsolete in every epic (cart review K1): skip them in the E8, E9, E10 reviews
- For E7: min order on pickup (cart review C2) · E6 takes the cart area row, fee, min order strip and area variants
  (cart breakdown D1)

- Discovery: Telegram cost decision + iOS-later confirmation still marked pending in `docs/plan/00-discovery-notes.md`
- 08-28 shorter banners were built before the v1.2 design: when the user runs the v1.2 prompt
  (`docs/plan/menu/00-design-review.md` § v1.2), re-pull and compare; a difference becomes a Build task
