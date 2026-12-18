# Design pull — E5 to E11

_2026-12-18 · artifact version `1797545463-d6cd` · 231 new pages copied to `project/` (sha256 checked)._
The 172 pages already here are unchanged upstream (content compare, CRLF ignored).

## Pages by epic

| Epic | Screen | Main page | States / variants |
|---|---|---|---|
| E5 cart | flow + states map | `M5-00-Flow`, `M5-00-States` (M5 = E5 + E7) | — |
| E5 cart | 15 cart | `M5-15-Cart`, `M5-15-Parts` (code + balance parts) | Alerts AreaClosed Bottom Cleared Closed CodeWrong Empty FeeChanged Free Full Guest Loading Location MinOrder NoArea Offline OutRange OutRangeSum PriceError |
| E5 / E7 | guest account sheet | `M2-GS-Checkout` | Fav Loyalty Orders Other (same sheet, other triggers) |
| E6 address | 7A area pick | `M2-07A-Area` | Closed Loading NoResults NotFound Offline |
| E6 address | 7B before location permission | `M2-07B-LocPerm` | — |
| E6 address | 7C add address | `M2-07C-Address` | Denied Failed Far Filled Font130 Locating Offline OutRange Saving Short |
| E6 address | 27 my addresses | `M7-27-Addresses` | Deleted Empty Error Limit Loading Menu Offline |
| E7 checkout | 16 checkout | `M5-16-Checkout` | CBalance CCode CFee CInstant CNetCheck CNetFail COut CPrice Closed FirstTime Full Missing Offline OutRange OutRangePay Pickup SendError Sending Transfer |
| E7 checkout | 17 delivery time | `M5-17-Time` | Loading Midnight None Passed Pickup Selected Today |
| E7 checkout | 18 transfer | `M5-18-Transfer` | Back Cash Denied Empty Expired Expiring Failed HoldExtended InstaPay Sending TooBig Uploaded Uploading |
| E7 checkout | 19 confirmation | `M5-19-Confirm`, `M5-19-Story` (stamp motion) | Cash OutRange PermCash PermTransfer Pickup Reduced Scheduled Transfer |
| E8 orders | states map | `M6-00-States` | — |
| E8 orders | 20 tracking | `M6-20-Track` | CancelDialog CancelFail Cancelled Delivered Error Full Help HelpPaid Hold Late Loading Offline OnTheWay OutRange Ready Received Rejected Review ReviewLong Scheduled UserCancelled |
| E8 orders | 21 receipt rejected | `M6-21-Reject` | Amount Failed HoldExtended Locked NotFound OtherOrder Uploading |
| E8 orders | 22 my orders | `M6-22-Orders` | Error Guest LoadMore Loading NoCurrent None Offline Past Refresh |
| E8 orders | 23 order details | `M6-23-Details` | Error Full Loading Offline OutRange Problem RateCard Refund Transfer |
| E8 orders | 24 rating | `M6-24-Rate` | BadSent Empty Expired Failed Five Pickup Sending Thanks Two |
| E9 wallet | 25 wallet | `M7-25-Wallet` | Error First Full History LoadMore Loading MaxTier Offline Paused |
| E10 account | states map | `M7-00-States` (M7 = E6 27 + E9 + E10) | — |
| E10 account | 26 account | `M7-26-Account` | Edit EditError EditFail EditSaving Full Guest Loading Logout LogoutActive Offline Saved |
| E10 account | 28 favorites | `M7-28-Fav` | Empty Error Loading Offline Removed |
| E10 account | 29 settings + delete account | `M7-29-Settings`, `M7-29-Delete`, `M7-29-Privacy` | Blocked Confirm Deleted Guest PermOff Step2 UpdatesOff WrongPw |
| E10 account | 30 change password | `M7-30-Password` | Filled Offline Same Saved Saving Short WrongCurrent |
| E10 account | 31 help | `M7-31-Help` | Closed Error Loading |
| E10 account | 32 about | `M7-32-About` | Areas Closed Error Loading |
| E11 release | 10 notifications | `M3-10-Notifs` | Empty Error Guest Loading Offline Perm |

## Not pulled

- Home explorations, not E5-E11 (Home is built in E4): `Main`, `Dir2-Receipt`, `Dir3-Tray`, `Nav-Options`,
  `M1-Home`, `M1-Home-Font130`, `-OfflineEmpty`, `-Skeleton`, `Artboard-hbeu` (empty), `canvas.json` (board layout).
- `support.js` (the artifact runtime) was never copied locally; pages open only in the artifact.

## Notes for the design reviews

- `M7-30` change password is not in the roadmap (E10 lists edit profile, settings, delete account, favorites,
  help, about): decide in the E10 design review.
- `M2-GS-*` guest sheet is shared by E5/E7 (checkout), E8 (orders), E9 (loyalty), E10 (favorites).
- `M2-02-Welcome`, `-B`, `-C` are deleted upstream but kept here (E2 history). `M2-00-Flow` imports
  `M2-02-Welcome-E1`, which exists neither here nor upstream (E2, already built).
