# Payment logos · Design review

_Started 2026-12-26 (prep step 55b). Agree here, one point at a time → Claude Design prompt → re-pull → a small Build plan._

- **Ask (user, 2026-12-23):** the real Vodafone Cash and InstaPay logos in place of the generic icons, in the payment part of the checkout and
  in the transfer screen, matching the app and our design. The logo files come from official sources or from the user, never drawn
- **Out of scope:** payment behavior, texts, any backend change

## Where the generic icons are today

| Place | Design | Built | Mark today |
|---|---|---|---|
| checkout, the two transfer cards | `M5-16-Checkout`, `M1-Selections` | `checkout_payment_part.dart` → `HikaRadioCard` | 22 line icon in a gray circle of 40 |
| the same cards when transfer is off | `M5-16-TransferOff` | the same | the icon in gray |
| transfer page and page 21, title of step 1 | `M5-18-Transfer`, `M6-21-Reject` | `transfer_account_part.dart` → `_MethodMark` | 22 line icon in a white circle of 40 with a border |
| sheet «تغيير طريقة الدفع» | `M5-18-Method` | `change_method_sheet.dart` | line icon |
| order page, payment row | `M6-20-Track` | orders/06, not built yet | 22 line icon, no circle |

Wallet and arrows icons: `HikaIcons.mobileWallet`, `HikaIcons.transfer`. Cash: `HikaIcons.cash`. Page 19 shows the name only, no icon.
`assets/brand/google_g.svg` is already a brand mark drawn with its own colours, the same way fits here.

## Research (2026-12-26)

**Official files**
- InstaPay: `instapay.eg` serves its logo as a 512 PNG, the wide word «INSTAPAY» on white. The store icon of «InstaPay Egypt» (seller: Egyptian
  Banks for Technological Advancement) is the short mark «iP» with the word under it. No public logo kit or usage page was found
- Vodafone Cash: no logo of its own and no public kit found. The official «Ana Vodafone» store icon is the white speech mark on red. A copy
  of the brand book on issuu is marked «Vodafone Restricted»
- Vodafone Egypt's website terms: its marks and logos are trademarks, not to be framed or used in a link without «express written consent». They are the terms
  of its website, and nothing public was found that lets a shop use the logo. Not legal advice
- At 40 and 24 the wide InstaPay word cannot be read, the short mark can at 40. The speech mark is clear at both (checked by scaling the files)

**How others draw them**
- Paymob's WooCommerce plugin ships InstaPay as the short mark in a white circle (its `instapay.png`, 48), a generic wallet icon for the wallets, and
  recommends not to modify the logos of the methods
- Google Pay rules, a good base for any mark: beside the other methods at the same height, never smaller than them, clear space
  around it, never recoloured or altered, the name in text when the others have it
- Baymard: a long row of logos is noise, methods are grouped and clearly named. Ours is 3 cards with a name, so one mark per card is fine
- talabat (a UX case study): one list with cards and cash, a method that cannot be chosen is dimmed with its reason
- Not seen: the live checkout screens of Talabat, Breadfast and elmenus. The search gave case studies only, no screenshots

## Points

| # | Point | Status |
|---|---|---|
| L1 | Where the files come from, and the permission of the two companies | ✓ the official files, no permission step (user, 2026-12-26) |
| L2 + L3 | Which mark for each, and the shape around it, seen together in `docs/brief/design/payment-logos/options.png` | ✓ (B) (user, 2026-12-26) |
| L4 | The places: the 5 of the table, the button «فتح InstaPay», page 19 | ✓ (a) (user, 2026-12-26) |
| L5 | The mark when the transfer is off | ✓ (a) (user, 2026-12-26) |
| L6 | The cash icon beside the logos (asked by the user after the run) | ✓ second round (4) (user, 2026-12-26) |

### L1 Source and permission

- (a) Design and build now with the marks as the two companies publish them (site and store), not changed, only to name the method. The restaurant asks
  both for a written okay at the same time, and it is a line in the release checks (E11): no okay by then → the user decides, and going back to the
  generic icons is one small change
- (b) Wait for the files and the okay before any design
- (c) Keep the generic icons
- **My pick: (a)**
- **Decided (user, 2026-12-26):** use the logos now, without asking the two companies. No permission step and no release check for it.
  Files in `docs/brief/design/payment-logos/`: `vodafone.png` (1024, the «Ana Vodafone» store icon) · `instapay.png` (the mark of the InstaPay store
  icon, its white margin cut) · `instapay_wide.png` (the word of `instapay.eg`, small: 337 wide)

### L2 + L3 The mark and its shape

- (A) circle of 40, as the icons today: speech mark on red, short InstaPay mark 29 wide on white with a border
- (B) rounded square of 40, as the icons on the phone's home screen, the InstaPay mark 34 wide; the cash icon gets the same square
- (C) rectangle 60 × 40 with the wide InstaPay word, less room for the title
- **My pick: (B)**: the largest mark in the same room, and the shape the customer knows from the apps
- **Decided (user, 2026-12-26): (B).** Rounded square of 40, radius 10: Vodafone the speech mark on its red, no border · InstaPay the short mark, 34
  wide, on white with the 1 border · cash its line icon on the muted square

### L4 The places

- (a) Every place that draws the method's icon today: the checkout cards, the title of step 1 on the transfer page and page 21, the sheet «تغيير طريقة الدفع»,
  the payment row of the order page (24, the same shape). Not in «فتح InstaPay» (it keeps the «opens outside» icon) and not on page 19 (name only, as drawn)
- (b) The checkout and the transfer page only, as asked on 2026-12-23. The sheet and the order page keep the generic icons
- (c) (a), and the logo in «فتح InstaPay» and on page 19 too
- **My pick: (a)**: one method has one face in the whole app
- **Decided (user, 2026-12-26): (a)**

### L5 The mark when the transfer is off

- (a) Gray and faded (no colour, 40 %), as drawn in `options.png`: the whole card reads as off, like its text and radio
- (b) Its colours, faded to 40 %: still known at a glance, but the pale red pulls the eye to a card that takes no tap
- (c) Full colours, only the text and the radio gray
- **My pick: (a)**
- **Decided (user, 2026-12-26): (a)**

## Claude Design prompt · payment logos

Attach with it: `docs/brief/design/payment-logos/vodafone.png` and `docs/brief/design/payment-logos/instapay.png`. Run by the user, pulled 2026-12-26.

```
Replace the two generic payment icons (the phone icon of Vodafone Cash and the two arrows icon of InstaPay) with the real logos in the two attached files: vodafone.png and instapay.png. Add both files to the project and use them as images. Do not redraw them, do not trace them, do not change their colors or proportions.

Only change what is written here. Keep every text, size, spacing, color, variant and other screen as it is.

1. The payment mark, one shared look
- A rounded square 40 x 40, corner radius 10, content centered and clipped to the corners. It takes the place of the 40 circle.
- Vodafone Cash: vodafone.png fills the whole square (white mark on its red), no border.
- InstaPay: white background #FFFFFF, 1px border #E8E0D6, instapay.png 34 wide, height by its own proportions.
- Cash: the same square with background #F3EDE5 and no border, the cash line icon 22 as now in #2B2523.
- Off (the method cannot be chosen): the logo square in grayscale at 40% opacity. The text and the radio of an off card stay as they are now.

2. Checkout, M5-16-Checkout, every variant that shows the payment cards, and the payment cards of M1-Selections
- The three cards (cash, Vodafone Cash, InstaPay) use the mark of point 1 between the radio and the text.
- Where the two transfer cards are off (transferoff, outrangepay and any other variant with off cards) they use the off look.

3. Transfer page, M5-18-Transfer, every variant, and M6-21-Reject, every variant
- The mark at the end of the title «التحويل» of step 1 becomes the 40 square of the method of that variant: Vodafone Cash, or InstaPay in instapay and instapaynolink. Keep its aria-label with the method name.
- The method variant (the sheet that changes the payment method): its cards use the mark of point 1, the cash card too.
- The button «فتح InstaPay» keeps its own icon, no logo in it.

4. Order page, M6-20-Track, every variant with a transfer payment row
- The 22 icon beside «Vodafone Cash» becomes the logo in a small square 24 x 24, corner radius 6: vodafone.png fills it. For an InstaPay order: white background, 1px border #E8E0D6, instapay.png 20 wide. The status text under the name keeps its color.
- A cash order keeps its line icon as it is.

5. M1-Icons and M1-Payment
- Add a small block «شعارات الدفع» in M1-Payment that shows both logos in the 40 square, the off look and the 24 square, with cash in the 40 square beside them.
- Leave the two generic icons in M1-Icons.

Do not touch M5-19-Confirm (name only, no logo), M7-31-Help and any other screen.
Copy rule: no tashkeel and no punctuation in any new Arabic text.
```

### Re-pull ✓ (2026-12-26, artifact version `1798248649-d585`)

6 pages changed, the 6 of the prompt, and only the marks in them (compared tag by tag): 40 square in the checkout (29 variants, 4 with the off look),
the transfer page, the change sheet and page 21, 24 square on the 8 transfer rows of the order page, the block «شعارات الدفع» in `M1-Payment`.
Not rendered: read from the page source. The two images are `/_blob/` links in the pages; the files are in `docs/brief/design/payment-logos/`.

### L6 The cash icon

The gray line icon looks weak beside two full colour logos. Three marks drawn in the same square, seen in `docs/brief/design/payment-logos/cash-options.png`:
- (1) a white note on the app's green `#2E7D4F` · (2) two green notes on white with the border · (3) a white note with a gold coin on green
- The chosen one goes on every place of L4, the cash row of the order page at 24 too (it kept its line icon in the first prompt)
- **Refused (user, 2026-12-26):** all three, the drawings and the green too, which does not fit the app

Second round, in the app's own colours, `docs/brief/design/payment-logos/cash-options-2.png`:
- (1) an open hand and a gold coin on `primaryDeep` `#5C1118` · (2) a burgundy wallet on `primaryTint`, close to the wallet icon of the points ·
  (3) a coin with «ج.م» on `primaryDeep`, the word is small at 24 · (4) the hand and coin in burgundy on white with the border
- **My pick: (1)**: it says «paid by hand», as strong as the speech mark, and its dark burgundy is far from the Vodafone red. The hand is drawn after the
  Lucide icon `hand-coins`: check its licence note before Build
- **Decided (user, 2026-12-26): (4)**, with no Claude Design round for it. White square with the 1 border `#E8E0D6`, the hand in `primary` `#8E1B25`, the coin in
  gold `#F2A900`, on every place of L4, the cash row of the order page at 24 too. **The design pages still draw the old gray cash icon: this line wins**
- Licence: Lucide is ISC, free to use and change, its notice ships with the app

Files for Build, ready in size, in `docs/brief/design/payment-logos/app/`: `payment_vodafone.png` · `payment_instapay.png` · `payment_cash.svg` ·
`LICENSE-Lucide.txt`

Next: a small Build plan, `checkout_payment/12`. The order page is not built yet: its row goes into `orders/06` task 12.

## Sources

[instapay.eg](https://www.instapay.eg/) · [InstaPay Egypt, App Store](https://apps.apple.com/us/app/instapay-egypt/id1592108795) ·
[Vodafone Egypt website terms](https://web.vodafone.com.eg/en/website-terms-conditions) ·
[Vodafone guidelines copy, issuu](https://issuu.com/logobr/docs/vodafone_core_master_interactive_gu) ·
[Google Pay brand guidelines](https://developers.google.com/pay/api/android/guides/brand-guidelines) ·
[Paymob for WooCommerce](https://wordpress.org/plugins/paymob-for-woocommerce/) · [Baymard, payment UX](https://baymard.com/blog/payment-ux) ·
[talabat Pay case study](https://ramyelbasty.medium.com/enhancing-checkout-with-talabat-pay-e1cbddcd3210)
