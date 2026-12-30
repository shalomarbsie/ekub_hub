# Accessibility audit — Ekub Hub

Updated for **Final Submission (`final`)** with theme-aware contrast, semantic grouping, large-text layout fixes, and automated Flutter accessibility-guideline & responsive-layout tests. Live **TalkBack** and **200% text-scale** testing on a real Android phone remains scheduled for the final device check.

**Device:** Automated widget & accessibility-guideline suite (`test/accessibility_and_layout_test.dart`) — live TalkBack on a physical Android phone pending user verification.

**Screens audited:** `EqubDetailsScreen` (`lib/features/equbs/presentation/equb_screens.dart`), `PayoutDrawScreen` (`lib/features/payouts/presentation/payout_draw_screen.dart`), `JoinEqubScreen` (`lib/features/invitations/presentation/join_equb_screen.dart`), and `QrScannerScreen` (`lib/features/invitations/presentation/qr_scanner_screen.dart`).

**Checks:** labels, focus order, contrast, touch targets, text scale 200%, colour as the only signal, overflow at 360 px and 900 px.

| # | Screen | Check | What goes wrong | Who is affected | Severity | Fix | Fixed and checked with TalkBack? |
|---|---|---|---|---|---|---|---|
| 1 | `EqubDetailsScreen` | Labels / touch targets | `_CachedBannerCard` put a `TextButton('Refresh')` inside `ListTile.trailing`, crowding text at 200% font scale. | Low-vision / large-font users, motor-impaired users | makes use harder | Refactored `_CachedBannerCard` to stack **Refresh** cleanly below the banner text, wrapped text in `MergeSemantics`, and marked the decorative icon with `ExcludeSemantics`. | Fixed in code & verified by automated layout/guideline tests; TalkBack pending on device |
| 2 | `EqubDetailsScreen` | Colour as the only signal | Roster status chips use text (`Paid` / `Pending`) alongside theme-aware `ColorScheme` containers. | Colour-blind / low-vision users | minor | Verified light and dark contrast in automated `textContrastGuideline` tests. | Verified by automated contrast tests; TalkBack pending |
| 3 | `PayoutDrawScreen` | Focus order & semantics | `_ReadinessBannerCard`, `_WinnerBannerCard`, and `_RetryableErrorCard` announced icon, title, and body as separate stops. | Screen-reader (TalkBack) users | makes use harder | Wrapped status banner content in `MergeSemantics` and marked decorative icons with `ExcludeSemantics`. | Fixed in code; TalkBack pending on device |
| 4 | `PayoutDrawScreen` | Disabled state explanation | When **Run draw** is disabled on an open round, there was no direct hint explaining why. | Screen-reader (TalkBack) users | minor | Added `"Approve all contributions to enable draw."` helper text directly beneath **Run draw** when disabled. | Fixed in code; TalkBack pending on device |
| 5 | `PayoutDrawScreen` | Live status feedback | `CircularProgressIndicator` inside **Run draw** had no `semanticsLabel`. | Screen-reader (TalkBack) users | minor | Added `semanticsLabel: 'Running payout draw'` to the progress indicator. | Fixed in code; TalkBack pending on device |
| 6 | `PayoutDrawScreen` & `EqubHubApp` | Contrast & dark theme | Hardcoded banner colors did not adapt to dark mode, and `main.dart` had no `darkTheme`. | Low-vision / dark-theme users | makes use harder | Added light and dark `ThemeData` (`ColorScheme.fromSeed`) in `main.dart` and migrated `PayoutDrawScreen` banners to theme `ColorScheme` tokens. | Fixed in code & verified in light + dark `textContrastGuideline` tests |
| 7 | `PayoutDrawScreen`, `JoinEqubScreen`, `QrScannerScreen` | Icon-only labels | Icon-only buttons (`Back`, `Refresh readiness`, `Clear invite code`, `Close scanner`) need clear accessible labels. | Screen-reader users | minor (passing) | Verified all icon-only buttons have `tooltip` / `semanticLabel` and pass `labeledTapTargetGuideline` & `androidTapTargetGuideline`. | Verified by automated guideline tests; TalkBack pending |

Severity: **blocks use** (the user cannot finish the task), **makes use harder** (the user can finish, with effort or a guess), **minor** (the user notices, but it does not slow them down).

**Problems the automated tests checked (`test/accessibility_and_layout_test.dart`):**
- `EqubDetailsScreen`, `PayoutDrawScreen`, and `JoinEqubScreen` pass `androidTapTargetGuideline`, `labeledTapTargetGuideline`, and `textContrastGuideline` in both **light** and **dark** themes.
- All three screens render with **zero overflow** at **360 px** and **900 px** widths under **2.0x** `TextScaler`.

**Pending real-device checks:**
- Live TalkBack swipe-order pass and 200% system font-size check on a physical Android phone.
