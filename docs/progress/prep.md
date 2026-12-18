# Prep lane

_Folder `F:\work\hika\hika_prep` · branch `docs/prep` · rules in `docs/agent/pipeline.md`. Max 100 lines._

## Waiting for user

- What: Step 1 design pull done (231 E5-E11 pages, list by epic in `docs/brief/design/pull-e5-e11.md`), PR open
- Why: a design pull is merged into `develop` only after the user approves it (pipeline §4)
- User: read the list, say «تمام» (or what is missing)
- After: merge the PR, `git merge origin/develop` into `docs/prep`, then Step 2

## Now

- Step 1: E5-E11 design pull ✓ (231 pages, artifact version `1797545463-d6cd`) → list in
  `docs/brief/design/pull-e5-e11.md` → waiting for the user's okay to merge the docs PR
- Step 2: a small fix plan for the known issues Build can do before E5: menu 05 F4 (cart line built after the gate,
  no double gate) · `ApiResult` value equality · `FirestoreProvider` emulator guard (`!kReleaseMode`) → user
  approves → docs PR merged
- Step 3: E5 cart design review (with the user)

## Ready for Build

- (none yet)

## Open decisions

- Discovery: Telegram cost decision + iOS-later confirmation still marked pending in `docs/plan/00-discovery-notes.md`
- 08-28 shorter banners were built before the v1.2 design: when the user runs the v1.2 prompt
  (`docs/plan/menu/00-design-review.md` § v1.2), re-pull and compare; a difference becomes a Build task
