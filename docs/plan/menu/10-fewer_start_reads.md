# Menu / 10 — Fewer reads at the start

_Status: **approved** · 2026-12-26 · P1 and P2 decided one by one · assumptions C1-C11 confirmed (user)._

- **Goal:** a start of the app reads the menu, banners, codes and areas from ready made docs, not doc by doc
- **Branch:** `feat/fewer-start-reads` (from `develop`)
- **API:** no callable changes its request or answer · new Firestore triggers that keep the ready made doc up to date
- **Out of scope:** `config/app` (1 read, it opens the gates before anything else) · the account's own docs (user, addresses, orders, favorites) · how
  the restaurant edits the menu (the Telegram bot, its own plan) · weak connection in the rest of the app (Prep step 56) · anything on prod
- **Starts after:** `checkout_payment/11` and `checkout_payment/12` are merged, and before `orders/01`

## What the code does today (checked 2026-12-25)

- `bootstrap.dart` starts 4 live syncs at every start: menu (3 collections), banners, public codes, areas. Firestore bills one read per doc
- The seeds: 9 categories + 45 items + 2 meals = 56 · 6 banners · 2 public codes · 8 areas → **72 docs**. The real menu can be bigger, each new
  item is one more read for every start of every customer
- The other reads of a start: `config/app`, the user, their addresses, the running orders: about 5
- All 72 docs together are about 29 KB as JSON, a Firestore doc takes 1 MiB (40,000 index entries)
- `previewCart` and `placeOrder` read the same data again, doc by doc: each item, each meal, the area, and all 9 categories
  (`functions/src/cart/read-cart.ts`)

## Decisions (user)

- **P1 One doc or four** ✓ (a) (user, 2026-12-26): everything in one doc `public/catalog`, 1 read. Not four docs (menu, banners, codes, areas), 4 reads:
  the menu is 26 of the 29 KB, so splitting saves almost nothing in size. Accepted: any change sends the whole doc to the open phones
- **P2 The cart and the confirm on the server** ✓ (a) (user, 2026-12-26): `previewCart` and `placeOrder` price from the same doc. A cart of 3 items with an
  area: 16 reads → 4, and about 20 → 8 at the confirm. Accepted: a price or a sold out mark changed in the same seconds as a confirm is not
  seen by it, the restaurant calls. The code, its use and the balance are still read from their own docs

Customers a day inside the 50,000 free reads. An estimate: one start a day, 20 % buyers, 3,000 reads kept for the server jobs of E8:

| | Reads of a start | Customers a day |
|---|---|---|
| after `checkout_payment/11` only | about 77 | about 520 |
| P1 (b) four docs | about 9 | about 2,200 |
| P1 (a) one doc | about 6 | about 2,500 |
| P1 (a) + P2 (a) | about 6 | about 3,400 |

## Assumptions (user confirmed, 2026-12-26)

- C1 The restaurant changes the menu from the Telegram bot, never from the Firebase console (user, 2026-12-26). The bot has its own plan and writes the
  source docs. A trigger copies each change to `public/catalog` by itself, whoever wrote it: the bot, a seed, `resetSoldOut`
- C2 A change shows on the phones a few seconds later (today: at once), as the trigger runs in between
- C3 The trigger copies only the entry that changed: 1 read and 1 write per change, never the whole menu again. It reads the source doc in a
  transaction, not the event, as Firestore does not promise the order of events. A failed run is tried again
- C4 Only what the app may see is copied: active categories, items, meals and banners, codes that are active and public, all the areas. A private code
  never gets there
- C5 The app may read `public/catalog` only. The 6 source collections become server only: no version of the app is out
- C6 A bad entry is left out and the rest shows, as today. A section that is not there is empty (no banner was ever added). The doc itself missing on
  the server is an error with a retry, never an empty menu, and the server refuses to price
- C7 A script builds the doc the first time on `hika-dev`, and after the seeds. On prod (E11) the triggers are deployed before the real menu is typed,
  so the doc builds itself
- C8 The look and the behavior of every screen stay as they are
- C9 `resetSoldOut` keeps working on the source docs, with no change (the sold out message was dropped, 2026-12-26: orders/15 shows it)
- C10 `saveAddress` keeps reading its area from `delivery_areas`: 1 read in both ways
- C11 The four repositories each listen to `public/catalog`, with no shared stream of our own: the Firestore SDK opens one listen for identical ones
  («Identical queries will re-use the same watch on the backend», `EventManager.java`). Checked in 08 on the Emulator

## How it works

```
Telegram bot (its own plan) / seeds / resetSoldOut
        │ write
        ▼
menu_categories · menu_items · combos · banners · promo_codes · delivery_areas      server only
        │ onDocumentWritten, one per collection: read the doc, put its entry in or take it out
        ▼
public/catalog  { categories, items, meals, banners, codes, areas }                 each { [id]: the doc as it is }
        ├──▶ the app: 1 listen, 4 repositories take their sections
        └──▶ previewCart, placeOrder: 1 read
```

The entries keep every field and type of their docs (`active` and Timestamps too), so the parsers of the app and of the server do not change.

## Server calls

| Moment | Today | After |
|---|---|---|
| a start: menu, banners, codes, areas | 72 reads, more with a bigger menu | 1 |
| `previewCart`, 3 items with an area | 16 reads | 4 (user, 2 configs, catalog) |
| `placeOrder`, the same cart, cash | about 20 reads | about 8 |
| both with a code | 2 more | 2 more |
| the owner changes a doc | 1 read per open phone | 1 per open phone, and 1 read, 1 write, 1 trigger run |
| the nightly `resetSoldOut` | 47 reads | the same, and 1 read, 1 write, 1 trigger run per cleared doc |

---

## 01 — The catalog doc

- **Layer:** backend
- **Goal:** what goes in `public/catalog`, how one entry is copied, how the whole doc is built (C3, C4, C6).
- **Touch:** create `functions/src/core/catalog.ts` · create `functions/test/unit/core/catalog.test.ts` · create `functions/test/functions/catalog.test.ts`
- **Shape:** the 6 sections with their collections · `isShown(section, data)` · `copyToCatalog(db, section, id)`: a transaction that reads the source doc, then
  sets or deletes only `{section}.{id}` with `mergeFields` and a `FieldPath` (a plain merge would keep fields that were removed) ·
  `buildCatalog(db)`: one transaction that reads the 6 collections and sets the whole doc · `readCatalog(data)`: the sections, throws when the doc is
  missing or a section is not a map. No import of another file of `src/`: the script of 02 runs this file with plain Node
- **Do NOT touch:** `resetSoldOut` · the source docs
- **Done when:** unit tests: active and inactive for the 4 kinds · a code that is active and public, private, not active · an area always · a doc with no
  `active` → not shown · a missing doc → throws · a missing section → empty · a section that is a list → throws. Emulator tests: a new doc → its entry, the
  others as they were · a field removed from the source → gone from the entry · inactive, deleted, public turned off → no entry · an id with a dot →
  one entry · Timestamps kept · no catalog yet → created · `buildCatalog` drops an old entry whose doc is gone · build, lint, `test:unit`,
  `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 02 — The triggers and the script

- **Layer:** backend
- **Goal:** the doc follows every change by itself, and can be built once (C1, C3, C7).
- **Touch:** `functions/src/index.ts` (`catalogCategories`, `catalogItems`, `catalogMeals`, `catalogBanners`, `catalogCodes`, `catalogAreas`) ·
  `functions/test/unit/index.test.ts` · create `functions/seed/seed-catalog.ts` (Emulator by default, `--dev` for `hika-dev`, never prod, prints the count of
  each section) · `functions/package.json` (`seed:catalog`)
- **Do NOT touch:** the other seeds · `staffMessages`
- **Done when:** tests: the six exports, each on its own collection, `retry` on, one run at a time (`maxInstances` 1, `concurrency` 1), `europe-west1`, no Telegram
  secret · on the Emulator with the functions on: the seeds, then `seed:catalog`, then a change of one item by hand → its entry changes · build, lint,
  `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 03 — The server prices from the catalog

- **Layer:** backend
- **Goal:** `readCart` reads the catalog in place of the items, meals, categories and the area (P2).
- **Touch:** `functions/src/cart/read-cart.ts` (one `getAll`, round 2 and `readCategories` go) ·
  `functions/test/functions/{preview-cart,place-order,place-order-guards,cancel-order,cancel-waiting-order,end-holds}.test.ts` (their `writeDocs` calls
  `buildCatalog` after the source docs)
- **Do NOT touch:** `menu-docs.ts`, `delivery-area.ts`, `price-item.ts`, `price-meal.ts`, `promo.ts`, `bill.ts` · `save-address.ts` (C10) · the answers of both callables
- **Done when:** every test of today passes with the same bills and orders · tests: the read paths are exactly the user, `config/app`, `config/loyalty`,
  `public/catalog`, and the code with its redemption when one is sent · an item, a meal, an option or an area that is not in the catalog → as removed and
  missing today · a private code still works · no catalog → `internal`, logged, nothing is ordered · build, lint, `test:unit`, `test:functions` clean · the
  known issues «cart 01 review nit 2-3» (the scan part) and «nit 6» are closed
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 04 — The app reads the catalog

- **Layer:** data (core)
- **Goal:** one place that listens to `public/catalog` and gives its sections (C6, C11).
- **Touch:** create `lib/core/firebase/catalog_data_source.dart` · create `test/core/firebase/catalog_data_source_test.dart` · `lib/core/di/injection.dart` ·
  `test/core/di/injection_test.dart`
- **Shape:** `watch()` with `includeMetadataChanges`, as the sources of today → the sections as `(id, data)` lists, and `fromCache`
- **Do NOT touch:** `SharedLiveResult` · `FirestoreProvider`
- **Done when:** tests: the entries of a section with their ids · a section that is not there → empty · a section of a wrong type → an error on the stream · the doc
  missing from the cache → all empty, `fromCache` true · missing on the server → an error on the stream · a snapshot error forwarded as is · analyze clean ·
  tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 05 — The menu from the catalog

- **Layer:** data
- **Goal:** `MenuRemoteDataSource` takes its 3 sections from the catalog.
- **Touch:** `lib/features/menu/data/data_sources/menu_remote_data_source.dart` · `lib/core/di/injection.dart` ·
  `test/features/menu/data/data_sources/menu_remote_data_source_test.dart`
- **Do NOT touch:** `MenuRaw`, `menu_mapper.dart`, `MenuRepositoryImpl` and their tests · the `stream_transform` package (auth uses it)
- **Done when:** tests: the 3 lists with their ids · a discount end as a `DateTime`, another shape passed as it is · `fromCache` passed · an error forwarded ·
  analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 06 — Banners, codes and areas from the catalog

- **Layer:** data
- **Goal:** the other three sources take their section from the catalog.
- **Touch:** `lib/features/home/data/data_sources/banners_remote_data_source.dart` · `lib/features/offers/data/data_sources/promo_codes_remote_data_source.dart` ·
  `lib/features/address/data/data_sources/delivery_areas_remote_data_source.dart` · `lib/core/di/injection.dart` · their three tests in
  `test/features/{home,offers,address}/data/data_sources/`
- **Do NOT touch:** the `Raw` shapes, the models, the repositories and their tests
- **Done when:** tests, for each: its list with the ids · `fromCache` passed · an error forwarded · the end of a code as a `DateTime` · no `menu_categories`,
  `menu_items`, `combos`, `banners`, `promo_codes` or `delivery_areas` path left in a query in `lib/` · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 07 — The source collections are closed

- **Layer:** backend (rules)
- **Goal:** the app reads `public/catalog` and nothing else of the menu (C5).
- **Touch:** `firestore.rules` · `functions/test/rules/firestore.rules.test.ts`
- **Do NOT touch:** the rules of `config`, `users`, `orders`
- **Done when:** tests, guest and signed in: `public/catalog` get allowed, write refused · another doc of `public` and a list of it refused · get and list of the 6
  collections refused, public codes too · build, lint, `test:rules` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 08 — Review, phone run, merge

- **Layer:** wiring
- **Goal:** the user sees the same app, with 1 read in place of 72.
- **Touch:** none (Build's progress files only)
- **Steps:** `@code-reviewer` on the whole branch (rules and money: mandatory) · PR · the app and the functions against the local Emulator, seeds and
  `seed:catalog`: Home, menu, offers, areas as before · the requests page of the Emulator shows one listen of `public/catalog` at a start (C11; more than one →
  stop, the plan changes) · an item marked sold out, a price, a banner turned off, an area closed → on the phone in seconds, with no restart · a private code
  still works in the cart · airplane mode: a start with data shows it, a first start ever shows the offline screen · one order in cash · «تمام» → merge →
  on `hika-dev` from `develop`, in this order: `seed:catalog -- --dev`, the functions, the new app on the phone, the rules last → one item marked sold
  out in the console, seen on the phone, then back
- **Done when:** the user said «تمام» · the logs have no error
- **Model:** Opus
- **Owner:** Shared
- **Status:** todo

---

**Order:** 01 → 08.

## Changes in the other docs (written there, 2026-12-26)

- `00-breakdown.md` of the menu: row 10, the schema gets `public/catalog`, D1 (live menu) reads one doc, A5 (codes come from the catalog)
- `00-architecture.md` § 5: `public/catalog`, the six triggers, the source collections are server only
- `00-project-overview.md` and `00-roadmap.md`: the restaurant edits the menu from the Telegram bot
