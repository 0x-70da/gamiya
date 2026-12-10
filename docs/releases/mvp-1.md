# Gamiya MVP 1 — Auth and profile

## What's included

- Email and password registration and sign-in, with persisted sessions.
- A required display name and a profile with optional phone number.
- Arabic and English language preferences, theme selection, and sign out.
- Profile data and authentication are served by the shared hosted Supabase dev project configured by the GitHub repository variables `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY`.

This is a test release for the dev backend. It is not a production or Play Store build.

## Test it on an Android phone

1. Sign in to GitHub in the phone's browser and open the Gamiya repository's Releases page.
2. Open the **mvp-1** pre-release and download `gamiya-mvp-1-arm64.apk`. This APK is for 64-bit ARM Android devices.
3. If Android asks, allow the browser to install unknown apps, then open the downloaded APK and install it. Future releases install over it when they use the same signing key.
4. Open Gamiya. The initial screen is the Arabic login screen. Tap **إنشاء حساب جديد** to register with a test email, a display name, and a password.
5. Confirm the app opens the home screen. Open the profile screen, change the display name and optional phone, then save.
6. Switch the language to English and confirm the interface changes to left-to-right layout. Switch back to Arabic and confirm right-to-left layout.
7. Change the theme and confirm the choice persists after restarting the app.
8. Sign out, sign back in with the same account, and confirm the saved profile and language are restored.

## Known limitations

- Email/password only. Phone OTP, social sign-in, email confirmation, and password reset are not included.
- The app uses the shared development Supabase project. Use a test account and do not enter production data.
- This pre-release is not distributed through Google Play.
- The release workflow packages arm64 only; it will not install on 32-bit-only devices.

## Install details

- Package ID: `com.gamiya.app`.
- Artifact: `gamiya-mvp-1-arm64.apk`.
- Download from the private repository's GitHub Release while signed in to GitHub, then install as in steps 1–3 above.
- Verify the downloaded APK against the `gamiya-mvp-1-arm64.apk.sha256` asset if desired.
