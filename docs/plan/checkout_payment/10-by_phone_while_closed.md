# Checkout and payment / 10 — By phone area while closed

_Status: **draft** · started 2026-12-25 · the decision points are discussed with the user one by one._

- **Goal:** an area with its fee by phone takes orders while the restaurant is closed. The order waits, and the restaurant calls the
  customer when it opens. Replaces the «restaurant closed» half of L8 (`00-design-review.md`).
- **Starts before:** E8 (user, 2026-12-25)

## Decisions

- **P1 When it is taken** ✓ (a) (user, 2026-12-25): at any time the restaurant is closed, by its hours (from the last order to the
  opening) and by hand (`closedNow`) too. Closed by hand has no opening time, so nothing shown to the customer names an hour there

## Open

- P2 What the customer sees in the checkout and after sending
- P3 The restaurant closes or opens while the page is open
- P4 The staff card: the waiting mark, the sound at night, the reminder at the opening
- P5 The order of the calls after the opening
