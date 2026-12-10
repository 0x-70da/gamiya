# Gamiya (جمعية) — Digital ROSCA App — PLAN.md (final)

> Source of truth for **scope and order of work**. How to work (commands, conventions, rules) lives in `AGENTS.md`.
> Each MVP is done in a separate session and ends with a **GitHub Release** containing an installable APK.
> Never start MVP N+1 before MVP N is fully done and released.

## Progress tracker (the agent updates this at the end of every MVP)

- [x] MVP 0 — Foundations
- [x] MVP 1 — Auth & profile
- [ ] Chore R — CI + GitHub Releases pipeline (do this BEFORE MVP 2)
- [ ] MVP 2 — Create gamiya & membership
- [ ] MVP 3 — Start, payout order & schedule
- [ ] MVP 4 — Contribution tracking (with Realtime)
- [ ] MVP 5 — Notifications & reminders
- [ ] MVP 6 — Transparency & sharing
- [ ] MVP 7 — Hardening & production release

---

## 1. Product summary

**Problem:** In Egypt a _gamiya_ (rotating savings group / ROSCA) is run on paper and WhatsApp. Members forget payments, the organizer chases people manually, and disputes ("I already paid") have no shared record.

**Solution:** A mobile app that is the shared, transparent ledger and reminder system for a gamiya.

**How a gamiya works:**

- A group of N members. Each member pays a fixed contribution every cycle (weekly / biweekly / monthly).
- Each cycle ("round") exactly one member receives the whole pot (N x contribution).
- After N rounds everyone has paid N times and received once. The gamiya is complete.

**Non-goals (important):**

- The app **never holds, moves or processes money**. Payments happen outside the app (cash, InstaPay, Vodafone Cash...). The app only _records_ and _confirms_ them. This keeps us out of financial-licensing territory. Payment integration is post-MVP and needs legal advice first.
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
- A round becomes `completed` when all its contributions are `confirmed`; then the next round becomes `active`. The gamiya becomes `completed` when the last round completes.

### Hard invariants (each must be covered by automated tests)

1. **Money is an integer in minor units (piasters).** `bigint` in Postgres, `int` in Dart. Never float/double. Format only at the UI edge.
2. Number of rounds == number of members at the moment of start. Membership is locked after start.
3. Minimum 3 members to start. Max 30.
4. Every member is the recipient of exactly one round.
5. Only the organizer can: edit draft, remove members, reorder, start, cancel, revoke invites.
6. A member can only claim their own contribution. Only organizer/recipient can confirm/reject.
7. Confirmed contributions are immutable (corrections = new `activity_events` row, not edits).
8. Timestamps are `timestamptz` (UTC). Due dates are `date`s interpreted in `Africa/Cairo` (Egypt has DST; never hard-code an offset). Monthly schedules are computed from the **start date** (`start_date + n * interval '1 month'`), not by chaining.
9. Random draw is done in the database: a secure random `seed` (`gen_random_bytes(32)`) is stored in `draw_records`; the order is `sort by sha256(seed || user_id)`. Anyone can verify it afterwards.
10. Every state-changing action writes an `activity_events` row, in the same transaction.
11. **Clients cannot write business tables directly.** Reads go through RLS-protected selects; every mutation goes through a `security definer` RPC that checks authorization itself.

---

## 3. Architecture & tech stack

> Versions: do **not** pin versions from this document. Add dependencies with `flutter pub add` / `pnpm add` (latest stable), check the package is maintained, and record non-obvious choices in `docs/DECISIONS.md`.

### Backend = Supabase (no custom server), hosted **dev project**

There is **no local Supabase stack and no Docker** (the Codespace has no disk for it). All backend work runs against one hosted Supabase **dev project**, reached through the **Supabase MCP server** (scoped to that project) and the Supabase CLI wherever it works without Docker. The exact working mechanism (apply migrations, run DB tests, generate types, deploy functions) is recorded in `docs/DECISIONS.md` ("Backend tooling without Docker"); keep it current.

| Concern                  | Choice                                                                                                                                                                         |
| ------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| Database                 | Supabase Postgres. Schema only via **migration files** in `supabase/migrations` (committed, the source of truth). No ad-hoc schema changes through Studio or raw `execute_sql` |
| Auth                     | **Supabase Auth**, email + password (email confirmation is OFF on the dev project). Profile row created by a trigger on `auth.users`                                           |
| Authorization            | **RLS on every table** + `security definer` RPC functions (`set search_path = ''`, explicit grants)                                                                            |
| Business logic           | Postgres functions so multi-step actions are atomic (`start_gamiya`, `confirm_contribution`...). Row locks (`for update`) where concurrency could double-advance               |
| Realtime                 | Supabase Realtime (Postgres changes, RLS-aware) for live member list, round and contribution status                                                                            |
| Scheduling               | `pg_cron` hourly job calling a SQL function; the function checks the Cairo local hour (DST-safe)                                                                               |
| Push (MVP 5)             | `notifications` rows -> `pg_net`/database webhook -> **Edge Function** `send-push` -> FCM HTTP v1                                                                              |
| Edge Functions (Deno/TS) | Only where a secret/service role is needed: `send-push` (MVP 5), `delete-account` (MVP 7)                                                                                      |
| Storage                  | Not used in MVPs (receipt photos are backlog)                                                                                                                                  |
| Advisors                 | After every migration run the Supabase security + performance advisors (MCP `get_advisors`) and fix new findings                                                               |
| Types for tests          | TypeScript types generated from the dev project into `tests/types/database.ts` after every migration and committed                                                             |

### Mobile (`apps/mobile`) — Flutter stable + Dart 3

| Concern                 | Choice                                                                                                  |
| ----------------------- | ------------------------------------------------------------------------------------------------------- |
| Backend client          | `supabase_flutter` (auth, selects, `rpc()`, Realtime, `functions.invoke`). No Dio, no custom REST layer |
| State / DI              | `flutter_riverpod` + `riverpod_annotation` + `riverpod_generator`, `riverpod_lint`                      |
| Routing                 | `go_router` (auth redirect from Supabase auth state; deep links in MVP 7)                               |
| Models                  | `freezed` + `json_serializable` (+ `build_runner`)                                                      |
| Local prefs             | `shared_preferences` (locale/theme)                                                                     |
| i18n                    | `flutter_localizations` + `intl`, ARB (`ar` default, `en`), `flutter gen-l10n`                          |
| Fonts                   | Bundled Arabic-friendly font asset (Tajawal or Cairo)                                                   |
| Lint                    | `very_good_analysis`                                                                                    |
| Tests                   | `flutter_test`, `mocktail`, `integration_test`                                                          |
| Sharing / links         | `share_plus`, `url_launcher` (WhatsApp), `app_links` (MVP 7), `pdf` (MVP 6)                             |
| Push (MVP 5)            | `firebase_core`, `firebase_messaging`, `flutter_local_notifications`                                    |
| Crash reporting (MVP 7) | `sentry_flutter`                                                                                        |
| Config                  | `--dart-define` for `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` (public values only)                  |

UI: Material 3, light + dark, RTL-correct (`EdgeInsetsDirectional`, `AlignmentDirectional`).

**Data-access pattern:** `presentation -> Riverpod controller -> repository (domain interface) -> Supabase data source`. Only the data source touches `supabase_flutter`. Exceptions are mapped to typed app errors. RPC functions raise errors whose **message is a stable SNAKE_CASE code** (e.g. `GAMIYA_FULL`, `NOT_ORGANIZER`); the client maps codes to localized texts.

### Tests

| Layer              | Tool                                                                                                                                                 | What it covers                                                                                                             |
| ------------------ | ---------------------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------- |
| Database logic     | pgTAP-style SQL tests in `supabase/tests/database/*.test.sql`, each wrapped in a transaction that rolls back, run with the mechanism in DECISIONS.md | RLS matrix, constraints, RPC logic, state machine, schedule math, "RLS enabled on every public table"                      |
| Backend flows      | **Vitest** + `supabase-js` (`tests/`) against the dev project                                                                                        | Real signed-in clients (organizer / member / outsider / anon) exercising RPCs + RLS + Realtime + Edge Functions end to end |
| Edge Functions     | `deno test` / `deno check` / `deno lint`                                                                                                             | Pure logic, dry-run mode                                                                                                   |
| Mobile unit/widget | `flutter_test` + `mocktail`                                                                                                                          | Controllers, repositories, every screen state in `ar` (RTL) and `en`                                                       |
| Mobile e2e         | `integration_test` on BrowserStack real devices                                                                                                      | One main journey per MVP                                                                                                   |

Playwright is not used (cannot drive a Flutter UI). pgTAP must never be installed on a production project, dev only.

---

## 4. Environment & delivery

- **Codespace is constrained:** very little disk, no Docker images, no emulator, no KVM. Heavy Android (Gradle) builds run in **GitHub Actions**, not in the Codespace.
- **Device testing = BrowserStack real Android devices** through the BrowserStack MCP for exploratory passes. The repo currently has no App Automate runner (`pnpm e2e:bs`) and no Flutter web platform (`pnpm dev:web`); do not claim those unavailable commands ran.
- **Seeing it on my phone:** every MVP produces a **GitHub Release** `mvp-N` with a signed arm64 APK built by the release workflow. The repo is private: open the Release page on the phone while logged into GitHub, download the APK, allow "install unknown apps", install. Updates install over the previous version because the signing key and package id stay the same and the build number only grows.
- **One dev project serves everything** (local dev, tests, BrowserStack, my phone). Therefore: test data is namespaced and cleaned up (`@gamiya.test` users), tests never truncate or drop tables, destructive migrations need my explicit approval, and the project may pause after a week of inactivity on the free plan (I resume it).
- Environment variables: single root `.env` (gitignored, Codespaces secrets also fine) + `.env.example`. The app only ever receives **public** values (URL + publishable key). The secret/service-role key is used only by backend tests and Edge Functions.
- GitHub Actions needs (set once by me): repo **variables** `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`; repo **secrets** for the release keystore (`ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`); later `GOOGLE_SERVICES_JSON_BASE64` (MVP 5).

---

## 5. Repo structure

```
gamiya/
├─ AGENTS.md  PLAN.md  PROMPT_TEMPLATE.md
├─ .flutter-version          # Flutter SDK version shared by local tooling and Actions
├─ package.json            # root scripts
├─ pnpm-workspace.yaml
├─ .env.example            # every env var, documented, no values
├─ .github/workflows/      # ci.yml (PRs), release.yml (tags mvp-*)
├─ scripts/                # doctor, dart-defines, local-stack helpers, quality gates
├─ docs/
│  ├─ BACKEND.md           # tables, RLS summary, RPCs (args/returns/error codes), Edge Functions, Realtime
│  ├─ DECISIONS.md         # ADR-style log (incl. "Backend tooling without Docker")
│  └─ releases/mvp-N.md    # release notes + "how to test on your phone"
├─ supabase/
│  ├─ migrations/  functions/<name>/  tests/database/
├─ tests/                  # Vitest + types/database.ts (generated)
├─ apps/mobile/
│  ├─ lib/{core/{config,supabase,theme,router,l10n,errors,utils},shared/widgets,features/<feature>/{data,domain,presentation}}
│  ├─ test/  integration_test/
└─ .agents/skills/
```

Backend architecture: client -> Supabase (PostgREST selects under RLS, RPC mutations, Realtime) ; Edge Functions only for secrets.
Mobile architecture: feature-first, `data / domain / presentation` per feature; `domain/` imports no Flutter and no `supabase_flutter`.

---

## 6. Quality gates

| Gate                  | Command                                                 | What it covers                                                                                                                                                                                                                 |
| --------------------- | ------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| Legacy environment    | `pnpm doctor`                                           | tool presence, Docker daemon, `/dev/kvm`, AVD, NDK, and `.env`; it does not verify the hosted Supabase project or check free disk space. It may download the NDK. Do not run in this no-Docker Codespace.                      |
| Backend (hosted dev)  | Supabase MCP + safe CLI commands in `docs/DECISIONS.md` | Apply reviewed migration files, confirm applied migrations, pgTAP transaction tests, advisors, generated types, Vitest with namespaced test data. Never reset the hosted project.                                              |
| Legacy backend helper | `pnpm check:backend`                                    | **Local-only:** starts Docker Supabase and runs `supabase db reset`, then local lint/pgTAP/types/Vitest/Deno. It is not safe or runnable in the current no-Docker Codespace.                                                   |
| Mobile (local)        | `pnpm check:mobile`                                     | Flutter codegen/l10n, `dart format --output=none --set-exit-if-changed .`, `flutter analyze --fatal-infos`, `flutter test`; no APK build.                                                                                      |
| Everything (local)    | `pnpm check`                                            | Currently combines the legacy Docker/reset backend helper with `check:mobile`; do not run in this no-Docker environment. Run mobile checks separately and perform backend checks only against the verified hosted dev project. |
| CI (on every PR)      | `.github/workflows/ci.yml`                              | mobile format/analyze/test, **`flutter build apk --debug`**, Deno checks, uploads the debug APK as an artifact. Must be green before merge                                                                                     |
| Device e2e            | Not wired                                               | Flutter `integration_test` flows exist, but no BrowserStack App Automate runner or `pnpm e2e:bs` script exists yet. The legacy `pnpm e2e:mobile` requires local Docker and an emulator.                                        |
| Release               | `.github/workflows/release.yml`                         | on tag `mvp-*`: signed arm64 release APK attached to a GitHub (pre-)release                                                                                                                                                    |

(The APK build moved from the local gate to CI because the Codespace has limited disk for Gradle. Verify exact CLI flags with `--help`.)

Test expectations per feature:

- **Every table and RPC:** happy path, validation failure, anon, outsider, wrong role, not found.
- **Pure logic** (schedule, draw ordering, state machine, money formatting): exhaustive edge cases.
- **Flutter:** controllers/repositories with mocked data sources; widget tests for each screen state (loading/data/empty/error) in `ar` (RTL) and `en`.
- **E2E:** one `integration_test` flow per MVP. Extra actors are created through a second client's normal sign-up, never with the secret key in the app.

**Generic Definition of Done (every MVP):**
`pnpm check:mobile` green; backend checks executed against the verified hosted dev project without destructive operations; CI green on the PR; e2e flow written and executed through an available BrowserStack runner (or explicitly reported as not executed); advisors checked; `docs/BACKEND.md` + `docs/DECISIONS.md` updated; new env vars in `.env.example`; `docs/releases/mvp-N.md` written; version bumped; PR squash-merged; tag `mvp-N` pushed; **GitHub Release published with the APK and verified**; PLAN.md tracker ticked. The aggregate `pnpm check` and `pnpm check:backend` scripts still use a local Docker database reset and are not usable in the current no-Docker Codespace.

---

## 7. MVPs

### MVP 0 — Foundations (DONE)

Monorepo, scripts, Supabase project skeleton, Flutter skeleton (Riverpod, go_router, l10n ar/en, theme), smoke tests. Mechanism for backend tooling recorded in DECISIONS.md.

### MVP 1 — Auth & profile (DONE)

Supabase Auth (email + password), `profiles` + signup trigger + RLS, session restore, login/register/profile screens, auth redirect, language/theme switch, and sign out. BrowserStack Mobile Device Control was used for Arabic UI smoke checks; the Flutter `integration_test` flow is written, but no BrowserStack App Automate runner or `pnpm dev:web` script/platform exists.

### Chore R — CI + GitHub Releases pipeline (before MVP 2)

**Goal:** every PR is built in the cloud and every MVP tag produces an installable APK.

Scope:

- `.github/workflows/ci.yml` (on pull_request to `main`): set up Java + the Flutter version in `.flutter-version`, `pub get`, codegen if needed, format/analyze/test, `flutter build apk --debug` with `--dart-define` from repo variables, upload the APK as an artifact, Deno lint/check/test if functions exist.
- `.github/workflows/release.yml` (on push of tags `mvp-*` and `workflow_dispatch` with a `tag` input): checks required secrets exist (clear failure message otherwise), writes `key.properties` + keystore from secrets, builds `flutter build apk --release --target-platform android-arm64` with dart-defines, names it `gamiya-<tag>-arm64.apk`, publishes a **pre-release** with the APK, its sha256 and `docs/releases/<tag>.md` as the body. Permissions: `contents: write` only.
- Android signing config reading `key.properties` when present (release) and falling back to debug signing otherwise (CI debug build). Keystore files are never committed.
- Versioning: `pubspec.yaml` `version: 0.<N>.0+<N>` for MVP N (increase patch and build number for hotfix re-releases). The release workflow fails if the tag and pubspec disagree.
- `docs/releases/mvp-1.md`, then release `mvp-1` retroactively via `workflow_dispatch` so I can install MVP 1 right away.
- Update scripts (`pnpm check:mobile` no longer builds the APK) and docs accordingly.

Manual steps for me: create the keystore and set the GitHub secrets and variables (listed in section 4); add `.env` values if new ones appear.

### MVP 2 — Create gamiya & membership

**Goal:** An organizer creates a draft gamiya, invites people, and sees who joined (live).

Scope:

- DB: `gamiyas`, `memberships`, `invites` (+ check constraints, indexes on every FK/RLS column). RLS: members read their gamiya/members/co-member profiles; invites readable by the organizer only. RPCs: `create_gamiya`, `update_gamiya_draft`, `create_invite`, `revoke_invite`, `join_gamiya(code)` (security definer; the joiner is not yet a member), `leave_gamiya`, `remove_member`, `cancel_gamiya`. Invite codes: 8 chars from a secure random source.
- Realtime: member list updates live.
- Mobile: home list with empty state, create wizard (name -> amount & frequency -> start date & order mode -> review), gamiya detail (members, roles, status), share invite via `share_plus` (prefilled Arabic WhatsApp-friendly message with the code), join screen, EGP amount input/formatting for both locales.
- Out of scope: starting the gamiya, deep-link join (MVP 7), contributions.

Tests: authorization matrix for every RPC and table (organizer / member / outsider / anon); invite edge cases (expired, revoked, already member, full); amount parsing/formatting; wizard widget tests; e2e: user A creates a gamiya -> user B joins by code -> A sees B.

### MVP 3 — Start, payout order & schedule

**Goal:** The organizer starts the gamiya; rounds and payout order are generated transparently.

Scope:

- DB: `rounds`, `contributions`, `draw_records`. RPCs: `reorder_payout` (manual mode, draft only), `start_gamiya` (validates min members, locks membership, resolves payout order, generates rounds + one contribution per member per round, activates round 1, logs events), pure SQL `compute_due_dates(start, frequency, n)`.
- Mobile: reorder UI (drag handles), start confirmation dialog (explains it locks membership), draw reveal screen, schedule timeline (round #, recipient, due date, status), "current round" card on detail.
- Out of scope: marking payments.

Tests: `compute_due_dates` (weekly/biweekly/monthly, month-end, leap year, DST boundary dates); draw reproducible from the stored seed and covers every member exactly once; start preconditions; double-start rejected; schedule widget tests; e2e: organizer starts -> members see the schedule.

### MVP 4 — Contribution tracking

**Goal:** The core loop: members declare payments, organizer/recipient confirms, rounds advance, live for everyone.

Scope:

- DB: RPCs `claim_contribution`, `confirm_contribution`, `reject_contribution` (with reason), round auto-completion -> next round activation -> gamiya completion (locked + idempotent), `my_dues()` RPC, view with derived `overdue` (`security_invoker = true`).
- Realtime: contribution/round status changes appear instantly.
- Mobile: round detail (contribution list with status chips and progress), "I paid" action, confirm/reject for authorized users, "my dues" on home, overdue styling, pull-to-refresh, optimistic updates with rollback.
- Out of scope: receipt photos, push notifications.

Tests: exhaustive state-machine tests (every valid and invalid transition); permission tests; concurrent double-confirm is idempotent and never advances twice; completion logic; widget tests for each status; e2e: member claims -> organizer confirms -> round advances.

### MVP 5 — Notifications & reminders

**Goal:** People are reminded before they forget; the organizer is told who is late.

Scope:

- DB: `device_tokens`, `notifications` (with dedupe key), `notification_preferences`; triggers/functions creating event notifications (member joined, payment claimed, confirmed/rejected, round started, "you are the recipient"); `pg_cron` hourly job calling `enqueue_due_reminders(p_now)` (2 days before, 1 day before, due day ~09:00 Cairo, overdue alert to the organizer); delivery via `pg_net`/database webhook to Edge Function `send-push` (FCM HTTP v1) with status + retry columns and a **dry-run mode** for tests.
- Mobile: Firebase setup, permission prompt at a sensible moment, token registration/refresh via RPC, foreground/background handling, tap opens the right screen, in-app notification center, mute-reminders setting.
- Release workflow: write `google-services.json` from the secret `GOOGLE_SERVICES_JSON_BASE64` before building.
- Out of scope: SMS/WhatsApp/email.

Manual steps for me (the agent stops and lists them, never fakes them): Firebase project + Android app, `google-services.json` (also as the GitHub secret), FCM service-account JSON set as Edge Function secret on the dev project.

Tests: `enqueue_due_reminders` with injected `p_now` (incl. DST dates, no duplicates on re-run); Vitest through the dry-run `send-push`; `deno test` for payload building; mobile handlers with mocks; a phone checklist in the release notes.

### MVP 6 — Transparency & sharing

**Goal:** Trust: everyone can see what happened and share it.

Scope:

- DB: activity feed readable by members (keyset pagination), `member_statement` RPC (paid / pending / to receive), `ledger_export` RPC (organizer only).
- Mobile: activity feed screen, "my statement" screen, share a summary (text + generated PDF/image) via `share_plus`, organizer CSV/PDF export built client-side from `ledger_export`.
- Out of scope: chat, dispute workflow beyond reject-with-reason.

Tests: ledger totals consistency, pagination stability, export content snapshot tests, permission tests, widget tests.

### MVP 7 — Hardening & production release

**Goal:** Production-ready v1 (Google Play internal/closed testing).

Scope:

- Resilience: cached last-known state for read screens, retry/backoff, consistent offline/error UI, skeletons.
- Quality: accessibility pass, RTL audit of every screen, **full authorization sweep** (matrix over every table and RPC for anon/outsider/member/organizer), resolve every Supabase advisor finding.
- Privacy & auth: Edge Function `delete-account` (blocked if the user organizes an active gamiya; otherwise anonymizes), personal-data export, privacy policy link, email confirmation + password reset with deep links.
- Platform: `app_links` invite deep links, `sentry_flutter`, launcher icon + splash, `flutter build appbundle --release` verified.
- Ops: a separate **production** Supabase project (migrations applied from files, functions deployed, secrets set), backups, documented migration process; the release workflow can target production values via separate variables.

Manual steps for me: production Supabase project, Play Console account/app, domain for deep links (`assetlinks.json`), Sentry project.

---

## 8. Post-MVP backlog (do not build unless asked)

Phone OTP login (needs an SMS provider), Google sign-in, receipt photo attachments (Supabase Storage + RLS), multiple "slots" per member, payout-order swap requests, reliability score per member, iOS release, web admin panel, payment-provider integration (legal review first), multi-currency.

## 9. Risks & notes

- **Regulation:** keep the product strictly a record/reminder tool. Holding or moving members' money likely needs licensing in Egypt. Legal advice before any payment feature.
- **Personal data:** names, phones and payment history are stored. Review Egypt's personal-data-protection requirements before a public launch.
- **Security model:** the biggest Supabase risk is a missing/loose RLS policy or an over-privileged `security definer` function. RLS-everywhere is an automated test, the authorization matrix is mandatory per feature, advisors run after every migration, and the secret key never reaches the app. The publishable key is inside every APK by design, so RLS is the only real protection.
- **Shared dev project:** local dev, tests, BrowserStack and my phone all use one project. Namespaced test data, no destructive operations without approval, keep the schema migration-driven.
- **Trust model:** the organizer is a trusted party. Activity log, verifiable draw and immutable confirmations make abuse visible, not impossible.
- **Distribution:** sideloaded APKs from a private repo are for testing only; Play distribution comes in MVP 7.
