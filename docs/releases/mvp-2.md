# Gamiya MVP 2 — Create a group and invite members

## What's included

- Organizers can create a draft gamiya with an EGP contribution, weekly,
  biweekly, or monthly cadence, a start date, payout order mode, and a member
  limit.
- The organizer can create and share an eight-character invite code. A member
  can join with the code, and the organizer sees the member list update live.
- Group details show the contribution, schedule settings, draft status, and
  member roles. Organizers can remove a member or cancel a draft; members can
  leave a draft.
- Arabic is the default language and the screens support English. Amount input
  accepts Arabic and Persian numerals and stores integer piasters.

## Test it on an Android phone

1. Download `gamiya-mvp-2-arm64.apk` from the `mvp-2` GitHub Release.
2. Install the APK. If Android blocks the install, allow installation from the
   browser or file manager that opened the APK, then retry. Installing over
   MVP 1 updates the existing app when it was signed with the same release key.
3. Open Gamiya and register an organizer account with an email and password.
   Complete email confirmation first if the dev project's Auth settings require
   it.
4. On Home, tap **Create gamiya**. Enter a group name, contribution amount,
   cadence, start date, payout order mode, and member limit, then review and
   create the draft.
5. On the detail screen, tap **Invite** and share the prefilled Arabic message
   through WhatsApp or another app. The invite dialog also displays the code.
6. On a second Android device (or after signing out), create/sign in to a member
   account, choose **Join gamiya**, and enter the invite code.
7. Return to the organizer's detail screen. The new member and their role should
   appear in the live member list. Verify that the group remains in draft status.
8. Use Profile to switch to English and repeat the Home/detail checks if you
   want to verify the LTR layout.

## Backend project

This build uses the hosted Gamiya development Supabase project confirmed by the
owner: project ref `ngecpgbmaxpvousrlxjm` (currently displayed as `ezform`). The
APK contains only the public Supabase URL and publishable key supplied at build
time. No production project or payment processor is involved.

## Known limitations

- Groups remain drafts in MVP 2. Starting a group, assigning payout order,
  rounds, and contributions arrive in later MVPs.
- Invites use a manually entered code; deep links are not included.
- Gamiya records contributions only in later work and never moves money.
- This Codespace has no BrowserStack automation runner for Flutter integration
  tests. Widget tests are automated in CI; the organizer/member device flow is
  part of the manual phone check above.
- Running the integration flow creates two Auth test users in the dev project.
  It leaves the member and cancels the draft after verifying Realtime; the test
  cannot delete Auth users without an admin key, which is intentionally absent
  from the app.

## Install and update

Use the arm64 APK attached to the GitHub Release. Android may require enabling
“Install unknown apps” for the app used to open the download. The release APK is
signed with the repository's configured Android release keystore; install it
over a prior release signed with that same keystore to preserve local app data.
