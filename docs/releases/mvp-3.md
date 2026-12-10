# Gamiya MVP 3 — payout order and schedule

MVP 3 lets the organizer start a draft gamiya and gives every member the same
payout schedule. Manual groups use an organizer-saved member order; random groups
use a stored database-generated seed and a reproducible SHA-256 draw. Starting
creates one round per member and a pending contribution row for each member in
each round. The first round is active, and later dates are calculated from the
configured start date and frequency.

## Test it on an Android phone

1. Open the [Gamiya mvp-3 release](https://github.com/0x-70da/gamiya/releases/tag/mvp-3)
   while signed into GitHub and download `gamiya-mvp-3-arm64.apk`.
2. Open the downloaded APK. If Android asks, allow your browser or file manager
   to install unknown apps, then install Gamiya.
3. Sign up as the organizer, create a gamiya with at least three members, choose
   either manual or random payout order, and invite the other members with the
   displayed code.
4. As organizer, open the gamiya and choose **View schedule**.
5. For a manual gamiya, drag members into order and save it. For a random gamiya,
   review the notice that the database draw happens when starting.
6. Tap **Start gamiya** and confirm that the membership list becomes locked.
7. Review the round timeline: round number, recipient, due date, and status.
   Random mode shows its saved draw result. The first round should be active.
8. Sign in as another member and confirm that the same schedule is visible.

## Backend

This APK uses the Gamiya development project, Supabase project ref
`ngecpgbmaxpvousrlxjm` (currently displayed as `ezform`). The app contains only
the public Supabase URL and publishable key.

## Known limitations

- MVP 3 creates contribution placeholders but does not let members report or
  confirm payments. Payment tracking arrives in MVP 4.
- Started test gamiyas are permanent in MVP 3: the device integration test has
  no deletion RPC and cannot carry the service-role key. Remove disposable test
  groups and test accounts manually from the dev project when needed.
- BrowserStack device verification was not executed: the CI debug APK is
  167 MB, above BrowserStack's documented 50 MB app upload limit. A slim
  20 MB arm64 release APK was built and uploaded to App Live on 2026-12-10,
  but every enabled real Android device tried (Android 12-14) was busy, so
  no device session ran. The release APK is arm64 only.

## Installation and verification notes

This is a signed, arm64 Android APK. Install it by downloading it on the phone,
allowing installation from that source if prompted, and opening the APK. For
source verification, use `pnpm check:mobile` and the PR's GitHub Actions run; APK
builds run in GitHub Actions to avoid filling the Codespace disk.
