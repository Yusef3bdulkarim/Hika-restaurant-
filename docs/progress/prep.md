# Prep lane

_Folder `F:\work\hika\hika_prep` · branch `docs/prep` · rules in `docs/agent/pipeline.md`. Max 100 lines._

## Now

- Step 1: pull every E5-E11 design page from the artifact into `docs/brief/design/project/` (M5-*, M2-07A area,
  M2-07B location permission, M2-07C address, M2-GS-*, M3-10 notifications and any later module) → list what came
  in, by epic → docs PR merged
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
