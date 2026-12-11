# Gamiya MVP 4 — Contributions and round progress

## What's new

- Members can mark a contribution as paid; the organizer or the current round's
  recipient can confirm or reject that claim with a reason.
- Confirmed contributions advance the round automatically once every member has
  paid. Completing the last round completes the gamiya.
- Contribution status and overdue dues appear on the group detail and home
  screens, with live updates and refresh support.

## Test on an Android phone

1. Open the [mvp-4 GitHub Release](https://github.com/0x-70da/gamiya/releases/tag/mvp-4)
   on the phone while signed in to GitHub and download
   `gamiya-mvp-4-arm64.apk`.
2. Open the downloaded APK. If Android asks, allow the browser or file manager
   to install unknown apps, then install Gamiya.
3. Sign in as a member of an active dev gamiya. Open its current round and tap
   **I paid**. Confirm that the status changes to claimed.
4. Sign in as the organizer or current round recipient. Open the same round and
   confirm the claim (or reject it with a reason and check that it returns to
   pending).
5. After all contributions in the round are confirmed, verify that the round is
   completed and the next round becomes active. In the final round, verify the
   group becomes complete.
6. Check the home screen for pending dues and verify an overdue item is styled
   as overdue. Switch the app language between Arabic and English to inspect RTL
   and LTR layouts.

## Backend

This build uses the Gamiya development project `ezform`
(`ngecpgbmaxpvousrlxjm`). The mobile app uses only its public URL and publishable
key. Never add a service-role key to the phone.

## Known limitations

- Receipt photos, external payment processing, and push notifications are not
  included.
- Automated BrowserStack App Automate execution is not configured in the repo;
  the Flutter integration flow is checked in separately. Real-device
  exploratory testing status is reported with the MVP run.
- The release APK targets arm64 Android devices.
