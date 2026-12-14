# CLAUDE.md — Project

<!-- Global rules live in ~/.claude/CLAUDE.md — don't repeat them here.
Fill Project Context at the start of each app. -->

## Project Context
- **Client:** Hika — pizza & feteer restaurant, Egypt, single branch
- **App:** Hika customer app (Flutter, Android + iOS). Arabic only, full RTL, strings as l10n keys. Admin panel = later phase
- **App text:** no tashkeel (no shadda, tanween, harakat: «تعذر» not «تعذّر», «جدا» not «جداً») and no punctuation
  (، . ؟ ! : ; « » ( ) [ ] · …) in any user-facing Arabic string (ARB, gallery samples, test strings).
  Exceptions: the currency `ج.م`, number / time formatting (`25,000`, `13.50`, `9:30`),
  and email addresses (`ahmed@gmail.com`)
- **API Base URL:** TBD (backend not decided)
- **API Docs:** TBD
- **Auth:** Google / Apple sign-in + phone (guest browsing allowed). Firebase Auth + callable completeProfile
- **Brief:** `docs/brief/` (design brief source: Claude Design artifact)

---

## A) Flutter Rules

1. **State:** Bloc only — no Cubit, Riverpod, Provider or GetX
   - Events are `sealed class`es. States are `sealed class`es, or one `final class` with a `ViewStatus`
     for data screens (list / details). Blocs depend only on use cases
   - Use `bloc_concurrency` transformers when event concurrency matters (e.g. `droppable` on submit)
   - `setState` only for local UI state, in the smallest widget possible
2. **No code generation:** no Freezed, build_runner, json_serializable, Retrofit or mockito
   - Use `sealed class`, `switch` expressions and records. Handle `ApiResult` with `switch`, never `.when()`
3. **Domain purity:** no `package:flutter/...` import anywhere under `domain/`
4. **Structure:** `lib/features/{feature}/data|domain|presentation`, shared code in `lib/core/`.
   Scaffolding patterns are in the `/flutter-feature` skill
5. **Errors:** data layer maps exceptions to typed `Failure`; repositories and use cases return
   `ApiResult<T>`; presentation maps failures to messages and states.
   `fromJson` fails loudly on missing required fields — no `?? ''` defaults
6. **DI:** `get_it`, registered in `lib/core/di/`. Blocs as `registerFactory`; app-lifetime global Blocs (e.g. `AppConfigBloc`) as `registerLazySingleton`
7. **Build discipline:** `const` wherever possible; never create controllers or focus nodes in `build()`;
   dispose them; small composed widgets; `BlocBuilder`/`BlocSelector` on the smallest widget that needs the state
8. **Tests:** `mocktail` + `bloc_test`; `test/` mirrors `lib/`; Arrange-Act-Assert;
   `group` per class/method; names read `should <result> when <condition>`

---

## B) Workflow

**Planning (Opus, Plan Mode, one chat each):**
- Project discovery (once, new project): read the user's project files in `docs/brief/`, ask
  questions in grouped batches until the picture is complete, saving answers as you go →
  `docs/plan/00-project-overview.md` (goal, users/roles, features, screens, APIs, constraints,
  open questions) → `docs/plan/00-architecture.md` (stack & package decisions with reasons) →
  `docs/plan/00-roadmap.md` (epics in order, dependencies, milestones). User approves each file
- Epic breakdown → `docs/plan/{epic}/00-breakdown.md`
- Sub-feature plan → `docs/plan/{epic}/NN-{name}.md` from `docs/templates/plan-template.md`.
  Small tasks (< ~150 diff lines), ordered domain → data → presentation → wiring

**Per task (Sonnet by default, Opus for sensitive or complex tasks):**
1. Implement only what the task says, touching only its listed files. I write the code and all its tests
2. Run `dart analyze` and `flutter test`
3. Run `/flutter-code-review` (review only — no Handoff)
4. Update `docs/progress.md`
5. Give the git commands (commit message included)

**Task is done when:** only planned files changed · analyze clean · tests written and all passing ·
null/empty/loading/error covered · no print, dead code, unused imports or TODO ·
progress updated · user reviewed and committed (agent runs: committed and pushed by the agent, section E)

**Sub-feature is done when:** all tasks done · `@code-reviewer` passes on `git diff develop...HEAD`
(`opus` for auth/security, `sonnet` otherwise) · user ran the flow manually · PR to `develop`.
`@code-reviewer` is mandatory before merging `develop` → `main`.

**Bugs:** use `@debugger`; it writes the root cause into `docs/progress.md`.

**No Learning Mode** (dropped 2026-12-09): no Handoffs, no `docs/learning/` files, no quiz, no stages.

---

## C) Git
- `main` (releases) ← `develop` ← `feat/{name}` (branch from `develop`, PR back to `develop`)
- One commit per task; Conventional Commits `type(scope): summary`; no AI attribution
- Manual chats: the user runs git. If the user says "كمّل", I take over
- Agent runs: the agent runs git as section E says

## D) Context Handoff
On 60% context or `handoff`: update `docs/progress.md` (current task, next task, open decisions,
known issues) and give the starter message: "كمّل من docs/progress.md — التاسك الجاية: ..."

## E) Autonomous agent (cloud)
Design, decisions and setup: `docs/agent/00-agent-design.md`. Starter prompt: `docs/agent/starter-prompt.md`.
Applies only to a session started with that prompt. Scope now: the trial on `menu/06-search`.

- **Loop:** next `Status: todo` task in the plan → one fresh subagent per task (model = the task's `Model:`) →
  implement + tests → `dart analyze` + `flutter test` → `/flutter-code-review` (no Handoff) → task `Status: done`
  + `docs/progress.md` → one commit → the orchestrator checks (clean tree, only the task's «Touch» files + plan +
  progress, analyze and tests clean) → `git push` → next task
- **Git:** commit and push on the sub-feature branch only. PR to `develop` through `gh api` (REST). Merge into
  `develop` only after the user approves the sub-feature. Never push to `main`, never force-push, never delete a branch
- **Stop and wait for the user:** a design that is missing from `docs/brief/design/project/` or any design change ·
  a product decision or an assumption that is not already approved · a task with `Owner: User | Shared`
  (device run) · a check still failing after one fix attempt · a new package · the end of the sub-feature
  (after `@code-reviewer` and the PR, before the merge) · anything on Firebase prod
- **Stop protocol:** write `## Waiting for user` at the top of `docs/progress.md` (what · why · the user's exact
  steps · what happens after the answer) → commit `docs(progress): …` + push → ask in the session, in
  Egyptian Arabic, one short request → do nothing else until the user answers
- **Never decide alone:** no invented design, no assumed product behavior, no skipped or weakened test to pass a check

