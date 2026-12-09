# Gamiya backend contract

Status: **MVP 1 — auth & profile**.
Source of truth for schema changes: `supabase/migrations/`. This file documents the
contract that the mobile app and tests rely on.

## Local stack

| Item          | Value                                                                 |
| ------------- | --------------------------------------------------------------------- |
| Config file   | `supabase/config.jsonc` (Supabase CLI 3.x default; JSON with comments) |
| API           | `http://127.0.0.1:54321`                                              |
| Postgres      | `postgresql://postgres:postgres@127.0.0.1:54322/postgres`             |
| Mailpit       | `http://127.0.0.1:54324`                                              |
| Email signup  | enabled; email confirmations **disabled** locally                      |
| Realtime      | enabled (no tables published yet)                                     |
| Studio        | disabled locally (not required by the gates)                          |
| Storage       | disabled locally (not used in the MVP scope)                          |
| Edge runtime  | disabled locally until MVP 5; enable it when the first function lands |
| Analytics / vector / pooler | disabled locally to keep the Codespace stack lightweight   |

The mobile app reaches the API from the Android emulator through
`adb reverse tcp:54321 tcp:54321` and uses `http://127.0.0.1:54321`.

## Tables

### `public.profiles`

One profile per Auth user. The row is created by the `auth.users` insert trigger
in the same transaction as sign-up; clients cannot create or delete profile rows.

| Column | Type | Contract |
| ------ | ---- | -------- |
| `id` | `uuid` | Primary key and `auth.users(id)` foreign key (`on delete cascade`) |
| `display_name` | `text` | Required, trimmed, 1–80 characters; initialized from `raw_user_meta_data.display_name` |
| `phone` | `text` | Optional, at most 32 characters |
| `locale` | `text` | `ar` or `en`; defaults to `ar` |
| `created_at` | `timestamptz` | Database-generated, immutable to clients |
| `updated_at` | `timestamptz` | Database-managed on profile updates; immutable to clients |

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
- Security: `security definer`, `set search_path = ''`, no table access.
- Grants: `revoke all ... from public`; `grant execute ... to anon, authenticated, service_role`.
- Errors: none.
- Since: MVP 0.

MVP 1 adds no RPCs. Profile updates use the `profiles` table with self-row RLS and
column-level update grants.

## Error codes

RPCs raise stable `SNAKE_CASE` codes as the exception message (for example
`NOT_ORGANIZER`). The client maps each code to a localized message. Registry:

| Code | Meaning | RPC(s) |
| ---- | ------- | ------ |
| `PROFILE_DISPLAY_NAME_REQUIRED` | Sign-up metadata must contain a trimmed display name of 1–80 characters. | Auth user insert trigger |

## Realtime

Realtime is enabled in `config.jsonc` but no tables are added to the publication in
MVP 0. Later MVPs will publish only the tables that need live updates and rely on RLS.

## Edge Functions

None in MVP 0 or MVP 1. `supabase/config.jsonc` disables the local edge runtime until
the first function is added (MVP 5). `pnpm check:backend` automatically runs `deno lint`,
`deno check` and `deno test` once `supabase/functions/**/*.ts` exists.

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
- From the Android emulator the base URL is `http://127.0.0.1:54321`; `e2e-mobile.sh`
  runs `adb reverse tcp:54321 tcp:54321`. Cleartext HTTP is allowed **only** by
  `apps/mobile/android/app/src/debug/AndroidManifest.xml`.
- SDK exceptions are mapped in `apps/mobile/lib/core/errors/app_error_mapper.dart`:

| Source                                            | App error          |
| ------------------------------------------------- | ------------------ |
| socket / timeout                                  | `NetworkError`     |
| Postgres `42501`, `28000`, `28P01`, `PGRST301`    | `AuthError`        |
| Postgres `PGRST116`                               | `NotFoundError`    |
| Postgres `23505`, `23503`, `23514`, `22P02`, `22003`, `P0001` | `ValidationError` |
| Edge Function status 401/403                      | `AuthError`        |
| Edge Function status 404                          | `NotFoundError`    |
| Edge Function status 400/409/422                  | `ValidationError`  |
| any other Postgrest/Function/unknown failure      | `ServerError` / `UnexpectedError` |

`P0001` (an RPC `raise exception`) stores the SNAKE_CASE business code in
`AppError.code`. The error-code registry below is the source for per-code messages.

## Types and tests

- `tests/types/database.ts` is generated with `pnpm types:gen` and checked in.
  `pnpm check:backend` fails if it differs from the current migrations.
- pgTAP tests live in `supabase/tests/database/` and run with `pnpm supabase test db`.
- Vitest integration tests live in `tests/` and run against the real local stack;
  MVP 1 covers trigger creation, self-access, cross-user isolation, and forbidden
  table operations.
