# Pipeline — how the work runs (Prep + Build)

_Status: **approved** · 2026-12-18 (user). Replaces the old per-task manual flow and the cloud trial scope._
Scope, design flow and quality bar stay as before (full design review, Claude Design rounds, improvements welcome).
Every chat runs on Opus.

## 1. Two lanes

| Lane | Folder | Branch | Does | Never does |
|---|---|---|---|---|
| **Prep** | `F:\work\hika\hika_prep` (git worktree) | `docs/prep` | pulls designs, design review with the user, Claude Design prompts, epic breakdown, sub-feature plans | write code (`lib/`, `test/`, `functions/`, rules, config) |
| **Build** | `F:\work\hika\hika_app` (main folder) | `feat/{name}` | runs approved plans: one fresh subagent per task, tests, reviews, PR, phone build, merge, `hika-dev` deploy | invent design, decide product behavior, edit a plan before it is approved |

- Prep stays **one epic ahead** of Build. When the next epic's plans are merged and Build is still busy,
  Prep may do the design review of the epic after it, then stops.
- Epic order: E5 cart → E6 address → E7 checkout_payment → E8 orders → E9 wallet → E10 account → E11 release.
- A separate Backend lane (`functions/` only) is decided when Build reaches E7.

## 2. Who writes which file

| File | Prep | Build |
|---|---|---|
| `docs/brief/design/project/*` | write | read |
| `docs/plan/{epic}/00-*.md` (breakdown, design review) | write | read |
| `docs/plan/{epic}/NN-*.md` until approved and merged | write | — |
| `docs/plan/{epic}/NN-*.md` after merge | read | write `Status:` and `Result:` only |
| `docs/progress/prep.md` | write | read |
| `docs/progress/build.md`, `docs/progress/known-issues.md` | read | write |
| `lib/`, `test/`, `functions/`, `firestore.rules`, `pubspec.*`, platform folders | — | write |
| `docs/progress.md`, this file, `CLAUDE.md` | only on the user's decision | only on the user's decision |

No file is written by both lanes, so the lanes never conflict.
A wrong or missing thing in an approved plan: Build stops and writes it in `build.md`. Small fix → the user okays
it and Build notes it in the task's `Result:`. Big fix → Prep changes the plan and opens a new docs PR.

## 3. Progress files

- `docs/progress.md` — fixed index: where things are, links. Not a log.
- `docs/progress/prep.md` — Prep: `## Waiting for user` (when stopped) · Now · Ready for Build · Open decisions.
- `docs/progress/build.md` — Build: `## Waiting for user` (when stopped) · Now · Log (one line per task: id, summary,
  commit).
- `docs/progress/known-issues.md` — open known issues only, one entry each; fixed ones are deleted.
- `docs/progress/archive.md` — the old progress file (before 2026-12-18) and anything moved out. Read only when a
  task needs a past detail; never read it whole (it is ~430 KB).
- `prep.md` and `build.md` stay under **100 lines**. Past that, the lane moves finished entries to `archive.md`.
- Details live in the task's `Result:` line in the plan (3 lines max: deviations, decisions, what is left) and in
  the commit message, not in progress.

## 4. Git (Claude runs all of it; the user runs no git command)

- Prep: commits on `docs/prep`. When the user approves a plan (or a design pull / design review), opens a PR
  `docs/prep` → `develop` with `gh` and merges it right away (docs only), then `git merge origin/develop` into
  `docs/prep` before the next step.
- Build: at the start of each sub-feature `git switch develop && git pull`, then `git switch -c feat/{name}`.
  At the start of every later chat on that branch: `git merge origin/develop`. One commit per task, pushed.
- Build merges a sub-feature PR into `develop` **only after the user's «تمام» on the phone run**. The user does not
  need to say «merge»; «تمام» after the phone run is the approval.
- Never: push to `main`, force-push, delete a branch, `git reset --hard` on pushed work. Undo = `git revert`.
- Conventional Commits `type(scope): summary`, no AI attribution (CLAUDE.md C).
- `.claude/settings.json` keeps `git merge`, `git rebase`, `git reset` and `flutter pub add` in `ask`: a local
  `git merge` shows the user an approve prompt (one click). PR merges go through `gh pr merge` / `gh api`.

## 5. Prep — one chat per step

```
design pull (all of E5-E11 once, then re-pulls after Claude Design rounds)
design review of epic N  (with the user) → 00-design-review.md → Claude Design prompt → user runs it → re-pull + check
breakdown of epic N      (with the user) → 00-breakdown.md → approved → docs PR merged
plan N/01, N/02, …       (with the user) → NN-*.md from docs/templates/plan-template.md → approved → docs PR merged
```

- Design source: artifact `https://claude.ai/artifact/PR7RkSdSmEE3Q23nHSnuCa` (slug
  `b586dc91-b983-40e0-ad1a-f071b4b56cc7`, files under `project/`). Pull = `list_files` → `read_file` with `paths` →
  copy into `docs/brief/design/project/`. Remote files are LF and local CRLF: compare by content, not by hash.
- Plans: tasks ordered domain → data → presentation → wiring; each task lists exact `Touch` files, `Model: Opus`,
  `Owner`, `Status: todo`. The plan header says `Status: approved` with the date only after the user approves.
- After the plan is merged, `prep.md` «Ready for Build» gets one line: `{epic}/NN ✓ merged (PR #n)`.

## 6. Build — one chat per sub-feature

```
orchestrator (reads: CLAUDE.md, docs/progress/build.md, the plan, known-issues.md if the plan names one)
 loop:
  1. next task = first `Status: todo` in the plan · a stop point (§7)? → stop protocol (§8)
  2. fresh subagent (Opus) gets the task text: implement the Touch files + tests → dart analyze → flutter test
     → /flutter-code-review (no Handoff) → returns a short summary
  3. orchestrator checks: only the task's Touch files changed · analyze clean · all tests pass
     · a check fails → one fix attempt (`@debugger` for a bug) → still failing → stop
  4. plan: `Status: done` + `Result:` · build.md: one log line · one commit · push
 end of the sub-feature:
  `@code-reviewer` (opus) on `git diff develop...HEAD` → major findings = one fix round (new tasks), nits →
  known-issues.md · backend tested on the local Emulator · PR to develop · dev build on the phone
  (`flutter run --flavor dev -t lib/main_dev.dart`) with a check list → stop for the user's phone run
  → «تمام» → merge → `git switch develop && git pull` → deploy rules / functions / seeds to `hika-dev` from
  `develop` when the sub-feature changed them → next sub-feature
```

- `hika-dev` is deployed **only from `develop`**, never from a feature branch. Before the merge, backend changes
  are tried on the local Emulator (`USE_EMULATOR`).
- Only Build installs builds on the phone.
- Build starts a sub-feature only when its plan is merged in `develop` and listed in `prep.md` «Ready for Build».

## 7. Build stop points

| When | The user does |
|---|---|
| Sub-feature done: PR open, build on the phone | runs the check list, says «تمام» or the problem |
| A decision or assumption that is not in the approved plan | answers in the Build chat |
| A design that is missing, unclear or needs a change | goes to Prep (design review → Claude Design → re-pull), then «كمل» in Build |
| A check still failing after one fix attempt | picks a way, or asks for `@debugger` |
| A new package | approves or refuses |
| A task with `Owner: User` or `Shared` | does the step |
| Anything on Firebase prod | approves the exact commands |

## 8. Stop protocol (both lanes)

1. Write `## Waiting for user` at the top of the lane's progress file: what · why · the user's exact steps ·
   what happens after the answer. Commit + push.
2. `PushNotification` with one line that leads with the action (e.g. «Build: E5/01 جاهز للتجربة على الموبايل»).
   The Windows notification from the Stop hook (§10) fires on its own as well.
3. Ask in the chat, Egyptian Arabic, one short request. Do nothing else until the user answers.

## 9. Chat start and context

- First step of every chat: `pwd` and `git branch --show-current`. Not the lane's folder or branch → stop and tell
  the user before touching anything.
- New chat at **40 %** context: finish the task in hand (never stop mid-task), update the lane's progress file,
  commit + push, give the starter message.
- Build has no «half a task per chat» rule: the subagents keep the orchestrator small.

### Starter messages

```
Prep — F:\work\hika\hika_prep على docs/prep
اقرا docs/agent/pipeline.md و docs/progress/prep.md
الخطوة الجاية: <step>
```

```
Build — F:\work\hika\hika_app
اقرا docs/agent/pipeline.md و docs/progress/build.md
كمل: <epic>/<NN-name> من التاسك <id>
```

## 10. Notifications

- `PushNotification` at every stop (§8). It reaches the phone when Remote Control is connected.
- Windows notification with sound from a local hook (not in the repo, per machine):
  `hika_app\.claude\settings.local.json` → `Stop` + `Notification` hooks; `hika_prep\.claude\settings.local.json`
  → `Notification` hook. Both run `C:\Users\Darwish\.claude\hooks\notify.ps1`.

## 11. Start (2026-12-18)

| | Prep | Build |
|---|---|---|
| 1 | pull all E5-E11 design pages | close E4: user okays the 08-28 phone check → task 18 done → merge PR #36 |
| 2 | small fix plan for the known issues Build can do before E5 (menu 05 F4 cart line after the gate + double tap · `ApiResult` equality · `FirestoreProvider` emulator guard) → approved → merged | waits for the fix plan, then runs it |
| 3 | E5 design review → breakdown → plans | E5 when its first plan is merged |

- 08-28 was built before the v1.2 design. When the user runs the v1.2 prompt (`docs/plan/menu/00-design-review.md`
  § v1.2) in Claude Design, Prep re-pulls and compares; any difference becomes a Build task.
