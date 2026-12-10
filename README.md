# Gamiya (جمعية)

A Flutter mobile app on Supabase for transparent rotating savings groups (ROSCA).
Arabic-first (RTL), Android-first. The app **never holds or moves money**; it records
and confirms payments made outside the app.

- Scope and order of work: [`PLAN.md`](PLAN.md)
- How to work in this repo: [`AGENTS.md`](AGENTS.md)
- Backend contract: [`docs/BACKEND.md`](docs/BACKEND.md)
- Decisions: [`docs/DECISIONS.md`](docs/DECISIONS.md)
- Release notes: [`docs/releases/`](docs/releases/)

## Development setup

```bash
pnpm install
cp .env.example .env
pnpm check:mobile
```

Fill `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` from the hosted **dev**
project. `SUPABASE_SERVICE_ROLE_KEY` is only for backend test cleanup; never put
it in the mobile app or a GitHub variable. Backend schema changes use the verified
dev-project Supabase MCP flow documented in [`docs/DECISIONS.md`](docs/DECISIONS.md).

This Codespace has no Docker or local emulator. The legacy `pnpm check:backend`,
`pnpm check`, `pnpm supabase:start`, and `pnpm e2e:mobile` commands target a local
Docker stack and are not usable here. PR CI builds the debug APK; release builds
run in GitHub Actions. There is no web target or BrowserStack e2e script yet.

## Android builds

Flutter 3.50.2 provisions an NDK for Android builds. Legacy local doctor/emulator
scripts can install NDK `28.2.13676358` under `/tmp/gamiya-android-sdk`; routine
APK builds run in GitHub Actions, and `pnpm check:mobile` does not build an APK or
provision the NDK. For exceptional local builds, set `GRADLE_USER_HOME` to `/tmp`
as shown in `.env.example`.
