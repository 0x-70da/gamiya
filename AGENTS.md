# AGENTS.md

Gamiya (جمعية) — a Flutter mobile app on a **Supabase** backend for running rotating savings groups transparently.
**Scope and order of work: `PLAN.md`.** Backend contract: `docs/BACKEND.md`. Decisions log: `docs/DECISIONS.md`.
This file explains **how to work** in this repo. Read it fully before touching code.

## 1. Golden rules

1. **One MVP per session.** Implement only the MVP you were asked for. Never start the next one, never pull in backlog items.
2. **PLAN.md is the scope.** Don't invent features. If something is ambiguous, pick the simplest option consistent with PLAN.md, record it in `docs/DECISIONS.md`, and continue. Ask the human only when truly blocked.
3. **Done means verified.** You may not say "done" unless you ran the commands in section 2 and saw them pass. Report real output, never assumed output.
4. **Never weaken a check to get green.** No `// ignore:`, `@ts-ignore`, `eslint-disable`, skipped/deleted tests, loosened lint rules, `--no-verify`, disabling RLS, or lowering strictness. Fix the root cause. If a rule is genuinely wrong, say so and ask.
5. **Tests ship with the code**, in the same slice, not at the end.
6. **Small vertical slices** (migration -> RPC/RLS -> DB tests -> client data source -> screen -> tests). Keep the tree green between slices; commit at slice boundaries.
7. **Don't fake manual steps.** If something needs the human (Firebase, Play Console, keystore, hosted project, accounts), stop that part, write exact instructions, and continue with what you can.
8. **Never touch a hosted/production Supabase project** unless the MVP explicitly says so (MVP 7). All work happens against the local stack.

## 2. Commands (run from the repo root unless stated)

| Purpose                        | Command                                                                                                          |
| ------------------------------ | ---------------------------------------------------------------------------------------------------------------- |
| Install JS deps                | `pnpm install`                                                                                                   |
| Install Dart deps              | `cd apps/mobile && flutter pub get`                                                                              |
| Check the environment          | `pnpm doctor`                                                                                                    |
| Start / reset local Supabase   | `pnpm supabase start` / `pnpm supabase db reset`                                                                 |
| New migration                  | `pnpm supabase migration new <name>`                                                                             |
| DB tests (pgTAP)               | `pnpm supabase test db`                                                                                          |
| Regenerate TS types            | `pnpm types:gen`                                                                                                 |
| **Full gate (must be green)**  | `pnpm check`                                                                                                     |
| Backend gate                   | `pnpm check:backend`                                                                                             |
| Mobile gate                    | `pnpm check:mobile` (format check, `flutter analyze --fatal-infos`, `flutter test`, `flutter build apk --debug`) |
| Start / stop headless emulator | `pnpm emulator:start` / `pnpm emulator:stop`                                                                     |
| Mobile e2e                     | `pnpm e2e:mobile`                                                                                                |
| Mobile codegen                 | `cd apps/mobile && dart run build_runner build --delete-conflicting-outputs`                                     |
| Mobile l10n                    | `cd apps/mobile && flutter gen-l10n`                                                                             |

MVP 0 creates these scripts; keep their names stable afterwards. Verify exact CLI flags with `--help` (they change between versions). Generated files (`*.g.dart`, `*.freezed.dart`, l10n output, `tests/types/database.ts`): never hand-edit.

## 3. Environment (GitHub Codespaces, Linux)

- First thing every session: `git status` (clean?), `pnpm doctor`, then `pnpm check` (is the baseline green?). If the baseline is red, tell the human before building on it.
- The local Supabase stack runs in Docker (`pnpm supabase start`). It does not survive a Codespace restart; scripts must be idempotent. Local keys/URLs are printed by `supabase start` — they go to `.env`, not into git.
- **Headless emulator:** no window. Start with `pnpm emulator:start` (wraps `emulator -avd <name> -no-window -no-audio ...` and waits until `adb shell getprop sys.boot_completed` returns `1`). The AVD name comes from `ANDROID_AVD_NAME` in `.env`, otherwise the first AVD from `emulator -list-avds`. Confirm with `flutter devices`.
- **KVM:** the x86_64 emulator needs `/dev/kvm`. In this Codespace the device exists but its permissions reset on every restart: `doctor.sh` and `emulator-start.sh` must check `test -r /dev/kvm && test -w /dev/kvm` and, if that fails, run `sudo chmod 666 /dev/kvm` and re-check. If it is missing, still unusable, or the emulator does not boot within ~5 minutes, STOP trying: report "e2e not executed (no KVM / emulator failed)" with the log tail, and continue with everything else. Do not burn time on ARM-translation workarounds.
- **Seeing the UI headlessly:** `adb exec-out screencap -p > /tmp/screen.png`, then inspect the image. Do this after UI work (check both Arabic/RTL and English, light and dark where relevant).
- **Reaching local Supabase from the emulator:** `adb reverse tcp:54321 tcp:54321` (port from `config.toml`), app URL `http://127.0.0.1:54321`. Cleartext HTTP is allowed **only** in `apps/mobile/android/app/src/debug/AndroidManifest.xml`. Release manifest keeps `INTERNET` permission but no cleartext.
- Known setup: Android-only project; the AVD is `gamiya_avd` (x86_64, API 35, google_apis) and `ANDROID_AVD_NAME=gamiya_avd` belongs in `.env.example`. The installed JDK may be very new (25). If Gradle / the Android Gradle Plugin rejects it, install JDK 17 or 21 with sdkman, point `JAVA_HOME` / `flutter config --jdk-dir` to it, and record it in `docs/DECISIONS.md`. Ignore the Chrome and Linux-desktop warnings in `flutter doctor`.
- Resource tips: Gradle is heavy; configure `org.gradle.jvmargs` sensibly; don't run emulator + two Gradle daemons + a full Supabase stack on a tiny machine.
- Never print secrets (keys, tokens, service account JSON) in logs, commits, or the final report.

## 4. Environment variables & secrets

- Single root `.env` (gitignored). **Whenever you need a new key or variable, add it to `.env.example`** with a comment: what it is, where the human gets it, whether it is public or secret, and which component uses it. Leave the value empty. List every new variable under "Manual steps" in the final report. Never invent or hard-code values.
- Code must fail fast with a clear message when a required variable is missing (zod in `tests/`, explicit check in Edge Functions, `String.fromEnvironment` + assert in Dart).
- The mobile app receives **only public values**: `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` (a.k.a. anon key — use whichever name the current CLI output / docs use), via `--dart-define` generated by `scripts/dart-defines.sh`. The **secret / service-role key never goes into the app**, not even in debug, not even in tests. It is allowed only in `tests/` helpers (admin user cleanup) and Edge Functions.
- Edge Function secrets: local `supabase/functions/.env` (gitignored, example documented), hosted via `supabase secrets set` (MVP 7).

## 5. Supabase / Postgres rules

Load the **`supabase`** skill before any work involving Auth, RLS, RPCs, Realtime, Edge Functions, cron, or the CLI, and **`supabase-postgres-best-practices`** before writing or changing any migration, table, index, RLS policy or SQL function.

- **Schema only via migration files** (`supabase migration new`). Never edit an applied migration; add a new one. Never change the schema through Studio and call it done. The gate runs `db reset`, so migrations + seed must apply cleanly from zero.
- **RLS enabled on every table in `public`**, in the same migration that creates it. A pgTAP test enforces this globally. Policies use `(select auth.uid())` (initplan-friendly), specify `to authenticated` explicitly, and every column used in a policy or FK is indexed.
- **Clients never write business tables directly.** Revoke insert/update/delete from `anon`/`authenticated` on those tables; mutations go through RPC functions.
- **RPC functions:** `security definer`, `set search_path = ''`, fully qualified object names, authorization checked inside (use `auth.uid()`, never a client-passed user id for "who am I"), `revoke execute ... from public, anon` then explicit `grant execute ... to authenticated` (only `ping` and truly public ones go to anon). Validate inputs. Write an `activity_events` row in the same transaction. Use row locks (`for update`) where concurrent calls could race (confirm/advance/start). Make state transitions idempotent.
- **Errors from RPCs:** `raise exception` with a stable SNAKE_CASE code as the message (e.g. `GAMIYA_FULL`, `NOT_ORGANIZER`); document every code in `docs/BACKEND.md`. Never leak internal details.
- **Money:** `bigint` piasters with `check (amount > 0)`. **Time:** `timestamptz` + `date`; business "today" is `(now() at time zone 'Africa/Cairo')::date`; functions that depend on time take an injectable `p_now timestamptz default now()` so tests can control it.
- Views exposed to clients use `security_invoker = true`. No `security definer` views.
- Realtime: add only the tables that need it to the publication; rely on RLS for who sees what; test it.
- Edge Functions (Deno/TS): only where a secret or service role is required. Validate the caller's JWT, validate the body, never log secrets, support a dry-run mode for tests.
- If the Supabase MCP server is connected: use it for reading logs/advisors/docs against the **local/dev** project only. Never run destructive operations through it.

## 6. Flutter / Dart conventions

- Feature-first: `lib/features/<feature>/{data,domain,presentation}`. `domain/` must not import Flutter or `supabase_flutter`.
- `supabase_flutter` is touched **only** in data sources. Repositories return domain entities or typed failures; map `PostgrestException` / `AuthException` / `FunctionException` (and the SNAKE_CASE RPC codes) to typed app errors with localized messages.
- State: Riverpod (generator style). Widgets are dumb: no business logic, no Supabase calls, no `setState` for app state. Realtime subscriptions live in providers and are disposed properly.
- Models: `freezed` immutable classes; sealed classes / pattern matching for states and errors.
- Screens render `AsyncValue` states: loading, data, empty, error (with retry). Never swallow errors.
- **Money:** `int` piasters only; one locale-aware formatting helper. **Time:** treat server dates as Cairo calendar dates; no manual UTC offsets.
- **i18n/RTL:** no hard-coded user-facing strings; add keys to both `app_ar.arb` and `app_en.arb`. Use `EdgeInsetsDirectional`, `AlignmentDirectional`, `TextAlign.start`. Every screen must look right in RTL.
- `const` constructors, small widgets, `ListView.builder` for lists, `Theme.of(context)` tokens (no hard-coded colors/text styles). No `BuildContext` use across async gaps without a `mounted` check.
- Navigation only through go_router; route paths in one file.
- Dependencies: `flutter pub add <pkg>` (latest). Check maintenance/discontinued status. Justify non-obvious additions in `docs/DECISIONS.md`. Use the official Flutter/Dart skills for layouts, routing, serialization and idiomatic modern code.

## 7. Testing rules

- **pgTAP** (`supabase/tests/database`): schema/constraints, RLS matrix, RPC logic, state machine, schedule math. Test as each role (anon, outsider, member, organizer) by setting `request.jwt.claims` / using the pgTAP helpers.
- **Vitest + supabase-js** (`tests/`): real sessions for organizer/member/outsider/anon against the local stack; every RPC: happy path, validation error, unauthenticated, wrong role, not found. Each test creates its own users/data (unique emails/ids) and cleans up with the admin client; tests must not depend on order.
- **Deno tests** for Edge Function logic.
- **Flutter:** `flutter_test` + `mocktail`; unit tests for controllers/repositories/domain; widget tests for every screen state in `ar` (RTL) and `en`.
- **E2E (mobile):** `integration_test` in `apps/mobile/integration_test`, one flow per MVP. Extra actors are created through the normal sign-up of a second client in the test (never with the secret key). Email confirmations are off locally.
- If the emulator is unavailable: still write the e2e test, state clearly in the final report that it was **not executed** and why, and give the exact command for the human. Never claim it passed.
- Playwright is not used (cannot drive Flutter's canvas UI).
- Bug fix = first a failing test that reproduces it. Tests are deterministic: inject clocks/seeds, no sleeps, no real external network (FCM is dry-run in tests).

## 9. Skills

Use the matching skills; don't ignore them. State at the start of each MVP which ones you'll use and why.

- `supabase` and `supabase-postgres-best-practices` (see section 5).
- Official Flutter skills (`flutter/agent-plugins`) and Dart skills (`dart-lang/skills`): layouts/responsiveness, go_router, JSON serialization, idiomatic Dart.
- Dart & Flutter MCP server (if connected): analyze, run tests, inspect the widget tree, read runtime errors instead of guessing.
- Any project skills in `.agents/skills/`.
- If you believe a skill is missing for the current task, say so in the final report instead of silently improvising.

## 10. Sub-agents (if the orchestrator splits work)

- **Contract first:** write the RPC/table contract into `docs/BACKEND.md` before either side implements.
- `backend` agent: only `supabase/**`, `tests/**`, `scripts/**` (backend-related), `docs/BACKEND.md`. `mobile` agent: only `apps/mobile/**`. `reviewer` agent: read-only; checks the diff against PLAN.md invariants, this file, RLS/RPC security (missing policies, over-broad grants, `security definer` without `search_path`), missing tests, RTL, secret leakage.
- Shared files (root `package.json`, `.env.example`, `PLAN.md`, `AGENTS.md`, `docs/DECISIONS.md`) are edited only by the orchestrator.
- The orchestrator runs the final `pnpm check` (and e2e) itself; sub-agent claims are not evidence.

## 11. Final report format (every MVP)

1. What was implemented (mapped to the MVP scope bullets) and what was deliberately left out.
2. Commands run with pass/fail and real summary lines (`pnpm check`, e2e).
3. E2E status: executed or not executed (and why).
4. Security review summary: tables/RPCs added, their RLS/grants, tests proving authorization.
5. Decisions added to `docs/DECISIONS.md`.
6. **Manual steps for the human**, including every new variable added to `.env.example`.
7. Risks / follow-ups noticed (not implemented).
8. PLAN.md tracker updated.
