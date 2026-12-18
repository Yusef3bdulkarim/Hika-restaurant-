# Prep lane

## Waiting for user

- **What:** run the E5 cart prompt in Claude Design (`docs/plan/cart/00-design-review.md` § «Claude Design prompt · M5-15»)
- **Why:** research round + 25 points (K1-K5, C1-C7, Q1-Q4, R1-R8 + R6b) agreed one by one on 2026-12-18; the page is restructured, so it must change before the breakdown
- **Steps:** open the Claude Design project → paste the prompt → let it redesign M5-15-Cart + M5-15-Parts → say «خلصت» here
- **After:** Prep re-pulls M5-15 from the artifact, checks every prompt point, then E5 breakdown

_Folder `F:\work\hika\hika_prep` · branch `docs/prep` · rules in `docs/agent/pipeline.md`. Max 100 lines._

## Now

- Step 1: E5-E11 design pull ✓ (231 pages, artifact version `1797545463-d6cd`) → list in
  `docs/brief/design/pull-e5-e11.md` → merged (PR #38)
- Step 2: fix plan `docs/plan/menu/09-pre_e5_fixes.md` ✓ approved (P1-P3 = (a)) → merged (PR #39)
- Step 3: E5 cart design review ✓ agreed with a research round (`docs/plan/cart/00-design-review.md`) → prompt given → waiting for the
  Claude Design run → re-pull + check ← next
- Step 4: E5 breakdown

## Ready for Build

- menu/09 pre_e5_fixes ✓ merged (PR #39)

## Open decisions

- `M2-GS-*` guest sheet pages are obsolete in every epic (cart review K1): skip them in the E8, E9, E10 reviews
- For E7: min order on pickup (cart review C2) · for the E5 breakdown: the area row before E6 (7A) exists

- Discovery: Telegram cost decision + iOS-later confirmation still marked pending in `docs/plan/00-discovery-notes.md`
- 08-28 shorter banners were built before the v1.2 design: when the user runs the v1.2 prompt
  (`docs/plan/menu/00-design-review.md` § v1.2), re-pull and compare; a difference becomes a Build task
