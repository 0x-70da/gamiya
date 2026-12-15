# Gamiya MVP 6 — Transparency & sharing

## What's new

- **Activity feed:** every gamiya now has a shared activity timeline
  (created, invites, joins, payout order, start, claims, confirmations,
  rejections, round completions) that members can scroll with reliable
  pagination — open it from the gamiya page.
- **My statement:** per-member paid / pending / to-receive totals with next
  due date, visible to all members of the group so everyone can verify the
  ledger adds up.
- **Sharing:** share a text summary of the statement, or a generated PDF.
  Organizers can also export the full ledger as CSV or PDF for their records.
- **Email confirmation fix:** after registering with an email that needs
  confirmation, the app now tells you to check your inbox (previously it
  silently returned to the form), and the confirmation link opens the app
  directly instead of landing on a browser error page. Accounts created
  before this fix hold older confirmation links pointing at a dead address —
  register again with a fresh link if yours expired.

## Test on an Android phone

1. Open the [mvp-6 GitHub Release](https://github.com/0x-70da/gamiya/releases/tag/mvp-6)
   on the phone while signed in to GitHub and download
   `gamiya-mvp-6-arm64.apk`.
2. Open the downloaded APK. If Android asks, allow the browser or file manager
   to install unknown apps, then install Gamiya (upgrades in place).
3. Register a new account: after submitting, you should see a
   "Check your email" panel. Open the confirmation email — the link should
   open Gamiya directly and sign you in.
4. Create or join a gamiya with at least two other members (second device or
   accounts), start it, and make a claim + confirmation.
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
- Automated BrowserStack App Automate execution is not configured in the repo;
  the Flutter integration flow is checked in separately. Real-device
  exploratory testing status is reported with the MVP run.
- The release APK targets arm64 Android devices.
