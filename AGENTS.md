# AGENTS.md (final)

Gamiya (جمعية) — a Flutter mobile app on a **Supabase** backend for running rotating savings groups transparently.
**Scope and order of work: `PLAN.md`.** Backend contract: `docs/BACKEND.md`. Decisions log: `docs/DECISIONS.md`. Release notes: `docs/releases/`.
This file explains **how to work** in this repo. Read it fully before touching code.

## 1. Golden rules

1. **One MVP per session.** Implement only the MVP you were asked for. Never start the next one, never pull in backlog items.
2. **PLAN.md is the scope.** Don't invent features. If something is ambiguous, pick the simplest option consistent with PLAN.md, record it in `docs/DECISIONS.md`, and continue. Ask the human only when truly blocked.
3. **Done means verified.** You may not say "done" unless you ran the relevant commands and saw them pass. Report real output, never assumed output.
4. **Never weaken a check to get green.** No `// ignore:`, `@ts-ignore`, `eslint-disable`, skipped/deleted tests, loosened lint rules, `--no-verify`, disabled RLS, or lowered strictness. Fix the root cause. If a rule is genuinely wrong, say so and ask.
5. **Tests ship with the code**, in the same slice.
6. **Small vertical slices** (migration -> RPC/RLS -> DB tests -> client data source -> screen -> tests). Keep the tree green between slices; commit at slice boundaries.
7. **Don't fake manual steps.** If something needs the human (Firebase, keystore, GitHub secrets, accounts, Play Console), stop that part, write exact instructions, and continue with what you can.
8. **Never touch a production Supabase project.** Until MVP 7 only the dev project exists. Never run destructive operations (drop/truncate/delete of non-test data, resetting the project) without my explicit approval.
9. **Docs must match reality.** If a command, script or workflow in this file or PLAN.md differs from what the repo actually has, fix the docs in the same PR and mention it in the report. Never silently invent scripts.

## 2. Commands (run from the repo root)

| Purpose                        | Command                                                                                                     |
| ------------------------------ | ----------------------------------------------------------------------------------------------------------- |
| Install JS deps                | `pnpm install`                                                                                              |
| Install Dart deps              | `cd apps/mobile && flutter pub get`                                                                         |
| Legacy local environment check | `pnpm doctor` (expects Docker, KVM, and an AVD; not suitable for this no-Docker Codespace)                  |
| Mobile gate                    | `pnpm check:mobile` (format check, `flutter analyze --fatal-infos`, `flutter test`; no APK build)           |
| Legacy local backend gate      | `pnpm check:backend` (requires Docker and runs `supabase db reset`; do not use in this no-Docker Codespace) |
| Regenerate DB types            | `pnpm types:gen`                                                                                            |
| Mobile codegen                 | `cd apps/mobile && dart run build_runner build --delete-conflicting-outputs`                                |
| Mobile l10n                    | `cd apps/mobile && flutter gen-l10n`                                                                        |
| Supabase CLI                   | `pnpm exec supabase <cmd>` (read `--help`; see DECISIONS.md "Backend tooling without Docker")               |
| PR checks / releases           | `gh pr checks --watch`, `gh run watch`, `gh release view <tag>`                                             |

Verify exact flags with `--help` (they change). Generated files (`*.g.dart`, `*.freezed.dart`, l10n output, `tests/types/database.ts`): never hand-edit.

There is currently no `pnpm e2e:bs` or `pnpm dev:web` script. The integration
test is written, but BrowserStack automation has not been wired into a root
script. Do not report either command as run or passed. `pnpm check` currently
includes the legacy Docker/reset backend gate, so use `pnpm check:mobile` plus
verified, non-destructive hosted backend checks in this Codespace.

## 3. Environment constraints (GitHub Codespace)

- **No Docker, no local Supabase stack, no local Android emulator, no KVM.** Do not install or start them. There is almost no free disk space.
- Start every session with `df -h`. If free space is below ~3 GB, stop and tell me. Avoid heavy local builds: Gradle APK builds happen in **GitHub Actions** (section 9). Build an APK locally only if it cannot be verified otherwise and there is enough disk; run `flutter clean` afterwards.
- Never print secrets (keys, tokens, service account JSON, keystore passwords) in logs, commits, PRs, or reports.
- Ignore Chrome / Linux-desktop warnings in `flutter doctor`. Android only (plus the dev-only web preview in 3b).

## 3a. Device testing on BrowserStack (the only device path)

Real-device verification happens on **BrowserStack real Android devices through the BrowserStack MCP server** (configured; its credentials live in the MCP config, never in this repo).

- **Exploratory pass (end of each MVP, and after a big UI change):** get a debug APK (preferably the artifact from the PR's CI run: `gh run download`), upload it with the MCP (returns a `bs://` id), start a session on a real device, walk the MVP's main flow step by step, screenshot after each step, inspect the screenshots (Arabic/RTL first, then English; light/dark where relevant), and **always end the session**. Use 1-2 devices (one recent, one older/smaller screen).
- **Automated e2e:** the repo currently has no BrowserStack App Automate runner or `pnpm e2e:bs` script. `apps/mobile/integration_test/` contains the Flutter flow, while `pnpm e2e:mobile` is the legacy local-emulator script and starts local Supabase through Docker. Do not run that script in this Codespace. Add and verify a BrowserStack runner before documenting `pnpm e2e:bs` as available.
- **Budget:** device minutes are limited. Run on-device checks at the end of an MVP (and when a large UI change needs eyes), never after every slice. No polling loops. Always end sessions. If a run fails twice for infrastructure reasons, report instead of retrying.
- **If BrowserStack is not usable** (license, MCP down): state that device testing was **not executed** and why, rely on widget tests, and never claim device results you did not get.

## 3b. Browser preview

The current Flutter project has no web platform and the root package has no
`pnpm dev:web` script. Keep the app Android-only unless a later task adds a
preview platform and updates these instructions.

## 4. Environment variables & secrets

- Single root `.env` (gitignored). **Whenever you need a new key or variable, add it to `.env.example`** with a comment: what it is, where I get it, public or secret, which component uses it. Leave the value empty. List every new variable under "Manual steps" in the final report. Never invent or hard-code values.
- Code must fail fast with a clear message when a required variable is missing.
- The mobile app receives **only public values**: `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY`, via `--dart-define`. The **secret / service-role key never goes into the app**, not even in debug or tests. It is allowed only in `tests/` helpers (admin user creation/cleanup) and Edge Functions.
- GitHub Actions values: repo **variables** `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`; repo **secrets** `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD` (and `GOOGLE_SERVICES_JSON_BASE64` from MVP 5). You never set or change repo secrets/variables; tell me exactly which to set.
- Edge Function secrets live on the dev project; I set them. Document exact names in `docs/BACKEND.md`.

## 5. Supabase / Postgres rules

Load the **`supabase`** skill before any work involving Auth, RLS, RPCs, Realtime, Edge Functions, cron, MCP or the CLI, and **`supabase-postgres-best-practices`** before writing or changing any migration, table, index, RLS policy or SQL function.

**Working against the hosted dev project (no Docker):**

- Use the **Supabase MCP server scoped to the dev project** (e.g. `list_tables`, `list_migrations`, `execute_sql` for reads/tests, `apply_migration`, `get_advisors`, `get_logs`, `generate_typescript_types`, `deploy_edge_function`) and the CLI where it works without Docker. The mechanism that works is documented in `docs/DECISIONS.md` ("Backend tooling without Docker"); if that section is missing or wrong, fix it first.
- Verify that the MCP project listing contains the Gamiya dev project before any database operation. If only an unrelated project is visible, stop remote DB work and report the binding issue.
- **Migration files in `supabase/migrations` are the source of truth and are committed.** Never change the schema ad hoc (Studio, raw `execute_sql` DDL) without a migration file. Never edit an applied migration; add a new one. After applying, confirm the applied migration list matches the files.
- After **every** migration: run the security and performance advisors and fix new findings; regenerate and commit `tests/types/database.ts`.
- **Shared project hygiene:** test data is namespaced (e.g. `test+<uuid>@gamiya.test`), created through the admin API where possible (avoids auth rate limits), and cleaned up in `afterAll`. Tests and cleanup helpers only ever delete rows they created. No `truncate`, no `drop` of tables holding data, no project reset.
- DB tests are SQL tests (pgTAP style) wrapped in `begin; ... rollback;` so they leave no data. pgTAP is a dev-project-only extension.

The checked-in `scripts/check-backend.sh` is still local-stack-only: it starts
Docker-backed Supabase and runs `supabase db reset`. It is not the hosted-dev
gate and must not be used in this no-Docker Codespace. `pnpm check:backend` and
therefore `pnpm check` currently invoke that legacy path; until it is replaced
with a remote-safe gate, run the mobile gate separately and use only verified
dev-project MCP/CLI operations for backend checks.

**Schema and function rules:**

- **RLS enabled on every table in `public`**, in the same migration that creates it. A DB test enforces this globally. Policies use `(select auth.uid())`, specify `to authenticated` explicitly, and every column used in a policy or FK is indexed.
- **Clients never write business tables directly.** Revoke insert/update/delete from `anon`/`authenticated` on those tables; mutations go through RPC functions.
- **RPC functions:** `security definer`, `set search_path = ''`, fully qualified object names, authorization checked inside (`auth.uid()`, never a client-passed "who am I"), `revoke execute ... from public, anon` then explicit `grant execute ... to authenticated` (only truly public ones to anon). Validate inputs. Write an `activity_events` row in the same transaction. Use row locks (`for update`) where concurrent calls could race. Make state transitions idempotent.
- **Errors from RPCs:** `raise exception` with a stable SNAKE_CASE code as the message (`GAMIYA_FULL`, `NOT_ORGANIZER`); document every code in `docs/BACKEND.md`. Never leak internals.
- **Money:** `bigint` piasters with `check (amount > 0)`. **Time:** `timestamptz` + `date`; business "today" is `(now() at time zone 'Africa/Cairo')::date`; time-dependent functions take an injectable `p_now timestamptz default now()`.
- Views exposed to clients use `security_invoker = true`. No `security definer` views.
- Realtime: add only the tables that need it to the publication; rely on RLS; test it.
- Edge Functions (Deno/TS): only where a secret or service role is required. Validate the caller's JWT and the body, never log secrets, support a dry-run mode for tests. Run `deno lint`, `deno check`, `deno test` locally; deploy through the mechanism in DECISIONS.md.

## 6. Flutter / Dart conventions

- Feature-first: `lib/features/<feature>/{data,domain,presentation}`. `domain/` imports no Flutter and no `supabase_flutter`.
- `supabase_flutter` is touched **only** in data sources. Repositories return domain entities or typed failures; map `PostgrestException` / `AuthException` / `FunctionException` and SNAKE_CASE RPC codes to typed app errors with localized messages.
- State: Riverpod (generator style). Widgets are dumb: no business logic, no Supabase calls, no `setState` for app state. Realtime subscriptions live in providers and are disposed properly.
- Models: `freezed`; sealed classes / pattern matching for states and errors.
- Screens render `AsyncValue` states: loading, data, empty, error (with retry). Never swallow errors.
- **Money:** `int` piasters only; one locale-aware formatting helper. **Time:** server dates are Cairo calendar dates; no manual UTC offsets.
- **i18n/RTL:** no hard-coded user-facing strings; keys in both `app_ar.arb` and `app_en.arb`. Use `EdgeInsetsDirectional`, `AlignmentDirectional`, `TextAlign.start`. Every screen must look right in RTL.
- `const` constructors, small widgets, `ListView.builder`, `Theme.of(context)` tokens (no hard-coded colors/text styles). No `BuildContext` across async gaps without a `mounted` check.
- Navigation only through go_router; route paths in one file.
- Dependencies: `flutter pub add <pkg>` (latest), check maintenance/discontinued status, justify non-obvious additions in `docs/DECISIONS.md`. Use the official Flutter/Dart skills for idiomatic modern code.
- Release cleartext/debug settings must never leak into release manifests.

## 7. Testing rules

- **DB tests** (`supabase/tests/database`): constraints, RLS matrix, RPC logic, state machine, schedule math. Test as each role (anon, outsider, member, organizer).
- **Vitest + supabase-js** (`tests/`): real sessions for organizer/member/outsider/anon against the dev project; every RPC: happy path, validation error, unauthenticated, wrong role, not found. Each test creates its own users/data and cleans up; tests must not depend on order.
- **Deno tests** for Edge Function logic.
- **Flutter:** `flutter_test` + `mocktail`; unit tests for controllers/repositories/domain; widget tests for every screen state in `ar` (RTL) and `en`.
- **E2E (mobile):** `integration_test` in `apps/mobile/integration_test`, one flow per MVP. The BrowserStack runner is not currently implemented; `pnpm e2e:mobile` is local-emulator-only and must not be used in this Codespace. Extra actors are created through the normal sign-up of a second client in the test (never with the secret key).
- Playwright is not used (cannot drive Flutter's canvas UI).
- Bug fix = first a failing test that reproduces it. Tests are deterministic: inject clocks/seeds, no sleeps, no real external network (FCM is dry-run in tests).

## 8. Git & GitHub (you own the repository)

You manage the repo end to end: branches, commits, pushes, PRs, merges, tags, releases.

- Sync first: `git switch main && git pull`. Branch `mvp-<n>-<short-name>` (or `chore/<name>`). Conventional Commits (`feat:`, `fix:`, `test:`, `chore:`, `docs:`).
- Commit at the end of each green slice; push the branch at least after each slice and at the end.
- When everything is verified: open a PR to `main` (`gh pr create`) with the final report as the body. **Wait for CI** (`gh pr checks --watch`). Squash-merge only if local checks relevant to the changed scope and CI are green (`gh pr merge --squash --delete-branch`); if backend files change, include safe hosted-dev checks. Never run the Docker/reset backend script here. Then switch to `main` and pull. If anything is red, or a check was weakened, do NOT merge; report instead. A not-executed BrowserStack run (environment limitation) does not block the merge but must be stated clearly in the PR and the report.
- After the merge, create and push the release tag (section 9).
- **Never:** force-push, rewrite published history, push directly to `main`; delete remote branches other than the merged one; touch other repositories; change repo visibility, settings, secrets, variables, collaborators or deploy keys; commit secrets. Before every commit check `git status` and `git diff --cached --name-only` for `.env` files, keys, service-account JSON, keystores. If a secret was committed by mistake, STOP and tell me; do not silently rewrite history.

## 9. CI & Releases (every MVP ships an APK)

- **CI (`ci.yml`, on every PR):** format, analyze, tests, `flutter build apk --debug` with the dart-defines from repo variables, Deno checks, and the debug APK uploaded as an artifact. A red CI blocks the merge.
- **Version:** `apps/mobile/pubspec.yaml` `version: 0.<N>.0+<N>` for MVP N. A hotfix re-release bumps patch and build number. The build number must never decrease (the phone refuses downgrades).
- **Release notes:** before the PR is merged, write `docs/releases/mvp-<N>.md`: what's new, **how to test it on a phone step by step**, known limitations, which backend project it talks to, and install instructions.
- **Release (`release.yml`):** after the squash-merge, tag the merge commit `mvp-<N>` and push the tag. The workflow builds the signed arm64 release APK (`gamiya-mvp-<N>-arm64.apk`), computes its sha256, and publishes a **pre-release** with `docs/releases/mvp-<N>.md` as the body. Watch it (`gh run watch`), confirm with `gh release view mvp-<N>`, and put the release URL in the final report. If it fails, fix via a follow-up PR and re-run with `workflow_dispatch`; do not delete or move published tags silently.
- Keystore and secrets: created and set by me; if they are missing the workflow must fail with a clear message and you tell me what to set. Never commit keystores or `key.properties`.
- The release APK is arm64 only. If my phone reports it as incompatible, build a universal APK instead and record it in DECISIONS.md.

## 10. Skills & MCP

Use the matching skills; state at the start of each MVP which ones you'll use and why.

- `supabase` and `supabase-postgres-best-practices` (section 5).
- Official Flutter skills (`flutter/agent-plugins`) and Dart skills (`dart-lang/skills`).
- **MCP servers:** Supabase (dev project only), Dart & Flutter (analyze, tests, widget tree, runtime errors), BrowserStack (device testing), Context7 if present (current library docs).
- Any project skills in `.agents/skills/`.
- If you believe a skill is missing for the task, say so in the report instead of silently improvising.

## 11. Sub-agents (if the orchestrator splits work)

- **Contract first:** write the table/RPC contract into `docs/BACKEND.md` before either side implements.
- `backend` agent: only `supabase/**`, `tests/**`, backend scripts, `docs/BACKEND.md`. `mobile` agent: only `apps/mobile/**`. `reviewer` agent: read-only; checks the diff against PLAN.md invariants, this file, RLS/RPC security (missing policies, over-broad grants, `security definer` without `search_path`), missing tests, RTL, secret leakage.
- Shared files (root `package.json`, `.env.example`, `.github/**`, `PLAN.md`, `AGENTS.md`, `docs/DECISIONS.md`) are edited only by the orchestrator.
- The orchestrator runs the final gates itself; sub-agent claims are not evidence.

## 12. Final report format (every MVP)

1. What was implemented (mapped to the MVP scope bullets) and what was deliberately left out.
2. Commands run with pass/fail and real summary lines (`pnpm check:mobile`, backend checks, CI result, BrowserStack e2e status if a runner exists).
3. Device status: executed or not executed (and why), and on which BrowserStack devices.
4. Security review summary: tables/RPCs added, their RLS/grants, tests proving authorization, advisor results.
5. Decisions added to `docs/DECISIONS.md`.
6. **Release:** tag, workflow result, release URL, APK name and size, and the "how to test on your phone" steps.
7. **Manual steps for the human**, including every new variable in `.env.example` and any GitHub secrets/variables.
8. Risks / follow-ups noticed (not implemented).
9. PLAN.md tracker updated.
