# Gamiya MVP 5-fix1 — Notifications & reminders

Hotfix re-release of MVP 5. The app code is unchanged from the `mvp-5`
release; this build only fixes the release pipeline (the signed release
build now runs on JDK 21, which the firebase_core release lint requires),
after the first `mvp-5` release attempt failed before publishing anything.

## What's new

Same as [MVP 5](mvp-5.md): push notifications for member joins, payment
claimed/confirmed/rejected, round starts and recipient turns; due-date
reminders (2 days / 1 day / due day 09:00 Cairo) and organizer overdue
alerts; in-app notification center; profile reminder and mute settings.

## Test on an Android phone

1. Open the [mvp-5-fix1 GitHub Release](https://github.com/0x-70da/gamiya/releases/tag/mvp-5-fix1)
   on the phone while signed in to GitHub and download
   `gamiya-mvp-5-fix1-arm64.apk`.
2. Open the downloaded APK. If Android asks, allow the browser or file manager
   to install unknown apps, then install Gamiya.
3. Sign in, open **Profile**, and tap **Enable notifications**; accept the
   system permission prompt. (If the release was built without Firebase
   config, this button is hidden and push is disabled; the in-app
   notification center still works.)
4. With a second device/account: join a gamiya as a member, then check the
   organizer's notification center shows "New member joined".
5. Start the gamiya and verify everyone receives round-start notifications,
   and the first recipient receives "It is your turn to receive".
6. As a member, tap **I paid** in the current round; check the organizer and
   recipient get "Payment claimed". Confirm or reject it and check the payer's
   notification.
7. Switch language between Arabic and English and inspect RTL/LTR layouts in
   the notification center. Try the reminders toggle and mute toggle in
   Profile.

## Backend

This build uses the Gamiya development project `ezform`
(`ngecpgbmaxpvousrlxjm`). The mobile app uses only its public URL and
publishable key. Push delivery runs in the `send-push` Edge Function using
the Firebase service-account secret configured on the dev project; never add
any service key to the phone.

## Known limitations

- Real push delivery requires the Firebase project setup (Android app
  `com.gamiya.app`, `google-services.json` GitHub secret, and the
  `FIREBASE_SERVICE_ACCOUNT_JSON` Edge Function secret). Until then,
  notifications appear in the in-app center and the delivery pipeline runs in
  dry-run/preview mode in tests.
- The original `mvp-5` tag exists but its release workflow failed before
  publishing (JDK 17 release-lint crash); this `mvp-5-fix1` build supersedes
  it with identical app code.
- The release APK targets arm64 Android devices.
