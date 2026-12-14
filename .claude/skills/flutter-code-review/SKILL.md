---
name: flutter-code-review
description: Per-task self-review before a task is marked done, then writes the task Handoff. Use when a task is finished, or when the user says "task done", "finished", "review this".
allowed-tools: Read Grep Glob Write Bash(git diff *) Bash(git status *) Bash(dart analyze *) Bash(flutter test *)
---

# Task Self-Review → Handoff

Read-only review of the current task's uncommitted changes. Do not modify code here.
If anything fails: list the fixes and stop — no Handoff until it passes.

## 1) Gather
- Read the current task in its plan file (`docs/plan/...`): goal, files to touch, files NOT to touch, done criteria
- `git status --short` (new files don't appear in `git diff`) and `git diff --stat`, then `git diff`
- Run `dart analyze` and `flutter test`

## 2) Check

**Scope (AI-code)**
- [ ] Changed files match the task's list exactly — anything extra is justified or removed
- [ ] Nothing unrequested: no "just in case" code, unused params/options, speculative abstractions
- [ ] No comments that only restate the code
- [ ] Every package import exists in `pubspec.yaml`; every API/method used really exists
- [ ] Every assumption made about unclear requirements is listed for the Handoff

**Correctness**
- [ ] Task goal and done criteria met
- [ ] Null, empty, loading and error paths handled; no silent failures or silent defaults

**Architecture**
- [ ] Layers respected; no business logic in presentation; domain has no Flutter imports
- [ ] Bloc depends only on use cases; sealed events/states; transformer chosen deliberately
- [ ] Shared code in `core/`, nothing duplicated

**Tests**
- [ ] Tests exist for every layer touched and follow the current learning stage
- [ ] Each test would fail if the code it covers broke (not testing the mock)
- [ ] One behavior per test; names read `should <result> when <condition>`

**Safety & hygiene**
- [ ] `dart analyze` clean; all tests pass
- [ ] No secrets, sensitive logs, unvalidated input
- [ ] No heavy work or controller creation in `build()`; controllers disposed; `const` used
- [ ] No print, dead code, unused imports or TODO

## 3) Write the Handoff
If everything passes, write `docs/learning/{epic}-NN-TT-{task}.md` from `docs/templates/handoff-template.md`.
Short bullets only — Gemini expands them for the user. Then reply in chat with: PASS + the Handoff path.
