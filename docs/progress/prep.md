# Prep lane

_Folder `F:\work\hika\hika_prep` · branch `docs/prep` · rules in `docs/agent/pipeline.md`. Max 100 lines._

## Waiting for user

- **What:** plan E5/03 `cart_screen` (draft) · **Why:** 5 decisions (P1-P5) and assumptions S1-S16 need an okay
- **Steps:** answer P1-P5 in the Prep chat, or say «موافق على اختياراتك»
- **After:** plan approved → docs PR merged → listed in «Ready for Build» → step 8: plan E5/04 `cart_discounts`

## Now

- Step 1: E5-E11 design pull ✓ (231 pages, artifact version `1797545463-d6cd`) → list in
  `docs/brief/design/pull-e5-e11.md` → merged (PR #38)
- Step 2: fix plan `docs/plan/menu/09-pre_e5_fixes.md` ✓ approved (P1-P3 = (a)) → merged (PR #39)
- Step 3: E5 cart design review ✓ (research round + 25 points, `docs/plan/cart/00-design-review.md`) → Claude Design
  redesign → re-pulled and checked (artifact `1797565994-01e7`, points fix included)
- Step 4: E5 breakdown ✓ approved (D1-D4 = (a), A1-A6, 6 sub-features ≈ 52 tasks) → `docs/plan/cart/00-breakdown.md`
- Step 5: plan E5/01 `cart_pricing` (backend) ✓ approved (P1-P3 = (a), B1-B14) → `docs/plan/cart/01-cart_pricing.md`
- Step 6: plan E5/02 `cart_preview` (app data) ✓ approved (P1-P3 = (a), C1-C12) → `docs/plan/cart/02-cart_preview.md`
- Step 7: plan E5/03 `cart_screen`: draft written, waiting for the user (P1-P5, S1-S16) →
  `docs/plan/cart/03-cart_screen.md`

## Ready for Build

- menu/09 pre_e5_fixes ✓ merged (PR #39)
- cart/01 cart_pricing ✓ merged (PR #44)
- cart/02 cart_preview ✓ merged (PR #46)

## Open decisions

- `M2-GS-*` guest sheet pages are obsolete in every epic (cart review K1): skip them in the E8, E9, E10 reviews
- For E7: min order on pickup (cart review C2) · E6 takes the cart area row, fee, min order strip and area variants
  (cart breakdown D1)

- Discovery: Telegram cost decision + iOS-later confirmation still marked pending in `docs/plan/00-discovery-notes.md`
- 08-28 shorter banners were built before the v1.2 design: when the user runs the v1.2 prompt
  (`docs/plan/menu/00-design-review.md` § v1.2), re-pull and compare; a difference becomes a Build task
