# Gamiya (جمعية) — Digital ROSCA App — PLAN.md

> Source of truth for **scope and order of work**. How to work (commands, conventions, rules) lives in `AGENTS.md`.
> Each MVP is done in a separate session. Never start MVP N+1 before MVP N is fully done.

## Progress tracker (the agent updates this at the end of every MVP)

- [x] MVP 0 — Foundations (environment, Supabase project skeleton, Flutter skeleton, quality gates)
- [ ] MVP 1 — Auth & profile
- [ ] MVP 2 — Create gamiya & membership
- [ ] MVP 3 — Start, payout order & schedule
- [ ] MVP 4 — Contribution tracking (with Realtime)
- [ ] MVP 5 — Notifications & reminders
- [ ] MVP 6 — Transparency & sharing
- [ ] MVP 7 — Hardening & release

---

## 1. Product summary

**Problem:** In Egypt a _gamiya_ (rotating savings group / ROSCA) is run on paper and WhatsApp. Members forget payments, the organizer chases people manually, and disputes ("I already paid") have no shared record.

**Solution:** A mobile app that is the shared, transparent ledger and reminder system for a gamiya.

**How a gamiya works (domain):**

- A group of N members. Each member pays a fixed contribution every cycle (weekly / biweekly / monthly).
- Each cycle ("round") exactly one member receives the whole pot (N x contribution).
- After N rounds everyone has paid N times and received once. The gamiya is complete.

**Non-goals (important):**

- The app **never holds, moves or processes money**. Payments happen outside the app (cash, InstaPay, Vodafone Cash...). The app only _records_ and _confirms_ them. This keeps us out of financial-licensing territory. Payment integration is a post-MVP topic that needs legal advice first.
- No chat (members use WhatsApp). No multi-currency. No iOS release in v1 (code stays iOS-compatible).

**Target:** Egypt, Arabic-first (RTL default, English supported), Android first.

---

## 2. Domain model & business rules

### Entities (Postgres tables in `public`, all with RLS enabled)

| Entity                                                       | Key fields                                                                                                                                                                                                   |
| ------------------------------------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `profiles`                                                   | id (= `auth.users.id`), display_name, phone?, locale, created_at                                                                                                                                             |
| `gamiyas`                                                    | id, name, organizer_id, contribution_amount (`bigint`, piasters), currency (`EGP`), frequency (`weekly`/`biweekly`/`monthly`), start_date, payout_order_mode (`manual`/`random`), max_members (3-30), status |
| `memberships`                                                | gamiya_id, user_id, role (`organizer`/`member`), joined_at, payout_position?                                                                                                                                 |
| `invites`                                                    | gamiya_id, code (unique, unguessable), expires_at?, revoked_at?                                                                                                                                              |
| `rounds`                                                     | gamiya_id, index (1..N), recipient_id, due_date, status (`upcoming`/`active`/`completed`)                                                                                                                    |
| `contributions`                                              | round_id, user_id, amount, status, claimed_at?, confirmed_at?, confirmed_by?, reject_reason?                                                                                                                 |
| `draw_records`                                               | gamiya_id, seed, algorithm, result_order, created_at (audit of the random draw)                                                                                                                              |
| `activity_events`                                            | gamiya_id, actor_id, type, payload (jsonb), created_at (append-only)                                                                                                                                         |
| `device_tokens`, `notifications`, `notification_preferences` | added in MVP 5                                                                                                                                                                                               |

### Statuses

- Gamiya: `draft` (members joining) -> `active` -> `completed` | `cancelled`
- Contribution: `pending` -> `claimed` (member says "I paid") -> `confirmed` (organizer **or the round's recipient** confirms); a confirmer may `reject` a claim with a reason (-> back to `pending`).
- `overdue` is **derived** (due_date passed in Cairo time and status != confirmed), never stored.
- Round becomes `completed` when all its contributions are `confirmed`; then the next round becomes `active`. Gamiya becomes `completed` when the last round completes.

### Hard invariants (each must be covered by automated tests)

1. **Money is an integer in minor units (piasters).** `bigint` in Postgres, `int` in Dart. Never float/double/numeric-with-decimals. Format only at the UI edge.
2. Number of rounds == number of members at the moment of start. Membership is locked after start.
3. Minimum 3 members to start. Max 30.
4. Every member is the recipient of exactly one round.
5. Only the organizer can: edit draft, remove members, reorder, start, cancel, revoke invites.
6. A member can only claim their own contribution. Only organizer/recipient can confirm/reject.
7. Confirmed contributions are immutable (corrections = new `activity_events` row, not edits).
8. Timestamps are `timestamptz` (UTC). Due dates are `date`s interpreted in `Africa/Cairo` (Egypt has DST — never hard-code a UTC offset). Monthly schedules are computed from the **start date** (`start_date + n * interval '1 month'`), not by chaining, so a gamiya starting on the 31st gets the last day of shorter months and returns to the 31st afterwards.
9. Random draw is done in the database: a secure random `seed` (`gen_random_bytes(32)`) is stored in `draw_records`; the order is `sort by sha256(seed || user_id)`. Anyone can verify it afterwards.
10. Every state-changing action writes an `activity_events` row, in the same transaction.
11. **Clients cannot write business tables directly.** Reads go through RLS-protected selects; every mutation goes through a `security definer` RPC function that checks authorization itself.

---

## 3. Architecture & tech stack

> Versions: do **not** pin versions from this document. Add dependencies with `flutter pub add` / `pnpm add` (latest stable), check the package is maintained and not discontinued, and record non-obvious choices in `docs/DECISIONS.md`.

### Backend = Supabase (no custom server)

| Concern                  | Choice                                                                                                                                                                                                    |
| ------------------------ | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Database                 | Supabase Postgres. Schema only via **migrations** in `supabase/migrations` (created with `supabase migration new`), never via Studio edits                                                                |
| Auth                     | **Supabase Auth** (email + password first). Profile row created by a trigger on `auth.users`                                                                                                              |
| Authorization            | **RLS on every table** + `security definer` RPC functions (`set search_path = ''`, explicit `grant execute`, revoked from `public`/`anon` unless intended)                                                |
| Business logic           | Postgres functions (plpgsql/SQL) so multi-step actions are atomic: `start_gamiya`, `confirm_contribution` (advances the round), etc. Row locks (`for update`) where concurrent calls could double-advance |
| Realtime                 | Supabase Realtime (Postgres changes, RLS-aware) for live member list, round and contribution status                                                                                                       |
| Scheduling               | `pg_cron` runs reminder-enqueue SQL function (hourly; function checks the Cairo local hour, so DST is handled)                                                                                            |
| Push (MVP 5)             | `notifications` rows -> `pg_net`/database webhook -> **Edge Function** `send-push` -> FCM HTTP v1                                                                                                         |
| Edge Functions (Deno/TS) | Only where a secret or service role is needed: `send-push` (MVP 5), `delete-account` (MVP 7)                                                                                                              |
| Secrets                  | `supabase secrets` / `supabase/functions/.env` (local); Vault for DB-side secrets if needed                                                                                                               |
| Storage                  | Not used in MVPs (receipt photos are backlog and a natural fit)                                                                                                                                           |
| Local dev                | Supabase CLI (installed as a pnpm devDependency) running the local stack in Docker; Mailpit captures auth emails                                                                                          |
| Types for tests          | `supabase gen types typescript --local` -> `tests/types/database.ts` (checked into git, gate verifies it is up to date)                                                                                   |

### Mobile (`apps/mobile`) — Flutter stable + Dart 3

| Concern                 | Choice                                                                                                              |
| ----------------------- | ------------------------------------------------------------------------------------------------------------------- |
| Backend client          | `supabase_flutter` (auth, PostgREST selects, `rpc()`, Realtime, `functions.invoke`) — no Dio, no custom REST layer  |
| State management / DI   | `flutter_riverpod` + `riverpod_annotation` + `riverpod_generator`, lints via `riverpod_lint` (`custom_lint`)        |
| Routing                 | `go_router` (auth redirect guard from Supabase auth state; deep links in MVP 7)                                     |
| Models                  | `freezed` + `json_serializable` (+ `build_runner`)                                                                  |
| Local prefs             | `shared_preferences` (locale/theme). Evaluate a secure-storage adapter for the auth session and record the decision |
| i18n                    | `flutter_localizations` + `intl`, ARB files (`ar` default, `en`), `flutter gen-l10n`                                |
| Fonts                   | Bundle an Arabic-friendly font as an asset (Tajawal or Cairo) — no runtime font fetching                            |
| Lint                    | `very_good_analysis`                                                                                                |
| Tests                   | `flutter_test`, `mocktail`, `integration_test`                                                                      |
| Sharing / links         | `share_plus`, `url_launcher` (WhatsApp), `app_links` (MVP 7), `pdf` (MVP 6)                                         |
| Push (MVP 5)            | `firebase_core`, `firebase_messaging`, `flutter_local_notifications`                                                |
| Crash reporting (MVP 7) | `sentry_flutter`                                                                                                    |
| Branding                | `flutter_launcher_icons`, `flutter_native_splash` (MVP 7)                                                           |
| Config                  | `--dart-define` for `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` (public values only)                              |

UI: Material 3, light + dark theme, RTL-correct (`EdgeInsetsDirectional`, `AlignmentDirectional`, never hard-coded left/right).

**Data-access pattern (mobile):** `presentation -> Riverpod controller -> repository (domain interface) -> Supabase data source`. The data source is the only place that touches `supabase_flutter`. `PostgrestException` / `AuthException` / `FunctionException` are mapped to typed app errors. RPC functions raise errors whose **message is a stable SNAKE_CASE code** (e.g. `GAMIYA_FULL`, `NOT_ORGANIZER`); the client maps codes to localized texts.

### Tests (and why Vitest is still here)

| Layer              | Tool                                                                        | What it covers                                                                                                             |
| ------------------ | --------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------- |
| Database logic     | **pgTAP** (`supabase/tests/database/*.test.sql`, run by `supabase test db`) | RLS matrix, constraints, RPC functions, state machine, schedule math, "RLS is enabled on every public table"               |
| Backend flows      | **Vitest** + `supabase-js` (`tests/`) against the local stack               | Real signed-in clients (organizer / member / outsider / anon) exercising RPCs + RLS + Realtime + Edge Functions end to end |
| Edge Functions     | `deno test`                                                                 | Pure logic (payload building, dry-run mode)                                                                                |
| Mobile unit/widget | `flutter_test` + `mocktail`                                                 | Controllers, repositories, every screen state, `ar` (RTL) + `en`                                                           |
| Mobile e2e         | `integration_test` on the Android emulator                                  | One main journey per MVP                                                                                                   |

Playwright is **not** used: it cannot drive a Flutter UI (canvas). Only reconsider if a web admin panel is added.

---

## 4. Environment (GitHub Codespaces, Linux)

- The whole project runs inside a **Codespace**. Everything must work from a clean Codespace via scripts, not manual clicks. Anything Codespace-specific goes in `.devcontainer/` and `scripts/`.
- Required tools: Flutter (stable), JDK 17, Android SDK (cmdline-tools, platform-tools, emulator, an x86_64 system image) + an AVD, Node LTS + pnpm, Docker (docker-in-docker feature, needed by the local Supabase stack), Deno (Edge Function lint/tests), Git.
- Recommended machine: as large as available (roughly 8 cores / 32 GB RAM / 64 GB disk). The local Supabase stack, Gradle and the emulator together are heavy; a 2-core machine will not cope.
- **KVM is the critical risk.** The x86_64 Android emulator needs `/dev/kvm`. `scripts/doctor.sh` must check it. If it is missing, the emulator will not run usefully in this Codespace; then e2e runs in GitHub Actions (ubuntu runner with KVM) instead (MVP 7), and locally we rely on widget tests + backend tests. Do not waste hours fighting an emulator without KVM.
- Headless emulator: no screen, so UI is verified with `adb exec-out screencap -p` screenshots the agent can inspect.
- The local Supabase URL is reached from the emulator with `adb reverse tcp:54321 tcp:54321` (then the app uses `http://127.0.0.1:54321`). Cleartext HTTP is allowed **only** in the debug manifest (`android/app/src/debug/AndroidManifest.xml`), never in release.
- Environment variables: single root `.env` (gitignored) + `.env.example` (committed, no values). The mobile app only ever receives **public** values (URL + publishable/anon key) via `--dart-define`. The secret/service-role key is used only by backend tests and Edge Functions, never in the app.

---

## 5. Repo structure

```
gamiya/
├─ AGENTS.md  PLAN.md  PROMPT_TEMPLATE.md
├─ package.json            # root scripts (see section 6)
├─ pnpm-workspace.yaml
├─ .env.example            # every env var, documented, no values
├─ .devcontainer/          # Codespace setup (docker-in-docker, tools)
├─ scripts/                # doctor.sh, emulator-start.sh, emulator-stop.sh, e2e-mobile.sh, ensure-supabase.sh, dart-defines.sh
├─ docs/
│  ├─ BACKEND.md           # backend contract: tables, RLS summary, RPCs (args/returns/errors), Edge Functions, Realtime
│  └─ DECISIONS.md         # short ADR-style log
├─ supabase/
│  ├─ config.toml
│  ├─ migrations/
│  ├─ seed.sql
│  ├─ functions/<name>/    # Edge Functions (Deno) + *_test.ts
│  └─ tests/database/      # pgTAP
├─ tests/                  # Vitest integration tests (+ types/database.ts generated)
├─ apps/mobile/
│  ├─ lib/{core/{config,supabase,theme,router,l10n,errors,utils},shared/widgets,features/<feature>/{data,domain,presentation}}
│  ├─ test/                # mirrors lib/
│  └─ integration_test/
└─ .agents/skills/         # project skills
```

---

## 6. Quality gates (every MVP must pass all of them)

| Gate        | Command (from repo root) | What it runs                                                                                                                                                                                                                                                                                                          |
| ----------- | ------------------------ | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Everything  | `pnpm check`             | `check:backend` + `check:mobile`                                                                                                                                                                                                                                                                                      |
| Backend     | `pnpm check:backend`     | ensure local Supabase is running, `supabase db reset` (migrations + seed apply cleanly), `supabase db lint`, `supabase test db` (pgTAP), regenerate types and fail if they differ from git, ESLint + Prettier + `tsc --noEmit` on `tests/`, `vitest run`, `deno lint` + `deno check` + `deno test` for Edge Functions |
| Mobile      | `pnpm check:mobile`      | `dart format --output=none --set-exit-if-changed .`, `flutter analyze --fatal-infos`, `flutter test`, `flutter build apk --debug`                                                                                                                                                                                     |
| Mobile e2e  | `pnpm e2e:mobile`        | ensures Supabase is up and reset, boots the headless AVD, `adb reverse`, runs `flutter test integration_test` with the defines. Exits with a clear message if the emulator/KVM is unavailable                                                                                                                         |
| Environment | `pnpm doctor`            | verifies tools, KVM, Docker, emulator, `.env` completeness                                                                                                                                                                                                                                                            |

(Verify exact CLI flags with `--help`; they evolve.)

Test expectations per feature:

- **Every RPC and table:** pgTAP and/or Vitest covering happy path, validation failure, unauthenticated (anon), outsider, wrong role, not found.
- **Pure logic** (schedule, draw ordering, state machine, money formatting): exhaustive edge cases.
- **Flutter:** controllers/repositories with mocked data sources; widget tests for each screen state (loading/data/empty/error) in `ar` (RTL) and `en`.
- **E2E:** at least one `integration_test` flow per MVP. Extra actors (user B joins) are created through the normal sign-up flow of a second Supabase client in the test, never through the secret key.

---

## 7. MVPs

Every MVP lists: goal, scope, out of scope, tests, manual steps for the human. The generic Definition of Done applies to **all**:
**`pnpm check` green; e2e flow written and (where the emulator works) passing; `docs/BACKEND.md` updated; new env vars added to `.env.example`; PLAN.md tracker ticked; DECISIONS.md updated; no unexplained TODOs.**

### MVP 0 — Foundations

**Goal:** A working skeleton where every quality gate runs end to end in the Codespace, so later MVPs are verifiable automatically.

Scope:

- Codespace/dev environment: `.devcontainer/`, `scripts/doctor.sh` (checks Flutter, JDK, Android SDK, `adb`, emulator, AVD exists, `/dev/kvm`, Docker, Node/pnpm, Deno, Supabase CLI, `.env` keys), `emulator-start.sh` / `emulator-stop.sh` (headless: `-no-window -no-audio`, wait for `sys.boot_completed`, AVD name from `ANDROID_AVD_NAME` or first AVD), `e2e-mobile.sh`.
- Monorepo: pnpm workspace, root scripts, `.gitignore`, `.editorconfig`, `.env.example`.
- Supabase: `supabase init`, `config.toml` (email signups on, email confirmations off for local), first migration enabling needed extensions (`pgcrypto`, `pg_cron`, `pg_net`) and a trivial `public.ping()` RPC; `seed.sql` skeleton; pgTAP test asserting "every table in `public` has RLS enabled"; Vitest smoke test (anon client calls `ping()`); generated types checked in.
- Mobile: `flutter create` (Android only), `very_good_analysis`, riverpod + riverpod_lint, go_router with a placeholder home, `supabase_flutter` initialized from `--dart-define` values (fail fast if missing), M3 theme (light/dark), `ar`/`en` l10n with RTL default, bundled font, app-wide error mapping (`AppError`) convention, debug-only cleartext manifest.
- Smoke tests: 1 pgTAP, 1 Vitest, 1 Dart unit test, 1 widget test (home renders in RTL), 1 `integration_test` (app launches, shows home).
- `docs/BACKEND.md` + `docs/DECISIONS.md` skeletons.

Out of scope: any real feature, auth, CI, hosted Supabase project.
Manual steps for the human: fill `.env` values printed by `supabase start`; confirm `pnpm doctor` is green (or understand why KVM is red).

### MVP 1 — Auth & profile

**Goal:** A user can register, log in, stay logged in, and manage a basic profile.

Scope:

- DB: `profiles` table, trigger creating a profile on signup (name from user metadata), RLS (read own profile; update only allowed columns via column privileges or RPC), `updated_at` handling.
- Mobile: session restore, login + register screens with inline validation, go_router redirect from auth state, profile screen (name, optional phone, language, theme), sign out, auth error mapping to localized messages.
- Out of scope: phone OTP, Google sign-in, email confirmation, password reset (backlog / MVP 7).

Tests: pgTAP (profile created on signup, cannot read/update others, column restrictions); Vitest (signup -> profile exists, cross-user isolation, anon blocked); controller unit tests; form widget tests; e2e: register -> home -> sign out -> sign in.

### MVP 2 — Create gamiya & membership

**Goal:** An organizer creates a draft gamiya, invites people, and sees who joined (live).

Scope:

- DB: `gamiyas`, `memberships`, `invites` (+ check constraints, indexes on every FK/RLS column). RLS: members read their gamiya/members/co-member profiles; invites readable by organizer only. RPCs: `create_gamiya`, `update_gamiya_draft`, `create_invite`, `revoke_invite`, `join_gamiya(code)` (security definer; the joiner is not yet a member), `leave_gamiya`, `remove_member`, `cancel_gamiya`. Invite codes: 8 chars from a secure random source.
- Realtime: member list updates live.
- Mobile: home list with empty state, create wizard (name -> amount & frequency -> start date & order mode -> review), gamiya detail (members, roles, status), share invite via `share_plus` (prefilled Arabic WhatsApp-friendly message with the code), join screen, EGP amount input/formatting for both locales.
- Out of scope: starting the gamiya, deep-link join (MVP 7), contributions.

Tests: authorization matrix for every RPC and table (organizer / member / outsider / anon); invite edge cases (expired, revoked, already member, full); amount parsing/formatting; wizard widget tests; e2e: user A creates gamiya -> user B joins by code -> A sees B.

### MVP 3 — Start, payout order & schedule

**Goal:** The organizer starts the gamiya; rounds and payout order are generated transparently.

Scope:

- DB: `rounds`, `contributions`, `draw_records`. RPCs: `reorder_payout` (manual mode, draft only), `start_gamiya` (validates min members, locks membership, resolves payout order — manual or verifiable random draw — generates rounds + one contribution per member per round, activates round 1, logs events), pure SQL `compute_due_dates(start, frequency, n)`.
- Mobile: reorder UI (drag handles), start confirmation dialog (explains it locks membership), draw reveal screen, schedule timeline (round #, recipient, due date, status), "current round" card on detail.
- Out of scope: marking payments.

Tests: `compute_due_dates` (weekly/biweekly/monthly, month-end, leap year, DST boundary dates); draw is reproducible from the stored seed and covers every member exactly once; start preconditions; double-start is rejected; schedule widget tests; e2e: organizer starts -> members see schedule.

### MVP 4 — Contribution tracking

**Goal:** The core loop: members declare payments, organizer/recipient confirms, rounds advance — live for everyone.

Scope:

- DB: RPCs `claim_contribution`, `confirm_contribution`, `reject_contribution` (with reason), round auto-completion -> next round activation -> gamiya completion (locks + idempotent), `my_dues()` RPC, view with derived `overdue` (`security_invoker = true`).
- Realtime: contribution/round status changes appear instantly.
- Mobile: round detail (contribution list with status chips and progress), "I paid" action, confirm/reject for authorized users, "my dues" section on home, overdue styling, pull-to-refresh, optimistic updates with rollback.
- Out of scope: receipt photos, push notifications.

Tests: exhaustive state-machine tests (every valid and invalid transition); permission tests (cannot confirm own payment unless organizer/recipient rules allow, outsider blocked); concurrent double-confirm is idempotent and never advances twice; completion logic; widget tests for each status; e2e: member claims -> organizer confirms -> round advances.

### MVP 5 — Notifications & reminders

**Goal:** People are reminded before they forget; the organizer is told who is late.

Scope:

- DB: `device_tokens`, `notifications` (with dedupe key), `notification_preferences`; triggers/functions creating event notifications (member joined, payment claimed, confirmed/rejected, round started, "you are the recipient"); `pg_cron` hourly job calling `enqueue_due_reminders(p_now)` (2 days before, 1 day before, due day at ~09:00 Cairo, overdue alert to organizer); delivery via `pg_net`/database webhook to Edge Function `send-push` (FCM HTTP v1) with status + retry columns and a **dry-run mode** for tests.
- Mobile: Firebase setup, permission prompt at a sensible moment, token registration/refresh via RPC, foreground/background handling, tap opens the right screen, in-app notification center, mute-reminders setting.
- Out of scope: SMS/WhatsApp/email notifications.

Manual steps for the human (the agent must stop and list them, not fake them): create the Firebase project, register the Android app, add `google-services.json`, provide the FCM service-account JSON via env (`.env.example` entry + `supabase secrets` for hosted).

Tests: `enqueue_due_reminders` with injected `p_now` (incl. DST dates, no duplicates on re-run); Vitest through the dry-run `send-push`; `deno test` for payload building; mobile handlers with mocks; manual device checklist in the final report.

### MVP 6 — Transparency & sharing

**Goal:** Trust: everyone can see what happened and share it.

Scope:

- DB: activity feed readable by members (keyset pagination), `member_statement` RPC (paid / pending / to receive), `ledger_export` RPC (organizer only) returning the full ledger.
- Mobile: activity feed screen, "my statement" screen, share a summary (text + generated PDF/image) via `share_plus`, organizer CSV/PDF export built client-side from `ledger_export`.
- Out of scope: chat, dispute workflow beyond reject-with-reason.

Tests: ledger totals consistency (sum of confirmed == expected), pagination stability, export content snapshot tests, permission tests, widget tests.

### MVP 7 — Hardening & release

**Goal:** Production-ready v1 on Google Play (internal/closed testing).

Scope:

- Resilience: cached last-known state for read screens, retry/backoff, consistent offline/error UI, skeletons.
- Quality: accessibility pass (semantics, large text, contrast), RTL audit of every screen, **full authorization sweep** (pgTAP matrix over every table and RPC for anon/outsider/member/organizer), resolve every Supabase security/performance advisor and `db lint` finding.
- Privacy & auth: Edge Function `delete-account` (blocks if the user organizes an active gamiya; otherwise anonymizes), personal-data export, privacy policy link, email confirmation + password reset with deep links.
- Platform: `app_links` invite deep links, `sentry_flutter`, launcher icon + splash, release signing, `flutter build appbundle --release` verified.
- Ops: hosted Supabase project (`supabase link`, `db push`, `functions deploy`, `secrets set`), backups, documented migration process, GitHub Actions running the backend gate, the mobile gate, and **e2e on an emulator with KVM** (ubuntu runner).

Manual steps for the human: hosted Supabase project, Play Console account/app, signing keystore (never committed), domain for deep links (`assetlinks.json`), Sentry project, `SUPABASE_ACCESS_TOKEN` / `SUPABASE_PROJECT_REF` / `SUPABASE_DB_PASSWORD` for deploys (via `.env.example` + GitHub secrets).

---

## 8. Post-MVP backlog (do not build unless asked)

Phone OTP login (needs an SMS provider), Google sign-in, receipt photo attachments (Supabase Storage + RLS), multiple "slots" per member, payout-order swap requests, reliability score per member, iOS release, web admin panel (Next.js + Playwright), payment-provider integration (legal review first), multi-currency.

## 9. Risks & notes

- **Regulation:** keep the product strictly a record/reminder tool. Holding or moving members' money likely needs licensing in Egypt. Get legal advice before any payment feature.
- **Personal data:** names, phones and payment history are stored. Review Egypt's personal-data-protection requirements before public launch.
- **Security model:** the biggest Supabase-specific risk is a missing/loose RLS policy or an over-privileged `security definer` function. That is why RLS-everywhere is an automated test, the authorization matrix is mandatory per feature, and the secret key never reaches the app.
- **Trust model:** the organizer is a trusted party. Activity log, verifiable draw and immutable confirmations make abuse visible, not impossible.
- **Environment risk:** Codespace without KVM => no emulator (see section 4).
