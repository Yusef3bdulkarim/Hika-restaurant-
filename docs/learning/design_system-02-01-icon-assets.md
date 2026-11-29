# design_system-02-01 — Icon assets

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- The 59 Hika icons (× Regular / Fill) live only as inline SVG inside the design HTML. The app needs them as asset files that `flutter_svg` can draw, including 32 Fill icons that use `<mask>`.

## Assumptions
- First occurrence of each `data-icon` + `data-v` on the page = the catalog tile. Later copies are usage demos and are skipped.
- Colors stay as drawn (`#2B2523` / `#8E1B25`): `HikaIcon` (02) tints the whole icon, so the baked color doesn't matter.
- Mask check done with an offscreen render in a throwaway test (real rendering, viewed as a PNG), instead of on a device. Same engine; faster.

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Extract with a one-off Node script (not committed) | Copy by hand; commit the script | 118 files by hand = typos; the build never needs the script (plan assumption 1) | Re-sync means re-writing ~20 lines |
| Strip `width`/`height`, keep `viewBox` | Keep the 28 px size | The widget decides the size; `viewBox` keeps the shape scaling right | — |
| Check mask support in the compiler's **source** before rendering | Trust docs / memory | `vector_graphics_compiler 1.3.7` has `MaskNode` + `masking_optimizer` → facts, not guesses | — |
| Render all 118 into one PNG and look at it | Only check "no exception" | A parse can succeed and still draw wrong (e.g. mask ignored → solid shape) | Manual look, not automated |
| `flutter_svg` | `vector_graphics` precompiled; icon font | Already approved in architecture; reads plain SVG; supports masks | Parses at runtime (cached) |

## Thinking steps
1. Inspect the markup → each icon has `data-icon` (English name) + `data-v` → clean, scriptable.
2. Extract → 118 files, unique names.
3. Risk = masks → check the parser source → supported.
4. Prove it: render every icon → look → cut-outs visible (pizza dots, receipt lines) ✔.
5. While looking: `back` is a **right** chevron → icons are drawn for RTL → mirror on **LTR**. Fixed the plan for task 02 before writing code.

## Files
- `assets/icons/ic_{name}.svg`, `ic_{name}_fill.svg` — 118 icons.
- `pubspec.yaml` — `flutter_svg`, `assets/icons/`.

## Principles & patterns
- **Spike, then delete** — answer one risky question with throwaway code — overkill when the answer is already in docs you trust.
- **Read the source of a dependency** — settles "does it support X?" in minutes — overkill for well-documented basics.
- **Look at the output** — catches the "passes but wrong" class of bugs.

## Tests
- None committed: assets only. Typed access + an "every asset exists" test come in 02.
- Spike (deleted): rendered all 118 icons with `SvgPicture.asset` → no exceptions, masks drawn.

## Quiz
1. Why remove `width`/`height` but keep `viewBox`?
2. What would a Fill icon look like if the renderer ignored `<mask>`?
3. Why render to a PNG instead of only asserting no exception?
4. How did looking at the `back` icon change task 02's plan?
5. When would you commit the extraction script instead of throwing it away?

## Diff
<!-- Code + tests only (no docs, no generated l10n). Backfilled from commit(s): 24a792b. -->

````diff
diff --git a/pubspec.yaml b/pubspec.yaml
index 4fa37fd..78cfff4 100644
--- a/pubspec.yaml
+++ b/pubspec.yaml
@@ -43,6 +43,7 @@ dependencies:
   get_it: ^9.3.0
   firebase_core: ^5.2.0
   go_router: ^18.1.4
+  flutter_svg: ^2.5.1
 
 dev_dependencies:
   flutter_test:
@@ -69,10 +70,11 @@ flutter:
   generate: true
   uses-material-design: true
 
-  # OFL license texts, registered with LicenseRegistry in bootstrap.dart
   assets:
+    # OFL license texts, registered with LicenseRegistry in bootstrap.dart
     - assets/fonts/OFL-BalooBhaijaan2.txt
     - assets/fonts/OFL-ReadexPro.txt
+    - assets/icons/
 
   fonts:
     - family: BalooBhaijaan2
````

Generated / asset files (not shown):

```text
 assets/icons/ic_address_home.svg       |  1 +
 assets/icons/ic_address_home_fill.svg  |  1 +
 assets/icons/ic_back.svg               |  1 +
 assets/icons/ic_back_fill.svg          |  1 +
 assets/icons/ic_bell.svg               |  1 +
 assets/icons/ic_bell_fill.svg          |  1 +
 assets/icons/ic_branch.svg             |  1 +
 assets/icons/ic_branch_fill.svg        |  1 +
 assets/icons/ic_calendar.svg           |  1 +
 assets/icons/ic_calendar_fill.svg      |  1 +
 assets/icons/ic_camera.svg             |  1 +
 assets/icons/ic_camera_fill.svg        |  1 +
 assets/icons/ic_cart.svg               |  1 +
 assets/icons/ic_cart_fill.svg          |  1 +
 assets/icons/ic_cash.svg               |  1 +
 assets/icons/ic_cash_fill.svg          |  1 +
 assets/icons/ic_chat.svg               |  1 +
 assets/icons/ic_chat_fill.svg          |  1 +
 assets/icons/ic_chevron_down.svg       |  1 +
 assets/icons/ic_chevron_down_fill.svg  |  1 +
 assets/icons/ic_clear.svg              |  1 +
 assets/icons/ic_clear_fill.svg         |  1 +
 assets/icons/ic_clock.svg              |  1 +
 assets/icons/ic_clock_fill.svg         |  1 +
 assets/icons/ic_close.svg              |  1 +
 assets/icons/ic_close_fill.svg         |  1 +
 assets/icons/ic_copy.svg               |  1 +
 assets/icons/ic_copy_fill.svg          |  1 +
 assets/icons/ic_delivery.svg           |  1 +
 assets/icons/ic_delivery_fill.svg      |  1 +
 assets/icons/ic_discount_tag.svg       |  1 +
 assets/icons/ic_discount_tag_fill.svg  |  1 +
 assets/icons/ic_edit.svg               |  1 +
 assets/icons/ic_edit_fill.svg          |  1 +
 assets/icons/ic_envelope.svg           |  1 +
 assets/icons/ic_envelope_fill.svg      |  1 +
 assets/icons/ic_error.svg              |  1 +
 assets/icons/ic_error_fill.svg         |  1 +
 assets/icons/ic_eye.svg                |  1 +
 assets/icons/ic_eye_fill.svg           |  1 +
 assets/icons/ic_eye_off.svg            |  1 +
 assets/icons/ic_eye_off_fill.svg       |  1 +
 assets/icons/ic_gallery.svg            |  1 +
 assets/icons/ic_gallery_fill.svg       |  1 +
 assets/icons/ic_gift.svg               |  1 +
 assets/icons/ic_gift_fill.svg          |  1 +
 assets/icons/ic_heart.svg              |  1 +
 assets/icons/ic_heart_fill.svg         |  1 +
 assets/icons/ic_help.svg               |  1 +
 assets/icons/ic_help_fill.svg          |  1 +
 assets/icons/ic_home.svg               |  1 +
 assets/icons/ic_home_fill.svg          |  1 +
 assets/icons/ic_info.svg               |  1 +
 assets/icons/ic_info_fill.svg          |  1 +
 assets/icons/ic_lock.svg               |  1 +
 assets/icons/ic_lock_fill.svg          |  1 +
 assets/icons/ic_logout.svg             |  1 +
 assets/icons/ic_logout_fill.svg        |  1 +
 assets/icons/ic_menu.svg               |  1 +
 assets/icons/ic_menu_fill.svg          |  1 +
 assets/icons/ic_minus.svg              |  1 +
 assets/icons/ic_minus_fill.svg         |  1 +
 assets/icons/ic_mobile_wallet.svg      |  1 +
 assets/icons/ic_mobile_wallet_fill.svg |  1 +
 assets/icons/ic_moon.svg               |  1 +
 assets/icons/ic_moon_fill.svg          |  1 +
 assets/icons/ic_more.svg               |  1 +
 assets/icons/ic_more_fill.svg          |  1 +
 assets/icons/ic_my_location.svg        |  1 +
 assets/icons/ic_my_location_fill.svg   |  1 +
 assets/icons/ic_offers.svg             |  1 +
 assets/icons/ic_offers_fill.svg        |  1 +
 assets/icons/ic_offline.svg            |  1 +
 assets/icons/ic_offline_fill.svg       |  1 +
 assets/icons/ic_order_bag.svg          |  1 +
 assets/icons/ic_order_bag_fill.svg     |  1 +
 assets/icons/ic_orders.svg             |  1 +
 assets/icons/ic_orders_fill.svg        |  1 +
 assets/icons/ic_oven.svg               |  1 +
 assets/icons/ic_oven_fill.svg          |  1 +
 assets/icons/ic_phone.svg              |  1 +
 assets/icons/ic_phone_fill.svg         |  1 +
 assets/icons/ic_pin.svg                |  1 +
 assets/icons/ic_pin_fill.svg           |  1 +
 assets/icons/ic_plus.svg               |  1 +
 assets/icons/ic_plus_fill.svg          |  1 +
 assets/icons/ic_points.svg             |  1 +
 assets/icons/ic_points_fill.svg        |  1 +
 assets/icons/ic_profile.svg            |  1 +
 assets/icons/ic_profile_fill.svg       |  1 +
 assets/icons/ic_receipt.svg            |  1 +
 assets/icons/ic_receipt_fill.svg       |  1 +
 assets/icons/ic_refresh.svg            |  1 +
 assets/icons/ic_refresh_fill.svg       |  1 +
 assets/icons/ic_search.svg             |  1 +
 assets/icons/ic_search_fill.svg        |  1 +
 assets/icons/ic_see_all.svg            |  1 +
 assets/icons/ic_see_all_fill.svg       |  1 +
 assets/icons/ic_settings.svg           |  1 +
 assets/icons/ic_settings_fill.svg      |  1 +
 assets/icons/ic_star.svg               |  1 +
 assets/icons/ic_star_fill.svg          |  1 +
 assets/icons/ic_success.svg            |  1 +
 assets/icons/ic_success_fill.svg       |  1 +
 assets/icons/ic_tier.svg               |  1 +
 assets/icons/ic_tier_fill.svg          |  1 +
 assets/icons/ic_transfer.svg           |  1 +
 assets/icons/ic_transfer_fill.svg      |  1 +
 assets/icons/ic_trash.svg              |  1 +
 assets/icons/ic_trash_fill.svg         |  1 +
 assets/icons/ic_upload.svg             |  1 +
 assets/icons/ic_upload_fill.svg        |  1 +
 assets/icons/ic_wallet.svg             |  1 +
 assets/icons/ic_wallet_fill.svg        |  1 +
 assets/icons/ic_warning.svg            |  1 +
 assets/icons/ic_warning_fill.svg       |  1 +
 assets/icons/ic_work.svg               |  1 +
 assets/icons/ic_work_fill.svg          |  1 +
 pubspec.lock                           | 88 ++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
 119 files changed, 206 insertions(+)
```
