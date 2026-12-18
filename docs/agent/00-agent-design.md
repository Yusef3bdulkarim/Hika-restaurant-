# Autonomous agent — design

> **History (2026-12-18):** replaced by `docs/agent/pipeline.md` (Prep + Build lanes, local). Kept for the cloud facts.

_Status: **approved** · 2026-12-14 · O1-O7 = as proposed (user). Setup files: `setup.sh`, `starter-prompt.md`._

Goal: a cloud agent runs the per-task flow of `CLAUDE.md` (implement → analyze + test → self-review → progress →
commit) by itself with the laptop off, and stops only where the user is needed.

## 1. Decisions (user, 2026-12-14)

| # | Topic | Decision |
|---|---|---|
| U1 | Where | Cloud only (claude.ai/code) |
| U2 | Rhythm | Continuous: the next task starts as soon as the previous one is committed. Each task gets a fresh context |
| U3 | Scope | Trial on `06-search` only: 06-04 … 06-12. Widening is decided after the trial |
| U4 | Git | Agent commits (one per task), pushes, opens the PR, and merges into `develop` **after** the user approves the sub-feature. `main` stays with the user |
| U5 | Plans | Agent writes plans itself; stops only when a plan has decision points or assumptions |
| U6 | Stop points | Device run · new design / design change / design review · end of sub-feature (after `@code-reviewer`, before merge) · any failure not fixed on the first attempt |
| U7 | While waiting | Full stop. One open branch at a time |
| U8 | Device run | User builds from the laptop (`git pull` + `flutter run`) |
| U9 | Design | Any new design is laptop work in a normal chat (Claude Design → `docs/brief/design/project/`) |
| U10 | Firebase | Agent may deploy to `hika-dev` only, never prod. Not needed for 06 (no backend) → the service account is set up when the scope widens |
| U11 | Notifications | **None** (changed 2026-12-14: the user's mobile app has no Code tab and smoke run 1 raised no notification; Telegram was offered and declined). The user opens claude.ai/code in the browser to see whether the agent is waiting |
| U12 | Before start | 06-03 is finished in a normal chat, committed and pushed by the user. Unrelated local files (generated plugin registrants, `devtools_options.yaml`, `android/build/`) stay local |

## 2. Verified facts (official docs, code.claude.com/docs, read 2026-12-14)

| # | Fact | Source page |
|---|---|---|
| F1 | Cloud image = Ubuntu 24.04, Node, Java 21, git, `gh`. **Flutter, Dart and the Android SDK are not preinstalled** → installed by the environment setup script (runs as root, must exit 0, should finish in ~5 min to be cached, rebuilt about every two days) | `cloud-environments` |
| F2 | Default network = Limited. `github.com`, `storage.googleapis.com`, `*.googleapis.com`, `pub.dev` are on the allowlist | `cloud-environments` |
| F3 | VM ≈ 4 vCPU, 16 GB RAM, 30 GB disk. Idle VMs pause and may be reclaimed. Max session duration: **not documented** | `cloud-environments` |
| F4 | Loaded from the repo: `CLAUDE.md`, `.claude/settings.json` hooks and **deny / ask** rules, `.claude/agents/`, `.claude/skills/`, `.claude/rules/`. **Not loaded:** `allow` rules, and everything under the laptop `~/.claude` (global `CLAUDE.md`, agents, skills, plugins, memory, hooks) | `claude-code-on-the-web` |
| F5 | Runs start in auto mode. A run **still stops on an `ask` rule** and waits until someone answers | `claude-code-on-the-web` |
| F6 | Git goes through a proxy with the Claude GitHub App. Default push branch prefix is `claude/`, but the proxy does not restrict which branch is updated — protection is done with GitHub rulesets. Branch deletion is rejected | `claude-code-on-the-web` |
| F7 | `gh pr …` / `gh issue …` are rejected (GraphQL, 403). `gh api` (REST) works. Opening a PR: documented. **Merging a PR: not documented** | `claude-code-on-the-web` |
| F8 | Phone push is documented **only for Remote Control (local sessions)**. Push from a cloud session: **not documented**. Replying to a cloud session from the mobile app: documented | `remote-control`, `mobile` |
| F9 | A cloud session starting another cloud session: **not documented**. Scheduled tasks: fresh session per run, minimum interval 1 hour, clone the default branch, triggers = schedule / API / GitHub PR, release, issue events (no push event). Research preview | `routines` |
| F10 | Usage limit hit mid-run: the run stops. Auto-continue after the reset is documented for local sessions only | `routines`, `errors` |
| F11 | A subagent's `model` in frontmatter accepts `sonnet` / `opus`; cloud-specific confirmation not documented | `sub-agents` |
| F12 | Environment variables are readable by anyone using the environment; secrets should not go in the setup script | `cloud-environments` |

## 3. What the facts change (needs the user)

- **O1 Notifications (F8).** A phone push from a cloud session is not documented, so U11 cannot be promised yet.
  Proposal: step 1 of the trial is a smoke run that stops and asks a question. Push arrives → U11 stands.
  No push → the user picks a fallback (GitHub mention on the PR, or Telegram) before the real run.
- **O2 Continuous run (F9, F10).** There is no documented way for one session to start the next. Proposal for the
  trial: **one cloud session for the sub-feature**; it runs each task in a **fresh subagent** (fresh context per
  task = the 40 % / half-task rule), model taken from the task's `Model:` field. State lives in
  `docs/progress.md` and is pushed after every task, so if the session dies (usage limit, VM reclaimed) a new
  session continues with the starter message. No scheduled watchdog in the trial; added later only if the trial
  shows it is needed.
- **O3 `.claude/settings.json` (F4, F5).** The current `ask` rules on `git add / commit / push / checkout / switch`
  would stop the agent at every commit. Proposal: remove these five from `ask`; keep `git merge / rebase / reset`
  and `flutter pub add` in `ask`. Side effect: local chats stop asking for these five too. A new package would
  still stop the agent (none planned in 06).
- **O4 Protect `main` (F6).** The agent's credentials can technically push to any branch. Proposal: the user adds
  a GitHub ruleset on `main` (no direct push). `develop` is updated only by merging the PR through `gh api`.
- **O5 Rules that live on the laptop (F4).** The cloud sees none of them. Proposal, all copied into the repo:
  - global `~/.claude/CLAUDE.md` → `.claude/rules/global.md` (same text)
  - `code-reviewer.md`, `debugger.md` → `.claude/agents/`. In `debugger`, the «Learning note» section is replaced
    by «write the root cause into `docs/progress.md`» (matches `CLAUDE.md` B, Learning Mode dropped)
  - skills `flutter-feature`, `flutter-code-review` → `.claude/skills/`
  - memory rules that still apply (questions in Egyptian Arabic · design changes go through Claude Design) →
    written into the agent rules below
- **O6 `CLAUDE.md` edits.** Add a section «E) Autonomous agent» (text of §4-§6 below, shortened) and scope the two
  rules it replaces to manual chats: C «The user runs git» and B «user reviewed and committed».
  The rule «no AI attribution» in commits stays.
- **O7 Merge by the agent (F7).** Not documented. Tested at the end of the trial with
  `gh api -X PUT repos/{owner}/{repo}/pulls/{n}/merge`. If refused → the user merges, the agent continues after.

## 4. Run model (trial)

```
user starts one cloud session on feat/menu-search with the starter prompt
└─ orchestrator (reads only: CLAUDE.md, progress «Now / Next / Waiting», the next task in the plan)
   loop:
   1. next task = first `Status: todo` in docs/plan/menu/06-search.md
   2. stop point? (§5) → stop protocol (§6)
   3. spawn a fresh subagent (model = task `Model:`) with the task text only:
      implement listed files + tests → dart analyze → flutter test → /flutter-code-review →
      task `Status: done` + docs/progress.md → one commit `type(scope): summary`
   4. orchestrator checks: tree clean · commit touches only the task's «Touch» files (+ plan, progress) ·
      analyze and tests clean → `git push`
      any check fails → one fix attempt by the subagent (`@debugger` for a bug) → still failing → stop (§6)
   5. back to 1
```

End of the sub-feature (after 06-12): `@code-reviewer` on `git diff develop...HEAD` (sonnet, per the breakdown) →
`NEEDS_CHANGES`: one fix round, then stop · `PASS`: open the PR to `develop` with `gh api`, stop for the user's
review → user approves → merge (O7) → update `docs/progress.md` → stop (end of the trial scope, U3).

## 5. Stop points in 06

| When | Why | The user does |
|---|---|---|
| A task needs a design that is not in `docs/brief/design/project/`, or a design change | U6, U9 | Laptop chat: agree → Claude Design prompt → pull the design → push → «كمل» |
| A plan / task needs a product decision or an assumption not already approved | U5 | Answers the question in the session |
| 06-11 Device run (`Owner: Shared`) | U6, U8 | `git pull` + `flutter run` on the laptop, runs the checklist the agent wrote, replies with findings |
| A check still failing after one fix attempt | U6 | Reads the cause, decides |
| `flutter pub add` or `git merge / rebase / reset` | O3 | Approves or refuses the prompt |
| After `@code-reviewer` PASS + PR opened | U4, U6 | Reviews the PR, replies «وافقت» → agent merges |

## 6. Stop protocol

1. Write `## Waiting for user` at the top of `docs/progress.md`: what is needed · why · exact steps for the user ·
   what the agent does after the answer. Commit (`docs(progress): …`) and push
2. Ask in the session in Egyptian Arabic, short, one request (no notification, U11: the user checks the session)
3. Do nothing else until the user answers (U7)
4. If the session is gone when the user comes back: new cloud session with
   «كمل من docs/progress.md — Waiting for user اتحل: …»

## 7. Setup checklist (after approval, in order)

| # | Step | Who |
|---|---|---|
| 1 | Finish 06-03 half 2 in a normal chat, commit, push `feat/menu-search` | Claude + user |
| 2 | Repo changes O3, O5, O6 on a branch `chore/agent-setup` → PR → `develop`, then merged into `feat/menu-search` | Claude writes, user commits |
| 3 | claude.ai/code: connect the Claude GitHub App to the repo · create an environment «hika» · network Limited (default) | User |
| 4 | Environment setup script: Flutter 3.47.7 stable Linux from `storage.googleapis.com` → `/opt/flutter`, `flutter` and `dart` linked into `/usr/local/bin` (exact URL checked when writing the script) | Claude writes, user pastes |
| 5 | GitHub ruleset on `main` (O4) | User |
| 6 | Smoke run: a cloud session that only runs `flutter --version`, `flutter pub get`, `dart analyze`, `flutter test`, pushes an empty-change check to a throwaway branch, then asks a question → checks F1, F2, F6, F11 and O1 | User starts, both read the result |
| 7 | Real run: start the session on `feat/menu-search` with the starter prompt (written in step 2) | User |

## 8. After the trial — what we judge

Tasks finished without help · stops that were justified vs. noise · any task that touched unplanned files ·
notification reached the phone (O1) · session survived the whole sub-feature or had to be restarted (O2) ·
merge worked (O7) · usage consumed. Then: widen to 07 / 08 or change the design.
