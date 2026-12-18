# Build lane

_Folder `F:\work\hika\hika_app` · branch `feat/{name}` · rules in `docs/agent/pipeline.md`. Max 100 lines._

## Waiting for user

- **What:** phone run of menu/09 pre_e5_fixes (PR #41)
- **Why:** sub-feature done (3 tasks, `@code-reviewer` PASS); no phone was connected for the dev build
- **User steps:** connect the phone (USB debugging) → say «كمل» → Build runs `flutter run --flavor dev -t lib/main_dev.dart`
  → run the check list at the end of `docs/plan/menu/09-pre_e5_fixes.md` → «تمام» or the problem
- **After «تمام»:** merge PR #41 → `git switch develop && git pull` → no `hika-dev` deploy (no rules / functions / seeds changed)

## Now

- menu/09 pre_e5_fixes on `feat/pre-e5-fixes`: tasks 01-03 done, `@code-reviewer` PASS (nits → known-issues), PR open, phone run next
- `hika-dev` already has the E4 rules and seeds (deployed in 08-18 from `feat/menu-home`, before the pipeline)

## Log

- 2026-12-18 · pipeline started · history before this date is in `docs/progress/archive.md`
- 2026-12-18 · E4 menu / 08 home: task 18 done (phone run okayed by the user) · PR #36 merged (`54bdb7c`)
- 2026-12-18 · menu/09 task 01: `addToCart` builds the line after the gate, one add at a time per `CartBloc`
- 2026-12-18 · menu/09 task 02: item and meal pages build the line from the live state after the gate
- 2026-12-18 · menu/09 task 03: `FirestoreProvider` uses the emulator only outside release
