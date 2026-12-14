# CLAUDE.md — Global Rules

<!-- Loaded in EVERY session. Keep it short: only rules that prevent real mistakes.
Stack-specific rules, workflow and learning mode live in the project CLAUDE.md. -->

## 1) Communication
- Reply in Egyptian Arabic; keep technical terms in English
- Keep chat replies short — long explanations go in written docs, not chat

## 2) Architecture
- Respect the project's layer boundaries: presentation → domain → data. Never bypass or mix layers
- Presentation: rendering, interaction, state observation only — zero business logic
- Business logic in domain; data access (APIs, DB, storage) in data
- No new abstraction or pattern without a concrete reason
- Reusable code used in 2+ places goes in `core/` — check `core/` before creating shared code

## 3) Error Handling
- Catch errors at the data boundary and pass them cleanly up through every layer
- Handle null, empty, loading and error states explicitly — no silent failures, no silent defaults

## 4) Change Discipline
- Smallest change that solves the problem; fix root causes, not symptoms
- Write only what was asked — no "just in case" code, unused options, or unrequested refactors
- Never break existing functionality, APIs, flows or UX unless told to
- Read the relevant code before changing it
- When the request is unclear, ask or state the assumption explicitly — never guess silently
- Never invent APIs, packages or methods; if unsure something exists, verify or say so

## 5) Dependencies
- No new package without justification; must be latest stable and well-maintained

## 6) Security
- Never hardcode secrets, tokens or credentials; never log sensitive data
- Validate all external and API input; flag security risks when spotted

## 7) Testing
- Tests ship with the code they cover (domain and data logic at minimum)
- Bug fixes include a test that reproduces the bug
- Deterministic tests only; one behavior per test

## 8) Context
- Read only the files the task needs
- Never use /compact. When context reaches 60% or the user types `handoff`: stop at a clean
  point, save state to the project's progress file, and give the user a ready message to start a new chat
