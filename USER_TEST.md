# User test — Ekub Hub (final submission)

**Who tried the app:** Kalab Amare, friend — 2026-12-30, 5:45 PM

**Setup used:** Firebase Auth and Firestore emulators + local Shelf server (development flavour, `com.ekubhub.app.dev`), with the two seeded demo accounts and the Merchant Equb fixture from `README.md`.

## Test script the tester followed

1. Register a new account, sign out, sign back in with the wrong password once, then correctly.
2. From the Dashboard, open the Merchant Equb details and read the roster and round information.
3. Scan the organizer's invitation QR code with the phone camera; then enter an invalid 6-character code manually; then enter the valid code manually and send a join request.
4. As the member, submit a contribution declaration; as the organizer, review and approve it; then open Payout & Draw, run the draw, and read the winner result.
5. Deny camera permission when asked, confirm the message shown, and use the manual invite-code entry instead.

## Three things the tester did

1. Registered a new account, signed out, tried the wrong password, then signed back in successfully.
2. Opened the Merchant Equb from the Dashboard, read the roster and round deadline, then scanned the QR code and sent a join request.
3. Submitted a contribution declaration as a member and watched the status update to Approved after the organizer reviewed it.

## Two problems the tester found, and what changed

1. **Problem:** At large font scale, the offline **Cached snapshot** banner on Equb Details squeezed its **Refresh** action into the same row as the banner text, so it was hard to tap and read. **What changed:** the banner now stacks the **Refresh** button below the text with merged semantics for screen readers (`equb_screens.dart`), and the automated suite checks the screen for overflow at 360 px and 900 px under 2.0x text scale (`test/accessibility_and_layout_test.dart`).
2. **Problem:** When camera permission was denied, the scan path wiped the invite code the tester had already typed manually, forcing him to re-enter it. **What changed:** a denied or unavailable scan now preserves the manually entered code and shows a distinct message per permission outcome, with **Open Settings** offered only when permission is permanently denied (`join_providers.dart`, `join_equb_screen.dart`, covered by `test/join_controller_test.dart` and `test/join_equb_screen_test.dart`).
