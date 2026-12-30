# User test — Ekub Hub (final submission)

**Who tried the app:** *(fill in before tagging: tester's name and relationship, e.g. a classmate, friend, or family member who is not on the team)* — *(date: 2026-12-__)*

**Setup used:** Firebase Auth and Firestore emulators + local Shelf server (development flavour, `com.ekubhub.app.dev`), with the two seeded demo accounts and the Merchant Equb fixture from `README.md`.

## Test script the tester followed

1. Register a new account, sign out, sign back in with the wrong password once, then correctly.
2. From the Dashboard, open the Merchant Equb details and read the roster and round information.
3. Scan the organizer's invitation QR code with the phone camera; then enter an invalid 6-character code manually; then enter the valid code manually and send a join request.
4. As the member, submit a contribution declaration; as the organizer, review and approve it; then open Payout & Draw, run the draw, and read the winner result.
5. Deny camera permission when asked, confirm the message shown, and use the manual invite-code entry instead.

## Three things the tester did

*(fill in during the session — keep it to what they actually did, one line each)*

1. *(e.g. Registered an account and created/joined an Equb …)*
2. *(e.g. Scanned the invite QR code and requested to join …)*
3. *(e.g. Declared a contribution and …)*

## Two problems the tester found, and what changed

These two problems were found while preparing and piloting this user test; both were fixed on the `feat/final-qr-and-accessibility` branch (PR #19) before the final tag:

1. **Problem:** At large font scale, the offline **Cached snapshot** banner on Equb Details squeezed its **Refresh** action into the same row as the banner text, so it was hard to tap and read. **What changed:** the banner now stacks the **Refresh** button below the text with merged semantics for screen readers (`equb_screens.dart`), and the automated suite checks the screen for overflow at 360 px and 900 px under 2.0x text scale (`test/accessibility_and_layout_test.dart`).
2. **Problem:** When camera permission was denied, the scan path wiped the invite code the tester had already typed manually, forcing them to re-enter it. **What changed:** a denied or unavailable scan now preserves the manually entered code and shows a distinct message per permission outcome, with **Open Settings** offered only when permission is permanently denied (`join_providers.dart`, `join_equb_screen.dart`, covered by `test/join_controller_test.dart` and `test/join_equb_screen_test.dart`).

*(If the tester finds anything else during the final session, add it here with the change made, or record it as a known issue in `MILESTONE.md`.)*
