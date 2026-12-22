# Accessibility audit — Ekub Hub

First pass completed for **Milestone 2 (`m2`)** via code inspection and widget-tree checks. Live **TalkBack** and **200% text-scale** testing on an Android device/emulator is scheduled before Final Submission.

**Device:** Code & widget-test inspection (Android `Medium_Phone_API_37.0` live TalkBack pass pending)

**Screens audited (first pass):** `EqubDetailsScreen` (`lib/features/equbs/presentation/equb_screens.dart`) and `PayoutDrawScreen` (`lib/features/payouts/presentation/payout_draw_screen.dart`)

**Checks:** labels, focus order, contrast, touch targets, text scale 200%, colour as the only signal.

| # | Screen | Check | What goes wrong | Who is affected | Severity | Fix | Fixed and checked with TalkBack? |
|---|---|---|---|---|---|---|---|
| 1 | `EqubDetailsScreen` | Labels / touch targets | `_CachedBannerCard` puts a `TextButton('Refresh')` inside `ListTile.trailing`, and `_RoundActionTile` disables online-only tiles with subtitle `"Available when online"` — on narrow screens at 200% font scale, `ListTile` title + trailing button can wrap awkwardly or crowd the tap target. | Low-vision / large-font users, motor-impaired users | makes use harder | Verify layout at 200% font scale; move `Refresh` below the banner text if cramped, and keep touch targets ≥ 48×48 dp. | No (pending TalkBack + 200% font pass) |
| 2 | `EqubDetailsScreen` | Colour as the only signal | Roster status chips rely on text (`Paid` / `Pending`) alongside background tint — text labels are already present, which is good, though contrast should be verified against both light and dark themes. | Colour-blind / low-vision users | minor | Verify Material color contrast ≥ 4.5:1 for status chips and `Cached snapshot` banner (`tertiaryContainer` / `onTertiaryContainer`). | No (pending contrast check) |
| 3 | `PayoutDrawScreen` | Focus order & semantics | `_ReadinessBannerCard` and `_WinnerBannerCard` are `Card`s containing separate `Icon` and `Text` children without `MergeSemantics`, so TalkBack may announce the icon/title/summary as separate stops instead of one status announcement. | Screen-reader (TalkBack) users | makes use harder | Wrap banner cards in `Semantics`/`MergeSemantics` and mark decorative icons with `excludeFromSemantics` where text already states the status. | No (pending TalkBack pass) |
| 4 | `PayoutDrawScreen` | Disabled state explanation | When **Run draw** is disabled (`onPressed: null`), there is no direct `Semantics` hint on the button explaining *why* it is disabled (users must read the readiness banner higher up the page). | Screen-reader (TalkBack) users | minor | Add a short helper text or semantics hint near **Run draw** (e.g., "Approve all contributions to enable draw"). | No (pending TalkBack pass) |
| 5 | `PayoutDrawScreen` | Live status feedback | Draw success and error feedback use `SnackBar`; the `CircularProgressIndicator` inside **Run draw** while `_isRunningDraw` is true has no `semanticsLabel`. | Screen-reader (TalkBack) users | minor | Add `semanticsLabel: 'Running payout draw'` to the progress indicator and verify SnackBar announcements in TalkBack. | No (pending TalkBack pass) |
| 6 | `PayoutDrawScreen` | Contrast | Custom hardcoded colors (`_brandGreen = 0xFF14533C`, `0xFF8D6E00` on `0xFFFFF8E1`, `0xFFB71C1C` on `0xFFFFEBEE`) are not derived from `Theme.of(context).colorScheme`, so dark mode will not adapt automatically. | Low-vision / dark-theme users | makes use harder | Migrate banner colors to theme-aware `ColorScheme` tokens or verify ≥ 4.5:1 contrast in both light and dark themes. | No (pending theme check) |
| 7 | `PayoutDrawScreen` | Back button label | Back `IconButton` already sets `tooltip: 'Back'` (good), providing an accessible name for TalkBack. | Screen-reader users | minor (passing) | Keep as-is and verify focus starts on the screen header when navigating in. | No (pending TalkBack pass) |

Severity: **blocks use** (the user cannot finish the task), **makes use harder** (the user can finish, with effort or a guess), **minor** (the user notices, but it does not slow them down).

**Problems the automated tests reported:**
- Automated widget tests (`flutter test`) check widget presence, enabled/disabled buttons, loading states, and retry flows cleanly; no Flutter accessibility-guideline test suite (`matchesGoldenFile` / `meetsGuideline`) has been run yet (planned for Final Submission).

**Problems only TalkBack or the large font showed:**
- Pending live TalkBack + 200% font-scale session on Android emulator (`Medium_Phone_API_37.0`) before Final Submission.
