# Edge Functions

## send-push (MVP 5)

Delivers `notifications` rows to devices via FCM HTTP v1. Called by the
guarded `pg_net` dispatch trigger (when `app.supabase_url` /
`app.service_role_key` database settings are configured) or by a Dashboard
Database Webhook on `notifications` INSERT — configure exactly one.
Tests call it directly with `{ notification_id, dry_run: true }` to preview
payloads without sending.

Secrets live on the hosted dev project (set by the human, never committed):

- `FIREBASE_SERVICE_ACCOUNT_JSON` — Firebase service-account key JSON used to
  mint FCM access tokens. Local development only: copy
  `supabase/functions/.env.example` to `supabase/functions/.env` (gitignored).
- `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `SUPABASE_SERVICE_ROLE_KEY` are
  injected by the platform at runtime.

CI runs `deno lint`, `deno check` and `deno test` against
`supabase/functions/**/*.ts`. The legacy `pnpm check:backend` script has the
same conditional step but also starts and resets a local Docker database; do
not use it in the no-Docker Codespace.
