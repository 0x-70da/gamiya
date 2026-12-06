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
