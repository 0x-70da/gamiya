# Gamiya MVP 7 — Hardening & production release

Production-ready v1: the app now targets the separate production Supabase
project (`Gamiya`, `bgiyzcwxoyphyjiwxeul`), ships as a signed Play-ready
appbundle alongside the APK, and includes the resilience, privacy, and
operational hardening needed for real clients.

## What's new

- **App renamed to جمعيتي** (“My Gamiya”) — same package id, so updates
  install cleanly over previous versions.
- **Resilience:** last-known gamiya/schedule data is cached on-device and
  shown when the network fails; read queries retry with backoff; skeleton
  loading states on Home.
- **Privacy & account controls (Profile):** export all your personal data
  (JSON), a bundled privacy summary with optional hosted-policy link, and
  account deletion (blocked while you organize an unfinished gamiya;
  otherwise your profile is anonymized and sign-in disabled).
- **Password reset:** “Forgot password?” on the login screen sends a reset
  email; the link opens the app at a set-new-password screen.
- **Updates:** the app checks a public update manifest on launch and offers
  a one-tap update prompt when a newer build exists.
- **Push reliability:** failed deliveries retry with backoff (15m/1h/6h/24h,
  up to 5 attempts) via the hourly job, and stale pre-upgrade failures are
  drained too. After the retry budget the row stays `failed` (push is
  best-effort) but remains visible in the in-app notification center. If
  FCM itself is not configured, retries continue hourly without consuming
  attempts.
- **Invite links:** shared invites can include a `com.gamiya.app://` link
  that opens the app with the code prefilled.
- **Crash reporting:** Sentry is wired in and activates automatically when
  a DSN is configured for the build (no DSN = fully disabled).
- **Ops:** production Supabase project provisioned from the same migration
  files; weekly encrypted database backup workflow; release workflow now
  also builds the signed appbundle for Google Play internal testing.

## Test on an Android phone

1. Open the [mvp-7 GitHub Release](https://github.com/0x-70da/gamiya/releases/tag/mvp-7)
   on the phone while signed in to GitHub and download
   `gamiya-mvp-7-arm64.apk` (or take the `.aab` to Play internal testing).
2. Install over the previous version (same signing key and package id).
   The launcher should now say **جمعيتي**.
3. Register a new account (forces the email-confirmation flow on production
   auth settings as configured), confirm via the email link (opens the app),
   and sign in.
4. Sign out, tap **Forgot password?** on the login screen, request a reset,
   open the email link (opens the app), and set a new password.
5. Profile: enable push notifications, export your data (JSON share sheet),
   open the privacy screen, and confirm the delete-account dialog appears
   (do not actually delete your test account unless intended).
6. Walk a full gamiya (create → join → start → claim → confirm) with a second
   account; check Activity and Statement screens in Arabic and English.
7. Kill connectivity (airplane mode) and reopen Home: cached gamiyas should
   still display instead of an error.

## Backend

Production build targets are selected by the `SUPABASE_URL` /
`SUPABASE_PUBLISHABLE_KEY` repository variables at release time (dev values
ship in dev builds; switch the variables to the production project's values
— published in the release notes by the operator — for production builds).
Push delivery runs in the `send-push` Edge Function with the Firebase
service-account secret configured on each project.

## Known limitations

- Automatic in-app updates download the APK via the browser/installer flow
  (Android forbids silent installs); Play-distributed builds should switch
  to Play's in-app update API later.
- PDF exports use English labels and Arabic names may render disconnected
  (shared text/CSV remain fully correct).
- Automated BrowserStack App Automate execution is not configured in the repo.
###
