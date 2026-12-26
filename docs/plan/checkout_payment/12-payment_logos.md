# Checkout and payment / 12 — Payment logos

_Status: **waits for the user's okay** · 2026-12-26._

- **Goal:** the real Vodafone Cash and InstaPay logos and the new cash mark in place of the three generic icons, one look everywhere
- **Branch:** `feat/payment-logos` (from `develop`)
- **API:** none
- **Design:** `00-payment-logos.md` (L1-L6) · `M5-16-Checkout`, `M1-Selections`, `M5-18-Transfer`, `M1-Payment` «شعارات الدفع». The pages still draw the old
  gray cash icon: L6 wins
- **Out of scope:** any payment behavior or text · «فتح InstaPay» and page 19 (no logo there) · the order page row (`orders/06` task 12 uses the mark built
  here) · the generic icons stay in `HikaIcons`
- **Decision points for the user:** the place in the build order (below)
- **Starts after:** `checkout_payment/11`, which changes the same payment part and the same sheet, and before `menu/10`

## How it looks

| Mark | Square 40, radius 10 | Square 24, radius 6 |
|---|---|---|
| Vodafone Cash | the picture fills it, no border | the same |
| InstaPay | white, 1 border `border`, the picture 34 wide | the picture 20 wide |
| cash | white, 1 border `border`, the drawing fills it | the same |
| off | the whole mark in gray at 40 % | not used |

Files ready in `docs/brief/design/payment-logos/app/`, copied as they are, never recoloured. Server calls: none. App size: about 23 KB more.

---

## 01 — The mark

- **Layer:** core (widget)
- **Goal:** one widget that draws the mark of a payment method.
- **Touch:** copy the 4 files of `docs/brief/design/payment-logos/app/` to `assets/brand/` (the folder is already in `pubspec.yaml`) · create
  `lib/core/widgets/payment_mark.dart` (`enum PaymentLogo { cash, vodafoneCash, instapay }`, `PaymentMark(logo, size: large | small, isOff)`, silent for screen
  readers: the text beside it says the name) · `lib/bootstrap.dart` (the Lucide licence in the licence list, `_registerFontLicenses` renamed to fit) ·
  create `test/core/widgets/payment_mark_test.dart`
- **Do NOT touch:** `HikaIcons`, `HikaRadioCard`, the features
- **Done when:** tests: each logo → its file, both sizes and corners · the border on InstaPay and cash, none on Vodafone Cash · off → gray at 40 %, on → as it is ·
  no semantics node of its own · the 4 files load from the bundle · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 02 — The payment cards

- **Layer:** presentation (widgets)
- **Goal:** the mark on the cards of the checkout and of the change method sheet, gray when a card is off.
- **Touch:** `lib/core/widgets/hika_radio_card.dart` (`icon` becomes `logo: PaymentLogo?`, off with a null `onTap`) ·
  `lib/core/dev/design_gallery/selection_sections.dart` · `lib/features/checkout/presentation/widgets/checkout_payment_part.dart` ·
  `lib/features/orders/presentation/widgets/change_method_sheet.dart` · their tests, `hika_radio_card_test.dart`
- **Do NOT touch:** the blocs, the texts, the height of a card (68, the loading cards use it)
- **Done when:** tests: cash, Vodafone Cash and InstaPay show their own mark, in the checkout and in the sheet · a by phone area → the two transfer marks off, cash
  on · a card read as one radio node as before · 360 × 640 at 130 % font, no overflow · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 03 — The transfer page

- **Layer:** presentation (widget)
- **Goal:** the mark at the end of the title of step 1.
- **Touch:** `lib/features/orders/presentation/widgets/transfer_account_part.dart` (`_MethodMark` draws `PaymentMark`, still read as the method's name) · its test
- **Do NOT touch:** «فتح InstaPay», the copy buttons, `transfer_page.dart`
- **Done when:** tests: each account → its mark and its name for screen readers · the method changed on the page → the other mark · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 04 — Review, phone run, merge

- **Layer:** check
- **Goal:** the marks on a real phone.
- **Steps (check list for the user):** the checkout: 3 marks, sharp and in their colours → an area with its fee by phone → the two transfer cards gray, cash in colour →
  back to a fixed fee area → an order by InstaPay → its mark on the transfer page → «تغيير طريقة الدفع» → the marks in the sheet → Vodafone Cash → the mark on
  the page changes
- **Done when:** `@code-reviewer` (opus) passes, the PR is open, the user says «تمام» or names a difference (a new task)
- **Model:** Opus
- **Owner:** Shared
- **Status:** todo

---

**Order:** 01 → 02 → 03 → `@code-reviewer` opus → PR → 04 (phone run) → «تمام» → merge. No `hika-dev` deploy (no backend change).
**For orders/06 (task 12):** the payment row uses `PaymentMark` small, for cash too. **For orders/08:** page 21 gets the mark with `TransferAccountPart`.
