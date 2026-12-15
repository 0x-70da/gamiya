# Gamiya backend contract

Status: **MVP 7 in progress — production project provisioned (see Environments); MVP 6 shipped in release `mvp-6-fix1`**.
Source of truth for schema changes: `supabase/migrations/`. This file documents the
contract that the mobile app and tests rely on.

## Environments and backend tooling

The app and tests target the hosted **dev** Supabase project. Its URL and
publishable key come from `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY`; the
private release workflow receives these as GitHub repository variables. Do not
put a service-role key in the app or its build arguments.

**Production project (MVP 7):** `Gamiya` (`bgiyzcwxoyphyjiwxeul`, eu-central-1),
provisioned 2026-12-15 from the same migration files (`supabase db push
--linked` after `supabase link`), with `send-push` + `delete-account`
deployed, Vault dispatch secrets seeded, the Firebase service-account Edge
secret set, and the Auth redirect allowlist configured
(`com.gamiya.app://auth/confirm`). Release builds target whichever project
the `SUPABASE_URL`/`SUPABASE_PUBLISHABLE_KEY` repository variables point at;
switching variables cuts a production build. Backups: weekly
`.github/workflows/backup.yml` `pg_dump` artifact (requires the
`PRODUCTION_SUPABASE_DB_URL` secret); point-in-time recovery needs a paid
plan. Leaked-password protection (HIBP) is Pro-only — the one accepted
advisor finding on the free plan.

`supabase/config.jsonc`, `scripts/ensure-supabase.sh`, and
`scripts/check-backend.sh` are legacy local-stack tooling. The latter starts
Docker-backed Supabase and runs `supabase db reset`, then local lint, pgTAP,
type checks, Vitest, and conditional Deno checks. These commands do not target the
hosted dev project. This Codespace must not start Docker or run a project reset.
The root `pnpm check:backend` therefore is not the hosted-dev backend gate.

For hosted dev work, use the Supabase MCP scoped to the verified Gamiya dev
project: apply committed migration SQL with `apply_migration`; confirm the
history with `list_migrations`; run security/performance advisors; and regenerate
types with `generate_typescript_types`. The SQL tests in
`supabase/tests/database/` are pgTAP scripts run transactionally through MCP
`execute_sql`; the verified wrapper and extension handling are recorded in
[DECISIONS.md](DECISIONS.md#backend-tooling-without-docker). Vitest uses values
from root `.env`, creates uniquely named `@example.com` users through the Auth
admin API, and cleans up only IDs it created.

The current Codespace uses the Supabase MCP project `ezform`
(`ngecpgbmaxpvousrlxjm`), which the user confirmed is Gamiya dev. The display
name was mistyped; project rename is unavailable through the connected MCP and
CLI. See [DECISIONS.md](DECISIONS.md#backend-tooling-without-docker) for the
verified migration, advisor, type-generation, and transactional pgTAP commands.

## Tables

### `public.profiles`

One profile per Auth user. The row is created by the `auth.users` insert trigger
in the same transaction as sign-up; clients cannot create or delete profile rows.

| Column         | Type          | Contract                                                                               |
| -------------- | ------------- | -------------------------------------------------------------------------------------- |
| `id`           | `uuid`        | Primary key and `auth.users(id)` foreign key (`on delete cascade`)                     |
| `display_name` | `text`        | Required, trimmed, 1–80 characters; initialized from `raw_user_meta_data.display_name` |
| `phone`        | `text`        | Optional, at most 32 characters                                                        |
| `locale`       | `text`        | `ar` or `en`; defaults to `ar`                                                         |
| `created_at`   | `timestamptz` | Database-generated, immutable to clients                                               |
| `updated_at`   | `timestamptz` | Database-managed on profile updates; immutable to clients                              |

RLS is enabled. Authenticated users may select and update only their own row.
Column grants limit updates to `display_name`, `phone`, and `locale`; there is no
client insert/delete privilege or insert policy. The trigger function
`public.handle_new_user()` is `security definer`, has an empty `search_path`, and
is not executable by API roles. Profile input is not used for authorization.

**Invariant:** every table added to `public` must enable RLS in its migration.
`supabase/tests/database/000_foundations.test.sql` enforces this globally.

## RPCs

### `public.ping()`

- Purpose: connectivity healthcheck only. The MVP 0 home screen calls it on load and
  shows connected / loading / error (with retry).
- Arguments: none.
- Returns: `text` — always `'pong'`.
- Security: `security invoker` (MVP 7; constant response needs no definer
  rights), `set search_path = ''`, no table access.
- Grants: `revoke all ... from public`; `grant execute ... to anon, authenticated, service_role`.
- Errors: none.
- Since: MVP 0.

MVP 1 adds no RPCs. Profile updates use the `profiles` table with self-row RLS and
column-level update grants.

## MVP 2 — gamiya, membership, invites, and activity

### Tables

All new public tables enable RLS in the creating migration. API clients have no
direct `INSERT`, `UPDATE`, or `DELETE` grants on these business tables. Foreign
key and RLS lookup columns are indexed.

| Table                    | Contract                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                           |
| ------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `public.gamiyas`         | `id uuid` primary key; `name text` trimmed to 1–80 characters; `organizer_id uuid` references `profiles.id`; `contribution_amount bigint` positive piasters; `currency text` fixed to `EGP`; `frequency` is `weekly`, `biweekly`, or `monthly`; `start_date date`; `payout_order_mode` is `manual` or `random`; `max_members` is 3–30; `status` is `draft`, `active`, `completed`, or `cancelled`; database-managed `created_at`. MVP 2 creates and cancels drafts; later transitions are reserved for later MVPs. |
| `public.memberships`     | Composite primary key `(gamiya_id, user_id)`; both IDs reference their parent rows; `role` is `organizer` or `member`; `joined_at timestamptz`; optional `payout_position` reserved for MVP 3. Each gamiya has exactly one organizer membership created atomically with the gamiya.                                                                                                                                                                                                                                |
| `public.invites`         | `id uuid` primary key; `gamiya_id` references `gamiyas.id`; globally unique eight-character code from a cryptographically secure alphabet; `created_by` references `profiles.id`; `created_at`, optional `expires_at`, optional `revoked_at`. Codes are reusable until expired, revoked, or the gamiya is full.                                                                                                                                                                                                    |
| `public.activity_events` | Append-only audit records: `id uuid`, `gamiya_id`, nullable `actor_id`, stable `event_type`, JSON object `payload`, and `created_at`. Each state-changing MVP 2 RPC inserts its event in the same transaction. Invite codes and other secrets are never copied into the payload.                                                                                                                                                                                                                                   |

RLS permits authenticated members to read their own gamiyas, the membership
list and activity for those gamiyas, and co-member profile rows. Invite rows are
readable only by the gamiya organizer. Private, non-API helper predicates avoid
recursive membership policies; they use the caller's `auth.uid()` and are
`security definer` with an empty `search_path`, fully qualified names, and
explicit execute grants. All client mutations go through the RPCs below.

### RPCs

Every RPC is `security definer`, has `set search_path = ''`, checks the caller
inside the function, writes an activity event when state changes, and has
`execute` revoked from `public` and `anon` before an explicit grant to
`authenticated`.

| RPC                                                                                                                | Contract                                                                                                                                 |
| ------------------------------------------------------------------------------------------------------------------ | ---------------------------------------------------------------------------------------------------------------------------------------- |
| `create_gamiya(name, contribution_amount, frequency, start_date, payout_order_mode, max_members)`                  | Authenticated organizer creates a draft and its organizer membership atomically. Returns the new gamiya UUID.                            |
| `update_gamiya_draft(gamiya_id, name, contribution_amount, frequency, start_date, payout_order_mode, max_members)` | Organizer-only update; draft status required.                                                                                            |
| `create_invite(gamiya_id, expires_at)`                                                                             | Organizer-only, draft-only. Returns an eight-character code generated from secure random bytes.                                          |
| `revoke_invite(invite_id)`                                                                                         | Organizer-only revocation; repeated revocation is idempotent.                                                                            |
| `join_gamiya(code)`                                                                                                | Authenticated non-member joins by code; the function locks the gamiya row while checking validity and capacity. Returns the gamiya UUID. |
| `leave_gamiya(gamiya_id)`                                                                                          | A member may leave a draft; the organizer cannot leave and must cancel the draft.                                                        |
| `remove_member(gamiya_id, user_id)`                                                                                | Organizer removes a non-organizer member from a draft.                                                                                   |
| `cancel_gamiya(gamiya_id)`                                                                                         | Organizer cancels a draft and revokes its outstanding invites. Repeated cancellation is idempotent.                                      |

Time-sensitive implementation helpers are in the unexposed `private` schema
and take `p_now timestamptz default now()` for deterministic SQL tests. Public
RPCs do not accept a client-supplied clock, so a client cannot backdate itself
past an invite expiration. Helpers have execute revoked from API roles; only
their security-definer wrappers invoke them.

Stable business error messages: `NOT_AUTHENTICATED`, `INVALID_GAMIYA_NAME`,
`INVALID_CONTRIBUTION_AMOUNT`, `INVALID_FREQUENCY`,
`INVALID_PAYOUT_ORDER_MODE`, `INVALID_MAX_MEMBERS`, `INVALID_START_DATE`,
`GAMIYA_NOT_FOUND`,
`NOT_ORGANIZER`, `GAMIYA_NOT_DRAFT`, `GAMIYA_FULL`, `INVALID_INVITE`,
`INVALID_INVITE_EXPIRY`, `INVITE_NOT_FOUND`, `INVITE_CODE_GENERATION_FAILED`,
`ALREADY_MEMBER`, `MEMBER_NOT_FOUND`, `CANNOT_REMOVE_ORGANIZER`, and
`ORGANIZER_CANNOT_LEAVE`.

### Realtime

Only `public.memberships` is added to `supabase_realtime` for MVP 2. Clients
subscribe to changes filtered by `gamiya_id`; Postgres Changes authorization
uses the same member read policy. The client disposes its subscription when
leaving the detail screen or losing access.

### MVP 2 test contract

pgTAP checks RLS on every new public table, constraints and indexes, direct
write revocations, helper/RPC `search_path` and grants, state transitions, and
atomic event creation. Vitest exercises each RPC and table as organizer,
member, outsider, and anon, including expired/revoked/invalid invites, already
joined users, and capacity races. Flutter tests cover amount parsing and
formatting, wizard validation and states, detail/member states, join states,
and the live member-list lifecycle in Arabic RTL and English LTR. The integration
flow is organizer A creates a draft and invite, member B joins with its code,
and A sees B in the live membership list.

## Error codes

RPCs raise stable `SNAKE_CASE` codes as the exception message (for example
`NOT_ORGANIZER`). The client maps each code to a localized message. Registry:

| Code                            | Meaning                                                                                | RPC(s)                                                                 |
| ------------------------------- | -------------------------------------------------------------------------------------- | ---------------------------------------------------------------------- |
| `PROFILE_DISPLAY_NAME_REQUIRED` | Sign-up metadata must contain a trimmed display name of 1–80 characters.               | Auth user insert trigger                                               |
| `NOT_AUTHENTICATED`             | A valid authenticated user session is required.                                        | All MVP 2 and MVP 3 RPCs                                                |
| `INVALID_GAMIYA_NAME`           | Name must contain 1–80 characters after trimming.                                      | `create_gamiya`, `update_gamiya_draft`                                 |
| `INVALID_CONTRIBUTION_AMOUNT`   | Contribution must be a positive integer number of piasters.                            | `create_gamiya`, `update_gamiya_draft`                                 |
| `INVALID_FREQUENCY`             | Frequency must be weekly, biweekly, or monthly.                                        | `create_gamiya`, `update_gamiya_draft`                                 |
| `INVALID_START_DATE`            | A start date is required.                                                              | `create_gamiya`, `update_gamiya_draft`                                 |
| `INVALID_PAYOUT_ORDER_MODE`     | Order mode must be manual or random.                                                   | `create_gamiya`, `update_gamiya_draft`                                 |
| `INVALID_MAX_MEMBERS`           | Capacity must be between 3 and 30 inclusive.                                           | `create_gamiya`, `update_gamiya_draft`                                 |
| `GAMIYA_NOT_FOUND`              | The requested gamiya does not exist.                                                   | Draft update, invite, membership, and cancellation RPCs                |
| `NOT_ORGANIZER`                 | Only the gamiya organizer can perform this operation.                                  | Draft update, invite creation/revocation, member removal, cancellation |
| `GAMIYA_NOT_DRAFT`              | The operation is available only while the gamiya is a draft.                           | Draft update, invite creation/revocation, member leave/removal         |
| `GAMIYA_FULL`                   | No additional member can join, or capacity cannot be lowered below current membership. | `create_invite`, `join_gamiya`, `update_gamiya_draft`                  |
| `INVALID_INVITE`                | The code is malformed, missing, expired, revoked, or unavailable.                      | `join_gamiya`                                                          |
| `INVALID_INVITE_EXPIRY`         | An optional invite expiry must be in the future.                                       | `create_invite`                                                        |
| `INVITE_NOT_FOUND`              | The invite does not exist.                                                             | `revoke_invite`                                                        |
| `INVITE_CODE_GENERATION_FAILED` | A unique invite code could not be generated after bounded retries.                     | `create_invite`                                                        |
| `ALREADY_MEMBER`                | The caller already belongs to this gamiya.                                             | `join_gamiya`                                                          |
| `MEMBER_NOT_FOUND`              | The requested membership does not exist.                                               | `leave_gamiya`, `remove_member`                                        |
| `CANNOT_REMOVE_ORGANIZER`       | Organizer membership cannot be removed.                                                | `remove_member`                                                        |
| `ORGANIZER_CANNOT_LEAVE`        | The organizer must cancel the draft instead of leaving.                                | `leave_gamiya`                                                         |
| `MINIMUM_MEMBERS_REQUIRED`      | At least three current members are required to start.                                  | `start_gamiya`                                                         |
| `PAYOUT_ORDER_REQUIRED`         | Save an exact manual order before starting the gamiya.                                 | `start_gamiya`                                                         |
| `INVALID_PAYOUT_ORDER`          | The submitted order must contain each current member exactly once.                    | `reorder_payout`                                                       |
| `CONTRIBUTION_NOT_FOUND`        | The contribution does not exist.                                                      | `claim_contribution`, `confirm_contribution`, `reject_contribution`    |
| `NOT_CONTRIBUTION_OWNER`        | Only the owning member can claim their contribution.                                  | `claim_contribution`                                                   |
| `NOT_PAYMENT_CONFIRMER`         | Only the organizer or the round recipient can confirm or reject.                      | `confirm_contribution`, `reject_contribution`                          |
| `CONTRIBUTION_NOT_PENDING`      | The contribution is not awaiting a claim.                                             | `claim_contribution`                                                   |
| `CONTRIBUTION_NOT_CLAIMED`      | The contribution has not been claimed by its member.                                  | `confirm_contribution`, `reject_contribution`                          |
| `CONTRIBUTION_ROUND_NOT_ACTIVE` | Contribution actions are available only in the active round.                          | `claim_contribution`, `confirm_contribution`, `reject_contribution`    |
| `INVALID_REJECTION_REASON`      | Rejection reason must contain 1–500 characters after trimming.                        | `reject_contribution`                                                  |

## Realtime

Realtime is enabled in `config.jsonc` but no tables are added to the publication in
MVP 0. Later MVPs will publish only the tables that need live updates and rely on RLS.

## Edge Functions

None in MVP 0 or MVP 1. `supabase/config.jsonc` disables the legacy local edge runtime
until the first function is added (MVP 5). The legacy `pnpm check:backend` script
conditionally runs `deno lint`, `deno check`, and `deno test` once
`supabase/functions/**/*.ts` exists.

## Auth and profile client contract

- Sign-up uses Supabase Auth email/password and sends `display_name` as
  user-editable metadata. The Auth trigger validates and copies it into
  `profiles`; the client never inserts a profile row.
- Auth sessions are persisted by `supabase_flutter`. The router treats `/` and
  `/profile` as authenticated routes and `/login` and `/register` as public
  routes; sign-out clears the session and returns to `/login`.
- The profile repository selects and updates only the current user's profile.
  RLS independently enforces the user identity; `id`, `created_at`, and
  `updated_at` cannot be updated through the Data API.
- Locale (`ar`/`en`) is stored on the profile and follows the user across
  devices. Theme mode is a local device preference (SharedPreferences); it is
  not part of the backend profile contract.
- `profiles` is not published for Realtime in MVP 1.

## Mobile client contract

- The app receives only `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY`, injected as
  `--dart-define`s by `scripts/dart-defines.sh`. The secret/service-role key is never
  compiled into the app. `AppConfig` fails fast if either value is missing/invalid.
- Release builds use the hosted dev HTTPS URL. The legacy local emulator script
  uses `http://127.0.0.1:54321` and adb reverse; cleartext HTTP is allowed **only** by
  `apps/mobile/android/app/src/debug/AndroidManifest.xml`.
- SDK exceptions are mapped in `apps/mobile/lib/core/errors/app_error_mapper.dart`:

| Source                                                        | App error                         |
| ------------------------------------------------------------- | --------------------------------- |
| socket / timeout                                              | `NetworkError`                    |
| Postgres `42501`, `28000`, `28P01`, `PGRST301`                | `AuthError`                       |
| Postgres `PGRST116`                                           | `NotFoundError`                   |
| Postgres `23505`, `23503`, `23514`, `22P02`, `22003`, `P0001` | `ValidationError`                 |
| Edge Function status 401/403                                  | `AuthError`                       |
| Edge Function status 404                                      | `NotFoundError`                   |
| Edge Function status 400/409/422                              | `ValidationError`                 |
| any other Postgrest/Function/unknown failure                  | `ServerError` / `UnexpectedError` |

`P0001` (an RPC `raise exception`) stores the SNAKE_CASE business code in
`AppError.code`. The error-code registry below is the source for per-code messages.

## Types and tests

- `tests/types/database.ts` is regenerated from the verified hosted dev project
  with Supabase MCP `generate_typescript_types`. The legacy `pnpm types:gen`
  script targets the local stack. Never compare a hosted database with types
  from an unrelated project.
- pgTAP tests live in `supabase/tests/database/`. The legacy local command is
  `pnpm exec supabase test db`; this Codespace runs the scripts through Supabase
  MCP `execute_sql` in a transaction on the verified dev project.
- Vitest integration tests live in `tests/` and run with
  `pnpm exec vitest run --config tests/vitest.config.ts` against the URL in root
  `.env`; MVP 1 covers trigger creation, self-access, cross-user isolation, and
  forbidden table operations.

## MVP 3 — Start, payout order & schedule

### Tables and access

`rounds` stores one row per gamiya cycle (`round_number` 1..N), its recipient,
Cairo calendar `due_date`, and `upcoming`/`active` status. `contributions` stores
one `pending` row per member and round with the gamiya's integer-piaster amount.
It is a ledger placeholder in MVP 3; no claim/confirmation or payment mutation is
available until MVP 4. `draw_records` stores the random seed, algorithm
identifier, and complete UUID result order for random-mode gamiyas.

All three tables have RLS enabled in their creation migration. Authenticated
members can read rows belonging to their gamiya; clients cannot write these
tables. Mutations are made by security-definer RPCs with an empty search path,
fully qualified objects, caller authorization, revoked default execute grants,
and explicit authenticated grants. `start_gamiya` locks the gamiya and its
membership rows, requires a draft with 3..30 current members, then atomically
generates all rounds/contributions, activates round 1, changes the gamiya to
active, and inserts activity events. Repeated starts fail with
`GAMIYA_NOT_DRAFT`.

### Payout ordering and schedules

`reorder_payout(gamiya_id, user_ids)` is organizer-only, draft-only and manual
mode only. The array must be an exact permutation of current members; positions
are persisted as contiguous `1..N`. A manual start requires that complete saved
order. Membership changes serialize on the gamiya row, so a change between
reorder and start invalidates the order and requires a fresh save.

Random order uses 32 bytes from `extensions.gen_random_bytes(32)`. For each
member the database computes SHA-256 over the seed bytes followed by the UTF-8
canonical UUID text, sorting by digest and then UUID as a deterministic
tie-breaker. The exact algorithm name is stored with the seed and result order.
The sequence can be reproduced without trusting the app.

`private.compute_due_dates(start_date, frequency, n)` is an immutable SQL helper
returning the nth 1-based due date. Round 1 is on the start date; weekly and
biweekly rounds add 7 or 14 calendar days; monthly dates use the start date plus
`(n - 1) * interval '1 month'`, never chained from a prior due date. Keeping
these as PostgreSQL `date` values makes Cairo calendar scheduling independent of
DST offsets. It is not exposed to API roles; `start_gamiya` calls it.

Stable MVP 3 errors: `GAMIYA_NOT_FOUND`, `NOT_ORGANIZER`, `GAMIYA_NOT_DRAFT`,
`INVALID_PAYOUT_ORDER_MODE`, `MINIMUM_MEMBERS_REQUIRED`, `PAYOUT_ORDER_REQUIRED`,
`INVALID_PAYOUT_ORDER`, `INVALID_FREQUENCY`, and `NOT_AUTHENTICATED`.

Test-only `service_role` access on the three MVP 3 child tables is limited to
`SELECT`/`DELETE`, allowing the Vitest helper to delete only child rows matching
its recorded gamiya IDs before deleting the test-created parent and Auth users.
The mobile integration flow uses normal public sign-up as required and does not
include a service-role key; its started gamiya cannot be cancelled and remains
in the dev project for manual cleanup.

### MVP 3 tests

pgTAP checks date calculations (including month-end, leap year and DST-boundary
calendar dates), row constraints/indexes/RLS, read and direct-write policies,
RPC grants/search paths, authorization, exact-once recipients, draw
reproducibility, transactional events, minimum-member validation, and repeated
start rejection. The MVP 3 transactional pgTAP file currently returns 23 passing
assertions. Hosted Vitest checks the organizer/member/outsider/anon
boundaries and end-to-end start/schedule reads using namespaced test data and
scoped cleanup. Flutter tests cover schedule states in Arabic RTL and English
LTR, reorder interactions and the start/draw flow. The MVP 3 integration flow is
an organizer starting a group and members reading the same schedule.

## MVP 4 — Contributions and round progression

`public.contributions` keeps its existing `(round_id, user_id)` identity and
integer-piaster amount. MVP 4 adds claim/confirmation/rejection timestamps,
confirmer identity, and a rejection reason. Stored statuses are `pending`, `claimed`, and `confirmed`; rejection returns
the row to `pending` while retaining its reason and rejection timestamp for
the audit trail (the client presents a pending row with a rejection reason as
"rejected"). A new claim
clears the prior rejection metadata. Confirmed rows are immutable.

Authenticated members can read their group's contribution and round rows. Direct
client writes remain revoked. `claim_contribution(contribution_id)` is limited
to the owning member. `confirm_contribution(contribution_id)` and
`reject_contribution(contribution_id, reason)` are limited to the organizer or
the active round's recipient. All three are security-definer functions with an
empty search path and explicit authenticated-only execute grants. Stable errors
include `NOT_AUTHENTICATED`, `CONTRIBUTION_NOT_FOUND`, `NOT_CONTRIBUTION_OWNER`,
`NOT_PAYMENT_CONFIRMER`, `CONTRIBUTION_NOT_CLAIMED`, `CONTRIBUTION_NOT_PENDING`,
`CONTRIBUTION_ROUND_NOT_ACTIVE`, and `INVALID_REJECTION_REASON`. Claims,
confirmations, and rejections are accepted only while the round is `active`;
re-confirming an already-confirmed contribution is a no-op.

Confirmation locks the gamiya, round, and contribution in a consistent order.
It is idempotent for an already-confirmed contribution. When every contribution
for the active round is confirmed, the same transaction completes that round,
activates the next round, or marks the gamiya completed after its final round.
Every state change writes an `activity_events` row in the same transaction.
`public.my_dues()` returns the caller's pending/claimed contributions with group,
round, amount, and Cairo calendar due date. `public.contribution_status` is a
`security_invoker = true` view with derived `overdue` status based on the Cairo
business date. The `rounds` and `contributions` tables are added to
`supabase_realtime`; clients subscribe only to rows available under RLS.

The contract's rejection behavior is deliberately non-destructive: a rejected
claim is pending again, while rejection metadata stays visible until the member
claims again. No payment proof or external payment processing is stored.

## MVP 5 — Notifications & reminders

Push is a delivery hint, not durable state: the `notifications` row is the
durable record (and feeds the in-app notification center), while FCM only
carries a copy to devices. No notification content is trusted by clients for
authorization — taps route to RLS-protected screens.

### Tables

All new public tables enable RLS in the creating migration. API clients have
no direct insert/update/delete grants except where noted; mutations go
through the RPCs below.

| Table                        | Contract                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                       |
| ---------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `public.device_tokens`       | `id uuid` pk; `user_id` references `profiles.id` on delete cascade; `token text` unique (FCM registration token, treated as a rotating installation route, never identity); `platform` is `android`, `ios`, or `web`; `locale` is `ar`/`en` nullable; `created_at`, `last_seen_at`. Indexed on `user_id`. Authenticated users can select only their own rows. |
| `public.notifications`       | `id uuid` pk; `user_id` references `profiles.id` on delete cascade (the recipient); `gamiya_id` references `gamiyas.id` on delete cascade, nullable; `type` is one of `member_joined`, `payment_claimed`, `payment_confirmed`, `payment_rejected`, `round_started`, `recipient_you`, `due_reminder`, `overdue_organizer`; `dedupe_key text` with `unique (user_id, dedupe_key)`; `data jsonb` object holding routing ids (`round_id`, `contribution_id`, `stage`); `status` is `pending`, `sent`, `failed`, or `skipped`; `attempts integer >= 0`; `last_error text`; `read_at`, `sent_at`, `created_at`. Indexed on `(user_id, created_at desc)` and `(status)` partial. Authenticated users can select only their own rows; `service_role` may select/update delivery columns. |
| `public.notification_preferences` | `user_id` pk referencing `profiles.id` on delete cascade; `reminders_enabled boolean` default true; `muted_until timestamptz` nullable. One row per user, backfilled for existing profiles and created by trigger for new profiles. Authenticated users can select their own row. |

### Notification creation (triggers, same transaction as the event)

A private `enqueue_notification(user, type, gamiya, dedupe_key, data, p_now)`
helper inserts with `on conflict do nothing`, and suppresses delivery when
the recipient muted notifications (`muted_until > p_now`) or disabled
reminders (reminder/overdue types only). Triggers:

- **member joined:** `memberships` insert with role `member` → `member_joined`
  to the organizer.
- **payment claimed:** contribution transition to `claimed` → `payment_claimed`
  to the organizer and the round recipient.
- **payment confirmed:** transition to `confirmed` → `payment_confirmed` to the payer.
- **payment rejected:** `claimed → pending` with `rejected_at` set →
  `payment_rejected` to the payer.
- **round started / you are the recipient:** a round becomes `active` (insert
  of round 1 at start, or activation of later rounds) → `round_started` to all
  current members and `recipient_you` to that round's recipient.

### Scheduled reminders

`public.enqueue_due_reminders(p_now timestamptz default now()) returns integer`
is called hourly by `pg_cron` (job `gamiya-due-reminders`). It interprets
`p_now` in `Africa/Cairo` (DST-safe via the timezone name, never a fixed
offset) and enqueues, for every unconfirmed contribution in an active round:

- `due_reminder` to the payer when the due date is in 2 days (`stage=d2`), in
  1 day (`d1`), or today and the Cairo time is at/after 09:00 (`d0`);
- `overdue_organizer` to the organizer when the due date has passed and the
  Cairo time is at/after 09:00 (one alert per contribution per Cairo day).

Dedupe keys make re-runs idempotent. Execute is revoked from
`public`/`anon`/`authenticated` and granted to `service_role`; `pg_cron` runs
as the database owner. Tests call it with an injected `p_now`.

### Delivery

An `AFTER INSERT` trigger on `notifications` performs a `pg_net` `http_post`
to the `send-push` Edge Function **only when** the Vault secrets
`supabase_url` and `service_role_key` are configured (both set on the dev
project); otherwise it is a no-op and delivery waits for a dashboard
Database Webhook on `notifications` INSERT (the supported alternative —
configure exactly one of the two). The Edge Function
(`supabase/functions/send-push`, Deno):

- authenticates the caller: the service-role key, or a user JWT whose owner
  matches the notification recipient;
- loads the notification, recipient locale (profile `locale`, default `ar`),
  and device tokens;
- builds a localized FCM HTTP v1 payload (`notification` + `data` with
  `notification_id`, `type`, `gamiya_id`, `round_id`, `contribution_id`);
- in `dry_run` mode returns the payloads without calling FCM and without
  mutating the row (used by tests);
- otherwise exchanges the Firebase service account (Edge secret
  `FIREBASE_SERVICE_ACCOUNT_JSON`) for an access token and sends per device,
  then updates `status`/`attempts`/`last_error`/`sent_at`. Tokens FCM reports
  as unregistered are deleted from `device_tokens`. No tokens results in
  `status = 'skipped'` (the in-app center still shows the row).

### RPCs

All are `security definer`, `set search_path = ''`, authorize via
`auth.uid()`, revoke execute from `public`/`anon`/`service_role`, and grant
execute to `authenticated`. Stable errors: `NOT_AUTHENTICATED`,
`INVALID_DEVICE_TOKEN`, `INVALID_PLATFORM`, `INVALID_LOCALE`,
`INVALID_MUTE_UNTIL`, `INVALID_PREFERENCES`, `NOTIFICATION_NOT_FOUND`.

| RPC                                                                 | Contract                                                                                    |
| ------------------------------------------------------------------- | ------------------------------------------------------------------------------------------- |
| `register_device_token(p_token, p_platform, p_locale)`              | Upserts the caller's device token (reassigns a token presented by a previous account on the same device). |
| `unregister_device_token(p_token)`                                  | Deletes the caller's own token row; idempotent.                                             |
| `mark_notification_read(p_notification_id)`                         | Sets `read_at` on the caller's own notification; idempotent.                                |
| `set_notification_preferences(p_reminders_enabled, p_muted_until)`  | Upserts the caller's preferences row.                                                       |

### Mobile contract

- Firebase is initialized opportunistically: if native Firebase config is
  absent (no `google-services.json`), notifications are disabled gracefully
  and the app still runs. Permission is requested only from the profile
  "Enable notifications" action, never silently at startup; when permission
  is already granted, the coordinator registers/refreshes the token after
  sign-in and on token refresh.
- Foreground messages are presented locally (Android channel
  `gamiya_default`) and added to the notification center; taps (foreground
  handler, background tap, cold start) are parsed into a validated intent
  before routing to the round or gamiya screen.
- The in-app notification center lists the caller's rows newest-first with
  unread state; marking read goes through the RPC above.
- Release/CI builds write `google-services.json` from the GitHub secret
  `GOOGLE_SERVICES_JSON_BASE64` when set; when unset the build proceeds with
  push disabled and logs a warning.
- Manual Firebase setup is required for real delivery (see DECISIONS.md):
  Firebase project + Android app `com.gamiya.app`, `google-services.json` as
  the GitHub secret, and the service-account JSON as the `send-push` Edge
  Function secret `FIREBASE_SERVICE_ACCOUNT_JSON` on the dev project.

## MVP 6 — Transparency & sharing

All three RPCs are `security invoker` with `set search_path = ''` (RLS does
the authorization work; the functions add membership/organizer checks),
revoke execute from `public`/`anon`/`service_role`, and grant execute to
`authenticated`. Stable errors: `NOT_AUTHENTICATED`, `GAMIYA_NOT_FOUND`,
`NOT_MEMBER`, `NOT_ORGANIZER`, `INVALID_LIMIT`.

| RPC                                                                                     | Contract                                                                                                                                                                                                                                                                                                                                 |
| --------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `activity_feed(p_gamiya_id, p_before_created_at, p_before_id, p_limit)`                 | Members only. Returns one keyset page of `activity_events` for the gamiya, newest first: `id, gamiya_id, actor_id, actor_name, event_type, payload, created_at`. Pass the last row's `(created_at, id)` as the cursor for the next page (both halves required, else `INVALID_CURSOR`); `p_limit` defaults to 30, values above 100 clamp to 100, values below 1 raise `INVALID_LIMIT`. |
| `member_statement(p_gamiya_id)`                                                         | Members only. One row per current member: `user_id, display_name, role, paid_count, paid_amount, pending_count, pending_amount, to_receive_count, to_receive_amount, next_receive_due`. Paid = confirmed contributions; pending = pending + claimed; to-receive = rounds naming the member that are not completed. Amounts are bigint piasters. |
| `ledger_export(p_gamiya_id)`                                                            | Organizer only (`NOT_ORGANIZER`). Every contribution joined with its round: `round_number, due_date, payer_id, payer_name, recipient_id, recipient_name, amount, status, claimed_at, confirmed_at`, ordered by round then payer. The client renders CSV/PDF from these rows. |

The activity feed is the existing append-only `activity_events` table — no
new tables in MVP 6. The mobile statement/export screens build CSV and PDF
client-side from `ledger_export` rows; sharing uses `share_plus` (text
summary always available; PDFs embed the Tajawal font with English labels
but Arabic names may render disconnected because the pure-Dart `pdf`
package cannot shape joining letters — CSV keeps full fidelity, with
fixed English machine-readable headers).

## MVP 7 — Hardening & production

### Environments

The production project `Gamiya` (`bgiyzcwxoyphyjiwxeul`, eu-central-1) runs
the same migration files as dev (applied with `supabase db push --remote`
after `supabase link`); `send-push` and `delete-account` are deployed to
both projects, and Vault holds the `supabase_url` / `service_role_key`
dispatch secrets on each. Release builds target whichever project the
`SUPABASE_URL` / `SUPABASE_PUBLISHABLE_KEY` repository variables point at.
The `SUPABASE_SERVICE_ROLE_KEY` repository secret (used only by the release
workflow's Storage upload step) must belong to that same project — a
mismatch uploads the manifest to the wrong bucket.

### Notification retry scheduling

`public.notifications` gains `last_attempt_at` and `next_attempt_at`
(timestamptz, nullable) plus a partial index on `next_attempt_at` for
`pending`/`failed` rows. `public.redispatch_notifications(p_now)` is
`security definer`, `set search_path = ''`, granted to `service_role` only;
the hourly `gamiya-due-reminders` cron job calls it after
`enqueue_due_reminders`. It re-posts up to 100 due rows (`pending`, or
`failed` with a due `next_attempt_at`, or stale rows with a null
`next_attempt_at` from before the retry columns existed) with
`attempts < 5`. `send-push` stamps `last_attempt_at`/`next_attempt_at` on
every outcome: success clears the schedule; failures back off
15m/1h/6h/24h and stop after 5 attempts (the row stays `failed` and remains
visible in the in-app notification center — push delivery is best-effort,
the row is the record). Missing FCM configuration does **not** consume an
attempt (retries hourly until the secret is fixed).

### Personal-data export

`public.my_data_export()` returns the caller's own data as one `jsonb`
object: `exported_at`, `profile`, `memberships`, `contributions`,
`notifications`, `device_token_count`, `preferences`. It is
`security invoker`, `set search_path = ''`, identity from
`(select auth.uid())` (raises `NOT_AUTHENTICATED` when signed out), revoked
from `public`/`anon`/`service_role`, granted to `authenticated`. The email
address lives in `auth.users` and is not included.

### Account deletion (Edge Function)

`supabase/functions/delete-account` (POST only, caller's user JWT):

- `401` — missing/invalid authorization.
- `409 ACCOUNT_HAS_ACTIVE_GAMIYA` — the caller still organizes an
  unfinished (draft or active) gamiya; complete/cancel it first. (The code
  name predates the draft block.)
- `500` — `lookup_failed`, `anonymize_failed`, `cleanup_failed`,
  `ban_failed`.
- Otherwise: the profile is anonymized (`display_name = 'Deleted user'`,
  `phone = null`), the caller's `device_tokens`,
  `notification_preferences`, and `notifications` rows are deleted (every
  write checked), the Auth user is banned for 100 years, and sessions are
  revoked globally on a best-effort basis. Membership/contribution history
  rows are kept (co-members' ledger integrity) under the anonymized name.
  The client signs out locally after a successful deletion. Identity comes
  only from the validated JWT — no client-supplied user id.

### Update channel

The public `app-releases` Storage bucket (no anon write policies in
migrations; writes use the service-role key from the release workflow)
holds the release APK and `version.json`:

```json
{"version_name": "0.7.0", "latest_build": 10, "apk_url": "https://<project>/storage/v1/object/public/app-releases/gamiya-mvp-7-arm64.apk"}
```

The app fetches `<SUPABASE_URL>/storage/v1/object/public/app-releases/version.json`
on launch, offers the dialog only when `latest_build` exceeds the
installed build and the user is signed in, and only accepts `apk_url`
values on the manifest's own host under
`/storage/v1/object/public/app-releases/` over HTTPS (loopback HTTP allowed
for dev). Declining snoozes that build (`update-declined-build`).

### Auth deep links

Email confirmation and password reset both redirect to
`com.gamiya.app://auth/confirm` (PKCE `code`; fragment tokens rejected).
Both projects' Auth `uri_allow_list` include the scheme. A recovery link
establishes a `passwordRecovery` session; the app routes it to the
set-new-password screen (`/reset-password`), which calls
`auth.updateUser(password: …)`. Invite links use
`com.gamiya.app://auth/invite?code=…` (see `parseInviteCode`); signed-out
taps stash the code and open join after sign-in.

### Backups

`.github/workflows/backup.yml` dumps the production database weekly with
`pg_dump`, gzips and AES-256-CBC-encrypts it (passphrase:
`BACKUP_ENCRYPTION_PASSPHRASE` secret), and uploads it as a 35-day
artifact. Restore into a **fresh disposable project only** (apply
migrations, then import): a plain `psql` replay of the full dump into a
live Supabase project is not supported (managed schemas/roles/extensions).
Point-in-time recovery needs a paid plan. Crash reporting: Sentry is wired
behind the `SENTRY_DSN` dart-define (repo variable for release builds;
empty disables; `sendDefaultPii = false`, traces sampled at 0.2).
