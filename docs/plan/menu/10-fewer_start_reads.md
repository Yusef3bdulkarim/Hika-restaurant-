# Menu / 10 — Fewer reads at the start

_Status: **draft** · 2026-12-25 · P1 decided, P2 open · the tasks are written after it._

- **Goal:** a start of the app reads the menu, banners, codes and areas from ready made docs, not doc by doc
- **Branch:** `feat/fewer-start-reads` (from `develop`)
- **API:** no callable changes its request or answer · new Firestore triggers that keep the ready made doc up to date
- **Out of scope:** `config/app` (1 read, it opens the gates before anything else) · the account's own docs (user, addresses, orders, favorites) · an
  admin panel · weak connection in the rest of the app (Prep step 56) · anything on prod
- **Starts after:** `checkout_payment/11` is merged, and before `orders/01`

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
- **P2 The cart and the confirm on the server** (open): (a) they price from the same ready made doc too · (b) they stay doc by doc, as today. A cart of
  3 items with an area: 16 reads → 4 for `previewCart`, the same saving in `placeOrder`. **Claude's pick: (a)**

Customers a day inside the 50,000 free reads. An estimate: one start a day, 20 % buyers, 3,000 reads kept for the server jobs of E8:

| | Reads of a start | Customers a day |
|---|---|---|
| after `checkout_payment/11` only | about 77 | about 520 |
| P1 (b) four docs | about 9 | about 2,200 |
| P1 (a) one doc | about 6 | about 2,500 |
| P1 (a) + P2 (a) | about 6 | about 3,400 |

## Assumptions (to confirm with the plan)

- C1 The owner edits the same docs in the same places of the Firebase console. A trigger copies each change to the ready made doc by itself
- C2 A change shows on the phones a few seconds later (today: at once), as the trigger runs in between
- C3 The trigger copies only the entry that changed: 1 read and 1 write per change, never the whole menu again. It reads the source doc in a
  transaction, not the event, as Firestore does not promise the order of events. A failed run is tried again
- C4 Only what the app may see is copied: active categories, items, meals and banners, codes that are active and public, all the areas. A private code
  never gets there
- C5 The app may read the ready made doc only. The 6 source collections become server only: no version of the app is out
- C6 A bad entry is left out and the rest shows, as today. A ready made doc that is missing on the server is an error with a retry, never an empty menu
- C7 A script builds the doc the first time, and again after the seeds
- C8 The look and the behavior of every screen stay as they are
- C9 `soldOutNotice` (orders/03 L21) and `resetSoldOut` keep working on the source docs, with no change
