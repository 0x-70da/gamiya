# Decisions log

Short, ADR-style notes for non-obvious choices. Newest entries at the top.

## MVP 0 — Foundations

### Repo layout and app identity

- **Decision:** the workspace root (the folder containing `PLAN.md`) is the monorepo
  root. The Flutter app lives in `apps/mobile`.
- **App/package identity:** Dart package `gamiya`, Android `applicationId` and
  `namespace` `com.gamiya.app`.
- **Platforms:** Android only. The generated Linux/Web targets were removed; the Dart
  code stays platform-neutral so iOS can be added later.
- **Why:** matches PLAN.md section 5 and avoids the template's `flutter_application_1`
  identity leaking into store/signing work.

### Supabase local configuration is `config.jsonc`

- **Decision:** use `supabase/config.jsonc` (the Supabase CLI 3.x default) instead of
  `config.toml` referenced in early planning notes.
- **Why:** `supabase init` on CLI 3.5.0 writes JSONC. Forcing the legacy format or the
  experimental stack adds risk; the CLI is the source of truth. Scripts read status
  through the CLI rather than parsing the config file.

### Lightweight local Supabase stack

- **Decision:** locally disable Studio, Storage, Edge runtime, Analytics/vector and the
  pooler. Keep Auth, PostgREST, Realtime, Postgres, Kong and Mailpit.
- **Why:** the Codespace disk is 32 GB and the default image set exhausted it during
  MVP 0. None of the disabled services is used by the MVP 0 gates. Re-enable the Edge
  runtime in MVP 5 (and Storage only if a future MVP needs it); record that change in
  this file.

### `public.ping()` is a security-definer RPC with explicit grants

- **Decision:** `ping()` is `security definer`, `set search_path = ''`, and is the only
  function granted to `anon`.
- **Why:** it enforces the project RPC convention from day one while exposing no data.
  It is intentionally the single public RPC; business RPCs will be authenticated-only.

### Generated artifacts are committed

- **Decision:** commit `tests/types/database.ts` and Flutter generated files
  (`*.g.dart`, l10n output) so a clean checkout analyzes/tests without codegen.
- **Why:** the gates must be deterministic and fast; the typecheck compares generated
  Supabase types against the migrations and fails when stale. Flutter generated files
  are reproduced with `build_runner`/`gen-l10n` when models change.

### Deno step is conditional until the first Edge Function

- **Decision:** `pnpm check:backend` runs `deno lint/check/test` only when
  `supabase/functions/**/*.ts` exists; otherwise it prints why it is skipped.
- **Why:** MVP 0 has no Edge Functions. The step activates automatically with the first
  function and is not a permanently weakened check.

### Flutter Material package is `material_ui`

- **Decision:** import `package:material_ui/material_ui.dart` and use its
  `GlobalMaterialLocalizations.delegates`.
- **Why:** Flutter 3.50 split Material out of the framework into the standalone
  `material_ui` package (the template already uses it). Mixing the legacy
  `flutter_localizations` delegates with `material_ui` widgets can type-mismatch.

### Bundled font and fixed Arabic locale in MVP 0

- **Decision:** bundle Tajawal (Arabic + Latin) as an app asset and default the app to
  `Locale('ar')` with RTL. Persisting a user locale/theme choice is MVP 1.
- **Why:** Arabic-first is a product requirement; no runtime font downloads are allowed.

### Environment variables

- **Decision:** one root `.env` (gitignored) with `SUPABASE_URL`,
  `SUPABASE_PUBLISHABLE_KEY`, `SUPABASE_SERVICE_ROLE_KEY`, `SUPABASE_DB_URL` and
  `ANDROID_AVD_NAME`. The current CLI's names ("publishable key"/"secret key") are used.
- **Why:** the app receives only public values through `--dart-define`; the secret key
  is restricted to backend tests. `.env.example` documents every variable.
