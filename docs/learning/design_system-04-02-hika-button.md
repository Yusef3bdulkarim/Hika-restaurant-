# design_system-04-02 — HikaButton: variants, sizes, disabled reason

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- Every screen needs the same 4 button looks (primary, secondary, text, danger) in 2 heights, with pressed and disabled colors from `M1-Buttons`.
- A disabled button must say **why** (under it, and to screen readers).

## Assumptions
- Primary and secondary fill the width they get. Text and danger hug their label (plan assumption 1).
- Text and danger are always 48 (the design only shows them at 48), so their constructors have no `size`.
- Only danger has a leading icon (the only variant with an icon in the design).
- The gap of 6 (label ↔ reason, icon ↔ label) has no spacing token, so it's a named private const. If inputs (05) need 6 too, that's a sign to add a token.

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Named constructors `.primary / .secondary / .text / .danger` | one constructor + a `variant:` param | Each variant shows only the params it supports (no `size` on text, `icon` only on danger) | 4 constructors to keep in sync |
| `HikaButtonSize` enum carrying `height` | raw `double height` | Only 52 / 48 are allowed, so a wrong height can't be passed | none |
| Colors in one `switch` with `when !enabled` guards | `if` chains, or a `WidgetStateProperty` | The whole color table reads top to bottom, and the compiler checks every variant is covered | none |
| `minHeight`, not a fixed `height` | `height: 52` | At 130 % font a long label wraps instead of overflowing | The button can grow taller than 52 at extreme sizes |
| Reason as `semanticHint` + `ExcludeSemantics` on the visible text | let both be read | The reason is read once, attached to the button it explains | none |
| Reason hidden while enabled | always show it if given | A reason only makes sense when the button is disabled, so callers can pass it every time | none |

## Thinking steps
1. Turn the design table into data: variant × state → (background, foreground, border).
2. Keep the press logic in `HikaPressable` (04-01). The button only maps `pressed` to colors.
3. Decide the layout per variant: fill vs hug, and the reason centered vs start-aligned.
4. Check accessibility: the reason as a hint, no double reading.
5. Check robustness: 360 px at 130 % font in the gallery overflow test.

## Files
- `lib/core/widgets/hika_button.dart` — the button, its size enum, the private body and the color table.
- `lib/core/dev/design_gallery/control_sections.dart` — the `ButtonsSection` gallery block.
- `lib/core/dev/design_gallery/design_gallery_page.dart` — adds the section.
- `test/core/widgets/hika_button_test.dart` — 17 widget tests.
- `test/core/dev/design_gallery/design_gallery_page_test.dart` — `Buttons` added to the overflow list.

## Principles & patterns
- **Composition** — the button = `HikaPressable` + a body. No subclassing.
- **Exhaustive `switch` on an enum** — adding a 5th variant fails to compile until it gets colors. That would be overkill for 1-2 cases, where an `if` is enough.
- **Private widget class (`_ButtonBody`) over a helper method** — Flutter can rebuild it on its own and it's cheaper to diff.
- **Making illegal states unrepresentable** — no `size` on text / danger, no `icon` on primary.

## Tests
- Height 52 / 48 — the design's two sizes.
- One color test per variant + pressed (primary, text) + disabled (primary, secondary border) — each row of the table.
- Reason under the button / hidden when enabled / read once as a hint.
- Fill vs hug width.
- Danger icon + its color; `onPressed` called on tap.
- Checked by 8 mutations: each one failed a test.
- Not tested: the pressed colors of secondary / danger, which come from the same switch pattern as the 2 that are tested. Long-label wrapping is covered by the gallery overflow test.

## Quiz
1. Why do named constructors fit better here than one constructor with a `variant` param?
2. What does `when !enabled` do in a `switch` case, and why must those cases come before the enabled ones?
3. Why `minHeight` instead of `height`, and what does it cost?
4. A disabled button shows its reason on screen. Why do we hide that text from semantics?
5. When would a `WidgetStateProperty` (Material style) beat our plain `switch`?
