# Gamiya MVP 6-fix1 — Transparency & sharing

Hotfix re-release of MVP 6. App code is unchanged from the `mvp-6` release;
this build only fixes the release pipeline (the workflow's version check
wrongly required exactly `0.6.0+6` while hotfix builds had already moved the
build number to +8), after the first `mvp-6` release attempt failed
validation before publishing anything.

## What's new

Same as [MVP 6](mvp-6.md): activity feed with keyset pagination, per-member
statements, shareable text/PDF summaries, organizer CSV/PDF ledger export —
plus the email-confirmation deep-link fix (check-your-email guidance and
links that reopen the app).

## Test on an Android phone

1. Open the [mvp-6-fix1 GitHub Release](https://github.com/0x-70da/gamiya/releases/tag/mvp-6-fix1)
   on the phone while signed in to GitHub and download
   `gamiya-mvp-6-fix1-arm64.apk`.
2. Open the downloaded APK. If Android asks, allow the browser or file manager
   to install unknown apps, then install Gamiya (upgrades in place).
3. Register a new account: after submitting, you should see a
   "Check your email" panel. Open the confirmation email — the link should
   open Gamiya directly and sign you in.
4. Create or join a gamiya with at least two other members, start it, and
   make a claim + confirmation.
5. Open the gamiya page → **Activity**: verify the timeline shows the events
   in order; scroll to load older entries.
6. Open **Statement**: verify paid/pending/to-receive totals match the rounds
   you know. Tap **Share summary** (text) and **Share PDF**; as the organizer
   also try **Export CSV** / **Export PDF**.
7. Switch language between Arabic and English and inspect RTL/LTR layouts in
   the feed and statement screens.

## Backend

This build uses the Gamiya development project `ezform`
(`ngecpgbmaxpvousrlxjm`) and Firebase project `gamyia` for push delivery.
The mobile app uses only public values; never add a service key to the phone.

## Known limitations

- PDF exports use English labels and Arabic names may render with
  disconnected letters (the pure-Dart PDF library cannot shape Arabic
  joining); the shared text summary and CSV are fully correct.
- The original `mvp-6` tag exists but its release workflow failed validation
  before publishing (version-check bug); this `mvp-6-fix1` build supersedes
  it with identical app code.
- The release APK targets arm64 Android devices.
