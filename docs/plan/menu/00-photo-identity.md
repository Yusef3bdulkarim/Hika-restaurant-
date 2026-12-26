# E4 menu · Product photo identity

_Started 2026-12-11. Inserted before the rest of the E4 design review (M4-14, M3-09, M3-08) because every menu screen depends on how product photos look._

## Why

- M4-12 / M4-13 were redesigned on «cutout top-down PNG on a cream stage». Tried on meals: the cutout composition (main + sides placed around it) did not look good.
- User decision: build a fixed photo identity for all products, one Hika background, the same style everywhere. The restaurant shoots the products and hands the photos over; Claude processes them into the identity.

## Decisions (user, 2026-12-11)

| # | Topic | Decision |
|---|---|---|
| D1 | Background | **Digital**: shoot on any plain surface, Claude replaces the background with one Hika background |
| D2 | Angle | **Top-down** for round items (pizza, feteer, crepe) · **45°** for rockets, sandwiches and meals |
| D3 | Processing tool | **Python + Pillow** (Python 3.14 via `py` is installed) · one script, same result for every photo |
| D4 | Hika background | **B warm stone** (picked 2026-12-11 from A cream / B stone / C clay) |
| D5 | Script location | **In the repo**: `tool/hika_photo/` (script + `requirements.txt` + tests) |

## Notes for the next step

- D1 needs background removal. Pillow alone cannot do it well → needs a matting model. Candidate: `rembg` (Python, maintained, ONNX models incl. BiRefNet). **Not installed yet: ask the user before adding it** (CLAUDE.md §5)
- Lesson from the meals: a meal is **one photo of the whole meal** together, not separate cutouts placed around each other
- What makes a digital background look real: clean edges (good matting model), a soft contact shadow under the product, matching light direction and color temperature between product and background, the same camera height / framing for every item of the same type
- The Hika background itself is not designed yet: color (cream / terracotta family from the tokens), light texture, light falloff. Options to decide: make it with Pillow from the tokens, or photograph one real empty surface once and use it as the background plate for every product
- Output sizes come from the screens: item hero (M4-12, ~375 × 360), menu thumb (96 px square), Home / meal cards (280 px wide), similar items cards · export @2x / @3x, WebP. _Changed 2026-12-26 (user, `app_shell/00-weak-connection.md` W3): one small file of 468 × 468 for every small
  place, and the big one for the item page and the wide cards; `thumb` (96) goes_

## Steps

1. ✓ 2026-12-11 Tooling: Pillow 13.0.0 + rembg 2.0.91 (both approved, already installed, latest) · script `tool/hika_photo/hika_photo.py` (setup: `py -m pip install -r tool/hika_photo/requirements.txt` · tests: `py -m unittest discover -s tool/hika_photo`), commands:
   - `plates` renders the background options from the color tokens (Pillow + numpy: light falloff from the top left, mottling, grain)
   - `process PHOTO --kind round|angled --plate NAME` → rembg mask → 1 px edge pull + feather (removes old-background fringe) → white balance using the removed plain surface as a grey card (70 %, gains capped 0.85-1.20) → placed on a 1440 square master (round: centered 80 % · angled: 86 % wide, base at 84 % height) → warm multiply shadow (round: offset ambient + contact · angled: ground ellipse under the base + contact) → `master.png` + `hero@2x/@3x` (375 × 360) + `thumb@2x/@3x` (96) WebP q85
   - `sheet` = every sample on every plate, for comparing
   - Fails loudly, error per photo, exit 1: mask < 10 % of the photo · mask with no solid area · cut area has the surface color (found in testing: on a blank photo the model invents a blob and the first version exported it) · 5 unit tests on `check_mask`
   - Model: `isnet-general-use` (default). `birefnet-general-lite` (cleaner edges) ran out of memory here (≈0.6 GB commit free: WSL 1.3 GB + Gradle java 0.7 GB running). Recheck edges on the real photos in step 4; if they are rough, free RAM (`wsl --shutdown`, `gradlew --stop`) and run with `--model birefnet-general-lite`
   - Tested on 2 public sample photos (margherita 45°, sandwich phone photo): cut, shadow and exports OK (hero@3x ≈ 108 KB, thumb@2x ≈ 7 KB). Not tested yet: a real top-down round item
   - Seen in the test: a dark / underexposed photo stays dark on the bright plate (white balance fixes color, not exposure) → the photo guide (step 3) must ask for bright even light · a plate under the food is kept by the matting → the guide must say: same plate every time, or no plate
   - Card sizes (Home / meal / similar items) not exported yet: add them when the screens fix their aspect
2. ✓ 2026-12-11 Hika background = **B warm stone** (`HIKA_PLATE = "stone"`, the default of `process --plate`; A and C kept in the script to reproduce the comparison). The 3 options:
   - **A cream paper** (center `FCF9F4` → edge `ECE2D4`, very light grain): closest to the app background `FAF6F0`, the hero melts into the page
   - **B warm stone** (center `F4EEE6` → edge `DDD1C2`, light stone mottling): `surfaceMuted` family, reads as a real counter top
   - **C terracotta clay** (center `ECD6C8` → edge `D0AC98`): strongest identity, separates from the page, tints whites (mozzarella) a little pink
3. ✓ 2026-12-11 Photo guide → `docs/brief/photo-guide.md` (Egyptian Arabic, for the restaurant staff) · shareable page (private until the user shares it): https://claude.ai/artifact/TAhwKm1Z6Qf9BZyZFNpg3Z · all 6 assumptions **approved** by the user:
   - Drinks (and anything not in D2) → 45°
   - Window light from the **left** of the item, every photo (matches the plate falloff from the top left)
   - Surface: plain **light grey** (or light beige) matte board, same every time (also the grey card for white balance)
   - No plate for pizza / feteer / crepe / rockets / sandwiches / drinks · meals on the **same tray** every time
   - Items with sizes: shoot the **medium** only · pizza / feteer cut as served · 3 shots per item, we pick
   - Send as WhatsApp **Document** or Google Drive (no compression)
4. ⏳ Test shoot: user sends 3 photos (1 pizza top-down, 1 rocket 45°, 1 meal 45°) → process → check
5. ⏳ Claude Design prompt: replace the cutout-on-stage direction in M4-11 / M4-12 / M4-13 (and Home / Search / Offers cards) with the new photo identity
6. Continue the design review: M4-14 Offers → M3-09 Search → M3-08 Home · **started early (user, 2026-12-11) while waiting for the photos**: layout / flow / copy only, photo look comes from step 5
