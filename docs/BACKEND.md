# Gamiya backend contract

Status: **MVP 0 — foundations** (no business tables or features yet).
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

None yet. **Invariant:** every table added to `public` must enable RLS in the same
migration. `supabase/tests/database/000_foundations.test.sql` fails globally if any
`public` table has RLS disabled.

## RPCs

### `public.ping()`

- Purpose: connectivity healthcheck only.
- Arguments: none.
- Returns: `text` — always `'pong'`.
- Security: `security definer`, `set search_path = ''`, no table access.
- Grants: `revoke all ... from public`; `grant execute ... to anon, authenticated, service_role`.
- Errors: none.
- Since: MVP 0.

## Error codes

RPCs raise stable `SNAKE_CASE` codes as the exception message (for example
`NOT_ORGANIZER`). The client maps each code to a localized message. Registry:

| Code | Meaning | RPC(s) |
| ---- | ------- | ------ |
| —    | _none yet_ | —   |

## Realtime

Realtime is enabled in `config.jsonc` but no tables are added to the publication in
MVP 0. Later MVPs will publish only the tables that need live updates and rely on RLS.

## Edge Functions

None in MVP 0. `supabase/config.jsonc` disables the local edge runtime until the first
function is added (MVP 5). `pnpm check:backend` automatically runs `deno lint`,
`deno check` and `deno test` once `supabase/functions/**/*.ts` exists.

## Types and tests

- `tests/types/database.ts` is generated with `pnpm types:gen` and checked in.
  `pnpm check:backend` fails if it differs from the current migrations.
- pgTAP tests live in `supabase/tests/database/` and run with `pnpm supabase test db`.
- Vitest integration tests live in `tests/` and run against the real local stack.
