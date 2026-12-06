# Gamiya (جمعية)

A Flutter mobile app on Supabase for transparent rotating savings groups (ROSCA).
Arabic-first (RTL), Android-first. The app **never holds or moves money** — it records
and confirms payments made outside the app.

- Scope and order of work: [`PLAN.md`](PLAN.md)
- How to work in this repo: [`AGENTS.md`](AGENTS.md)
- Backend contract: [`docs/BACKEND.md`](docs/BACKEND.md)
- Decisions: [`docs/DECISIONS.md`](docs/DECISIONS.md)

## Quick start

```bash
pnpm install
cp .env.example .env          # fill with the output of `supabase start`
pnpm supabase:start
pnpm doctor
pnpm check
```

The Flutter app is in [`apps/mobile`](apps/mobile). Mobile e2e needs a booted
headless emulator:

```bash
pnpm emulator:start
pnpm e2e:mobile
```

### Android NDK

Flutter 3.50 provisions an NDK for every Android build. This Codespace's root
filesystem is too small for it, so `scripts/ensure-android-ndk.sh` installs NDK
`28.2.13676358` under `/tmp/gamiya-android-sdk` and links it into the SDK as
`<sdk>/ndk`. `pnpm doctor`, `pnpm check:mobile` and `pnpm e2e:mobile` call the
script, so the first run downloads ~700 MB once per Codespace.

The Gradle user home (dependencies + wrapper) is pointed at `/tmp` for the same
reason through `GRADLE_USER_HOME` in `.env` (see `.env.example`). Delete that
directory any time to reclaim disk; Gradle re-downloads what it needs.

