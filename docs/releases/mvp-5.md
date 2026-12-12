# Gamiya MVP 5 — Notifications & reminders

## What's new

- Push notifications (via FCM, when Firebase is configured) for: a member
  joining your gamiya, a payment being claimed/confirmed/rejected, a new round
  starting, and "you are the recipient".
- Due-date reminders 2 days before, 1 day before, and on the due day
  (09:00 Cairo), plus an overdue alert to the organizer. Reminders are
  generated hourly in the backend and de-duplicated.
- An in-app notification center (bell on the home screen) listing every
  notification even when push delivery is unavailable; tapping one opens the
  relevant round or gamiya.
- Profile settings: enable push notifications, toggle due-date reminders, and
  mute all notifications for 30 days.

## Test on an Android phone

1. Open the [mvp-5 GitHub Release](https://github.com/0x-70da/gamiya/releases/tag/mvp-5)
   on the phone while signed in to GitHub and download
   `gamiya-mvp-5-arm64.apk`.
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
- Automated BrowserStack App Automate execution is not configured in the repo;
  the Flutter integration flow is checked in separately. Real-device
  exploratory testing status is reported with the MVP run.
- The release APK targets arm64 Android devices.
