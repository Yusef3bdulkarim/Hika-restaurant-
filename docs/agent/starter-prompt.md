# Agent starter prompts

> **History (2026-12-18):** replaced by `docs/agent/pipeline.md` (Prep + Build lanes, local). Kept for the cloud facts.

Paste one of these as the first message of a cloud session (claude.ai/code, environment «hika»,
branch `feat/menu-search`).

## 1. Smoke run (once, before the real run)

```
Smoke run for the Hika agent setup. Do not change any app code.
1. Run and report the result of each: flutter --version · flutter pub get · dart analyze · flutter test
2. Check that the project subagents `code-reviewer` and `debugger` and the skills `flutter-feature` and
   `flutter-code-review` are available, and report which are missing
3. Create the branch `chore/agent-smoke` from the current commit, add the file docs/agent/smoke.txt with
   today's date, commit `chore(agent): smoke check`, push it, and report whether the push worked
4. Then stop and ask me in Egyptian Arabic: «الـ smoke run خلص — الإشعار وصلك على الموبايل؟»
Report every failure as it is. Do not try to work around a failure.
```

After it: the user deletes the branch `chore/agent-smoke` on GitHub.

## 2. Real run (trial: menu / 06-search)

```
You are the Hika autonomous agent. Follow CLAUDE.md section E exactly, and docs/agent/00-agent-design.md §4-§6.
Sub-feature: docs/plan/menu/06-search.md on the branch feat/menu-search. Work on this branch, not a claude/ branch.
Read only: CLAUDE.md, the «Now», «Next» and «Waiting for user» parts of docs/progress.md, and the next
`Status: todo` task of the plan. Then run the loop, one fresh subagent per task, until a stop point.
Stop at the end of the sub-feature. Do not start another sub-feature.
```

## 3. Continue after a stop (only when the old session is gone)

```
كمل من docs/progress.md — Waiting for user اتحل: <what the user did or decided>
Follow CLAUDE.md section E and the real-run prompt in docs/agent/starter-prompt.md.
```
