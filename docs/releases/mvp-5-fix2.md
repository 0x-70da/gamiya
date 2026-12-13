# Gamiya MVP 5-fix2 — Notifications & reminders

Second hotfix re-release of MVP 5. App code is unchanged from `mvp-5-fix1`;
this build embeds the Firebase configuration (`google-services.json` is now
provided to the release workflow via the `GOOGLE_SERVICES_JSON_BASE64`
secret), so push notifications are fully enabled on the phone: Firebase
initializes, the Profile screen shows **Enable notifications**, and the
backend `send-push` Edge Function (already live with its service-account
secret and Vault-backed dispatch) delivers to registered devices.

## What's new

Same as [MVP 5](mvp-5.md): push notifications for member joins, payment
claimed/confirmed/rejected, round starts and recipient turns; due-date
reminders (2 days / 1 day / due day 09:00 Cairo) and organizer overdue
alerts; in-app notification center; profile reminder and mute settings.

## Test on an Android phone

1. Open the [mvp-5-fix2 GitHub Release](https://github.com/0x-70da/gamiya/releases/tag/mvp-5-fix2)
   on the phone while signed in to GitHub and download
   `gamiya-mvp-5-fix2-arm64.apk`.
2. Open the downloaded APK. If Android asks, allow the browser or file manager
   to install unknown apps, then install Gamiya (upgrades in place).
3. Sign in, open **Profile**, and tap **Enable notifications**; accept the
   system permission prompt. The button appears only when Firebase config is
   embedded — its presence confirms this build has it.
4. With a second device/account: join a gamiya as a member, then check the
   organizer receives a push ("New member joined") and sees it in the
   notification center (bell on Home).
5. Start the gamiya and verify everyone receives round-start notifications,
   and the first recipient receives "It is your turn to receive".
6. As a member, tap **I paid** in the current round; check the organizer and
   recipient get "Payment claimed" pushes. Confirm or reject it and check the
   payer's notification.
7. Switch language between Arabic and English and inspect RTL/LTR layouts in
   the notification center. Try the reminders toggle and mute toggle in
   Profile.

## Backend

This build uses the Gamiya development project `ezform`
(`ngecpgbmaxpvousrlxjm`) and Firebase project `gamyia` for push delivery.
The mobile app uses only public values; never add a service key to the phone.

## Known limitations

- Notifications tapped from the system shade open the app at the relevant
  round/gamiya; exact landing depends on sign-in state.
- The release APK targets arm64 Android devices.
