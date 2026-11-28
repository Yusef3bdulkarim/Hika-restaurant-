# design_system-04-01 — HikaPressable

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- Buttons, icon buttons, chips and steppers all need the same press look: scale 97 % + a pressed color, and no scale under reduced motion.
- One widget owns this so it isn't copied 5 times.

## Assumptions
- Disabled = `onTap == null`, the same convention as Flutter's own buttons.
- When a `semanticLabel` is given, it **replaces** the child's semantics. The loading button (03) and icon buttons (04) need this, so a screen reader doesn't read the label twice or read an icon.
- No haptics (the design doesn't ask for them).

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Custom widget, not Material buttons (decision 1 = c) | `FilledButton` + `ButtonStyle` | The design has no ripple, plus a scale and a fixed-width loading state | No free keyboard focus ring (mobile only, accepted) |
| `builder(context, pressed)` | `child` + a pressed color param | Each caller picks its own pressed colors (bg, border, icon) | The caller writes a small closure |
| `GestureDetector` with tap down / up / cancel | `Listener` (raw pointers) | Cancel already fires on drag-away or scroll | none here |
| `AnimatedScale` over `HikaMotion.fast` | an `AnimationController` | Implicit animation, nothing to dispose | Less control over the curve (not needed) |
| Reset `_pressed` in `didUpdateWidget` when disabled | ignore it | If loading starts on tap, the gesture is dropped without an up, so the button would stay "pressed" | none |
| Tap action on `Semantics`, `excludeFromSemantics` on the detector | keep the detector's action | `excludeSemantics: true` would also drop the detector's tap → TalkBack can't press | none |
| `MediaQuery.disableAnimationsOf` (strict) | `maybeDisableAnimationsOf ?? false` | No silent default: a missing `MediaQuery` is a bug | Tests must wrap in `MediaQuery` |

## Thinking steps
1. List what every tap target shares: the pressed flag, the scale, disabled, semantics.
2. Leave out what differs (colors, size, loading) → that's the builder's job.
3. Look for state bugs: pressed stuck after disable → `didUpdateWidget`.
4. Check accessibility: button role, enabled state, tap action even with a custom label.

## Files
- `lib/core/widgets/hika_pressable.dart` — the shared press behavior.
- `test/core/widgets/hika_pressable_test.dart` — 10 widget tests.

## Principles & patterns
- **Builder pattern (render callback)** — the pressed state is passed to the caller's builder. Overkill when only one look exists: then a plain `child` is enough.
- **Composition over inheritance** — `HikaButton` will *contain* a `HikaPressable`, not extend it.
- **Local UI state with `setState`** — the pressed flag is visual only, so no Bloc.

## Tests
- `should call onTap when tapped` — the basic contract.
- `should not report pressed when onTap is null` — a disabled button shows no press feedback.
- `should pass pressed true / false …` — colors follow the pointer down / up.
- `should scale to pressedScale when pressed` / `should not scale when animations are disabled` — the motion rule and reduced motion.
- `should reset pressed when onTap becomes null while pressed` — the stuck-pressed bug.
- `should expose an enabled / disabled button …` — screen readers know the role and the state.
- `should replace child semantics when semanticLabel is given` — the custom label wins, and tap still works.
- Every key test was checked by mutation (5 mutations, each one failed a test).
- Not tested: the 120 ms duration (a constant, not behavior).

## Quiz
1. Why does `onTap == null` disable the widget, instead of a separate `enabled` bool?
2. What goes wrong without `didUpdateWidget` when a button turns into loading on tap?
3. Why did we move the tap action from `GestureDetector` to `Semantics`?
4. When would a plain `child` be better than `builder(context, pressed)`?
5. Why `disableAnimationsOf` and not `maybeDisableAnimationsOf(...) ?? false`?
