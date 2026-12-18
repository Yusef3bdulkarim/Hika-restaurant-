# Progress — index

_Fixed file: changed only on the user's decision. The work runs in two lanes, see `docs/agent/pipeline.md`._

## Where things are

| What | File | Owner |
|---|---|---|
| How the work runs | `docs/agent/pipeline.md` | user |
| Prep lane: now, ready for Build, open decisions | `docs/progress/prep.md` | Prep |
| Build lane: now, task log | `docs/progress/build.md` | Build |
| Open known issues | `docs/progress/known-issues.md` | Build |
| History before 2026-12-18 (~430 KB, never read whole) | `docs/progress/archive.md` | — |
| Roadmap and epics | `docs/plan/00-roadmap.md` | — |
| Plans | `docs/plan/{epic}/` | Prep until merged, then Build (`Status`, `Result`) |
| Designs | `docs/brief/design/project/` | Prep |

## Epics

| # | Epic | State |
|---|---|---|
| E0-E3 | foundation · design_system · app_shell · auth | done (Apple sign-in waits for the Apple Developer account) |
| E4 | menu | 01-07 merged · 08 home PR #36 open |
| E5-E11 | cart · address · checkout_payment · orders · wallet · account · notifications_release | not started |

## Conventions (Build)

- Colors and text styles: `context.colors` / `context.textStyles`; spacing, radii, shadows, motion are `const`
  (`HikaSpacing`, `HikaRadii`, `HikaShadows`, `HikaMotion`). Money and time: `l10n.money(n)`, `l10n.time(dt)`.
  Every UI string is an ARB key
- Taps go through `HikaPressable`; disabled = null callback; tap targets ≥ 48; callers own controllers
- New `core/widgets` component → a `DesignGalleryPage` section + the gallery overflow test list
- Pushed detail routes use `pageBuilder: MaterialPage(key: state.pageKey, …)` (go_router 18, see known issues)
- Check new tests with a mutation (break the code, the test must fail). Restore from a backup copy, never
  `git checkout` a file with uncommitted work
- `dart format` only the touched files, never whole folders
- Run the app with `--flavor dev -t lib/main_dev.dart` (plain `flutter run` fails)
- `npm run test:rules` fails while a dev Emulator holds port 8080: stop it first
- The user's terminal is PowerShell 5.1: one-line commands, `curl.exe` not `curl`
