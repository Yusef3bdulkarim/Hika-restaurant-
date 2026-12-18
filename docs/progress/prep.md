# Prep lane

_Folder `F:\work\hika\hika_prep` · branch `docs/prep` · rules in `docs/agent/pipeline.md`. Max 100 lines._

## Waiting for user

- What: approve `docs/plan/menu/09-pre_e5_fixes.md` (Step 2) and answer P1-P3
- Why: product behavior (P1, P2) and a test exception (P3) are the user's call
- Steps: read the plan, answer P1-P3 in the Prep chat (or «موافق» = the recommended options)
- After: decisions into the plan, `Status: approved`, docs PR → `develop` merged, «Ready for Build» line

## Now

- Step 1: E5-E11 design pull ✓ (231 pages, artifact version `1797545463-d6cd`) → list in
  `docs/brief/design/pull-e5-e11.md` → merged (PR #38)
- Step 2: draft `docs/plan/menu/09-pre_e5_fixes.md` written (ApiResult equality already fixed in `371de59` →
  only the known-issue entry goes). A small fix plan for the known issues Build can do before E5: menu 05 F4 (cart line built after the gate,
  no double gate) · `ApiResult` value equality · `FirestoreProvider` emulator guard (`!kReleaseMode`) → user
  approves → docs PR merged
- Step 3: E5 cart design review (with the user)

## Ready for Build

- (none yet)

## Open decisions

- Discovery: Telegram cost decision + iOS-later confirmation still marked pending in `docs/plan/00-discovery-notes.md`
- 08-28 shorter banners were built before the v1.2 design: when the user runs the v1.2 prompt
  (`docs/plan/menu/00-design-review.md` § v1.2), re-pull and compare; a difference becomes a Build task
